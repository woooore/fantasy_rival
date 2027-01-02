"""투기장과 대기실을 만들어 src/map/ 아래에 저장합니다. 실행: python tools/make_map.py
장애물은 모두 180도 회전 대칭이라 양쪽 시작 위치의 조건이 같습니다."""
import json, math, os

parts = []
STONE, DARK, SAND, WOOD = [.53,.51,.50], [.34,.33,.36], [.70,.62,.48], [.45,.30,.18]

def part(name, pos, size, color, mat="Slate", yaw=0, cls="Part", children=None, rot=None, **props):
    a = math.radians(yaw); c, s = round(math.cos(a), 6), round(math.sin(a), 6)
    p = {"Anchored": True, "Size": size, "Color": color, "Material": mat,
         "TopSurface": "Smooth", "BottomSurface": "Smooth",
         "CFrame": list(pos) + (rot or [c,0,s, 0,1,0, -s,0,c])}
    p.update(props)
    if cls in ("WedgePart", "TrussPart"):
        p.pop("TopSurface"); p.pop("BottomSurface")
    parts.append({"name": name, "className": cls, "properties": p, "children": children or []})

def pair(name, pos, size, color, mat="Slate", yaw=0, **k):
    part(name, pos, size, color, mat, yaw, **k)
    if k.get("rot"):
        r = k["rot"]; k = {**k, "rot": [-r[0],-r[1],-r[2], r[3],r[4],r[5], -r[6],-r[7],-r[8]]}
    part(name, [-pos[0], pos[1], -pos[2]], size, color, mat, yaw + 180, **k)

HX, HZ = 92, 64
TOP = 12   # 2층 바닥 높이

# ------------------------------------------------------------------ 도우미
def box(name, x0, x1, y0, y1, z0, z1, color, mat="Brick", both=True, **k):
    """모서리 좌표로 상자를 만듭니다. both면 반대편에도 회전 대칭으로 하나 더"""
    if x1-x0 < .01 or y1-y0 < .01 or z1-z0 < .01: return
    (pair if both else part)(name, [(x0+x1)/2,(y0+y1)/2,(z0+z1)/2], [x1-x0,y1-y0,z1-z0], color, mat, **k)

def wall(axis, at, a0, a1, y0, y1, holes=(), thick=1.5, color=STONE, both=True, name="CastleWall"):
    """문과 창문(holes: 시작, 끝, 아래, 위)이 뚫린 벽. axis='x'면 x 방향으로 뻗습니다"""
    def seg(p0, p1, b0, b1):
        if axis == "x": box(name, p0, p1, b0, b1, at-thick/2, at+thick/2, color, both=both)
        else: box(name, at-thick/2, at+thick/2, b0, b1, p0, p1, color, both=both)
    p = a0
    for h0, h1, low, high in sorted(holes):
        seg(p, h0, y0, y1); seg(h0, h1, y0, low); seg(h0, h1, high, y1)
        p = h1
    seg(p, a1, y0, y1)

def crenel(axis, at, a0, a1, y, skip=(), both=True, thick=1, color=STONE):
    """성가퀴: 낮은 난간 위에 솟은 돌. 사이로 쏘고 뒤에 숨습니다. skip은 지나다니는 틈"""
    runs, p = [], a0
    for s0, s1 in sorted(skip): runs.append((p, s0)); p = s1
    runs.append((p, a1))
    for r0, r1 in runs:
        if r1-r0 < .5: continue
        wall(axis, at, r0, r1, y, y+1.6, thick=thick, both=both, name="Parapet", color=color)
        n = max(1, round((r1-r0+2.5)/5.5)); step = (r1-r0+2.5)/n
        for i in range(n): wall(axis, at, r0+i*step, r0+i*step+step-2.5, y+1.6, y+4.4, thick=thick, both=both, name="ParapetTop", color=color)

def stairs(axis, start, direction, side0, side1, both=True, color=STONE, mat="Slate"):
    """바닥에서 2층까지 올라가는 돌계단 (12단, 길이 18)"""
    for i in range(TOP):
        a, b = start+direction*i*1.5, start+direction*(i+1)*1.5
        a, b = min(a,b), max(a,b)
        if axis == "x": box("Stair", a, b, 0, i+1, side0, side1, color, mat, both)
        else: box("Stair", side0, side1, 0, i+1, a, b, color, mat, both)

