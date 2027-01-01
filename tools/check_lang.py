"""번역이 빠진 글 찾기: python tools/check_lang.py [언어 코드]  (기본은 모든 언어)
코드에 적힌 한국어 글을 이어 붙여 보고 Lang.luau와 같은 방법으로 번역한 뒤, 한글이 남으면 알려 줍니다."""
import itertools, json, re, sys
from pathlib import Path

sys.stdout.reconfigure(encoding="utf-8")
ROOT = Path(__file__).resolve().parent.parent / "src"
HANGUL = re.compile("[가-힣]")
TOKEN = re.compile(r'--\[\[.*?\]\]|--[^\n]*|"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|\.\.\.|\.\.=|\.\.|[=~<>]=|[A-Za-z_]\w*|\d[\w.]*|\s+|.', re.S)
# 화면에 나오지 않는 글 (개발자용 경고, 모델 이름 등)
SKIP = re.compile("상점 주인|진열 [0-9·]+")


def unquote(s):
    return re.sub(r"\\(u\{(\w+)\}|.)", lambda m: chr(int(m[2], 16)) if m[2] else {"n": "\n", "t": "\t"}.get(m[1], m[1]), s[1:-1])


def load(path):
    text = path.read_text(encoding="utf8")
    words, problems = {}, []
    for m in re.finditer(r'^\t\[("(?:\\.|[^"\\])*")\] = ("(?:\\.|[^"\\])*"),$', text, re.M):
        key, value = unquote(m[1]), unquote(m[2])
        if key in words:
            problems.append(f"두 번 적힘: {key}")
        count = len(re.findall(r"#|\{\}", key)) if "{}" in key else key.count("#")
        used = {int(n) for n in re.findall(r"\{(\d)\}", value)}
        if used and max(used) > count:
            problems.append(f"번호가 너무 큼: {key}")
        if HANGUL.search(value):
            problems.append(f"한글이 남음: {key}")
        if "{}" in key and "\n" in key:
            problems.append(f"{{}}와 줄바꿈은 함께 쓸 수 없음: {key}")
        words[key] = value
    lines = len(re.findall(r"^\t\[", text, re.M))
    if lines != len(words) + sum(p.startswith("두 번") for p in problems):
        problems.append(f"읽지 못한 줄이 있음 ({lines}줄 중 {len(words)}줄)")
    return words, problems


class Lang:  # shared/Lang.luau와 같은 방법
    def __init__(self, words):
        self.words = words
        self.patterns = []
        for key, value in words.items():
            if "{}" in key:
                p = re.escape(key).replace(r"\{\}", "(.*?)").replace(r"\#", r"([0-9][0-9.]*)").replace("#", r"([0-9][0-9.]*)")
                self.patterns.append((-len(re.sub(r"[{}#]", "", key).encode()), p, value))
        self.patterns.sort()

    def fill(self, value, parts):
        return re.sub(r"\{(\d)\}", lambda m: parts[int(m[1]) - 1] if int(m[1]) <= len(parts) else "", value)

    def t(self, text):
        if not HANGUL.search(text):
            return text
        if text in self.words:
            return self.words[text]
        numbers = []

        def number(m):
            n = m[0].rstrip(".")
            numbers.append(n)
            return "#" + m[0][len(n):]
        plain = re.sub(r"[0-9][0-9.]*", number, text)
        if numbers and plain in self.words:
            return self.fill(self.words[plain], numbers)
        for sep in ("\n", "  +"):
            if re.search(sep, text):
                return "".join(part if i % 2 else self.t(part) for i, part in enumerate(re.split(f"({sep})", text)))
        for _, p, value in self.patterns:
            m = re.fullmatch(p, text, re.S)
            if m:
                return self.fill(value, [self.t(g) for g in m.groups()])
        return text


# ---- 코드에서 글 모으기: "가" .. x .. (if a then "나" else "다") 를 가능한 글로 펼칩니다
OPEN, CLOSE = set("([{"), set(")]}")
STOP = {",", ";", "=", "then", "else", "elseif", "do", "return", "local", "if", "and", "or", "end", "for", "function", "while", "until", "in", "not"}


def tokens(text):
    out = []
    for m in TOKEN.finditer(text):
        s = m[0]
        if s.startswith("--"):
            continue
        if s.isspace():
            if "\n" in s and out:
                out.append("\n")
            continue
        out.append(s)
    return out


