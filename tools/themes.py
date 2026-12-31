"""설산, 오아시스 협곡, 주차타워, 물놀이 놀이터. make_map.py가 함께 실행합니다.
모두 180도 회전 대칭이라 두 팀의 조건이 같습니다. 산과 강은 높이표(src/server/ground/*.json)로 저장하고,
게임에서 Arenas.luau가 진짜 지형과 물로 바꿉니다."""
import json, math, os, random
import make_map as m
from make_map import part, pair, box, wall, slab, stairs, TOP
m.parts.clear()
rng = random.Random(7)
FLAT = dict(CanCollide=False, CanQuery=False)
GROUND_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "src", "server", "ground")

# ------------------------------------------------------------------ 지형 도우미
CELL = 4
class Land:
    """4칸 간격의 높이표. 모든 모양은 반대편에도 똑같이 적용됩니다"""
    def __init__(self, half_x, half_z, base, mat, sides=(1,-1)):
        self.sides = sides      # (1,)이면 반대편에 똑같이 만들지 않습니다
        self.nx, self.nz = half_x*2//CELL, half_z*2//CELL
        self.hx, self.hz = half_x, half_z
        self.h = [[base(*self.at(i,j)) for j in range(self.nz)] for i in range(self.nx)]
        self.mat, self.water = mat, None
    def at(self, i, j): return -self.hx+CELL/2+i*CELL, -self.hz+CELL/2+j*CELL
    def each(self, fn):
        for i in range(self.nx):
            for j in range(self.nz):
                x, z = self.at(i, j); self.h[i][j] = fn(x, z, self.h[i][j])
    def path(self, points, width, blend=6):
        """(x, z, 높이) 점들을 잇는 길을 깎습니다"""
        dots = []
        for (x0,z0,y0),(x1,z1,y1) in zip(points, points[1:]):
            n = max(1, int(math.hypot(x1-x0, z1-z0)))
            dots += [(x0+(x1-x0)*k/n, z0+(z1-z0)*k/n, y0+(y1-y0)*k/n) for k in range(n+1)]
        def fn(x, z, h):
            best = min((math.hypot(s*px-x, s*pz-z), py) for s in self.sides for px,pz,py in dots)
            t = min(1, max(0, (best[0]-width)/blend))
            return best[1]*(1-t)+h*t
        self.each(fn)
    def pad(self, x0, x1, z0, z1, y, blend=8):
        """건물이나 시작점을 놓을 평평한 자리"""
        def fn(x, z, h):
            d = min(math.hypot(max(x0-s*x,0,s*x-x1), max(z0-s*z,0,s*z-z1)) for s in self.sides)
            t = min(1, max(0, (d-2)/blend))
            return y*(1-t)+h*t
        self.each(fn)
    def y(self, x, z):
        u = min(self.nx-1.001, max(0, (x+self.hx-CELL/2)/CELL)); v = min(self.nz-1.001, max(0, (z+self.hz-CELL/2)/CELL))
        i, j = int(u), int(v); a, b = u-i, v-j; h = self.h
        return (h[i][j]*(1-a)+h[i+1][j]*a)*(1-b)+(h[i][j+1]*(1-a)+h[i+1][j+1]*a)*b
    def save(self, name):
        names, mats, heights = [], [], []
        for i in range(self.nx):
            for j in range(self.nz):
                x, z = self.at(i, j); h = self.h[i][j]
                steep = max(abs(h-self.h[min(self.nx-1,max(0,i+a))][min(self.nz-1,max(0,j+b))]) for a,b in ((1,0),(-1,0),(0,1),(0,-1)))/CELL
                n = self.mat(x, z, h, steep)
                if n not in names: names.append(n)
                mats.append(names.index(n)+1); heights.append(round(h, 1))
        write(name, {"nx":self.nx, "nz":self.nz, "water":self.water, "materials":names, "mats":mats, "heights":heights})

def write(name, data):
    os.makedirs(GROUND_DIR, exist_ok=True)
    json.dump(data, open(os.path.join(GROUND_DIR, name+".json"), "w"), separators=(",",":"))

def smooth(t): t = min(1, max(0, t)); return t*t*(3-2*t)

def edges(hx, hz, top=130):
    """놀이 구역 밖으로 나가지 못하게 하는 투명한 벽"""
    for s in (1,-1):
        part("Barrier", [s*(hx+.5),top/2-15,0], [1,top+30,hz*2+2], [1,1,1], Transparency=1, CastShadow=False)
        part("Barrier", [0,top/2-15,s*(hz+.5)], [hx*2+2,top+30,1], [1,1,1], Transparency=1, CastShadow=False)