def slab(x0, x1, z0, z1, y0, y1, holes=(), both=True, color=WOOD, mat="WoodPlanks"):
    """계단 구멍(x0,x1,z0,z1)이 뚫린 층 바닥"""
    xs = sorted({x0, x1, *[h[0] for h in holes], *[h[1] for h in holes]})
    for a, b in zip(xs, xs[1:]):
        z = z0
        for h in sorted((h for h in holes if h[0] <= a and h[1] >= b), key=lambda h: h[2]):
            box("FloorSlab", a, b, y0, y1, z, h[2], color, mat, both); z = h[3]
        box("FloorSlab", a, b, y0, y1, z, z1, color, mat, both)

def torch(x, z, y=8):
    part("Torch", [x,y,z], [.8,2.4,.8], WOOD, "Wood", CanCollide=False, CanQuery=False, children=[
        {"name":"Light","className":"PointLight","properties":{"Color":[1,.65,.3],"Range":26,"Brightness":1.4}},
        {"name":"Fire","className":"Fire","properties":{"Size":3,"Heat":6}}])
def torches(x, z, y=8): torch(x, z, y); torch(-x, -z, y)

def save(name):
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src", "map", name + ".model.json")
    json.dump({"className":"Model","children":parts}, open(out,"w"), indent=1)
    print(name, len(parts), "parts"); parts.clear()

def spawns():
    for n, sx in (("Spawn1",-1),("Spawn2",1)):
        part(n, [sx*86,.05,0], [7,.1,8], [.72,.2,.18] if sx<0 else [.18,.35,.72], "Neon", yaw=-90 if sx<0 else 90,
             CanCollide=False, CanQuery=False, Transparency=.4)

# ------------------------------------------------------------------ 왕의 성
part("Ground", [0,-3.1,0], [320,4,260], [.36,.45,.28], "Grass")
part("Floor", [0,-.5,0], [HX*2,1,HZ*2], SAND, "Cobblestone")

# 양쪽 성채: 안쪽 계단으로 2층에 올라가 창문에서 안뜰을 쏩니다
WIN = lambda a, b: (a, b, TOP+2.6, TOP+8.8)       # 2층 창문
wall("z", 56.75, -20, 20, 0, TOP, [(-4,4,0,9), (-14,-11,4,7.5), (11,14,4,7.5)])
wall("z", 79.25, -20, 20, 0, TOP, [(10,16,0,9)])
for z in (-19.25, 19.25):
    wall("x", z, 57.5, 78.5, 0, TOP, [(64,70,0,9)])
    wall("x", z, 57.5, 78.5, TOP, 23, [(65,71,TOP,TOP+8.5)])
wall("z", 56.75, -20, 20, TOP, 23, [WIN(-16.5,-11.5), WIN(-8,-3), WIN(3,8), WIN(11.5,16.5)])
wall("z", 79.25, -20, 20, TOP, 23, [WIN(-3,3)])
slab(57.5, 78.5, -18.5, 18.5, TOP-1, TOP, [(73,78.5,-14,4)])
stairs("z", -14, 1, 73.5, 78.5)
box("KeepRoof", 56, 80, 23, 24, -20, 20, DARK, "Slate")
crenel("z", 56.5, -20, 20, 24)
def ladder(x, z):
    """지붕까지 올라가는 사다리 (모든 직업이 지붕에 갈 수 있도록)"""
    for sx in (1,-1):
        part("Ladder", [sx*x,13,sx*z], [2,26,2], WOOD, "Wood", cls="TrussPart")
ladder(81, -8)

# 성벽 위 길: 양옆 두꺼운 성벽. 안뜰에서 돌계단으로 올라갑니다
box("Rampart", -76, 76, 0, TOP, 53, HZ, STONE)
crenel("x", 53.5, -76, 76, TOP, [(-72,-64), (-42,-38), (-4,4), (38,42), (64,72)])
for d in (1, -1):
    stairs("x", d*20, d, 48, 53)
    a, b = sorted((d*38, d*42)); box("Landing", a, b, 0, TOP, 48, 53, STONE, "Slate")
crenel("z", 75.5, 54, HZ, TOP); crenel("z", -75.5, 54, HZ, TOP)

