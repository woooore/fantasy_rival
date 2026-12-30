"""눈 내리는 마을, 거인의 놀이터, 사막 신전. make_map.py가 함께 실행합니다. 모두 180도 회전 대칭입니다."""
import math, random
import make_map as m
from make_map import part, pair, box, wall, slab, stairs, spawns, HX, HZ, TOP
m.parts.clear()
rng = random.Random(7)
FLAT = dict(CanCollide=False, CanQuery=False)

def ground(floor, mat, outer, outer_mat):
    part("Ground", [0,-3.1,0], [320,4,260], outer, outer_mat)
    part("Floor", [0,-.5,0], [HX*2,1,HZ*2], floor, mat)

def barriers():
    """담 위로 넘어가지 못하게 하는 투명한 벽"""
    for s in (1,-1):
        part("Barrier", [s*(HX+1),47,0], [1,94,HZ*2+2], [1,1,1], Transparency=1, CastShadow=False)
        part("Barrier", [0,47,s*(HZ+1)], [HX*2+2,94,1], [1,1,1], Transparency=1, CastShadow=False)

def fence(h, colors, mat, step=8, thick=3, vary=0):
    i = 0
    for k in range(int(HX*2/step)):
        for s in (1,-1):
            y = h + (vary if (k+(s<0))%2 else 0)
            part("Fence", [s*(-HX+step/2+k*step), y/2, s*(HZ+thick/2)], [step,y,thick], colors[i%len(colors)], mat)
        i += 1
    for k in range(int(HZ*2/step)):
        for s in (1,-1):
            y = h + (vary if (k+(s<0))%2 else 0)
            part("Fence", [s*(HX+thick/2), y/2, s*(-HZ+step/2+k*step)], [thick,y,step], colors[i%len(colors)], mat)
        i += 1

def lamp(x, z, h=9, color=(1,.8,.5), pole=(.2,.2,.23), both=True):
    f = pair if both else part
    f("LampPost", [x,h/2,z], [.6,h,.6], list(pole), "Metal")
    f("Lamp", [x,h+.6,z], [1.5,1.5,1.5], list(color), "Neon", children=[{"name":"Light","className":"PointLight","properties":{"Color":list(color),"Range":26,"Brightness":1.3}}])

def rail(axis, at, a0, a1, y, color, mat="Wood", skip=(), h=1.7):
    wall(axis, at, a0, a1, y, y+h, [(s0,s1,y,y+h) for s0,s1 in skip], thick=.6, color=color, name="Rail")

# ================================================================== 눈 내리는 마을
SNOW, PINE, ICE = [.93,.96,1], [.16,.34,.24], [.62,.84,.95]
LOG, PLANK = [.36,.24,.16], [.52,.36,.24]

def gable(x0, x1, z0, z1, y, h):
    mid, half = (z0+z1)/2, (z1-z0)/2+1.5
    for sign, yaw in ((-1,0),(1,180)):
        pair("Roof", [(x0+x1)/2, y+h/2, mid+sign*half/2], [x1-x0+3,h,half], SNOW, "Snow", yaw=yaw, cls="WedgePart")