def spawns(x, z, y=0):
    """1팀은 (-x,-z), 2팀은 (x,z)에서 가운데를 보고 시작합니다"""
    for n, s in (("Spawn1",-1),("Spawn2",1)):
        yaw = math.degrees(math.atan2(s*x, s*z))
        part(n, [s*x,y+.05,s*z], [7,.1,8], [.72,.2,.18] if s<0 else [.18,.35,.72], "Neon", yaw=yaw, CanCollide=False, CanQuery=False, Transparency=.4)

def flight(axis, start, d, side0, side1, base, color, mat, n=12, run=1.5):
    """어느 높이에서든 시작할 수 있는 계단"""
    for i in range(n):
        a, b = sorted((start+d*i*run, start+d*(i+1)*run)); y0, y1 = base+max(0,i-1), base+i+1
        if axis == "x": box("Stair", a, b, y0, y1, side0, side1, color, mat)
        else: box("Stair", side0, side1, y0, y1, a, b, color, mat)

def bridge(a, b, width, sag, n, color, rope, put_part):
    """두 점 (x, 높이, z)을 잇는 출렁다리. 가운데를 지나면 스스로 대칭이므로 put_part에 part를 씁니다"""
    pts = [[a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t-sag*4*t*(1-t), a[2]+(b[2]-a[2])*t] for t in [k/n for k in range(n+1)]]
    yaw = math.atan2(b[0]-a[0], b[2]-a[2]); r = [math.cos(yaw), 0, -math.sin(yaw)]
    for p, q in zip(pts, pts[1:]):
        L = math.dist(p, q); mid = [(p[i]+q[i])/2 for i in range(3)]; f = [(q[i]-p[i])/L for i in range(3)]
        u = [f[1]*r[2]-f[2]*r[1], f[2]*r[0]-f[0]*r[2], f[0]*r[1]-f[1]*r[0]]
        rot = [round(v,6) for v in (r[0],u[0],f[0], r[1],u[1],f[1], r[2],u[2],f[2])]
        def put(name, off, up, size, col, mat): put_part(name, [mid[i]+r[i]*off+u[i]*up for i in range(3)], size, col, mat, rot=rot)
        put("BridgePlank", 0, -.6, [width,1.2,L+.1], color, "WoodPlanks")
        for o in (width/2, -width/2):
            put("BridgeRope", o, 3.2, [.3,.3,L+.1], rope, "Fabric"); put("BridgePost", o, 1.5, [.35,3.4,.35], rope, "Wood")

def lamp(x, z, h=9, color=(1,.8,.5), pole=(.2,.2,.23), both=True):
    f = pair if both else part
    f("LampPost", [x,h/2,z], [.6,h,.6], list(pole), "Metal")
    f("Lamp", [x,h+.6,z], [1.5,1.5,1.5], list(color), "Neon", children=[{"name":"Light","className":"PointLight","properties":{"Color":list(color),"Range":26,"Brightness":1.3}}])

def rail(axis, at, a0, a1, y, color, mat="Wood", skip=(), h=1.7):
    wall(axis, at, a0, a1, y, y+h, [(s0,s1,y,y+h) for s0,s1 in skip], thick=.6, color=color, name="Rail")