# 성채 2층과 성벽을 잇는 길. 아래는 지나다닐 수 있는 아치
for z0, z1 in ((20,53), (-53,-20)):
    box("WallWalk", 64, 72, TOP-1.5, TOP, z0, z1, STONE, "Slate")
    crenel("z", 64.5, z0, z1, TOP); crenel("z", 71.5, z0, z1, TOP)
    a, b = (37,53) if z0 > 0 else (-53,-37)
    box("WallWalkBase", 65, 71, 0, TOP-1.5, a, b, STONE)

# 가운데 망루: 계단 두 개, 사방 창문, 양쪽 성벽으로 이어지는 다리
wall("z", 10.25, -15, 15, 0, TOP, [(6,13,0,9)])
wall("x", 14.25, -9.5, 9.5, 0, TOP, [(-4,4,0,9)])
wall("z", 10.25, -15, 15, TOP, 23, [WIN(-11.5,-6.5), WIN(-2.5,2.5), WIN(6.5,11.5)])
wall("x", 14.25, -9.5, 9.5, TOP, 23, [(-3.5,3.5,TOP,TOP+8.5)])
slab(-9.5, 9.5, -13.5, 13.5, TOP-1, TOP, [(4.5,9.5,-13.5,4), (-9.5,-4.5,-4,13.5)], both=False)
stairs("z", -13.5, 1, 5, 9.5)
box("TowerRoof", -11, 11, 23, 24, -15, 15, DARK, "Slate", both=False)
crenel("z", 10.5, -15, 15, 24, [(-6.5,-2.5)]); crenel("x", 14.5, -10, 10, 24)
ladder(12, -4.5)
part("RoofBeacon", [0,26,0], [3,4,3], [.95,.75,.35], "Neon")
box("Bridge", -4, 4, TOP-1.5, TOP, 15, 53, STONE, "Slate")
crenel("z", 3.5, 15.2, 53, TOP); crenel("z", -3.5, 15.2, 53, TOP)
box("BridgePier", -3, 3, 0, TOP-1.5, 32, 36, STONE)

# 안뜰에는 짐수레와 물통만 둡니다
pair("CartBed", [34,2.2,24], [9,1.2,5], WOOD, "WoodPlanks", yaw=20)
pair("CartLoad", [34,4,24], [6.5,2.6,4], [.78,.66,.32], "Sand", yaw=20)
for dx, dz in ((3,3.6), (-3.4,1.2), (3.8,-1.4), (-2.6,-3.8)):
    pair("CartWheel", [34+dx,1.3,24+dz], [2.6,2.6,.5], DARK, "Wood", yaw=20)
pair("Trough", [36,1.6,-24], [10,3.2,3.4], STONE, "Slate")

# 바깥 성벽
WALLH = 34
for sx in (1,-1):
    part("Wall", [sx*(HX+2),WALLH/2,0], [4,WALLH,HZ*2+8], DARK, "Brick")
for sz in (1,-1):
    part("Wall", [0,WALLH/2,sz*(HZ+2)], [HX*2,WALLH,4], DARK, "Brick")
for x in range(-88,89,8):
    for sz in (1,-1): part("Merlon", [x,WALLH+1.5,sz*(HZ+2)], [4,3,4], DARK, "Brick")
for z in range(-60,61,8):
    for sx in (1,-1): part("Merlon", [sx*(HX+2),WALLH+1.5,z], [4,3,4], DARK, "Brick")
for sx in (1,-1):
    for sz in (1,-1):
        part("Tower", [sx*(HX+3),22,sz*(HZ+3)], [14,44,14], DARK, "Brick")
        part("TowerTop", [sx*(HX+3),45,sz*(HZ+3)], [17,2,17], STONE)
    col = [.72,.2,.18] if sx < 0 else [.18,.35,.72]
    for z in (-9.7,9.7): part("Banner", [sx*55.8,17.5,z], [.2,9,2.6], col, "Fabric", CanCollide=False, CanQuery=False)
    part("Barrier", [sx*(HX+.5),64,0], [1,60,HZ*2], STONE, Transparency=1, CastShadow=False)
    part("Barrier", [0,64,sx*(HZ+.5)], [HX*2,60,1], STONE, Transparency=1, CastShadow=False)