def house(x0, x1, z0, z1, color, west=(), east=(), low=(), high=(), up_west=(), two=True):
    """눈 덮인 통나무집. 두 층이면 z0 쪽 벽을 따라 계단이 있고 창문은 사방에 납니다"""
    WIN = lambda a, b: (a, b, TOP+2.6, TOP+7.6)
    door = lambda a: (a, a+5.5, 0, 9)
    kw = dict(color=color, name="HouseWall")
    wall("z", x0+.75, z0, z1, 0, TOP, [door(d) for d in west], **kw)
    wall("z", x1-.75, z0, z1, 0, TOP, [door(d) for d in east], **kw)
    wall("x", z0+.75, x0+1.5, x1-1.5, 0, TOP, [door(d) for d in low], **kw)
    wall("x", z1-.75, x0+1.5, x1-1.5, 0, TOP, [door(d) for d in high], **kw)
    top = TOP
    if two:
        top = 22
        mz, mx = (z0+z1)/2, (x0+x1)/2
        slab(x0+1.5, x1-1.5, z0+1.5, z1-1.5, TOP-1, TOP, [(x0+4.5, x0+22.5, z0+1.5, z0+6)])
        stairs("x", x0+4.5, 1, z0+1.5, z0+6, color=PLANK, mat="WoodPlanks")
        wall("z", x0+.75, z0, z1, TOP, top, list(up_west) or [WIN(mz-7,mz-2), WIN(mz+2,mz+7)], **kw)
        wall("z", x1-.75, z0, z1, TOP, top, [WIN(mz-7,mz-2), WIN(mz+2,mz+7)], **kw)
        for z in (z0+.75, z1-.75):
            wall("x", z, x0+1.5, x1-1.5, TOP, top, [WIN(mx-8,mx-3), WIN(mx+3,mx+8)], **kw)
    box("Ceiling", x0, x1, top, top+.8, z0, z1, LOG, "Wood")
    gable(x0, x1, z0, z1, top+.8, 8)
    for x in (x0, x1):
        for z in (z0, z1): box("Corner", x-.6, x+.6, 0, top, z-.6, z+.6, LOG, "Wood")
    pair("Chimney", [x1-5, top+6, z1-5], [3,11,3], [.45,.30,.28], "Brick")
    part("Hearth", [(x0+x1)/2,top-1.6,(z0+z1)/2], [1.2,1.2,1.2], [1,.75,.4], "Neon", **FLAT, children=[{"name":"Light","className":"PointLight","properties":{"Color":[1,.7,.4],"Range":24,"Brightness":1.2}}])
    part("Hearth", [-(x0+x1)/2,top-1.6,-(z0+z1)/2], [1.2,1.2,1.2], [1,.75,.4], "Neon", **FLAT, children=[{"name":"Light","className":"PointLight","properties":{"Color":[1,.7,.4],"Range":24,"Brightness":1.2}}])

def pine(x, z, s=1.0, both=True, **k):
    f = pair if both else part
    f("Trunk", [x,2*s,z], [1.6*s,4*s,1.6*s], LOG, "Wood", **k)
    for i,(w,y) in enumerate(((9,5),(7,8.5),(5,12),(2.6,15))):
        f("Needles", [x,y*s,z], [w*s,3.6*s,w*s], PINE, "Grass", yaw=i*22, **k)
        f("SnowCap", [x,(y+2)*s,z], [w*.86*s,.5*s,w*.86*s], SNOW, "Snow", yaw=i*22, **k)

