"""솔로 모험의 달빛 마을과 사냥터. make_map.py가 함께 실행합니다.
지형은 src/server/ground/Village.json, NPC와 몬스터와 물건 자리는 src/server/village.json에 저장합니다."""
import json, math, os, random
import make_map as m
from make_map import part
from themes import Land, smooth, edges, GROUND_DIR
rng = random.Random(21)
FLAT = dict(CanCollide=False, CanQuery=False)
HALF, WATER = 168, 0
STONE, DARK, WOOD, PLANK, CREAM = [.62,.61,.60], [.36,.36,.40], [.42,.28,.18], [.58,.42,.27], [.93,.87,.74]
ROOFS = ([.70,.30,.24],[.28,.42,.62],[.36,.52,.34],[.56,.36,.56],[.72,.50,.24])
LAKE, HILL, ROCKS, RUINS, CAMP, MEADOW, FOREST, WRECK = (-112,-6), (112,-104), (122,4), (104,112), (-106,112), (0,112), (-20,-112), (-116,65)
PLACES = {"Village":("달빛 마을",(0,0)), "Lake":("은빛 호수",LAKE), "Forest":("속삭이는 숲",FOREST), "Cliff":("영새 절벽",HILL),
          "Rocks":("바위 언덕",ROCKS), "Ruins":("무너진 왕성",RUINS), "Camp":("산적 소굴",CAMP), "Meadow":("말랑 들판",MEADOW), "Wreck":("난파선 해변",WRECK)}
ROADS = [[(-30,-4),(-62,-6)], [(-8,-34),(-14,-66),(-20,-92)], [(30,-22),(62,-52),(86,-74),(98,-90)], [(36,0),(88,4)],
         [(28,30),(62,72),(84,94)], [(-30,26),(-66,70),(-88,96)], [(0,36),(0,92)]]
blocked = []     # 이미 무언가 놓인 자리 (x, z, 반지름)

def road_dist(x, z):
    best = 1e9
    for road in ROADS:
        for (x0,z0),(x1,z1) in zip(road, road[1:]):
            t = max(0, min(1, ((x-x0)*(x1-x0)+(z-z0)*(z1-z0))/((x1-x0)**2+(z1-z0)**2)))
            best = min(best, math.hypot(x-x0-(x1-x0)*t, z-z0-(z1-z0)*t))
    return best

def lake_d(x, z): return math.hypot((x-LAKE[0])/44, (z-LAKE[1])/56)

def ground():
    def base(x, z):
        h = 2.8+1.0*math.cos(x*.055+z*.03)+.8*math.cos(x*.03-z*.07)
        h += 2.6*smooth(1-math.hypot((x-FOREST[0])/84,(z-FOREST[1])/42))*(1+math.cos(x*.12)*math.cos(z*.15))
        h += 3.5*smooth(1-(math.hypot(x-ROCKS[0],z-ROCKS[1])-14)/24)*(1+.5*math.cos(x*.2+z*.17))
        h = max(h, 22*smooth(1-(math.hypot(x-HILL[0],z-HILL[1])-20)/32))
        t = smooth((1.15-lake_d(x,z))/.42); h = h*(1-t)-9*t
        h = max(h, 3.2*smooth(1-(math.hypot(x+124,z-14)-6)/7) if math.hypot(x+124,z-14) < 13 else -99)   # 호수 가운데 작은 섬
        t = smooth((math.hypot(x,z)-48)/14); h = 2*(1-t)+h*t
        out = max(abs(x)-160, abs(z)-160, 0)
        return h+smooth(out/16)*(34+9*math.cos(x*.08+z*.05))
    def mat(x, z, h, steep):
        if h < -1.5: return "Mud"
        if lake_d(x,z) < 1.25 and h < 1.6: return "Sand"
        if steep > 1.05 or h > 26: return "Rock"
        if road_dist(x,z) < 4.5 and h < 21: return "Ground"
        if math.hypot(x-RUINS[0],z-RUINS[1]) < 30: return "Cobblestone" if rng.random() < .6 else "Ground"
        if math.hypot(x-CAMP[0],z-CAMP[1]) < 24: return "Ground"
        if math.hypot(x-ROCKS[0],z-ROCKS[1]) < 34 and rng.random() < .5: return "Rock"
        return "LeafyGrass" if z < -66 or abs(x) > 60 else "Grass"
    land = Land(HALF+8, HALF+8, base, mat, sides=(1,)); land.water = WATER
    land.pad(RUINS[0]-26, RUINS[0]+26, RUINS[1]-26, RUINS[1]+26, 3); land.pad(CAMP[0]-22, CAMP[0]+22, CAMP[1]-20, CAMP[1]+20, 2.5)
    land.path([(62,-52,3),(80,-64,5),(98,-66,11),(112,-72,17),(114,-86,22)], 5)       # 절벽으로 오르는 길
    land.save("Village")
    return land