def group_end(ts, i):
    depth = 0
    while i < len(ts):
        if ts[i] in OPEN:
            depth += 1
        elif ts[i] in CLOSE:
            depth -= 1
            if depth == 0:
                return i
        i += 1
    return i


def operand(ts, i, found):
    """ts[i]에서 시작하는 한 조각을 읽어 (가능한 글들, 다음 자리)"""
    start = i
    if ts[i][0] in "\"'" and not (i + 1 < len(ts) and ts[i + 1] == ":"):
        return [unquote(ts[i])], i + 1
    if ts[i] == "(":
        end = group_end(ts, i)
        choice = ts[i + 1] == "if"
        inside = scan(ts[i + 1:end], [] if choice else found, keep=True)
        if end + 1 >= len(ts) or ts[end + 1] not in (":", ".", "(", "["):
            if choice and inside:
                return inside, end + 1
            return ["7", "Kim"], end + 1
        i = end + 1
    while i < len(ts) and ts[i] not in STOP and ts[i] not in ("..", "\n", "==", "~=") and ts[i] not in CLOSE:
        if ts[i] in OPEN:
            end = group_end(ts, i)
            if ts[i - 1] in ("warn", "error", "print"):  # 개발자만 보는 글
                return ["7", "Kim"], end + 1
            if ts[i - 1] == "format" and ts[i + 1][0] in "\"'":
                form = unquote(ts[i + 1])
                scan(ts[i + 2:end], found)
                a = re.sub(r"%[-+ 0-9.]*[dfsg]", lambda m: "7" if m[0][-1] != "s" else "Kim", form).replace("%%", "%")
                b = re.sub(r"%[-+ 0-9.]*[dfsg]", "7", form).replace("%%", "%")
                return list({a, b}), end + 1
            scan(ts[i + 1:end], found)
            i = end
        i += 1
    return ["7", "Kim"], max(i, start + 1)


def scan(ts, found, keep=False):
    results, i = [], 0
    while i < len(ts):
        if ts[i] in STOP or ts[i] in ("\n", "..") or ts[i] in CLOSE:
            i += 1
            continue
        if ts[i] in ("==", "~="):  # 비교하는 글은 화면에 안 나옴
            i = operand(ts, i + 1, [])[1] if i + 1 < len(ts) else i + 1
            continue
        parts = []
        while True:
            options, i = operand(ts, i, found)
            parts.append(options)
            j = i
            while j < len(ts) and ts[j] == "\n":
                j += 1
            if j < len(ts) and ts[j] == "..":
                i = j + 1
                while i < len(ts) and ts[i] == "\n":
                    i += 1
            else:
                break
        whole = ["".join(p) for p in itertools.islice(itertools.product(*parts), 400)]
        literal = len(parts) > 1 or len(parts[0]) != 2 or parts[0] != ["7", "Kim"]
        if literal:
            results += whole
            found.append(whole)
    return results if keep else []


def collect():
    groups = []
    for path in sorted(ROOT.rglob("*.luau")):
        if path.parent.name == "Languages" or path.name == "Lang.luau":
            continue
        found = []
        scan(tokens(path.read_text(encoding="utf8")), found)
        groups += [(path.relative_to(ROOT).as_posix(), g) for g in found if any(HANGUL.search(x) for x in g)]
    for place in json.loads((ROOT / "server/village.json").read_text(encoding="utf8"))["places"].values():
        groups.append(("server/village.json", [place["name"]]))
    return groups


def main():
    bad = 0
    groups = collect()
    files = [ROOT / f"shared/Languages/{c}.luau" for c in sys.argv[1:]] or sorted((ROOT / "shared/Languages").glob("*.luau"))
    for file in files:
        words, problems = load(file)
        lang = Lang(words)
        seen = set()
        for where, group in groups:
            # 변수 자리에 숫자와 이름을 넣어 본 것 가운데 하나라도 번역되면 됩니다
            by = {}
            for text in group:
                by.setdefault(re.sub("7|Kim", "·", text), []).append(text)
            for shape, texts in by.items():
                if shape in seen or SKIP.fullmatch(shape) or not HANGUL.search(shape):
                    continue
                seen.add(shape)
                if all(HANGUL.search(lang.t(t)) for t in texts):
                    problems.append(f"{where}: {shape!r} → {lang.t(texts[0])!r}")
        print(f"[{file.stem}] 글 {len(words)}개, 검사한 글 {len(seen)}개, 문제 {len(problems)}개")
        for p in problems:
            print("  ", p)
        bad += len(problems)
    sys.exit(bad > 0)


if __name__ == "__main__":
    main()