# ================================================================== 설산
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
    """설산: 출렁다리로 이어진 두 봉우리와 얼어붙은 골짜기 호수"""
    HX, HZ, PX, PZ, TOPY = 88, 88, 46, -40, 40
    def base(x, z):
        h = 2.2+1.4*math.cos(x*.07+z*.05)+1.1*math.cos(x*.03-z*.09)
        for s in (1,-1):
            d = math.hypot(x-s*PX, z-s*PZ); h = max(h, TOPY*smooth(1-(d-13)/42))
            h += 9*smooth(1-math.hypot(x-s*36, z-s*31)/15)          # 시작점 앞을 가리는 눈 언덕
        out = max(abs(x)-HX, abs(z)-HZ, 0)
        return h+smooth(out/34)*(46+12*math.cos(x*.06+z*.04)+8*math.cos(x*.11-z*.08))
    def mat(x, z, h, steep):
        if math.hypot(x, z) < 21 and h < .5: return "Ice"
        return "Rock" if steep > 1.15 else ("Glacier" if steep > .95 else "Snow")
    land = Land(132, 132, base, mat)
    # 봉우리를 한 바퀴 돌아 올라가는 길. 눈썰매장 자리는 비웁니다
    a0 = math.radians(90)
    land.path([(PX+(42-28*t)*math.cos(a0+math.radians(28+304*t)), PZ+(42-28*t)*math.sin(a0+math.radians(28+304*t)), 2+38*t) for t in [k/40 for k in range(41)]], 4)
    land.pad(PX-11, PX+11, PZ-11, PZ+11, TOPY, 4)
    land.each(lambda x, z, h: min([h]+[40-(s*z+27)*.655-3 for s in (1,-1) if abs(s*x-PX) < 6 and -27 < s*z < 31]))
    land.each(lambda x, z, h: h+(0-h)*smooth((26-math.hypot(x, z))/6))
    land.pad(62, 80, 58, 78, 2); land.pad(12, 42, 48, 74, -.6)
    land.save("Snow")
    slide("z", -27, 31, PX, ICE, 9, TOPY+.2, 2.2)                    # 봉우리에서 내려오는 눈썰매장
    bridge((PX-9,TOPY,PZ+8), (-PX+9,TOPY,-PZ-8), 6, 7, 28, PLANK, LOG, part)
    house(14, 40, 50, 72, [.55,.36,.24], west=[60], low=[30], east=[64]); pair("HouseFloor", [27,-.4,61], [25,1,21], PLANK, "WoodPlanks")
    # 봉우리 위 작은 산장
    for dx, dz, w, d in ((6,-9,10,1),(10.5,-5,1,9)): pair("Shelter", [PX+dx,TOPY+4,PZ+dz], [w,9,d], LOG, "Wood")
    pair("ShelterRoof", [PX+6,TOPY+9,PZ-4.5], [12,1.2,11], SNOW, "Snow")
    pair("Flag", [PX-9,TOPY+7,PZ-9], [.5,16,.5], [.2,.2,.23], "Metal"); pair("FlagCloth", [PX-6.6,TOPY+13,PZ-9], [4.6,3,.2], [.85,.2,.2], "Fabric", **FLAT)
    # 호수 위 얼음 바위와 낚시 오두막
    for x, z, w, h, y in ((9,-9,6,7,20),(-3,-13,4,4.5,50),(15,5,4,5,-15)): pair("IceRock", [x,h/2-.5,z], [w,h,w*.8], ICE, "Ice", yaw=y)
    pair("FishingHut", [-4,3.5,17], [7,7,1], [.7,.3,.25], "WoodPlanks"); pair("FishingHut", [-7,3.5,20], [1,7,6], [.7,.3,.25], "WoodPlanks"); pair("FishingHutRoof", [-4,7.4,20], [9,.8,9], SNOW, "Snow")
    spots = 0
    while spots < 17:
        x, z = rng.uniform(-84,84), rng.uniform(-84,84); d = math.hypot(x-PX, z-PZ)
        if math.hypot(x,z) < 32 or abs(x-PX) < 9 and z < 40 or 8 < x < 46 and 44 < z < 78 or math.hypot(x-71,z-68) < 18 or math.hypot(x+71,z+68) < 18 or -46 < x < -8 and -78 < z < -44: continue
        # 길을 막지 않는 가파른 곳에만
        g = abs(land.y(x+3,z)-land.y(x-3,z))+abs(land.y(x,z+3)-land.y(x,z-3))
        if min(d, math.hypot(x+PX, z+PZ)) < 48 and g < 5: continue
        if min(d, math.hypot(x+PX, z+PZ)) < 16 or abs(x*32+z*37)/48.9 < 10: continue   # 봉우리 위와 출렁다리 아래는 비웁니다
        tree(x, land.y(x,z)-1, z, rng.uniform(.8,1.3)); spots += 1
    lamp(60, 50); edges(HX, HZ); spawns(71, 68, 2)

def tree(x, y, z, s):
    before = len(m.parts); pine(x, z, s)
    for p in m.parts[before:]: p["properties"]["CFrame"][1] += y