# ------------------------------------------------------------------ 도우미
def put(name, x, y, z, size, color, mat="Wood", **k): part(name, [x,y,z], size, color, mat, **k)
def near(x, z, r): return any(math.hypot(x-a, z-b) < r+c for a, b, c in blocked)
def scatter(count, test, gap, clear=3):
    """조건에 맞고 서로 떨어진 빈자리를 무작위로 고릅니다"""
    found = []
    for _ in range(20000):
        x, z = rng.uniform(-154,154), rng.uniform(-154,154)
        if test(x, z) and not near(x, z, clear) and all(math.hypot(x-a, z-b) >= gap for a, b in found): found.append((x, z))
        if len(found) == count: return found
    raise SystemExit(f"자리가 모자람 {len(found)}/{count}")
def within(place, r): return lambda x, z: math.hypot(x-place[0], z-place[1]) < r

def fir(x, y, z, s):
    # 숲의 나무. 가지 밑으로 편하게 걸어 다니고 화면도 안 가리게 키가 큽니다
    put("Trunk", x, y+4*s, z, [1.5*s,10*s,1.5*s], WOOD); g = rng.uniform(-.04,.05)
    for i, (w, h) in enumerate(((9,12),(7,19),(4.6,26))): put("Needles", x, y+h*s, z, [w*s,7.6*s,w*s], [.20+g,.42+g,.26+g], "Grass", yaw=i*24)
    blocked.append((x, z, 2*s))
def oak(x, y, z, s):
    put("Trunk", x, y+3*s, z, [1.6*s,8*s,1.6*s], WOOD); g = rng.uniform(-.05,.06)
    for i, (w, h) in enumerate(((10,8.5),(7.5,11.5))): put("Leaves", x, y+h*s, z, [w*s,4.2*s,w*s], [.42+g,.64+g,.30], "Grass", yaw=i*35)
    blocked.append((x, z, 2*s))
def boulder(x, y, z, s):
    put("Boulder", x, y+s*.3, z, [s*1.5,s*1.1,s*1.2], [.50,.50,.53], "Slate", yaw=rng.uniform(0,90)); blocked.append((x, z, s))
def lantern(x, y, z):
    put("LampPost", x, y+4, z, [.5,8,.5], WOOD); put("Lamp", x, y+8.4, z, [1.3,1.5,1.3], [1,.82,.5], "Neon", children=[{"name":"Light","className":"PointLight","properties":{"Color":[1,.8,.5],"Range":22,"Brightness":1.1}}])

def cottage(x, z, w, d, face, roof, wallcol=CREAM, tall=10):
    """들어갈 수 없는 집. face: 문이 난 쪽 (n은 z가 작은 쪽)"""
    y = 1; hw, hd = w/2, d/2
    put("House", x, y+tall/2, z, [w,tall,d], wallcol, "Plaster"); put("HouseBase", x, y+.9, z, [w+.8,1.8,d+.8], STONE, "Cobblestone")
    for sx in (1,-1):
        for sz in (1,-1): put("Beam", x+sx*hw, y+tall/2, z+sz*hd, [1,tall,1], WOOD)
    put("Beam", x, y+tall-.4, z, [w+.6,.8,d+.6], WOOD)
    for s, yaw in ((-1,0),(1,180)): part("Roof", [x, y+tall+3.4, z+s*(hd+1.4)/2], [w+3,6.8,hd+1.4], roof, "RoofShingles", yaw=yaw, cls="WedgePart")
    put("Chimney", x+hw-3, y+tall+5, z+hd*.4, [2.2,8,2.2], [.50,.36,.32], "Brick")
    dx, dz = {"n":(0,-1),"s":(0,1),"e":(1,0),"w":(-1,0)}[face]
    def on(u, v, su, sv, name, col, mat):
        px, pz = (x+u, z+dz*hd) if dz else (x+dx*hw, z+u)
        put(name, px, y+v, pz, [su,sv,.5] if dz else [.5,sv,su], col, mat, CanCollide=False)
    span = (w if dz else d)/2
    on(0, 4, 4, 7, "Door", WOOD, "WoodPlanks")
    for u in (-span*.62, span*.62): on(u, 5.6, 3, 3.2, "WindowFrame", WOOD, "Wood"); on(u, 5.6, 2.4, 2.6, "Window", [1,.86,.56], "Neon")
    blocked.append((x, z, max(w,d)*.72))

