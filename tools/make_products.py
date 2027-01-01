"""로벅스 상품을 로블록스에 한꺼번에 만들고, 받은 ID를 src/shared/Items.luau에 적습니다.
    python tools/make_products.py
게임 주소와 API 키를 물어봅니다. 키는 이 창에만 쓰고 어디에도 저장하지 않습니다.
중간에 멈춰도 다시 실행하면 이미 만든 것은 건너뛰고 이어서 합니다."""
import getpass, json, re, sys, time, urllib.error, urllib.parse, urllib.request, uuid
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_lang

ITEMS = Path(__file__).resolve().parent.parent / "src/shared/Items.luau"
BASE = "https://apis.roblox.com"
KINDS = {
    "Pass": ("/game-passes/v1/universes/{}/game-passes", "gamePasses", "gamePassId", 0.35),
    "Product": ("/developer-products/v2/universes/{}/developer-products", "developerProducts", "productId", 0.5),
}


class Stop(Exception):
    pass


def read_items():
    """아직 ID가 0인 상품 목록"""
    text = ITEMS.read_text(encoding="utf8")
    words = check_lang.load(ITEMS.parent / "Languages/en.luau")[0]
    slots = dict(re.findall(r'(\w+) = "([^"]+)"', re.search(r"Items\.SlotNames = \{(.*?)\}", text)[1]))
    out = []
    pack = re.search(r'Items\.StarterPack = \{.*?\n\}', text, re.S)[0]
    if re.search(r"\bPass = 0,", pack):
        name, desc = re.search(r'Name = "([^"]+)"', pack)[1], re.search(r'Desc = "([^"]+)"', pack)[1]
        out.append({"id": "Starter_Pack", "kind": "Pass", "name": f"{name} ({words[name]})", "description": f"{desc}\n{words[desc]}", "price": int(re.search(r"Robux = (\d+)", pack)[1])})
    for line in text.splitlines():
        m = re.match(r'\s*\{ Id = "(\w+)"', line)
        kind = re.search(r"\b(Pass|Product) = 0,", line)
        if not m or not kind:
            continue
        price = int(re.search(r"\bRobux = (\d+)", line)[1])
        spins = re.search(r"\bSpins = (\d+)", line)
        if spins:
            out.append({"id": m[1], "kind": "Product", "name": f"돌림판 이용권 {spins[1]}장 ({spins[1]} Wheel Spins)", "description": "대기실 행운 돌림판을 돌리는 이용권이에요. 나오는 것과 확률은 게임 안에서 볼 수 있어요.\nSpins for the Lucky Wheel. Prizes and odds are shown in the game.", "price": price})
            continue
        if kind[1] == "Product":
            gems = int(re.search(r"\bGems = (\d+)", line)[1])
            out.append({"id": m[1], "kind": "Product", "name": f"보석 {gems}개 ({gems} Gems)", "description": "상점과 뽑기에서 쓰는 보석이에요.\nGems for the shop and Lucky Draw.", "price": price})
            continue
        name, slot = re.search(r'Name = "([^"]+)"', line)[1], slots[re.search(r'Slot = "(\w+)"', line)[1]]
        aura = slot == slots["Aura"]
        out.append({
            "id": m[1], "kind": "Pass", "price": price,
            "name": f"{name}{' 오라' if aura else ''} ({words[name]}{' Aura' if aura else ''})",
            "description": f"{slot} 스킨이에요. 겉모습만 바뀌고 성능은 같아요.\n{words[slot]} skin. Looks only, same stats.",
        })
    names = [(x["kind"], x["name"]) for x in out]
    assert len(set(names)) == len(names), "이름이 겹치는 상품이 있어요"
    return out


def write_id(item, number):
    """받은 ID를 바로 파일에 적습니다"""
    raw = ITEMS.read_bytes().decode("utf8")
    if item["id"] == "Starter_Pack":
        pattern = r'(Id = "Starter_Pack",\s*Pass = )0(?=,)'
    else:
        pattern = r'(Id = "%s",[^\n]*?\b%s = )0(?=,)' % (item["id"], item["kind"])
    new, count = re.subn(pattern, lambda m: m[1] + str(number), raw)
    if count != 1:
        raise Stop(f"Items.luau에서 {item['id']} 자리를 찾지 못했어요. 받은 ID: {number}")
    ITEMS.write_bytes(new.encode("utf8"))