# ================================================================== 놀이 기구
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
    """물놀이 놀이터: 가운데는 수영장, 양쪽 구석의 높은 미끄럼틀 탑에서 물로 뛰어듭니다"""
    HX, HZ, PX, PZ = 84, 68, 32, 24
    part("Ground", [0,-11,0], [330,4,300], [.93,.84,.62], "Sand")
    tile = [.96,.80,.55]
    box("Floor", PX, HX+60, -9, 0, -HZ-50, HZ+50, tile, "SmoothPlastic"); box("Floor", -PX, PX, -9, 0, PZ, HZ+50, [.55,.80,.92], "SmoothPlastic")
    part("PoolFloor", [0,-8.5,0], [PX*2,1,PZ*2], [.35,.72,.86], "SmoothPlastic")
    for k in range(-3,4): part("PoolLine", [k*9,-7.95,0], [1,.1,40], [.15,.40,.70], "SmoothPlastic", **FLAT)
    write("Playground", {"pools":[[-PX,PX,-8,-1,-PZ,PZ]]})
    # 물에서 나오는 계단
    for k in range(4): box("PoolStep", PX-8+k*2, PX-6+k*2, -8, -4+k, 10, 20, [.80,.92,.96], "SmoothPlastic")
    # 거대한 고무 오리
    part("DuckBody", [0,3,0], [20,9,13], YEL, "SmoothPlastic"); part("DuckBody", [0,-1,0], [15,3,9], YEL, "SmoothPlastic")
    for s in (1,-1):
        part("DuckHead", [s*6,11,0], [8,8,8], YEL, "SmoothPlastic"); part("DuckBeak", [s*11.4,10,0], [3.4,1.6,5], ORG, "SmoothPlastic")
        for z in (-3,3): part("DuckEye", [s*9.7,12.4,z], [.8,1.6,1.6], [.08,.08,.1], "SmoothPlastic", **FLAT)
    for x, z, w, c in ((18,-12,7,RED),(21,3,6,GRN),(-15,-17,6,PUR)): pair("Float", [x,-.8,z], [w,1.6,w], c, "SmoothPlastic", yaw=20); pair("FloatDot", [x,.05,z], [w*.5,.12,w*.5], [1,1,1], "SmoothPlastic", yaw=20, **FLAT)
    # 미끄럼틀 탑 (3층, 높이 36)
    X0, X1, Z0, Z1 = 52, 76, -40, -12
    slab(X0, X1, Z0, Z1, 11, 12, [(70,75,-34,-16)], color=YEL, mat="SmoothPlastic")
    slab(X0, X1, Z0, Z1, 23, 24, [(64,69,-34,-16)], color=GRN, mat="SmoothPlastic")
    slab(X0, X1, Z0, Z1, 35, 36, [(70,75,-34,-16)], color=PUR, mat="SmoothPlastic")
    flight("z", -34, 1, 70, 75, 0, BLU, "SmoothPlastic"); flight("z", -16, -1, 64, 69, 12, RED, "SmoothPlastic"); flight("z", -34, 1, 70, 75, 24, BLU, "SmoothPlastic")
    for x in (X0+1,X1-1):
        for z in (Z0+1,Z1-1): pair("TowerPost", [x,23,z], [2,46,2], RED, "SmoothPlastic")
    pair("TowerRoof", [64,47,-26], [28,2,32], ORG, "SmoothPlastic"); pair("TowerRoof", [64,50,-26], [16,4,18], YEL, "SmoothPlastic")
    for y, c, gaps in ((12,BLU,[(-18,-13)]),(24,RED,[(-34,-26)]),(36,GRN,[(-25,-17)])):
        rail("z", X0+.4, Z0, Z1, y, c, "SmoothPlastic", gaps, 3); rail("z", X1-.4, Z0, Z1, y, c, "SmoothPlastic", h=3)
        for z in (Z0+.4,Z1-.4): rail("x", z, X0, X1, y, c, "SmoothPlastic", h=3)
    slide("x", 52, 10, -21, BLU, 6, 36, 1.5); slide("x", 52, 25, -30, PUR, 6, 24, .8)
    box("DivingBoard", 28, 52, 11.2, 12, -18, -13, [.95,.95,.98], "SmoothPlastic")          # 다이빙대
    for x in (32.6,40): pair("DivingPost", [x,5.6,-15.5], [1,11.2,1], BLU, "SmoothPlastic")
    # 시소 (실제로 움직입니다. Arenas.luau에서 축을 답니다)
    pair("SeesawBase", [40,1.3,46], [4.6,2.6,1.6], RED, "SmoothPlastic"); pair("SeesawPlank", [40,3.2,46], [4,.8,24], YEL, "SmoothPlastic")
    # 기어 들어가는 터널 미로. 지붕 위로도 다닐 수 있습니다
    for x0, x1, z0, z1, c in ((-26,2,34,36,GRN),(-26,-24,36,58,GRN),(-26,2,58,60,GRN),(0,2,36,42,GRN),(0,2,50,58,GRN),(-16,-14,36,50,ORG),(-8,-6,44,58,ORG)): box("Maze", x0, x1, 0, 8, z0, z1, c, "SmoothPlastic")
    slab(-26, 2, 34, 60, 8, 9, [(-13,-9,37,42),(-22,-17,52,57)], color=PUR, mat="SmoothPlastic")
    for k, (h, c) in enumerate(((3,RED),(6,YEL))): box("ToyCube", 7-k*4.6, 11.6-k*4.6, 0, h, 50, 56, c, "SmoothPlastic")
    # 모래성과 양동이, 파라솔
    pair("SandCastle", [58,2.5,8], [9,5,9], [.88,.75,.50], "Sand"); pair("SandCastleTop", [58,6.5,8], [5,3,5], [.88,.75,.50], "Sand")
    pair("Bucket", [44,4,-2], [6,8,6], RED, "SmoothPlastic", yaw=15)
    for x, z, c in ((18,-36,RED),(38,30,BLU),(-6,-36,GRN)):
        pair("ParasolPole", [x,5,z], [.6,10,.6], [1,1,1], "SmoothPlastic"); pair("Parasol", [x,10.2,z], [10,.8,10], c, "Fabric"); pair("ParasolTop", [x,10.9,z], [6,.8,6], [1,1,1], "Fabric"); pair("Sunbed", [x+3,.9,z], [3,1.2,7], [1,1,1], "Fabric")
    # 낮은 울타리 너머로 바다가 보입니다
    for k in range(21):
        c = TOYS[k%6]; pair("Fence", [-80+k*8,2.5,HZ+1], [7,5,1], c, "SmoothPlastic")
    for k in range(17): pair("Fence", [HX+1,2.5,-64+k*8], [1,5,7], TOYS[k%6], "SmoothPlastic")
    pair("Sea", [0,-8,HZ+110], [420,2,120], [.20,.60,.82], "Glass", **FLAT)
    for x, h in ((-60,14),(-20,17),(30,13),(66,16)): palm(x, HZ+14, h)
    edges(HX, HZ, 110); spawns(70, 46)