torches(55.6, 6); torches(55.6, -6); torches(68, 17.8); torches(68, -17.8, TOP+6); torches(68, 17.8, TOP+6)
torches(11.4, 3); torches(8.9, 11, TOP+6); torches(28, 52.6); torches(-28, 52.6); torches(HX-.6, 0); torches(56, HZ-.6, TOP+7); torches(-56, HZ-.6, TOP+7)
spawns()
if __name__ == "__main__": save("Castle")

# ------------------------------------------------------------------ 대기실 (투기장에서 멀리 떨어진 도심 옥상 라운지)
def lobby():
    import random
    rng = random.Random(3)
    Z = -700
    WHITE, GREY, INK, OAK = [.93,.94,.96], [.70,.72,.76], [.11,.12,.16], [.72,.54,.36]
    CYAN, PINK, LIME, VIOLET, WARM = [.25,.85,1], [1,.35,.65], [.45,1,.55], [.62,.42,1], [1,.86,.62]
    GHOST = dict(CanCollide=False, CanQuery=False)
    def p(name, pos, size, color, mat="SmoothPlastic", **k): part(name, [pos[0],pos[1],pos[2]+Z], size, color, mat, **k)
    def glow(name, pos, size, color, **k): p(name, pos, size, color, "Neon", CastShadow=False, **{**GHOST, **k})
    def lamp(color, rng_, power): return [{"name":"Light","className":"PointLight","properties":{"Color":color,"Range":rng_,"Brightness":power}}]
    # 바닥: 밝은 타일과 네온 길
    p("Tower", [0,-40,0], [124,78,96], [.36,.40,.47], "Concrete")
    p("Plaza", [0,-.5,0], [124,1,96], [.82,.84,.87], "Concrete")
    for x in range(-48,49,16): p("TileLine", [x,.01,0], [.18,.04,96], GREY, **GHOST)
    for z in range(-40,41,16): p("TileLine", [0,.01,z], [124,.04,.18], GREY, **GHOST)
    p("Runway", [0,.03,6], [14,.06,62], INK, "Asphalt", **GHOST)
    for sx in (1,-1): glow("RunwayGlow", [sx*7.2,.08,6], [.35,.1,62], CYAN)
    p("RunwayCross", [0,.04,-27], [106,.06,4], INK, "Asphalt", **GHOST)
    # 유리 난간과 화단
    for sx in (1,-1):
        p("Rail", [sx*60.5,2,0], [.5,4,94], [.70,.88,.95], "Glass", Transparency=.55); p("RailTop", [sx*60.5,4.1,0], [.8,.25,94], WHITE); glow("RailGlow", [sx*60,.15,0], [.25,.25,94], VIOLET)
    p("Rail", [0,2,45.5], [121,4,.5], [.70,.88,.95], "Glass", Transparency=.55); p("RailTop", [0,4.1,45.5], [121,.25,.8], WHITE); glow("RailGlow", [0,.15,45], [121,.25,.25], VIOLET)
    p("BackWall", [0,9,-46.5], [122,18,2], INK, "Metal")
    glow("BackGlow", [0,18.2,-45.6], [122,.35,.35], CYAN)
    for x in range(-56,57,7): p("Slat", [x,9,-45.3], [.5,17,.5], [.18,.20,.26], "Metal")
    # 대형 전광판
    for sx in (1,-1): p("ScreenPost", [sx*22,20,-47], [1.6,20,1.6], [.25,.27,.33], "Metal")
    p("ScreenFrame", [0,28,-46.4], [54,14,1.4], [.06,.07,.10], "Metal"); p("BigScreen", [0,28,-45.6], [52,12,.3], [.09,.08,.20])
    for y in (21.2,34.8): glow("ScreenGlow", [0,y,-45.5], [54,.3,.4], PINK)
    for sx in (1,-1): glow("ScreenGlow", [sx*26.9,28,-45.5], [.3,13.8,.4], PINK)
    # 모드 입구: 네온 테두리 문 네 개. 이름과 설명은 문 위에 크게 적습니다
    for name, x, col in (("PortalTarget",-45,LIME),("PortalBot",-15,CYAN),("PortalPVP",15,PINK),("PortalRPG",45,VIOLET)):
        for k in (1,-1):
            p("GateSide", [x+k*8.2,7.5,-41], [2.4,15,5], WHITE); glow("GateGlow", [x+k*6.85,6.2,-38.6], [.35,12.4,.35], col)
        p("GateTop", [x,15.3,-41], [18.8,6.4,5], WHITE); glow("GateGlow", [x,12.2,-38.6], [14,.35,.35], col)
        p("GatePlaque_"+name[6:], [x,15.4,-38.3], [17,5,.4], INK, "Metal")
        p(name, [x,6.1,-41.4], [14,12.2,.6], col, "Neon", Transparency=.35)
        for k in range(3): glow("GateRing", [x,.09,-33.5+k*3.2], [9-k*2,.1,.5], col)
    # 한가운데: 행운 돌림판. 앞뒤 양쪽에서 보입니다. 판과 간판은 src/client/Wheel.luau가 WheelSpot에 세웁니다
    GOLDEN = [.95,.78,.42]
    for yaw in (0,45): p("WheelFloor", [0,.25,12], [15,.5,15], WHITE, yaw=yaw); glow("WheelFloorGlow", [0,.14,12], [15.8,.28,15.8], PINK, yaw=yaw)
    p("WheelBase", [0,1.1,12], [10,1.2,4], INK, "Metal")
    for z in (9.9,14.1): glow("WheelBaseGlow", [0,1.5,z], [10.1,.2,.2], GOLDEN)
    p("WheelPole", [0,5.9,12], [1.6,8.6,1], INK, "Metal"); p("WheelSpot", [0,9.2,12], [11.6,11.6,.2], WHITE, Transparency=1, **GHOST)
    for z in (10.9,13.1): glow("WheelPointer", [0,15.8,z], [1.5,1.5,.5], [1,.2,.3], rot=[.7071,-.7071,0, .7071,.7071,0, 0,0,1])
    for sx in (1,-1):
        p("WheelPost", [sx*8,4.3,12], [.9,8,.9], WHITE); glow("WheelBulb", [sx*8,8.9,12], [1.4,1.4,1.4], PINK if sx > 0 else CYAN, children=lamp([1,.85,.9],18,1))
        for sz in (1,-1):
            for k in range(2):
                c = (PINK,CYAN,GOLDEN,VIOLET)[k*2+(sz>0)]; x, z = sx*(5.6+k*1.3), 12+sz*(3.2-k*.9)
                p("WheelGift", [x,1.05+k*.2,z], [1.4,1.1+k*.4,1.4], [.55*v+.42 for v in c], yaw=k*17); glow("WheelRibbon", [x,1.07+k*.2,z], [.3,1.16+k*.4,1.46], WHITE, yaw=k*17)
    # 돌림판 둘레의 소파
    for sx in (1,-1):
        for z in (4,24):
            p("SofaSeat", [sx*20,1.1,z], [11,1.4,4], [.30,.34,.44], "Fabric"); p("SofaBack", [sx*20,2.6,z+(1.6 if z > 10 else -1.6)], [11,2.6,.9], [.30,.34,.44], "Fabric")
            for k,c in ((-1,PINK),(1,CYAN)): p("Cushion", [sx*20+k*4,2.3,z], [1.8,1.6,.8], [.6*v+.35 for v in c], "Fabric", yaw=k*15, CanCollide=False)
        p("LowTable", [sx*20,1.4,14], [6,.3,4], WHITE); p("TableLeg", [sx*20,.7,14], [1,1.2,1], INK, "Metal")
    # 상점: 유리 벽 매장
    p("ShopFloor", [47,.15,10], [24,.3,28], WHITE); p("ShopBack", [58.4,6.5,10], [1,13,28], INK, "Metal"); p("ShopRoof", [47,13.3,10], [25,.7,29], WHITE)
    for z in (-3.6,23.6): p("ShopGlass", [47,6.6,z], [23,12.6,.4], [.70,.88,.95], "Glass", Transparency=.6)
    for z in (-3.6,23.6): p("ShopPost", [35.2,6.6,z], [.8,13,.8], WHITE)
    glow("ShopGlow", [34.4,13.3,10], [.3,.5,29], PINK)
    p("ShopCounter", [41,1.9,10], [2.4,3.6,14], WHITE); glow("CounterGlow", [39.7,.5,10], [.2,.3,14], PINK); p("CounterTop", [41,3.8,10], [3,.25,14.6], OAK, "WoodPlanks")
    for y in (4,7.5,11):
        p("ShopShelf", [57,y,10], [2,.25,24], OAK, "WoodPlanks"); glow("ShelfGlow", [57.7,y+.3,10], [.2,.2,24], WARM)
    for k in range(10): p("ShopGoods", [57,5+3.5*(k%2),-.5+k*2.3], [1.3,1.7,1.3], [.35+.6*rng.random() for _ in range(3)])
    p("ShopLight", [47,12.8,10], [8,.2,16], [1,.98,.94], "Neon", children=lamp([1,.97,.9],34,1.3), **GHOST)
    for z in (-1,21): p("Podium", [33,.25,z], [5,.5,5], WHITE); glow("PodiumGlow", [33,.1,z], [5.6,.16,5.6], PINK)
    p("ShopSpot", [46,.3,10], [2,.1,2], WHITE, Transparency=1, CanCollide=False)
    # 옷장: 문이 활짝 열린 커다란 옷장과 마네킹 자리
    p("ClosetFloor", [47,.15,36], [22,.3,14], [.97,.90,.93]); p("ClosetBack", [47,5.5,43], [22,11,.8], [.97,.90,.93])
    CREAM, ROSE, GOLDEN = [1,.96,.92], [1,.72,.82], [.95,.78,.42]
    soft = lambda c: [.55*v+.42 for v in c]
    for yaw in (0,45): p("ClosetRug", [47,.34,33.5], [6.4,.1,6.4], ROSE, "Fabric", yaw=yaw, **GHOST)
    p("Wardrobe", [47,6.4,42.3], [12,11.4,.4], soft(ROSE), "Wood")
    for x in (41,47,53): p("WardrobeSide", [x,6.4,40.5], [.5,11.4,3.6], CREAM, "Wood")
    p("WardrobeBase", [47,.75,40.4], [13,.9,4.4], CREAM, "Wood"); p("WardrobeTop", [47,12.3,40.4], [13.4,.6,4.6], CREAM, "Wood"); p("WardrobeTrim", [47,12.75,40.4], [12.4,.3,4], ROSE, "Wood")
    for x,h in ((45.2,.9),(47,1.6),(48.8,.9)): p("WardrobeCrown", [x,12.9+h/2,38.9], [1.5,h,.5], ROSE, "Wood"); glow("WardrobeGem", [x,13+h/2,38.6], [.5,.5,.2], GOLDEN)
    for x in (44,50):
        p("WardrobeDrawer", [x,2.1,40.4], [5.5,1.7,4], soft(ROSE), "Wood"); p("DrawerKnob", [x,2.1,38.3], [1.2,.3,.3], GOLDEN, "Metal")
        glow("WardrobeLight", [x,11.8,40.2], [5,.2,.5], WARM, children=lamp([1,.9,.82],12,1))
    # 왼쪽 칸은 옷걸이에 걸린 옷, 오른쪽 칸은 모자와 신발 선반
    p("ClothesBar", [44,10.7,40.3], [5.5,.2,.2], GOLDEN, "Metal")
    for x,c,skirt in ((42.3,PINK,2.6),(43.9,CYAN,1.6),(45.5,WARM,2.6)):
        p("Hanger", [x,10.3,40.3], [1.2,.16,.16], GOLDEN, "Metal", **GHOST); p("Clothes", [x,9.2,40.3], [1.2,2,.6], soft(c), "Fabric", **GHOST)
        p("Clothes", [x,8.2-skirt/2,40.3], [1.55,skirt,.9], soft(c), "Fabric", **GHOST); p("ClothesRibbon", [x,8.25,39.8], [1.3,.25,.2], WHITE, "Fabric", **GHOST)
    for y in (5.6,8.6): p("WardrobeShelf", [50,y,40.4], [5.5,.2,3.4], CREAM, "Wood")
    for x,y,c in ((48.5,8.7,VIOLET),(50.2,8.7,ROSE),(51.8,8.7,GOLDEN)): p("HatBrim", [x,y+.1,40], [1.5,.15,1.5], soft(c), "Fabric", yaw=45, **GHOST); p("HatTop", [x,y+.6,40], [.9,.9,.9], soft(c), "Fabric", **GHOST)
    for x,c in ((48.6,PINK),(51.4,CYAN)):
        for k in (-.35,.35): p("Shoe", [x+k,5.95,39.8], [.5,.5,1.2], soft(c), "Fabric", **GHOST)
    p("GiftBox", [49.2,3.7,40.2], [1.7,1.4,1.7], soft(VIOLET), yaw=12, **GHOST); p("GiftRibbon", [49.2,3.72,40.2], [.35,1.46,1.76], WHITE, yaw=12, **GHOST); p("Bag", [51.4,3.6,40.1], [1.6,1.2,.8], ROSE, "Fabric", **GHOST)
    # 바깥으로 활짝 열린 문. 안쪽에는 거울이 달려 있습니다
    for k in (1,-1):
        x, z, yaw = 47+k*(6.1+1.45), 38.6-2.5, k*60
        p("WardrobeDoor", [x,7.5,z], [5.8,8.9,.3], CREAM, "Wood", yaw=yaw); p("DoorMirror", [x-k*.2,7.5,z-.12], [4.4,7.4,.2], [.80,.90,.96], "Glass", yaw=yaw, Reflectance=.35)
        p("ClosetPodium", [47+k*8.6,.5,32.2], [3.6,.5,3.6], WHITE); glow("ClosetGlow", [47+k*8.6,.34,32.2], [4.1,.14,4.1], ROSE)
    # 구석 쉼터: 둥근 화단과 큰 나무
    for yaw in (0,45): p("LoungePlanter", [-47,1,35], [9,2,9], WHITE, yaw=yaw); p("LoungeGrass", [-47,2.05,35], [8,.2,8], [.38,.66,.36], "Grass", yaw=yaw); glow("LoungeGlow", [-47,.12,35], [9.6,.16,9.6], WARM, yaw=yaw)
    p("Trunk", [-47,6,35], [1.1,8.5,1.1], [.48,.36,.27], "Wood")
    for k,(w,y) in enumerate(((9.5,11),(8,13.6),(5,15.8))): p("Leaves", [-47,y,35], [w,3,w], [.36+.05*k,.68,.36], "Grass", yaw=k*30)
    # 직업 고르는 곳: 빛나는 홀로그램 단상과 직업 화면 네 개
    p("ClassFloor", [-47,.15,10], [24,.3,30], WHITE); glow("ClassFloorGlow", [-47,.12,10], [24.8,.2,30.8], CYAN)
    for yaw in (0,45): p("ClassTable", [-47,1.1,10], [5.5,2.2,5.5], INK, "Metal", yaw=yaw); glow("ClassTableGlow", [-47,2.3,10], [4.8,.2,4.8], CYAN, yaw=yaw)
    p("ClassCrystal", [-47,6,10], [2.4,4,2.4], CYAN, "Neon", yaw=45, Transparency=.2, children=lamp(CYAN,18,1.5))
    for z,col in ((-1,[.84,.33,.27]),(6.4,[.35,.67,.38]),(13.8,[.59,.39,.78]),(21.2,[.31,.55,.90])):
        p("ClassScreen", [-58.6,6,z], [.6,10,6.4], INK, "Metal"); glow("ClassPanel", [-58.2,6,z], [.2,9,5.4], col); p("ClassStripe", [-58,3,z], [.2,1,5.4], WHITE, **GHOST)
    # 화분과 가느다란 조명
    for x,z in ((-28,34),(28,34),(-56,-24),(56,-24)):
        p("Planter", [x,1.3,z], [5,2.6,5], INK, "Metal"); p("PlanterGrass", [x,2.65,z], [4.4,.2,4.4], [.38,.66,.36], "Grass"); p("Trunk", [x,5,z], [.7,5,.7], [.48,.36,.27], "Wood")
        p("Leaves", [x,8.6,z], [5.4,4.4,5.4], [.40,.70,.38], "Grass"); p("Leaves", [x,11.2,z], [3.6,2.4,3.6], [.46,.75,.42], "Grass", yaw=45)
    for x,z in ((-30,-21),(30,-21),(-13,34),(13,34)):
        p("LampPost", [x,5,z], [.4,10,.4], INK, "Metal"); p("LampArm", [x-(1.2 if x > 0 else -1.2),9.8,z], [2.8,.3,.4], INK, "Metal")
        p("Lamp", [x-(2 if x > 0 else -2),9.55,z], [1.6,.2,.9], WARM, "Neon", children=lamp([1,.92,.78],26,1), **GHOST)
    # 주변 고층 빌딩
    p("CityGround", [0,-80,-20], [520,2,420], [.24,.26,.30], "Asphalt")
    spots = [(x,z) for x in range(-220,221,44) for z in range(-200,161,45) if abs(x) > 95 or z < -85 or z > 90]
    for x, z in spots:
        w, d, top = rng.uniform(24,34), rng.uniform(24,34), rng.uniform(-35,38 if z < 90 else 5)
        col = rng.choice(([.50,.56,.66],[.62,.66,.72],[.38,.44,.55],[.72,.70,.68]))
        p("City", [x,(top-80)/2,z], [w,top+80,d], col, "Glass" if rng.random() < .4 else "Concrete", CanQuery=False)
        for y in range(int(top)-8, -45, -11): p("CityWindow", [x,y,z], [w+.4,3.2,d+.4], rng.choice(([.70,.86,.96],[.95,.90,.72],[.30,.40,.52])), "Glass", CastShadow=False, **GHOST)
        if rng.random() < .35: glow("CityGlow", [x,top+.3,z], [w+.6,.7,d+.6], rng.choice((CYAN,PINK,VIOLET)))
    for i, (sx, sz, w, d) in enumerate(((-18,34,10,8),(0,36,12,8),(18,34,10,8),(0,25,10,7))):
        p(f"LobbySpawn{i+1}" if i else "LobbySpawn", [sx,.1,sz], [w,.2,d], CYAN, "Neon", cls="SpawnLocation", Transparency=.5, CanCollide=False, Neutral=True, Duration=0)
    for sx in (1,-1): p("LobbyBarrier", [sx*60.5,34,0], [1,68,98], WHITE, Transparency=1, CastShadow=False)
    for sz in (1,-1): p("LobbyBarrier", [0,34,sz*45.6], [122,68,1], WHITE, Transparency=1, CastShadow=False)
