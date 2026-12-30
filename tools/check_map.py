"""맵 검사: 대칭, 시작점 시야, 걸어서 갈 수 있는지. 실행: python tools/check_map.py [그림을 저장할 폴더]"""
import json, math, os, sys
from collections import deque
DIR=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","src","map")
NX,NY,NZ=184,44,128
ix=lambda x,y,z:(x*NY+y)*NZ+z
# 월드 좌표 (x, 높이, z)
SPOTS={
 "Castle":{"왼쪽 성채 2층":(-64,12,-10),"가운데 망루 2층":(0,12,0),"성벽 위":(18,12,58),"다리":(0,12,36),"성벽 연결길":(68,12,36)},
 "Snow":{"큰 집 2층":(60,12,4),"발코니":(41,12,4),"작은 집 2층":(30,12,52),"오두막 안":(30,0,-50),"광장":(18,0,0)},
 "Playground":{"놀이탑 위":(0,12,0),"블록 성 2층":(60,12,0),"터널 안":(0,0,52),"그네":(61,0,34)},
 "Desert":{"제단":(6,12,0),"굴 안":(0,0,0),"신전 테라스":(60,12,0),"수로 다리":(0,12,49),"오아시스":(38,1,-30)},
}
def load(name):
    solid=bytearray(NX*NY*NZ); color={}
    for p in json.load(open(os.path.join(DIR,name+".model.json")))["children"]:
        q=p["properties"]
        if q.get("Transparency",0)>=1 or p["name"] in("Ground","Floor"): continue
        c=q["CFrame"]; R=c[3:]; h=[v/2 for v in q["Size"]]; wedge=p["className"]=="WedgePart"
        ext=[sum(abs(R[r*3+k])*h[k] for k in range(3)) for r in range(3)]
        hard=q.get("CanCollide",True)
        for x in range(max(0,math.floor(c[0]-ext[0]+92)),min(NX,math.ceil(c[0]+ext[0]+92))):
            for z in range(max(0,math.floor(c[2]-ext[2]+64)),min(NZ,math.ceil(c[2]+ext[2]+64))):
                for y in range(max(0,math.floor(c[1]-ext[1])),min(NY,math.ceil(c[1]+ext[1]))):
                    d=(x-91.5-c[0],y+.5-c[1],z-63.5-c[2])
                    l=[sum(R[r*3+k]*d[r] for r in range(3)) for k in range(3)]
                    if all(abs(l[k])<=h[k]+1e-6 for k in range(3)) and (not wedge or l[1]/h[1]<=l[2]/h[2]+1e-6):
                        i=ix(x,y,z); color[i]=q["Color"]
                        # 미끄럼틀과 시소는 올라가는 길로 세지 않습니다
                        if hard and p["name"] not in("Slide","SlideRail","SeesawPlank"): solid[i]=1
    return solid,color
def check(name):
    solid,color=load(name)
    bad=sum(solid[ix(x,y,z)]!=solid[ix(NX-1-x,y,NZ-1-z)] for x in range(NX) for y in range(NY) for z in range(NZ))
    def free(x,y,z,h=5): return all(not solid[ix(x+a,y+b,z+c)] for b in range(h) for a in(-1,0,1) for c in(-1,0,1))
    def stand(x,y,z): return y==0 or any(solid[ix(x+a,y-1,z+c)] for a in(-1,0,1) for c in(-1,0,1))
    def fits(x,y,z): return 1<=x<NX-1 and 1<=z<NZ-1 and y<NY-6 and stand(x,y,z) and not solid[ix(x,y,z)] and free(x,y+2,z,3)
    start=(6,0,64); seen={start}; q=deque([start])
    while q:
        x,y,z=q.popleft()
        for a,c in((1,0),(-1,0),(0,1),(0,-1)):
            for dy in(0,1,-1,-2):   # 점프 없이 계단으로만
                n=(x+a,y+dy,z+c)
                if y+dy>=0 and n not in seen and fits(*n): seen.add(n); q.append(n); break
    print(f"[{name}] 비대칭 칸 {bad}, 시작점끼리 시야 막힘 {any(solid[ix(x,4,64)] for x in range(6,178))}, 상대 시작점 {'갈 수 있음' if (178,0,64) in seen else '못 감'}")
    # 양쪽 팀 시작 자리 (5명)
    print("   시작 자리 비어 있음:",all(free(x,0,64+o) for x in(6,178) for o in(-10,-5,0,5,10)))
    for k,(x,y,z) in SPOTS[name].items():
        for s,side in((1,""),(-1," (반대편)")):
            hit=any((int(s*x+92)+a,y+b,int(s*z+64)+c) in seen for a in(-1,0,1) for b in(0,1) for c in(-1,0,1))
            print("  ",k+side,"갈 수 있음" if hit else "못 감")
    return color
def picture(name,color,out):
    from PIL import Image
    S=5; im=Image.new("RGB",(1560,1000),(200,220,235)); px=im.load()
    order=sorted(color,key=lambda i:(i//NZ//NY+i%NZ,(i//NZ)%NY))
    base={"Castle":(.7,.62,.48),"Snow":(.9,.94,.98),"Playground":(.42,.72,.48),"Desert":(.87,.74,.5)}[name]
    def dot(x,y,z,c,f):
        X=int(660+(x-z)*4.6)+0; Y=int(230+(x+z)*2.3-y*5)
        for a in range(-1,9):
            for b in range(6):
                if 0<=X+a<1560 and 0<=Y+b<1000: px[X+a,Y+b]=tuple(int(255*v*f) for v in c)
    for x in range(NX):
        for z in range(NZ): dot(x,-1,z,base,.95)
    for i in order:
        x,y,z=i//NZ//NY,(i//NZ)%NY,i%NZ
        dot(x,y,z,color[i],(1.0 if ix(x,min(y+1,NY-1),z) not in color else .72))
    im.save(os.path.join(out,name+".png"))
for name in SPOTS:
    color=check(name)
    if len(sys.argv)>1: picture(name,color,sys.argv[1])