# ================================================================== 오아시스 협곡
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
    """오아시스 협곡: 굽이치는 강이 맵을 둘로 나누고, 높이가 다른 절벽을 다리로 건넙니다"""
    HX, HZ, WATER = 100, 64, -2
    river = lambda z: 22*math.sin(max(-64,min(64,z))*.044)
    def mesa(x, z, cx, cz, hx, hz):
        wob = 3*math.cos(x*.35+z*.2)+2*math.cos(z*.4-x*.15)
        return smooth((3-max(abs(x-cx)-hx, abs(z-cz)-hz)-wob*.5)/6)
    def base(x, z):
        h = 2.5+1.6*math.cos(x*.06+z*.04)+1.2*math.cos(x*.1-z*.07)
        for s in (1,-1):
            X, Z = s*x, s*z
            h = max(h, 26*mesa(X,Z,56,-38,20,14), 13*mesa(X,Z,44,42,13,11), 19*mesa(X,Z,66,3,7,8))
        d = abs(x-river(z)); t = smooth((d-9)/11); h = h*t+(-10)*(1-t)
        out = max(abs(x)-HX, abs(z)-HZ, 0)
        return h+smooth(out/14)*(40+9*math.cos(x*.08+z*.05)+7*math.cos(x*.17-z*.1)+(10-min(h,10)))
    def mat(x, z, h, steep):
        d = abs(x-river(z))
        if h < WATER-1: return "Mud"
        if d < 23 and h < 3 and abs(z) < HZ: return "Grass"
        return "Sandstone" if steep > .9 or h > 24 else "Sand"
    land = Land(144, 108, base, mat); land.water = WATER
    land.path([(92,-14,2),(90,-42,14),(76,-46,23),(62,-40,26)], 4)       # 높은 절벽으로 오르는 길
    land.path([(82,46,2),(62,44,11),(48,42,13)], 4)                      # 낮은 절벽으로 오르는 길
    land.pad(82, 98, 2, 18, 2)
    land.save("Desert")
    bridge((38,26,-37), (-35,13,-41), 6, 5, 20, [.50,.34,.20], [.62,.50,.32], pair)   # 높은 절벽에서 건너편 낮은 절벽으로
    box("StoneBridge", -17, 17, .8, 2, -4, 4, CLAY, "Sandstone", both=False)
    for x in (-15,-5,5,15): box("BridgeRail", x-1, x+1, 2, 5, 3.2, 4.4, LIME, "Sandstone")
    for x in (-7,7): part("BridgePier", [x,-4.5,0], [3,10,6], LIME, "Sandstone")
    # 강이 쏟아져 나오는 폭포
    fx = river(64)
    pair("Waterfall", [fx,19,63.4], [17,44,1], [.62,.86,.95], "Glass", Transparency=.35, **FLAT)
    pair("WaterfallFoam", [fx,-1.4,61], [18,1.5,5], [.95,.98,1], "Neon", Transparency=.45, **FLAT, children=[
        {"name":"Mist","className":"ParticleEmitter","properties":{"Texture":"rbxasset://textures/particles/smoke_main.dds","Rate":18,"Lifetime":{"NumberRange":[1.5,2.5]},"Speed":{"NumberRange":[2,5]},"SpreadAngle":[40,40]}}])
    # 강에 떠 있는 배와 물에 잠긴 신전 기둥
    bx = river(31)
    pair("BoatHull", [bx,-1.6,31], [7,2.4,16], [.46,.30,.18], "WoodPlanks", yaw=12); pair("BoatSide", [bx+3.4,.6,31.7], [.6,2.4,15], [.40,.26,.15], "Wood", yaw=12); pair("BoatSide", [bx-3.4,.6,30.3], [.6,2.4,15], [.40,.26,.15], "Wood", yaw=12)
    pair("BoatMast", [bx,7,31], [.7,16,.7], [.40,.26,.15], "Wood"); pair("BoatSail", [bx,9,31.2], [9,8,.25], [.93,.88,.76], "Fabric", yaw=12)
    for x, z, h in ((26,14,9),(33,19,13),(26,25,6),(19,-22,10),(27,-15,13)): column(x, z, land.y(x,z)-1.5, h)
    pair("FallenColumn", [35,land.y(35,12)+.8,12], [12,2.6,2.6], LIME, "Sandstone", yaw=30)
    pair("RuinLintel", [30,land.y(26,14)+7,16.5], [11,1.6,2.6], CLAY, "Sandstone", yaw=-35)
    # 상인 천막
    for x, z, col in ((80,-26,[.78,.28,.22]),(72,24,[.24,.46,.66])):
        y = land.y(x, z)
        for dx in (-5,5):
            for dz in (-4,4): pair("TentPole", [x+dx,y+3,z+dz], [.5,9,.5], [.50,.34,.20], "Wood")
        pair("TentRoof", [x,y+7.6,z], [12,.5,10], col, "Fabric"); pair("TentBox", [x-2,y+1.2,z+2], [4,3.4,3], [.50,.34,.20], "WoodPlanks"); pair("TentRug", [x,y+.2,z], [8,.6,6], col, "Fabric")
    for z in (-56,-47,-30,-24,12,20,42,50,56):
        for s in (1,-1):
            x = river(z)+s*rng.uniform(17,20)
            if abs(x) > 28 and abs(z) > 30 and land.y(x,z) > 6: continue
            y = land.y(x, z); before = len(m.parts); palm(x, z, rng.uniform(10,15))
            for p in m.parts[before:]: p["properties"]["CFrame"][1] += y-1
    pair("Obelisk", [56,35,-46], [3.4,20,3.4], CLAY, "Sandstone"); pair("ObeliskTip", [56,45.6,-46], [2.4,2.4,2.4], GOLD, "Metal", yaw=45)
    for x, z in ((44,-28),(66,-30)): pair("CliffRuin", [x,28,z], [7,5,2], LIME, "Sandstone")
    for x, z in ((36,36),(50,34)): pair("CliffRuin", [x,15,z], [5,5,2], LIME, "Sandstone")
    edges(HX, HZ); spawns(90, 10, 2)