def snow():
    ground([.90,.94,.98], "Snow", [.88,.92,.97], "Snow")
    house(44, 70, -14, 14, [.55,.36,.24], west=[6], east=[1], high=[54], up_west=[(-8,-3,TOP+2.6,TOP+7.6),(2,8,TOP,TOP+8)])
    # 안뜰이 내려다보이는 발코니
    box("Balcony", 38, 44, TOP-1, TOP, -3, 11, PLANK, "WoodPlanks")
    rail("z", 38.3, -3, 11, TOP, LOG); rail("x", -2.7, 38.6, 44, TOP, LOG); rail("x", 10.7, 38.6, 44, TOP, LOG)
    for z in (-2.4,10.4): pair("Post", [38.6,5.5,z], [1,11,1], LOG, "Wood")
    house(18, 44, 36, 58, [.45,.30,.30], west=[46], low=[33], east=[44])
    house(20, 42, -58, -40, [.48,.40,.30], west=[-52], high=[28], two=False)
    # 광장 한가운데의 큰 트리와 얼어붙은 연못
    part("Pond", [0,.06,0], [34,.12,34], ICE, "Ice", yaw=45, CanQuery=False)
    part("TreeStand", [0,1,0], [9,2,9], [.55,.52,.52], "Brick")
    pine(0, 0, 1.75, both=False)
    part("TreeStar", [0,31.5,0], [2.4,2.4,2.4], [1,.85,.3], "Neon", yaw=45, children=[{"name":"Light","className":"PointLight","properties":{"Color":[1,.85,.5],"Range":40,"Brightness":1.5}}])
    for i in range(16):
        a, t = i*2.4, i%3
        part("Ornament", [math.cos(a)*(7.4-t*1.7), 8+t*6, math.sin(a)*(7.4-t*1.7)], [1,1,1], [[.9,.2,.2],[1,.8,.25],[.3,.6,1]][t], "Neon", **FLAT)
    # 눈싸움 진지: 뒤에 숨어 쏘는 낮은 눈벽
    for x, z, yaw in ((24,-16,0),(24,18,0),(8,-34,90)):
        pair("SnowFort", [x,1.8,z], [2.4,3.6,11], SNOW, "Snow", yaw=yaw)
        off = [(0,-4),(0,0),(0,4)] if yaw == 0 else [(-4,0),(0,0),(4,0)]
        for dx, dz in off: pair("SnowFortTop", [x+dx,4.2,z+dz], [2.4,1.4,2], SNOW, "Snow", yaw=yaw)
    pair("SnowmanBody", [30,2,2], [4,4,4], SNOW, "Snow"); pair("SnowmanHead", [30,5,2], [2.6,2.6,2.6], SNOW, "Snow"); pair("SnowmanHat", [30,7,2], [2,1.6,2], [.12,.12,.14], "Fabric")
    for x, z in ((80,34),(80,-34),(56,-50),(64,52),(8,56)): pine(x, z, 1.1)
    lamp(14, 26); lamp(36, -30); lamp(78, 14); lamp(50, 28)
    fence(18, [LOG,[.40,.27,.18]], "Wood", 8, 3, 2)
    for k in range(9):
        x = -100+k*25; h = rng.uniform(26,48)
        pair("Hill", [x,h/2-4,HZ+28], [34,h,30], [.80,.87,.95], "Snow", yaw=rng.uniform(-20,20), CanQuery=False)

# ================================================================== 거인의 놀이터
RED, YEL, BLU, GRN, ORG, PUR = [.90,.26,.24], [.98,.80,.22], [.22,.52,.90], [.30,.74,.38], [.97,.55,.20], [.62,.40,.86]
TOYS = [RED,YEL,BLU,GRN,ORG,PUR]

def slide(axis, top, bottom, side, color, width=6, y0=TOP, y1=.6):
    """미끄럼틀: 올라서면 아래로 미끄러집니다 (Main.client)"""
    run, drop = abs(bottom-top), y0-y1
    n = math.hypot(run, drop); c, s = run/n, drop/n; d = 1 if bottom > top else -1
    if axis == "z": rot = [1,0,0, 0,c,-s*d, 0,s*d,c]
    else: rot = [c,s*d,0, -s*d,c,0, 0,0,1]
    mid, up = (top+bottom)/2, (y0+y1)/2
    def put(name, off, lift, w, h, col):
        # lift는 경사면에 수직인 방향
        a, y = mid + lift*s*d, up + lift*c
        if axis == "z": pair(name, [side+off,y,a], [w,h,n], col, "SmoothPlastic", rot=rot)
        else: pair(name, [a,y,side+off], [n,h,w], col, "SmoothPlastic", rot=rot)
    put("Slide", 0, -.5, width, 1, color)
    for o in (width/2+.4, -width/2-.4): put("SlideRail", o, .6, .8, 3.2, YEL if color != YEL else RED)

