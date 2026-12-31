# Fantasy Rival (Class Arena)

직업을 골라 **1대1부터 5대5 PVP**, **솔로 모험(RPG)**, **봇·과녁 연습**을 즐기는 로블록스 액션 게임입니다.
모든 무기·투사체·처치 스킨은 겉모습과 연출만 바뀌며 PVP 공격력과 판정은 공정하게 동일합니다.

## 실행 방법
1. `build` 폴더를 만들고 `rojo build -o build/ClassArena.rbxl`로 게임 파일을 만든 뒤(Rojo 7.8 필요), 로블록스 스튜디오로 열고 `F5`를 누릅니다.
2. **다인원 공용 대기실**에서 같은 서버 사람들과 만나 파티를 맺거나, 포털·왼쪽 메뉴로 원하는 모드를 시작합니다.
   - **플레이어와의 대결 (PVP)**: 1대1, 3대3, 4대4, 5대5와 **개인전**(6명이 모두 적, 먼저 10명 처치) 지원. 입장하면 **7초 동안 맵 투표**를 진행해 **투표된 맵들 중에서 무작위 추첨**으로 전장이 결정됩니다. 대기실 상단 공용 알림으로 다른 플레이어의 대기열에 바로 합류하거나, 팀전 빈자리를 봇으로 채워 시작할 수 있습니다.
   - **솔로 모험 (RPG)**: 달빛 마을에서 NPC에게 퀘스트를 받아 물고기 잡기, 표창으로 영새 맞히기, 물건 찾기, 보스전을 하며 이야기를 이어 갑니다. 직업마다 스승과 이야기(퀘스트 8개)가 다르고, **두 번 전직**하면서 전직 기술(`F` 키)과 각성을 배웁니다. 모험의 기술과 레벨은 PVP에 쓰이지 않습니다. `R`로 말을 걸거나 물건을 줍습니다.
   - **혼자 연습**: 초급·중급·고급 AI 봇이나 과녁을 상대로 라운드 제한 없이 연습합니다. 언제든 `M`을 눌러 난이도·직업·상대·맵을 바꿀 수 있습니다.
   - **입장 로딩 & 전투 TIP**: PVP, 연습장, 솔로 모험에 들어갈 때 전장 정보와 실전 전투 TIP이 함께 표시됩니다.
   - **상점 & 내 옷장**: 콘서트 응원 형광봉, 거대 냉동 참치, 야생 짱돌·피자·네온 카드 표창, 고무줄 새총, 일렉기타 활, 흑당 버블티 빨대, 마법소녀 요술봉 등 이색 무기·투사체 스킨과 처치 효과(돌무덤 비석, 폭죽 피날레, 코인 분수, 은하 빛기둥)를 구매·장착할 수 있습니다.
   - **하루 1판 무료 스킨 체험 & 스타터 팩 & 천장 뽑기**:
     - 미보유 유료·보석 무기 스킨을 **하루 1판 무료 체험**으로 직접 써 본 뒤 구매 제안을 받을 수 있습니다.
     - 첫 결제 부담을 낮춘 **99 로벅스 첫 결제 스타터 팩**(형광봉 + 정지 표지판 방패 + 150보석 + 1,000골드)을 지원합니다.
     - 행운 뽑기는 하루 1번 무료이며, **30회마다 전설 스킨 확정 천장**이 적용됩니다.

## 조작법
| 직업 | 왼쪽 클릭 | 오른쪽 클릭 | Q | E | F (솔로 모험 1차 전직 기술) |
|---|---|---|---|---|---|
| 전사 | 베기 3연속 (각성 시 3타 검기) | 방패 막기 | 방패 돌진 (기절) | 대지 강타 (감속) | 영웅의 도약 (착지 광역 기절) |
| 궁수 | 활 당겨 쏘기 (각성 시 삼연사) | 활 후려치기 | 슈퍼 점프 | 서리 화살 (감속) | 질풍 도약 (가속 + 재장전) |
| 도적 | 단검 던지기 (등 뒤 1.3배) | 표창 던지기 (각성 시 연쇄 충격) | 그림자 질주 (2배속·벽 타기) | 칼날 폭풍 | 그림자 밟기 (적 배후 순간이동) |
| 마법사 | 화염구 폭발 (각성 시 범위 확대) | 투명 변신 | 순간이동 | 얼음 덩어리 (각성 시 3갈래) | 서리 점멸 (냉기 감속 폭발) |