# ================================================================== 주차타워
ROAD, CONC, LINE = [.22,.23,.26], [.62,.62,.64], [.95,.95,.92]
CARS = [[.80,.16,.16],[.16,.36,.72],[.95,.95,.95],[.12,.12,.14],[.93,.72,.14],[.20,.55,.40],[.60,.62,.66]]

def car(x, y, z, yaw, color, both=True):
    a = math.radians(yaw); c, s = math.cos(a), math.sin(a)
    def put(name, dx, dy, dz, size, col, mat, **k):
        pair(name, [x+dx*c+dz*s, y+dy, z-dx*s+dz*c], size, col, mat, yaw=yaw, **k)
    put("CarBody", 0, 1.9, 0, [11,2,5], color, "SmoothPlastic"); put("CarCabin", -.6, 3.7, 0, [5.8,1.8,4.4], [.12,.15,.20], "Glass"); put("CarRoof", -.6, 4.7, 0, [5,.3,4.2], color, "SmoothPlastic")
    for dx in (-3.4,3.4): put("CarWheel", dx, .9, 0, [1.9,1.8,5.3], [.08,.08,.09], "Slate")
    for dz in (-1.6,1.6): put("CarLight", 5.55, 2.1, dz, [.15,.6,1], [1,.95,.75], "Neon", **FLAT); put("CarLight", -5.55, 2.1, dz, [.15,.6,1], [.9,.12,.12], "Neon", **FLAT)