def sign(pid, x, z):
    y = land.y(x, z); r = math.hypot(x, z)
    yaw = math.degrees(math.atan2(-x/r, -z/r))       # 앞면(-z)과 뒷면이 마을 쪽과 바깥쪽을 봅니다
    put("SignPost", x, y+2.6, z, [.7,7,.7], WOOD); put("PlaceSign_"+pid, x, y+5.4, z, [8.4,2.6,.6], PLANK, "WoodPlanks", yaw=yaw); blocked.append((x, z, 4))

def wreck():
    """난파선 해변. 다른 자리가 바뀌지 않게 맨 마지막에 만듭니다 (그 자리에 있던 나무와 꽃은 치웁니다)"""
    x0, x1, z0, z1, y = WRECK[0]-22, WRECK[0]+22, WRECK[1]-9, WRECK[1]+9, 2.5
    land.pad(x0, x1, z0, z1, y, blend=5); land.save("Village")
    def clear(p):
        x, _, z = p["properties"]["CFrame"][:3]
        return p["name"] in ("Trunk","Leaves","Needles","Boulder","Flower","FlowerStem") and x0-6 < x < x1+6 and z0-14 < z < z1+6
    m.parts[:] = [p for p in m.parts if not clear(p)]
    OLD, RIB = [.36,.27,.20], [.28,.21,.16]
    hx, hz = WRECK[0], WRECK[1]-17               # 물가에 기울어 박힌 선체 (길이는 x쪽)
    tilt = math.radians(13); c, s = math.cos(tilt), math.sin(tilt); lean = [1,0,0, 0,c,-s, 0,s,c]
    def hull(name, dx, dy, dz, size, col, mat="WoodPlanks", **k): put(name, hx+dx, 1.5+dy*c-dz*s, hz+dy*s+dz*c, size, col, mat, rot=lean, **k)
    hull("WreckDeck", 0, 2.4, 0, [30,.8,9], PLANK); hull("WreckKeel", 0, -1.6, 0, [32,1.6,2], RIB)
    for side in (1,-1):
        hull("WreckHull", 0, .6, side*4.6, [32,4.6,1], OLD); hull("WreckRail", -4, 4.2, side*4.7, [20,.6,.7], RIB)
        for k in range(6): hull("WreckRib", -13+k*5, 3.6, side*4.9, [.7,2.6,.7], RIB)
    hull("WreckStern", -13, 5, 0, [6,5,9], OLD); hull("WreckStern", -13, 7.8, 0, [7,.7,10], RIB)
    for k in (-1,1): hull("WreckWindow", -16.1, 5.2, k*2.4, [.3,2,2], [.45,1,.85], "Neon", **FLAT)
    hull("WreckBow", 17.5, 2, 0, [4,3.6,5.5], OLD); hull("WreckBowsprit", 22, 4.6, 0, [9,.7,.7], RIB)
    hull("WreckMast", 2, 12, 0, [1.3,19,1.3], RIB); hull("WreckYard", 2, 17, 0, [.8,.8,15], RIB); hull("WreckSail", 2.4, 12, -1.5, [.3,9,10], [.78,.76,.68], "Fabric", CanCollide=False, Transparency=.1)
    hull("WreckFlag", 2.2, 20, 2, [.2,2.6,4], [.12,.11,.15], "Fabric", **FLAT)
    for x, z in ((x0+3,z1-1),(x1-2,z1-2)): lantern(x, y, z)
    for x, z, yaw in ((x1-5,z0+2,20),(x0+6,z0+1,-15)):
        put("WreckCannon", x, y+1.3, z, [1.6,1.6,5], [.16,.16,.20], "Metal", yaw=yaw); put("WreckCart", x, y+.5, z+.4, [2.6,1,2.4], OLD, "WoodPlanks", yaw=yaw)
    for x, z in ((x0+1.5,z0+5),(x1-1,z1-6)): put("Barrel", x, y+1.5, z, [2.4,3.2,2.4], PLANK, "WoodPlanks")
    sign("Wreck", -66, 42)