def playground():
    ground([.42,.72,.48], "SmoothPlastic", [.42,.68,.34], "Grass")
    # 바닥 무늬
    for i in range(6):
        for j in range(4):
            if (i+j)%2 == 0: part("FloorMat", [-77+i*31,.04,-48+j*32], [30,.08,31], [[.96,.72,.45],[.55,.78,.95]][j%2], "SmoothPlastic", **FLAT)
    # 가운데 놀이탑: 계단 두 개, 미끄럼틀 두 개
    part("TowerCore", [0,5.5,0], [9,11,9], BLU, "SmoothPlastic")
    part("TowerDeck", [0,TOP-.5,0], [24,1,24], YEL, "SmoothPlastic")
    for x in (-11.2,11.2):
        for z in (-11.2,11.2): part("TowerPost", [x,12.5,z], [1.6,25,1.6], RED, "SmoothPlastic")
    part("TowerRoof", [0,25.5,0], [27,1.2,27], RED, "SmoothPlastic"); part("TowerRoof", [0,27.5,0], [18,3,18], ORG, "SmoothPlastic"); part("TowerRoof", [0,30.5,0], [8,3,8], YEL, "SmoothPlastic")
    stairs("x", 30, -1, 3, 10, color=BLU, mat="SmoothPlastic")
    rail("z", 11.7, -12, 12, TOP, GRN, "SmoothPlastic", [(3,10)], 3)
    rail("x", 11.7, -11.4, 11.4, TOP, GRN, "SmoothPlastic", [(-9.5,-1.5)], 3)
    slide("z", 12, 34, -5.5, PUR)
    # 양쪽 블록 성: 장난감 블록으로 쌓은 2층
    for i, (z0, z1) in enumerate(((-18,-6),(-6,6),(6,18))):
        c = TOYS[i]
        holes = [(z0+3.5,z0+9,0,9)] if i != 1 else []
        wall("z", 52.75, z0, z1, 0, TOP, holes, color=c, name="ToyWall")
        wall("z", 75.25, z0, z1, 0, TOP, holes, color=TOYS[(i+3)%6], name="ToyWall")
    for z, c in ((-17.25,GRN),(17.25,PUR)): wall("x", z, 53.5, 74.5, 0, TOP, [(61,67,0,9)], color=c, name="ToyWall")
    slab(53.5, 74.5, -16.5, 16.5, TOP-1, TOP, [(69.5,74.5,-13,5)], color=ORG, mat="SmoothPlastic")
    stairs("z", -13, 1, 69.5, 74.5, color=YEL, mat="SmoothPlastic")
    # 2층 난간: 블록 사이로 쏘고 숨습니다
    for k in range(6):
        if k == 1: continue   # 미끄럼틀 입구
        box("ToyBlock", 52, 54, TOP, TOP+5, -18+k*6.2, -14+k*6.2, TOYS[k], "SmoothPlastic")
        box("ToyBlock", 74, 76, TOP, TOP+5, -18+k*6.2, -14+k*6.2, TOYS[(k+2)%6], "SmoothPlastic")
    for k in range(3):
        for z in (-17,17): box("ToyBlock", 56+k*6.4, 60+k*6.4, TOP, TOP+5, z-1, z+1, TOYS[(k+1)%6], "SmoothPlastic")
    slide("x", 52, 30, -10, RED)
    # 시소 (실제로 움직입니다. Arenas.luau에서 축을 답니다)
    for x, z, c in ((34,33,YEL),(20,-34,BLU)):
        pair("SeesawBase", [x,1.3,z], [4.6,2.6,1.6], RED, "SmoothPlastic")
        pair("SeesawPlank", [x,3.2,z], [4,.8,24], c, "SmoothPlastic")
    # 그네
    for z in (38,58): pair("SwingLeg", [57,8,z], [1.2,16,1.2], BLU, "SmoothPlastic"); pair("SwingLeg", [65,8,z], [1.2,16,1.2], BLU, "SmoothPlastic"); pair("SwingBeam", [61,15.4,z], [9,1.2,1.2], BLU, "SmoothPlastic")
    pair("SwingBeam", [61,16.4,48], [1.4,1.4,21.4], RED, "SmoothPlastic")
    for z in (43,53):
        pair("SwingSeat", [61,4,z], [4,.8,4.6], YEL, "SmoothPlastic")
        for dz in (-2,2): pair("SwingRope", [61,10,z+dz], [.25,12,.25], [.85,.85,.85], "Metal", **FLAT)
    # 모래밭과 양동이, 모래성
    for dx, dz, w, d in ((0,-10,26,1.6),(0,10,26,1.6),(-12.2,0,1.6,18.4),(12.2,0,1.6,18.4)): pair("SandboxRim", [58+dx,.7,-46+dz], [w,1.4,d], ORG, "SmoothPlastic")
    pair("SandboxSand", [58,.3,-46], [22.8,.6,18.4], [.93,.82,.58], "Sand")
    pair("Bucket", [63,4,-43], [7,7,7], RED, "SmoothPlastic", yaw=15); pair("BucketRim", [63,7.8,-43], [8,1,8], YEL, "SmoothPlastic", yaw=15)
    pair("SandCastle", [52,2.4,-49], [6,4,6], [.88,.75,.50], "Sand"); pair("SandCastleTop", [52,5.5,-49], [3.4,2.4,3.4], [.88,.75,.50], "Sand")
    # 터널: 안으로 지나가거나 위로 올라가기
    for dz in (-5,5): pair("Tunnel", [0,4,52+dz], [20,8,1.6], GRN, "SmoothPlastic")
    pair("Tunnel", [0,8.7,52], [20,1.4,11.6], GRN, "SmoothPlastic")
    # 글자 블록 더미: 뛰어서 올라가면 터널 위로 갑니다
    pair("ToyCube", [13,2.4,52], [6,4.8,6], RED, "SmoothPlastic"); pair("ToyCube", [36,2.5,12], [5,5,5], PUR, "SmoothPlastic", yaw=20); pair("ToyCube", [38,2.5,-24], [5,5,5], ORG, "SmoothPlastic", yaw=-15)
    lamp(82, 30, color=(1,.95,.8), pole=(.9,.3,.3)); lamp(30, 52, color=(1,.95,.8), pole=(.3,.5,.9))
    # 색연필 울타리
    fence(17, TOYS, "SmoothPlastic", 8, 3, 3)
    for x, z, c in ((60,HZ+30,GRN),(-20,HZ+34,[.36,.66,.36])): pair("GiantTree", [x,20,z], [10,44,10], [.5,.35,.22], "Wood"); pair("GiantLeaves", [x,52,z], [44,30,36], c, "Grass", CanQuery=False)

