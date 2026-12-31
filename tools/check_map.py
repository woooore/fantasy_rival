"""맵 검사: 대칭, 시작점 시야, 걸어서(또는 헤엄쳐) 갈 수 있는지. 실행: python tools/check_map.py [그림을 저장할 폴더]"""
import json, math, os, sys
from collections import deque
import numpy as np
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","src")
LOW=12   # 땅 아래로 몇 칸까지 볼지
# 월드 좌표 (x, 높이, z). 반대편도 함께 검사합니다
SPOTS={
 "Castle":{"성채 2층":(-64,12,-10),"망루 2층":(0,12,0),"성벽 위":(18,12,58),"다리":(0,12,36),"성벽 연결길":(68,12,36)},
 "Snow":{"봉우리":(46,40,-40),"출렁다리 가운데":(0,33,0),"호수":(0,0,8),"산장 2층":(30,12,64)},
 "Desert":{"높은 절벽":(56,26,-36),"낮은 절벽":(44,13,42),"출렁다리":(2,14,-39),"돌다리":(0,2,0),"강물":(13,-2,14)},
 "Parking":{"2층":(35,12,10),"3층":(35,24,10),"옥상":(20,36,8),"옆 건물 옥상":(62,24,-30),"구름다리":(50,24,-23)},
 "Playground":{"탑 1층":(58,12,-20),"탑 2층":(58,24,-20),"탑 꼭대기":(58,36,-20),"다이빙대":(40,12,-15),"수영장":(12,-1,-20),"터널 안":(-20,0,46)},
 "Village":{},   # 모험 마을: 아래에서 village.json의 자리를 모두 검사합니다
}
SKIP={"Ground","Floor","PoolFloor","Slide","SlideRail","SeesawPlank","Barrier","Lift"}
def load(name):
    P=json.load(open(os.path.join(ROOT,"map",name+".model.json")))["children"]
    g=os.path.join(ROOT,"server","ground",name+".json"); G=json.load(open(g)) if os.path.exists(g) else {}
    sp={p["name"]:p["properties"]["CFrame"] for p in P if p["name"].startswith("Spawn")}
    if name=="Castle": HX,HZ=92,64
    else:
        b=[p["properties"]["CFrame"] for p in P if p["name"]=="Barrier"]
        HX=round(max(c[0] for c in b)-.5); HZ=round(max(c[2] for c in b)-.5)
    NX,NY,NZ=HX*2,LOW+88,HZ*2
    solid=np.zeros((NX,NY,NZ),bool); color=np.zeros((NX,NY,NZ,3),np.uint8); shown=np.zeros((NX,NY,NZ),bool); swim=np.full((NX,NZ),-99)
    ground=np.zeros((NX,NZ))
    if "heights" in G:
        H=np.array(G["heights"]).reshape(G["nx"],G["nz"]); M=np.array(G["mats"]).reshape(G["nx"],G["nz"])
        col={"Snow":(235,242,250),"Rock":(120,120,128),"Glacier":(170,205,225),"Ice":(140,200,230),"Sand":(222,190,130),"Sandstone":(178,120,80),"Mud":(110,90,70),"Grass":(100,150,70),"LeafyGrass":(86,136,64),"Ground":(150,122,86),"Cobblestone":(150,146,142)}
        for x in range(NX):
            for z in range(NZ):
                u=(x+.5-HX+G["nx"]*2-2)/4; v=(z+.5-HZ+G["nz"]*2-2)/4; i,j=int(u),int(v); a,b=u-i,v-j
                h=(H[i,j]*(1-a)+H[i+1,j]*a)*(1-b)+(H[i,j+1]*(1-a)+H[i+1,j+1]*a)*b; ground[x,z]=h; k=min(NY,max(1,round(h)+LOW))
                solid[x,:k,z]=1; shown[x,max(0,k-6):k,z]=1; color[x,:k,z]=col[G["materials"][M[round(u),round(v)]-1]]
                if G["water"] is not None and h<G["water"]-1:
                    w=G["water"]+LOW; swim[x,z]=w; shown[x,w-1,z]=1; color[x,w-1,z]=(60,150,190)
    else:
        solid[:,:LOW,:]=1
        for x0,x1,y0,y1,z0,z1 in G.get("pools",[]):
            solid[x0+HX:x1+HX,y0+LOW:LOW,z0+HZ:z1+HZ]=0; swim[x0+HX:x1+HX,z0+HZ:z1+HZ]=y1+LOW; shown[x0+HX:x1+HX,y1+LOW-1,z0+HZ:z1+HZ]=1; color[x0+HX:x1+HX,y1+LOW-1,z0+HZ:z1+HZ]=(70,180,215)
    for p in P:
        q=p["properties"]
        if p["name"] in("Ground","Barrier","Lift","City","CityWindow","Sea") or q.get("Transparency",0)>=1: continue
        c=np.array(q["CFrame"][:3]); R=np.array(q["CFrame"][3:]).reshape(3,3); h=np.array(q["Size"])/2; ext=np.abs(R)@h
        lo=np.floor(c-ext+[HX,LOW,HZ]).astype(int); hi=np.ceil(c+ext+[HX,LOW,HZ]).astype(int); lo=np.maximum(lo,0); hi=np.minimum(hi,[NX,NY,NZ])
        if (hi<=lo).any(): continue
        g=np.stack(np.meshgrid(*[np.arange(lo[k],hi[k]) for k in range(3)],indexing="ij"),-1)+.5-np.array([HX,LOW,HZ])-c
        l=g@R; ok=(np.abs(l)<=h+1e-6).all(-1)
        if p["className"]=="WedgePart": ok&=l[...,1]/h[1]<=l[...,2]/h[2]+1e-6
        s=tuple(slice(lo[k],hi[k]) for k in range(3))
        color[s][ok]=[int(255*v) for v in q["Color"]]; shown[s]|=ok
        if q.get("CanCollide",True) and p["name"] not in SKIP: solid[s]|=ok
    return solid,shown,color,swim,ground,sp,(HX,HZ,NX,NY,NZ)