def parking():
    """주차타워: 3층짜리 건물 한 채와 옥상. 차 오르막, 바람 승강기, 옆 건물로 가는 구름다리"""
    HX, HZ, BX, BZ, F, LEVELS = 78, 60, 44, 28, 12, 3
    accents = [[.90,.30,.25],[.95,.62,.18],[.35,.70,.38],[.22,.55,.88],[.60,.40,.85],[.92,.40,.62]]
    part("Ground", [0,-3.1,0], [330,4,290], [.30,.31,.34], "Concrete"); part("Floor", [0,-.5,0], [HX*2,1,HZ*2], ROAD, "Asphalt")
    box("Sidewalk", -BX-5, BX+5, 0, .3, -BZ-5, BZ+5, CONC, "Concrete", both=False)
    lane = lambda n: (20,27) if n%2 == 0 else (11,18)
    for n in range(1, LEVELS+1):
        y = n*F; a, b = lane(n-1)
        holes = [(-18,18,a,b), (-18,18,-b,-a), (-4,4,-4,4)]
        slab(-BX, BX, -BZ, BZ, y-1, y, holes, both=False, color=CONC, mat="Concrete")
        box("FloorStripe", -BX-.2, BX+.2, y-1.1, y+.1, BZ, BZ+.4, accents[n], "SmoothPlastic")
        box("FloorStripe", BX, BX+.4, y-1.1, y+.1, -BZ, BZ, accents[n], "SmoothPlastic")
    n12 = math.hypot(36, F); c, s = 36/n12, F/n12
    for n in range(LEVELS):
        y = n*F; a, b = lane(n); col = accents[n]
        # 차 오르막
        pair("Ramp", [s*.5, y+F/2-c*.5, (a+b)/2], [n12,1,b-a], [.50,.50,.53], "Concrete", rot=[c,-s,0, s,c,0, 0,0,1])
        # 허리 높이 난간. 위로는 트여 있어 밖을 쏠 수 있습니다
        if n > 0:
            gap = [(-26,-20,y,y+3)] if n == 2 else []
            wall("x", BZ-.4, -BX, BX, y, y+3, thick=.8, color=CONC, name="Parapet"); wall("z", BX-.4, -BZ, BZ, y, y+3, gap, thick=.8, color=CONC, name="Parapet")
        else:
            wall("x", BZ-.75, 28, BX, 0, F-1, color=[.45,.32,.30], name="ShopWall"); wall("x", BZ-.75, -BX, -30, 0, F-1, color=[.30,.38,.45], name="ShopWall")
            wall("z", BX-.75, 6, BZ, 0, F-1, [(12,18,0,8)], color=[.45,.32,.30], name="ShopWall")
        for x, z in ((23,27),(43,27),(43,9),(23,9),(-23,27),(-23,9)): pair("Pillar", [x,y+(F-1)/2,z], [1.8,F-1,1.8], CONC, "Concrete"); pair("PillarBand", [x,y+3,z], [2,1.6,2], col, "SmoothPlastic")
        for x in (-10.5,10.5): pair("CeilingLight", [x*2.6,y+F-1.3,14], [6,.3,1], [1,.98,.9], "Neon", **FLAT, children=[{"name":"Light","className":"PointLight","properties":{"Color":[1,.96,.85],"Range":26,"Brightness":1}}] if x > 0 else None)
        # 주차선과 차
        spots = [(33,18,90),(33,2,90),(-33,18,90),(31,-19,90),(12,2,0),(-32,3,90)]
        for k, (x, z, yaw) in enumerate(spots):
            if (k*2+n*3)%5 < 3: car(x+rng.uniform(-1,1), y, z, yaw+rng.choice((0,180)), CARS[(k+n*2)%7])
        for x in (27,39): pair("ParkingLine", [x,y+.03,18], [.4,.06,11], LINE, "SmoothPlastic", **FLAT)
    # 바람 승강기: 안에 들어가면 위로 떠오릅니다 (Main.client)
    for z in (-4.6,4.6): part("LiftWall", [0,F*LEVELS/2+1.5,z], [9.2,F*LEVELS+3,1.2], [.25,.45,.62], "Glass", Transparency=.25)
    part("Lift", [0,F*LEVELS/2+2,0], [8,F*LEVELS+4,8], [.6,.9,1], "ForceField", Transparency=.75, CastShadow=False, **FLAT)
    part("LiftFan", [0,.35,0], [8,.3,8], [.5,.9,1], "Neon", CanQuery=False)
    # 옥상
    top = F*LEVELS
    wall("x", BZ-.4, -BX, BX, top, top+3.2, thick=.8, color=CONC, name="Parapet"); wall("z", BX-.4, -BZ, BZ, top, top+3.2, thick=.8, color=CONC, name="Parapet")
    pair("Helipad", [30,top+.1,0], [20,.2,20], [.28,.42,.34], "Concrete"); pair("HelipadLine", [30,top+.25,0], [2,.1,10], LINE, "SmoothPlastic", **FLAT)
    for dx in (-3.5,3.5): pair("HelipadLine", [30+dx,top+.25,0], [1.6,.1,11], LINE, "SmoothPlastic", **FLAT)
    pair("Vent", [-28,top+2.5,-12], [8,5,6], [.70,.72,.75], "Metal"); pair("Vent", [12,top+2,-14], [5,4,5], [.70,.72,.75], "Metal"); car(-34, top, 14, 90, CARS[4])
    pair("SignPole", [38,top+7,25], [1,14,1], [.3,.3,.33], "Metal"); pair("SignBoard", [38,top+17,25], [13,13,1.4], [.10,.35,.80], "SmoothPlastic")
    for dx, dy, w, h in ((-2.6,0,1.8,9),(.4,3.6,5,1.8),(.4,.2,5,1.8),(2.4,1.9,1.8,4)):
        for dz in (-.8,.8): pair("SignP", [38+dx*(1 if dz > 0 else -1),top+17+dy,25+dz], [w,h,.2], [1,1,1], "Neon", **FLAT)
    # 구름다리로 이어진 옆 건물 옥상 (2층 반 높이)
    box("Annex", 55, 76, 0, 24, -50, -14, [.52,.36,.32], "Brick"); box("AnnexTrim", 54.6, 76.4, 22.6, 24.05, -50.4, -13.6, CONC, "Concrete")
    box("SkyBridge", BX, 55, 23, 24, -26, -20, CONC, "Concrete")
    for z in (-26,-20): box("SkyBridgeRail", BX, 55, 24, 26.6, z-.3, z+.3, [.35,.60,.75], "Glass")
    for z in (-49.6,-14.4): wall("x", z, 55, 76, 24, 26.8, thick=.8, color=CONC, name="Parapet")
    wall("z", 55.4, -50, -14, 24, 26.8, [(-26,-20,24,26.8)], thick=.8, color=CONC, name="Parapet"); wall("z", 75.6, -50, -14, 24, 26.8, thick=.8, color=CONC, name="Parapet")
    pair("WaterTank", [68,30,-42], [8,9,8], [.45,.30,.20], "WoodPlanks"); pair("Billboard", [60,31,-15.5], [9,8,1], accents[3], "Neon")
    for y in (6,14):
        for z in (-44,-36,-28,-20): pair("Window", [54.9,y+1,z], [.3,5,4], [.95,.85,.55], "Neon", **FLAT)
    # 거리: 버스와 트럭, 횡단보도, 가로등
    pair("Bus", [6,4.6,-42], [22,7,6], [.20,.55,.40], "SmoothPlastic"); pair("BusWindow", [6,6,-42], [21,2.6,6.2], [.12,.15,.20], "Glass")
    for dx in (-7,7): pair("BusWheel", [6+dx,1.1,-42], [2.4,2.2,6.3], [.08,.08,.09], "Slate")
    car(-26, 0, -40, 0, CARS[0]); car(36, 0, -50, 180, CARS[2]); car(60, 0, 8, 90, CARS[1])
    for k in range(7): pair("Crosswalk", [-46+k*2.6,.03,-46], [1.4,.06,14], LINE, "SmoothPlastic", **FLAT)
    for x in range(-60,61,20): pair("RoadLine", [x,.02,-34.5], [9,.05,.5], [.95,.80,.25], "SmoothPlastic", **FLAT)
    lamp(-20, -35, 13); lamp(30, -35, 13); lamp(54, 34, 13)
    # 바깥 건물들
    for k in range(9):
        w, h = rng.uniform(26,34), rng.uniform(36,95); x = -132+k*33; col = rng.choice(([.44,.47,.53],[.55,.50,.46],[.36,.40,.47],[.60,.58,.56]))
        pair("City", [x,h/2,HZ+22], [w,h,34], col, "Concrete", CanQuery=False)
        for y in range(8, int(h)-4, 9): pair("CityWindow", [x,y,HZ+4.9], [w-6,3,.3], rng.choice(([.95,.85,.55],[.55,.70,.85],[.20,.24,.30])), "Neon" if rng.random() < .5 else "Glass", **FLAT)
    for k in range(4):
        h = rng.uniform(40,90); z = -45+k*30
        pair("City", [HX+18,h/2,z], [30,h,27], rng.choice(([.44,.47,.53],[.55,.50,.46])), "Concrete", CanQuery=False)
        for y in range(8, int(h)-4, 9): pair("CityWindow", [HX+2.9,y,z], [.3,3,21], rng.choice(([.95,.85,.55],[.55,.70,.85])), "Neon", **FLAT)
    edges(HX, HZ, 140); spawns(66, 46)

def build_all():
    for name, build in (("Snow",snow),("Desert",desert),("Parking",parking),("Playground",playground)):
        build(); m.save(name)