## 로벅스 상점 연결하기
1. 게임을 게시하고 크리에이터 대시보드의 **수익 창출 > 패스**에서 상품별 게임패스를 만듭니다.
2. `src/shared/Items.luau`에서 각 아이템 및 `Items.StarterPack`의 `Pass = 0`을 실제 게임패스 ID로 바꿉니다.
3. 보석 상품은 **개발자 상품(Developer Products)**으로 만든 뒤 `Items.Packs`의 `Product = 0`을 상품 ID로 바꿉니다.
4. 스튜디오에서는 번호가 `0`이어도 모든 스킨·보석·스타터 팩·체험 기능을 즉시 시험해 볼 수 있습니다.

## 주요 파일 안내
- 밸런스 수치·맵 목록: `src/shared/Config.luau`
- 솔로 모험 이야기·퀘스트·전직·몬스터·보스 수치: `src/shared/AdventureConfig.luau`
- 봇 난이도 수치: `src/shared/Config.luau`의 `Config.Bots`, 움직임: `src/server/Bot.luau`
- 로딩 화면 TIP 문구: `src/shared/Tips.luau`
- 상점 아이템·스타터 팩·확률표: `src/shared/Items.luau`
- 무기·방패·처치 연출 3D 외형: `src/shared/Cosmetics.luau`, 투사체·처치 VFX: `src/client/Effects.luau`, `src/client/ShotSkins.luau`
- 전투 판정·모험 전용 기술: `src/server/Combat.luau`
- PVP 진행·실시간 맵 투표: `src/server/Match.luau`, `src/client/VotePanel.luau`
- 솔로 모험 진행: `src/server/Adventure.luau`, 몬스터: `src/server/Creatures.luau`, 화면: `src/client/AdventurePanel.luau`, `Talk.luau`(대화), `QuestHud.luau`(퀘스트 안내), `QuestPath.luau`(바닥 화살표)
- 맵 생성·검증 스크립트: `python tools/make_map.py`, `python tools/check_map.py`, 개인전 시작 자리 `python tools/make_spawns.py`
- 모험 마을과 NPC·몬스터 자리: `tools/village.py` (make_map.py가 함께 실행)

## 게임 아이콘과 썸네일
- 완성된 그림: `art/icon.png`(512×512), `art/thumbnail.png`(1920×1080)
- 다시 만들기: `tools/art`에서 `npm install` → `node shot.mjs icon 130`, `node shot.mjs thumb 70` → `python comp.py icon`, `python comp.py thumb title --dn` (크롬 필요). 포즈와 구도는 `scene.js`의 `LAYOUT`, 배경과 제목은 `comp.py`

### 액션 썸네일 3장
| 그림 | 내용 |
|---|---|
| `art/thumbnail_clash` | 전사(염룡 대검)와 도적(까마귀 단검)의 정면충돌, VS |
| `art/thumbnail_tuna`, `_en` | 거대 냉동 참치로 마법사를 때리는 장면, "참치가 무기?!" |
| `art/thumbnail_run`, `_en` | 솔로 모험 보스 그림자 왕에게서 도망치는 장면, "도망쳐!!" |

- 모두 1920×1080, 3MB 이하입니다. `_en`은 영어 글자판입니다. 배경은 게임 맵(`src/map`)을 그대로 불러와 그렸습니다.
- 다시 만들기: `tools/art`에서 `npm install`, `pip install bpy openexr scipy pillow` → `node export.mjs clash` → `python render.py clash 64 1` → `python comp_action.py clash ko` (`clash` 자리에 `tuna`, `run`). 빠른 미리보기는 `python render.py clash 12 .4`
- 포즈·표정·무기는 `action.js`, 조명·불꽃·맵은 `render.py`, 색감·글자는 `comp_action.py`에서 바꿉니다. 글꼴은 Black Han Sans(OFL)입니다.