def call(key, method, path, fields=None):
    headers, body = {"x-api-key": key}, None
    if fields:
        line = uuid.uuid4().hex
        headers["Content-Type"] = f"multipart/form-data; boundary={line}"
        body = "".join(f'--{line}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n' for k, v in fields.items()) + f"--{line}--\r\n"
        body = body.encode("utf8")
    for attempt in range(6):
        try:
            with urllib.request.urlopen(urllib.request.Request(BASE + path, body, headers, method=method), timeout=30) as r:
                return json.load(r)
        except urllib.error.HTTPError as e:
            if e.code == 429 and attempt < 5:
                wait = e.headers.get("retry-after") or ""
                time.sleep(float(wait) if wait.replace(".", "", 1).isdigit() else 2 ** attempt)
                continue
            try:
                info = json.loads(e.read().decode("utf8"))
                why = " ".join(str(info[k]) for k in ("errorCode", "errorMessage", "field", "hint") if info.get(k))
            except (ValueError, TypeError, AttributeError):
                why = ""
            help = {
                401: "API 키가 맞지 않아요. 키를 다시 복사해 주세요.",
                403: "키에 권한이 없어요. 게임패스와 개발자 상품의 읽기·쓰기 권한, 그리고 이 게임이 골라져 있는지 확인해 주세요.",
                404: "게임을 찾지 못했어요. 게임 주소를 확인해 주세요.",
            }.get(e.code, "로블록스가 요청을 받지 않았어요.")
            raise Stop(f"{help} ({e.code} {why})".replace(" )", ")"))
        except OSError as e:
            raise Stop(f"인터넷 연결이 끊겼어요. ({e})")


def existing(key, game, kind):
    """이미 만들어 둔 상품: 이름 → ID"""
    path, many, one, _ = KINDS[kind]
    found, token = {}, ""
    while True:
        page = call(key, "GET", path.format(game) + "/creator?" + urllib.parse.urlencode({"pageSize": 50, **({"pageToken": token} if token else {})}))
        for x in page.get(many) or []:
            found[x["name"]] = x[one]
        token = page.get("nextPageToken")
        if not token:
            return found


def run(key, game, items):
    made = {kind: existing(key, game, kind) for kind in sorted({x["kind"] for x in items})}
    for i, item in enumerate(items, 1):
        path, _, one, rest = KINDS[item["kind"]]
        number, word = made[item["kind"]].get(item["name"]), "이미 있음"
        if not number:
            number, word = call(key, "POST", path.format(game), {
                "name": item["name"], "description": item["description"], "price": item["price"], "isForSale": "true",
            })[one], "만듦"
            time.sleep(rest)
        write_id(item, number)
        print(f"  {i}/{len(items)} {word}: {item['name']}  {item['price']} 로벅스  ID {number}", flush=True)


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    items = read_items()
    if not items:
        print("만들 상품이 없어요. 모두 ID가 들어 있어요.")
        return
    for x in items:
        print(f"  {x['price']:>4} 로벅스  {x['name']}")
    print(f"\n모두 {len(items)}개예요. 만들면 바로 판매 상태가 돼요.\n")
    numbers = re.findall(r"\d{6,}", input("게임 주소(크리에이터 대시보드에서 게임을 연 주소)를 붙여 넣고 Enter: "))
    if not numbers:
        raise Stop("주소에서 게임 번호를 찾지 못했어요.")
    key = getpass.getpass("API 키를 붙여 넣고 Enter (화면에는 안 보여요): ").strip()
    if not key:
        raise Stop("키가 비어 있어요.")
    if input(f"게임 {numbers[0]}에 {len(items)}개를 만들까요? (y 입력): ").strip().lower() not in ("y", "ㅛ"):
        raise Stop("만들지 않고 끝냈어요.")
    run(key, numbers[0], items)
    print("\n끝! ID를 모두 게임 파일에 적었어요. 클로드에게 '상품 만들었어'라고 알려 주세요.")


if __name__ == "__main__":
    try:
        main()
    except (Stop, KeyboardInterrupt) as e:
        print(f"\n멈췄어요: {e or '취소함'}\n다시 실행하면 이미 만든 것은 건너뛰고 이어서 해요.")
        sys.exit(1)
