"""개인전 시작 자리 만들기: 걸어서 갈 수 있는 넓은 자리를 서로 멀리 떨어지게 10곳씩 고릅니다. 맵을 바꾼 뒤 실행: python tools/make_spawns.py"""
import json, os
import numpy as np
import check_map as cm
COUNT, OUT = 10, os.path.join(cm.ROOT, "server", "spawns.json")
result = {}
for name in cm.SPOTS:
    if name == "Village": continue
    seen, solid, swim, (HX, HZ, NX, NY, NZ) = cm.check(name, None)
    good = []
    for x, y, z in seen:
        if not (8 <= x < NX-8 and 8 <= z < NZ-8) or swim[x-2:x+3, z-2:z+3].max() > -99: continue
        # 5칸 너비 바닥이 평평하고, 그 위로 9칸이 비어 있어야 합니다
        if solid[x-2:x+3, y-1, z-2:z+3].all() and not solid[x-2:x+3, y:y+9, z-2:z+3].any():
            good.append((x, y, z))
    pts = np.array(sorted(good), float)
    first = int(np.argmin(np.abs(pts - [NX/2-HX*.8, cm.LOW, NZ/2]).sum(1)))
    chosen = [first]; dist = np.linalg.norm(pts - pts[first], axis=1)
    while len(chosen) < COUNT:
        k = int(np.argmax(dist)); chosen.append(k); dist = np.minimum(dist, np.linalg.norm(pts - pts[k], axis=1))
    result[name] = [[float(pts[k][0]-HX+.5), float(pts[k][1]-cm.LOW), float(pts[k][2]-HZ+.5)] for k in chosen]
    gap = min(np.linalg.norm(pts[a]-pts[b]) for a in chosen for b in chosen if a != b)
    print(f"   개인전 자리 {COUNT}곳, 후보 {len(good)}, 가장 가까운 간격 {gap:.0f}", result[name])
json.dump(result, open(OUT, "w", encoding="utf8"), separators=(",", ":"))