# ------------------------------------------------------------------ 만들기
def build():
    global land
    m.parts.clear(); land = ground(); G = 2.6
    npcs, herds, picks = {}, {}, {}
    # 광장: 분수와 돌바닥
    for yaw in (0,45): put("Plaza", 0, 1.6+yaw*.001, 0, [46,2,46], [.76,.73,.68], "Cobblestone", yaw=yaw)
    put("Fountain", 0, G+.8, 0, [11,1.6,11], STONE, "Marble", yaw=45); put("Fountain", 0, G+.8, 0, [11,1.6,11], STONE, "Marble")
    put("FountainWater", 0, G+1.3, 0, [9.4,.9,9.4], [.45,.78,.95], "Glass", Transparency=.25, **FLAT); put("FountainPole", 0, G+3.4, 0, [1.6,6,1.6], STONE, "Marble")
    put("Moonstone", 0, G+8, 0, [2.2,3.4,2.2], [.70,.90,1], "Neon", yaw=45, Transparency=.15, children=[{"name":"Light","className":"PointLight","properties":{"Color":[.7,.9,1],"Range":30,"Brightness":1.6}}])
    for x, z in ((14,14),(-14,14),(14,-14),(-14,-14)): lantern(x, G, z)
    blocked.extend([(0,0,33)])
    for road in ROADS: 
        for (x0,z0),(x1,z1) in zip(road, road[1:]):
            n = int(math.hypot(x1-x0,z1-z0)/4)+1; blocked.extend((x0+(x1-x0)*k/n, z0+(z1-z0)*k/n, 4) for k in range(n+1))
    # 집: 촌장, 여관, 약방, 대장간 옆집, 창고
    cottage(4,-46,20,14,"s",ROOFS[0],tall=12); cottage(-28,44,18,13,"n",ROOFS[3]); cottage(-50,14,13,18,"e",ROOFS[2]); cottage(48,-26,13,16,"w",ROOFS[1]); cottage(48,38,14,14,"w",ROOFS[4],STONE); cottage(14,50,16,12,"n",ROOFS[1])
    # 마법사의 탑
    put("Tower", -44, 13, -38, [12,26,12], [.58,.56,.68], "Brick", yaw=22); put("TowerTop", -44, 26.6, -38, [15,1.6,15], DARK, "Slate", yaw=22)
    for k,(w,y) in enumerate(((13,29),(9.5,32),(6,35),(2.6,38))): put("TowerRoof", -44, y, -38, [w,3.2,w], [.34,.28,.58], "RoofShingles", yaw=22+k*18)
    put("TowerOrb", -44, 41.4, -38, [2.4,2.4,2.4], [.55,.75,1], "Neon", yaw=45, **FLAT); blocked.append((-44,-38,10))
    # 전사 훈련장
    for z in (-14,-7): put("DummyPost", 39, 5, z, [.8,6,.8], WOOD); put("Dummy", 39, 6, z, [2.4,3.4,1.6], [.80,.68,.42], "Fabric"); put("DummyArm", 39, 6.6, z, [.7,.7,5], WOOD)
    for k in range(4): put("SwordRack", 38, 3.6, -20+k*1.3, [.3,4,.35], [.75,.78,.84], "Metal", rot=[1,0,0,0,.97,-.24,0,.24,.97])
    # 궁수 활터
    for z in (14,21): 
        put("TargetLeg", 45, 4, z, [.5,5,3.4], WOOD)
        for k,(w,c) in enumerate(((4.6,[.92,.92,.95]),(3.2,[.85,.25,.25]),(1.5,[1,.82,.3]))): put("ArcheryTarget", 44.4-k*.15, 6, z, [.4,w,w], c, "SmoothPlastic")
    # 대장간
    put("Forge", 30, 4, 45, [6,5,5], DARK, "Slate"); put("ForgeFire", 30, 5.4, 42.4, [3,1.8,.4], [1,.5,.15], "Neon", **FLAT); put("Anvil", 22, 3.6, 40, [3.4,1.6,1.4], [.25,.26,.30], "Metal"); put("AnvilBase", 22, 2.4, 40, [1.6,1.6,1.4], WOOD)
    for x in (25,35):
        for z in (41,49): put("ForgePost", x, 6, z, [.7,9,.7], WOOD)
    put("ForgeRoof", 30, 10.7, 45, [12.5,.7,10.5], ROOFS[0], "RoofShingles"); blocked.append((29,44,9))
    # 약초 가판과 시장
    for x, z, c in ((-14,30,[.36,.62,.40]),(14,26,[.80,.36,.30])):
        put("StallTable", x, 3.9, z, [7,2.6,3], PLANK, "WoodPlanks"); put("StallRoof", x, 10, z, [8.4,.5,5.4], c, "Fabric")
        for sx in (3.8,-3.8): put("StallPost", x+sx, 6, z+2, [.4,8,.4], WOOD); put("StallPost", x+sx, 6, z-2, [.4,8,.4], WOOD)
        for k in range(5): put("Goods", x-2.6+k*1.3, 5.6, z, [.8,.8,.8], [rng.uniform(.3,.95) for _ in range(3)], "SmoothPlastic", **FLAT)
        blocked.append((x,z,6))
    for x, z in ((-34,36),(40,28),(-40,24),(36,-34)):
        put("Barrel", x, 3.4, z, [2.4,3.2,2.4], PLANK, "WoodPlanks"); put("Crate", x+2.8, 3.1, z+.8, [2.6,2.6,2.6], WOOD, "WoodPlanks", yaw=18); blocked.append((x,z,4))
    # 선착장과 배
    put("Dock", -76, 1.9, -6, [32,.8,8], PLANK, "WoodPlanks")
    for x in (-90,-80,-70):
        for z in (-9.6,-2.4): put("DockPost", x, -2, z, [1,10,1], WOOD)
    put("Boat", -84, .3, 4, [12,1.6,5], WOOD, "WoodPlanks"); 
    for s in (1,-1): put("BoatSide", -84, 1.5, 4+s*2.4, [12,1.6,.5], PLANK, "WoodPlanks")
    blocked.append((-64,-6,8)); blocked.append((-84,4,8))
    # 산적 소굴: 천막, 모닥불, 울타리
    cy = 2.5
    for x, z, yaw in ((-124,122,20),(-90,124,-25),(-120,100,70)):
        X, Z = x, z
        for s in (1,-1): part("Tent", [X+s*2.6*math.cos(math.radians(yaw)), cy+3, Z-s*2.6*math.sin(math.radians(yaw))], [9,6.5,5.2], [.52,.34,.28], "Fabric", yaw=yaw+(-90 if s>0 else 90), cls="WedgePart")
        blocked.append((x,z,7))
    put("CampFire", -106, cy+.5, 112, [2.6,1,2.6], DARK, "Slate", children=[{"name":"Fire","className":"Fire","properties":{"Size":6,"Heat":8}},{"name":"Light","className":"PointLight","properties":{"Color":[1,.6,.3],"Range":30,"Brightness":1.8}}]); blocked.append((-106,112,3))
    for k in range(26):
        a = k/26*2*math.pi; x, z = CAMP[0]+27*math.cos(a), CAMP[1]+27*math.sin(a)
        if math.hypot(x+86, z-94) < 9: continue
        put("Palisade", x, land.y(x,z)+3, z, [6.4,8,1], WOOD, "WoodPlanks", yaw=-math.degrees(a)+90); blocked.append((x,z,3))
    # 무너진 왕성: 기둥, 벽, 그림자 제단
    for k in range(12):
        a = k/12*2*math.pi+.26; x, z = RUINS[0]+24*math.cos(a), RUINS[1]+24*math.sin(a)
        if math.hypot(x-84, z-94) < 9: continue
        h = rng.uniform(5,17); put("RuinColumn", x, 3+h/2-.5, z, [3.2,h,3.2], [.60,.58,.62], "Slate", yaw=rng.uniform(0,40)); put("RuinCap", x, 3+h, z, [4.2,1.2,4.2], [.54,.52,.57], "Slate", yaw=rng.uniform(0,40)); blocked.append((x,z,3))
    for x, z, w, h, yaw in ((128,128,20,14,45),(130,92,16,9,-40),(82,132,16,10,-42)): put("RuinWall", x, 3+h/2-1, z, [w,h,2.4], [.52,.50,.56], "Brick", yaw=yaw); blocked.append((x,z,w/2))
    put("Altar", RUINS[0]+8, 3.7, RUINS[1]+8, [12,1.6,12], DARK, "Slate", yaw=45); put("AltarGlow", RUINS[0]+8, 4.6, RUINS[1]+8, [6,.3,6], [.55,.25,.85], "Neon", yaw=45, Transparency=.2, **FLAT)
    # 절벽 위 영새 둥지 기둥: 슈퍼 점프나 벽 타기로 올라갑니다
    picks["Cliff"] = []
    for x, z in ((102,-114),(122,-112),(126,-96),(104,-96)):
        y = land.y(x, z); put("RockPillar", x, y+6, z, [9,16,9], [.52,.50,.50], "Slate", yaw=rng.uniform(0,45)); put("NestTop", x, y+14.2, z, [7.6,.6,7.6], [.60,.46,.28], "Grass")
        picks["Cliff"].append([x, y+14.5, z]); blocked.append((x,z,7))
    # 표지판
    for pid, x, z in (("Lake",-40,-12),("Forest",-2,-56),("Cliff",50,-52),("Rocks",56,-6),("Ruins",50,50),("Camp",-42,50),("Meadow",8,62)): sign(pid, x, z)
    # NPC (x, z, 보는 방향)
    for nid, x, z, fx, fz in (("Elder",4,-19,-.2,1),("Warrior",31,-10,-1,.2),("Archer",32,17,-1,-.2),("Rogue",-28,31,.6,-1),("Mage",-31,-24,1,.8),("Smith",22,34,-.4,-1),("Healer",-14,25.5,0,-1),("Fisher",-58,-1,1,0)):
        on = max(abs(x),abs(z)) <= 23 or (abs(x)+abs(z))/math.sqrt(2) <= 23
        npcs[nid] = [x, G if on else round(land.y(x,z),1), z, fx, fz]; blocked.append((x,z,4))
    # 몬스터와 물건 자리
    y_of = lambda pts, up=0: [[round(x,1), round(land.y(x,z)+up,1), round(z,1)] for x, z in pts]
    shore = lambda x, z: land.y(x,z) > 1.2 and road_dist(x,z) > 7
    herds["Fish"] = [[x, WATER-1.6, z] for x, _, z in y_of(scatter(8, lambda x,z: lake_d(x,z) < .72 and land.y(x,z) < -6, 15))]
    herds["Slime"] = y_of(scatter(7, within(MEADOW,34), 13)); herds["Turtle"] = y_of(scatter(5, within(ROCKS,27), 14))
    herds["Boar"] = y_of(scatter(6, lambda x,z: 0 < x < 56 and -146 < z < -88, 15)); herds["Wolf"] = y_of(scatter(6, lambda x,z: -100 < x < -26 and -148 < z < -96, 15))
    herds["Bird"] = y_of(scatter(7, lambda x,z: 22 < math.hypot(x-HILL[0],z-HILL[1]) < 40 and land.y(x,z) > 1, 14))
    herds["Bandit"] = y_of(scatter(5, within(CAMP,17), 9)); herds["Skeleton"] = y_of(scatter(5, within(RUINS,17), 9, 1))
    herds["Karon"] = herds["Morgan"] = herds["King"] = [[RUINS[0]-1, 3, RUINS[1]-1]]; herds["Griff"] = herds["Jackal"] = [[-104, 2.5, 119]]
    picks["Lake"] = [[x, WATER, z] for x, _, z in y_of(scatter(4, lambda x,z: .45 < lake_d(x,z) < .8 and land.y(x,z) < -3, 24))]
    picks["Meadow"] = y_of(scatter(7, within(MEADOW,38), 14)); picks["Forest"] = y_of(scatter(7, lambda x,z: -90 < x < 56 and -148 < z < -84 and shore(x,z), 20))
    picks["Rocks"] = y_of(scatter(4, within(ROCKS,30), 16)); picks["Ruins"] = y_of(scatter(4, within(RUINS,19), 11, 1)); picks["Camp"] = y_of(scatter(4, within(CAMP,18), 10))
    for spots in list(herds.values())+[p for k, p in picks.items() if k != "Cliff"]: blocked.extend((x, z, 2) for x, _, z in spots)
    # 나무와 바위와 꽃. 위에서 고른 자리는 비워 둡니다
    for x, z in scatter(58, lambda x,z: -104 < x < 64 and z < -72 and land.y(x,z) > 1, 9, 4): fir(x, land.y(x,z)-.6, z, rng.uniform(.9,1.6))
    for x, z in scatter(26, lambda x,z: math.hypot(x,z) > 62 and z > -66 and lake_d(x,z) > 1.3 and math.hypot(x-HILL[0],z-HILL[1]) > 40 and not within(RUINS,32)(x,z) and not within(CAMP,32)(x,z) and not within(MEADOW,36)(x,z) and not within(ROCKS,34)(x,z), 13, 5): oak(x, land.y(x,z)-.6, z, rng.uniform(.9,1.3))
    for x, z in scatter(14, within(ROCKS,36), 8, 4): boulder(x, land.y(x,z), z, rng.uniform(3,6.5))
    for x, z in scatter(9, lambda x,z: 1.18 < lake_d(x,z) < 1.45 and land.y(x,z) > .4, 14, 3): boulder(x, land.y(x,z)-.5, z, rng.uniform(2,3.5))
    for x, z in scatter(46, lambda x,z: within(MEADOW,42)(x,z) or (52 < math.hypot(x,z) < 70 and lake_d(x,z) > 1.3), 3.4, 1):
        put("Flower", x, land.y(x,z)+.9, z, [.9,.5,.9], rng.choice(([1,.5,.6],[1,.85,.35],[.75,.6,1],[1,1,1])), "Fabric", yaw=rng.uniform(0,90), **FLAT); put("FlowerStem", x, land.y(x,z)+.3, z, [.2,1.2,.2], [.35,.60,.30], "Grass", **FLAT)
    for n, x in (("Spawn1",-4),("Spawn2",4)): part(n, [x,G+.05,14], [5,.1,5], [.45,.75,1], "Neon", CanCollide=False, CanQuery=False, Transparency=.5)
    # 해적 이야기 (2027-01-03에 더함): 선착장의 선장, 난파선 해변의 유령 해적과 금화
    wreck()
    npcs["Pirate"] = [-70, 2.3, -6, 1, .15]
    spots = lambda pts: [[WRECK[0]+x, 2.5, WRECK[1]+z] for x, z in pts]
    herds["Ghost"] = spots(((-15,3),(-7,-4),(2,5),(9,-4),(15,4))); herds["Morak"] = spots(((1,0),))
    picks["Wreck"] = spots(((-17,-3),(-9,6),(-1,-6),(6,6),(13,-3),(17,2)))
    edges(HALF, HALF)
    data = {"npcs":npcs, "herds":herds, "picks":picks, "water":WATER, "places":{k:{"name":n, "at":[x, round(land.y(x,z),1), z]} for k, (n,(x,z)) in PLACES.items()}}
    data["places"]["Lake"]["at"] = [-80, 2.3, -6]     # 호수 한가운데 바닥 대신 선착장으로 안내합니다
    json.dump(data, open(os.path.join(GROUND_DIR, "..", "village.json"), "w", encoding="utf8"), ensure_ascii=False, separators=(",",":"))
    m.save("Village")
