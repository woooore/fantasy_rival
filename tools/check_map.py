"""맵 검사: 대칭, 시작점 시야, 걸어서 2층까지 갈 수 있는지. 실행: python tools/check_map.py"""
import json, math, os
from collections import deque
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","src","map","Arena.model.json")
P=[p for p in json.load(open(D))["children"] if p["properties"].get("CanCollide",True) and p["properties"].get("Transparency",0)<1 and p["name"] not in("Ground","Floor")]
NX,NY,NZ=184,40,128
solid=bytearray(NX*NY*NZ); ix=lambda x,y,z:(x*NY+y)*NZ+z
for p in P:
    c=p["properties"]["CFrame"]; s=p["properties"]["Size"]; r=(abs(c[3])*s[0]+abs(c[5])*s[2])/2; q=(abs(c[9])*s[0]+abs(c[11])*s[2])/2
    for x in range(max(0,math.floor(c[0]-r+92)),min(NX,math.ceil(c[0]+r+92))):
        for z in range(max(0,math.floor(c[2]-q+64)),min(NZ,math.ceil(c[2]+q+64))):
            dx,dz=x-91.5-c[0],z-63.5-c[2]; lx=c[3]*dx+c[9]*dz; lz=c[5]*dx+c[11]*dz
            if abs(lx)<=s[0]/2 and abs(lz)<=s[2]/2:
                for y in range(NY):
                    if abs(y+.5-c[1])<=s[1]/2: solid[ix(x,y,z)]=1
bad=sum(solid[ix(x,y,z)]!=solid[ix(NX-1-x,y,NZ-1-z)] for x in range(NX) for y in range(NY) for z in range(NZ))
print("비대칭 칸:",bad)
print("시작점끼리 시야 막힘:",any(solid[ix(x,4,64)] for x in range(6,178)))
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
spots={"상대 시작점":(178,0,64),"왼쪽 성채 2층":(28,12,54),"오른쪽 성채 2층":(155,12,74),"가운데 망루 2층":(92,12,64),"성벽 위(위쪽)":(110,12,122),"성벽 위(아래쪽)":(74,12,6),"다리":(92,12,100),"성벽 연결길":(160,12,100)}
for k,v in spots.items(): print(k,"갈 수 있음" if v in seen else "못 감")
def show(y):
    for z in range(0,NZ,3): print("".join("#" if any(solid[ix(x,y,z+k)] for k in range(3) if z+k<NZ) else ("." if y<5 or solid[ix(x,11,z)] else " ") for x in range(0,NX,2)))
if __name__=="__main__":
    for y in(5,13,17): print("높이",y); show(y)