# ================================================================== 사막 신전
SAND, LIME, CLAY, GOLD = [.87,.74,.50], [.82,.70,.50], [.68,.46,.30], [.92,.72,.25]

def column(x, z, y0=0, h=11, both=True, r=2.2):
    f = pair if both else part
    f("ColumnBase", [x,y0+.5,z], [r*1.5,1,r*1.5], LIME, "Sandstone")
    f("Column", [x,y0+h/2,z], [r,h,r], LIME, "Sandstone")
    f("ColumnTop", [x,y0+h-.5,z], [r*1.5,1,r*1.5], CLAY, "Sandstone")

def palm(x, z, h=13):
    pair("PalmTrunk", [x,h/2,z], [1.4,h,1.4], [.50,.36,.22], "Wood")
    for i in range(3): pair("PalmLeaf", [x,h+.3+i*.25,z], [12,.4,2.6], [.32,.58,.26], "Grass", yaw=i*60, CanCollide=False, CanQuery=False)

def desert():
    ground(SAND, "Sand", [.85,.70,.45], "Sand")
    # 가운데 계단 피라미드. 아래로는 굴이 뚫려 있고 꼭대기에는 제단
    for hx, hz, y0, y1 in ((24,20,0,4),(18,15,4,8),(12,10,8,9)):
        box("Pyramid", 4, hx, y0, y1, -hz, hz, LIME, "Sandstone")
    box("Pyramid", -12, 12, 9, TOP, -10, 10, LIME, "Sandstone", both=False)
    stairs("x", 30, -1, -5, 5, color=CLAY, mat="Sandstone")
    stairs("z", 28, -1, 5, 11, color=CLAY, mat="Sandstone")
    for x in (-9.5,9.5):
        for z in (-8,8): column(x, z, TOP, 10, both=False, r=2)
    part("ShrineRoof", [0,TOP+10.8,0], [25,1.6,21], CLAY, "Sandstone"); part("ShrineRoof", [0,TOP+12.6,0], [15,2,12], LIME, "Sandstone"); part("ShrineGold", [0,TOP+14.8,0], [5,2.4,5], GOLD, "Metal", yaw=45)
    part("Altar", [0,TOP+1.6,0], [5,3.2,4], CLAY, "Sandstone")
    part("AltarFlame", [0,TOP+3.6,0], [1.6,.8,1.6], [1,.6,.2], "Neon", **FLAT, children=[{"name":"Fire","className":"Fire","properties":{"Size":5,"Heat":8}},{"name":"Light","className":"PointLight","properties":{"Color":[1,.65,.3],"Range":30,"Brightness":1.5}}])
    # 양쪽 신전: 안쪽 계단으로 지붕 테라스에 올라갑니다
    kw = dict(color=LIME, name="TempleWall")
    wall("z", 52.75, -18, 18, 0, TOP, [(-13,-7.5,0,9),(-2.5,2.5,4,7.5),(7.5,13,0,9)], **kw)
    wall("z", 75.25, -18, 18, 0, TOP, [(8,14,0,9)], **kw)
    for z in (-17.25,17.25): wall("x", z, 53.5, 74.5, 0, TOP, [(61,67,0,9)], **kw)
    slab(53.5, 74.5, -16.5, 16.5, TOP-1, TOP, [(69.5,74.5,-13,5)], color=LIME, mat="Sandstone")
    stairs("z", -13, 1, 69.5, 74.5, color=CLAY, mat="Sandstone")
    m.crenel("z", 52.6, -18, 18, TOP, color=LIME); m.crenel("z", 75.4, -18, 18, TOP, color=LIME)
    for z in (-17.4,17.4): m.crenel("x", z, 53.2, 74.8, TOP, color=LIME)
    for z in (-15.5,-4.5,4.5,15.5): column(49, z, 0, TOP, r=2)
    box("PorchRoof", 47, 52, TOP-.2, TOP+.8, -18, 18, CLAY, "Sandstone")
    for z in (-9,9): column(63, z, 0, TOP-1, r=1.8)
    # 양옆 수로 다리: 계단으로 올라가 길게 이어진 높은 길
    box("Aqueduct", -50, 50, TOP-1.6, TOP, 46, 53, LIME, "Sandstone")
    stairs("x", 68, -1, 46, 53, color=CLAY, mat="Sandstone")
    stairs("x", -68, 1, 46, 53, color=CLAY, mat="Sandstone")
    m.crenel("x", 46.5, -50, 50, TOP, color=LIME); m.crenel("x", 52.5, -50, 50, TOP, color=LIME)
    for x in range(-46,47,23):
        pair("Pier", [x,(TOP-1.6)/2,49.5], [5,TOP-1.6,6.4], LIME, "Sandstone")
    # 오벨리스크, 오아시스
    for h, w in ((3,6),(20,3.4)): pair("Obelisk", [37,h/2,27], [w,h,w], CLAY, "Sandstone")
    pair("ObeliskTip", [37,21,27], [2.2,2.4,2.2], GOLD, "Metal", yaw=45)
    pair("OasisRim", [38,.35,-30], [22,.7,16], [.74,.60,.38], "Sandstone"); pair("OasisWater", [38,.75,-30], [19,.15,13], [.25,.65,.72], "Glass", Transparency=.25, **FLAT)
    palm(29, -37); palm(47, -23, 11); palm(82, 34, 14); palm(82, -34, 12); palm(12, 38, 12)
    pair("FallenColumn", [18,1.3,-33], [13,2.6,2.6], LIME, "Sandstone", yaw=25)
    for x, z in ((52.0,22),(30.5,8),(-30.5,8)):
        pair("Brazier", [x,2,z], [1.6,4,1.6], CLAY, "Sandstone", children=[{"name":"Fire","className":"Fire","properties":{"Size":4,"Heat":7}},{"name":"Light","className":"PointLight","properties":{"Color":[1,.65,.3],"Range":22,"Brightness":1.2}}])
    fence(22, [LIME,[.78,.65,.45]], "Sandstone", 8, 3, 2)
    for k in range(7):
        x = -100+k*33; h = rng.uniform(16,30)
        pair("Dune", [x,h/2-6,HZ+30], [44,h,34], [.86,.71,.46], "Sand", yaw=rng.uniform(-25,25), CanQuery=False)

for name, build in (("Snow",snow),("Playground",playground),("Desert",desert)):
    build(); barriers(); spawns(); m.save(name)