def check(name,out):
    solid,shown,color,swim,ground,sp,(HX,HZ,NX,NY,NZ)=load(name)
    bad=int((solid!=solid[::-1,:,::-1]).sum())
    def fits(x,y,z):
        if not(1<=x<NX-1 and 1<=z<NZ-1 and 1<=y<NY-6): return False
        if swim[x,z]>-99 and y==swim[x,z] and not solid[x,y:y+4,z].any(): return True
        return solid[x-1:x+2,y-1,z-1:z+2].any() and not solid[x,y,z] and not solid[x-1:x+2,y+2:y+5,z-1:z+2].any()
    def cell(c): return int(c[0]+HX),int(round(c[1]))+LOW,int(c[2]+HZ)
    a,b=cell(sp["Spawn1"]),cell(sp["Spawn2"])
    start=next((a[0],a[1]+d,a[2]) for d in(0,1,-1,2) if fits(a[0],a[1]+d,a[2]))
    seen={start}; q=deque([start])
    while q:
        x,y,z=q.popleft()
        for dx,dz in((1,0),(-1,0),(0,1),(0,-1)):
            for dy in(0,1,-1,-2,-3):   # 점프 없이
                n=(x+dx,y+dy,z+dz)
                if n in seen: break
                if fits(*n): seen.add(n); q.append(n); break
    near=lambda p,r=1,h=2:any((p[0]+i,p[1]+j,p[2]+k) in seen for i in range(-r,r+1) for j in range(-h,h+1) for k in range(-r,r+1))
    n=400; line=[tuple(int(a[k]+(b[k]-a[k])*t/n+(4 if k==1 else 0)) for k in range(3)) for t in range(n+1)]
    print(f"[{name}] {HX*2}x{HZ*2}, 비대칭 칸 {bad}, 시작점끼리 시야 막힘 {any(solid[p] for p in line)}, 상대 시작점 {'갈 수 있음' if near(b) else '못 감'}")
    room=True
    for s in("Spawn1","Spawn2"):
        c=sp[s]
        for o in(-10,-5,0,5,10):
            p=cell((c[0]+c[3]*o,c[1],c[2]+c[9]*o)); room&=not solid[p[0]-1:p[0]+2,p[1]+2:p[1]+6,p[2]-1:p[2]+2].any()
    print("   시작 자리 비어 있음:",bool(room))
    for k,(x,y,z) in SPOTS[name].items():
        r=["갈 수 있음" if near(cell((s*x,y,s*z)),2) else "못 감" for s in(1,-1)]; print("  ",k,*r)
    if out:
        from PIL import Image
        W,Hh=1500,1050; im=np.full((Hh,W,3),(200,220,235),np.uint8); sc=min(1450/((NX+NZ)*1.0),4.6)
        xs,ys,zs=np.nonzero(shown); 
        vis=np.ones(len(xs),bool); m=(xs<NX-1)&(ys<NY-1)&(zs<NZ-1); vis[m]=~(shown[xs[m]+1,ys[m],zs[m]]&shown[xs[m],ys[m]+1,zs[m]]&shown[xs[m],ys[m],zs[m]+1]); xs,ys,zs=xs[vis],ys[vis],zs[vis]
        o=np.argsort((xs+zs)*200+ys,kind="stable"); xs,ys,zs=xs[o],ys[o],zs[o]
        top=np.ones(len(xs)); m=ys<NY-1; top[m]=np.where(shown[xs[m],ys[m]+1,zs[m]],.7,1); w=int(sc*2)+1; hh=int(sc*2)+1
        X=(W/2+(xs-zs-(NX-NZ)/2)*sc).astype(int); Y=(250+(xs+zs)*sc*.5-(ys-LOW)*sc*1.05).astype(int)
        C=(color[xs,ys,zs]*top[:,None]).astype(np.uint8)
        for i in range(len(xs)):
            if 0<=Y[i]<Hh-hh and 0<=X[i]<W-w: im[Y[i]:Y[i]+hh,X[i]:X[i]+w]=C[i]
        if name not in("Snow","Desert"): pass
        Image.fromarray(im).save(os.path.join(out,name+".png"))
    if name=="Village":
        V=json.load(open(os.path.join(ROOT,"server","village.json"),encoding="utf8"))
        for kind in("npcs","herds","picks"):
            for k,spots in V[kind].items():
                if k=="Cliff": continue   # 점프나 벽 타기로 올라가는 곳
                for s in([spots] if kind=="npcs" else spots):
                    if not near(cell(s),3,3): print("   못 가는 자리!",kind,k,s)
        print("   NPC, 몬스터, 물건 자리 검사 끝")
    return seen,solid,swim,(HX,HZ,NX,NY,NZ)
if __name__=="__main__":
    for name in SPOTS: check(name,sys.argv[1] if len(sys.argv)>1 else None)