# ------------------------------------------------------------------ 과녁 연습장. 과녁은 src/server/Practice.luau가 세웁니다
def target_range():
    WHITE, INK, CYAN, PINK = [.93,.94,.96], [.11,.12,.16], [.25,.85,1], [1,.35,.65]
    X, Zz, H = 60, 34, 18
    part("Floor", [0,-.5,0], [X*2,1,Zz*2], [.80,.82,.86], "Concrete")
    for x in range(-40,60,10): part("Line", [x,.02,0], [.25,.05,Zz*2], CYAN if x % 20 else PINK, "Neon", CanCollide=False, CanQuery=False, CastShadow=False)
    for sz in (1,-1):
        part("Wall", [0,H/2,sz*(Zz+1)], [X*2+4,H,2], WHITE, "SmoothPlastic"); part("WallGlow", [0,H-1,sz*(Zz-.1)], [X*2,.4,.3], CYAN, "Neon", CanCollide=False, CanQuery=False)
        part("Barrier", [0,50,sz*(Zz+.5)], [X*2,70,1], WHITE, Transparency=1, CastShadow=False)
    for sx in (1,-1):
        part("Wall", [sx*(X+1),H/2,0], [2,H,Zz*2], INK if sx > 0 else WHITE, "SmoothPlastic"); part("Barrier", [sx*(X+.5),50,0], [1,70,Zz*2], WHITE, Transparency=1, CastShadow=False)
    part("WallGlow", [X-.1,H-1,0], [.3,.4,Zz*2], PINK, "Neon", CanCollide=False, CanQuery=False)
    # 벽 타기와 슈퍼 점프를 해볼 수 있는 단
    part("Block", [-20,5,-28], [14,10,10], [.32,.36,.46], "SmoothPlastic"); part("BlockTop", [-20,10.1,-28], [14.4,.2,10.4], CYAN, "Neon")
    part("Block", [-8.5,2.5,-29], [8,5,8], [.42,.46,.56], "SmoothPlastic")
    # 해적의 밧줄을 걸어 볼 높은 지붕
    part("Block", [22,12,-28], [12,24,10], [.32,.36,.46], "SmoothPlastic"); part("BlockTop", [22,24.1,-28], [12.4,.2,10.4], PINK, "Neon")
    for n, x, yaw in (("Spawn1",-50,-90),("Spawn2",50,90)): part(n, [x,.05,0], [7,.1,8], CYAN, "Neon", yaw=yaw, CanCollide=False, CanQuery=False, Transparency=.4)

if __name__ == "__main__":
    target_range(); save("Range")
    lobby(); save("Lobby")
    import themes, village  # 설산, 협곡, 주차타워, 물놀이장 / 모험 마을
    themes.build_all(); village.build()
