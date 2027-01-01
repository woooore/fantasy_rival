# 대결 아이콘 합치기: node shot.mjs duel 60 1 다음에 실행 → duel_icon.png
import json,math,sys,numpy as np
from PIL import Image,ImageDraw,ImageFilter
B=Image.open('duel_beauty.png').convert('RGB'); M=Image.open('duel_mask.png').convert('L').resize(B.size); P=json.load(open('duel_pts.json'))
W=H=1024; A=2; yy,xx=np.mgrid[0:H,0:W].astype(np.float32); cx,cy=P['clash'][0]*W,P['clash'][1]*H
h=lambda c:np.array([int(c[i:i+2],16) for i in(0,2,4)],np.float32)/255
blur=lambda im,s:np.asarray(im.filter(ImageFilter.GaussianBlur(s)),np.float32)/255
d=np.hypot(xx-cx,yy-cy)/W
# 배경: 왼쪽은 파랑(전사), 오른쪽은 빨강(도적). 비스듬한 번개 선으로 나뉩니다
fall=np.clip(d/.85,0,1)[...,None]; edge=W*.5+(H*.5-yy)*.16+22*np.abs(((yy/90)%2)-1); right=np.clip((xx-edge)/2+.5,0,1)[...,None]
bg=(h('35c8ff')*(1-fall)+h('0b3fe0')*fall)*(1-right)+(h('ffb21a')*(1-fall)+h('f01c2c')*fall)*right; cy0=cy; cy=H*.4
def rays(n,w,col,a,seed,r0=.1):
    L=Image.new('L',(W*A,H*A)); dr=ImageDraw.Draw(L); g=np.random.default_rng(seed)
    for i in range(n):
        t=(i+g.uniform(-.25,.25))/n*math.tau; q=w*g.uniform(.6,1.2); R=2200*A
        dr.polygon([(cx*A+math.cos(t)*r0*W*A,cy*A+math.sin(t)*r0*W*A),(cx*A+math.cos(t-q)*R,cy*A+math.sin(t-q)*R),(cx*A+math.cos(t+q)*R,cy*A+math.sin(t+q)*R)],fill=255)
    m=np.asarray(L.resize((W,H),3),np.float32)[...,None]/255*a; global bg; bg=bg*(1-m)+h(col)*m
rays(20,.08,'ffffff',.2,2); rays(30,.014,'ffffff',.55,5,.3)
q=np.exp(-((xx-edge)/16)**2)[...,None]; bg=bg*(1-q)+q; cy=cy0
# 부딪친 곳의 별 모양 번쩍임
def burst(R,r,n,col,seed):
    g=np.random.default_rng(seed); L=Image.new('L',(W*A,H*A)); pts=[]
    for i in range(n*2):
        t=i/(n*2)*math.tau+.12; q=(R*g.uniform(.82,1.15) if i%2==0 else r)*W*A; pts.append((cx*A+math.cos(t)*q,(cy*A+math.sin(t)*q)))
    ImageDraw.Draw(L).polygon(pts,fill=255); m=np.asarray(L.resize((W,H),3),np.float32)[...,None]/255; global bg; bg=bg*(1-m)+h(col)*m
m=np.asarray(M,np.float32)[...,None]/255; 
# 점 잡티 지우기: 색이 비슷한 이웃끼리만 섞어서 선은 또렷하게 남깁니다
src=np.asarray(B.filter(ImageFilter.MedianFilter(3)),np.float32)/255; guide=blur(B,1.6); tot=np.zeros_like(src); wt=np.zeros((H,W,1),np.float32)
for y in range(-4,5):
    for x in range(-4,5):
        q=np.roll(src,(y,x),(0,1)); e=((np.roll(guide,(y,x),(0,1))-guide)**2).sum(2,keepdims=True); w=np.exp(-e/.0035-(x*x+y*y)/14); tot+=q*w; wt+=w
fg=tot/wt
fg=np.clip(fg*1.06,0,1)**.74; l=fg.mean(2,keepdims=True); fg=np.clip(l+(fg-l)*1.32,0,1); fg=np.clip((fg-.5)*1.08+.52,0,1)
F=Image.open('duel_front.png').convert('L').resize(B.size); f=np.asarray(F,np.float32)[...,None]/255
def around(r,soft,col,a):   # 칼 바로 바깥만 어둡게
    global fg
    o=np.asarray(F.filter(ImageFilter.MaxFilter(2*r+1)).filter(ImageFilter.GaussianBlur(soft)),np.float32)[...,None]/255*(1-f)*a; fg=fg*(1-o)+h(col)*o
around(13,11,'1a0c22',.6); around(4,1,'1a0c22',1)
grow=lambda r:np.asarray(M.filter(ImageFilter.MaxFilter(2*r+1)).filter(ImageFilter.GaussianBlur(1.2)),np.float32)[...,None]/255
# 그림자, 흰 테두리, 짙은 선
sh=Image.fromarray(np.uint8(np.roll(np.roll(grow(14)[...,0],14,0),8,1)*255)); s=blur(sh,10)[...,None]*.5; bg=bg*(1-s)+h('7a0a10')*s
o=grow(15); bg=bg*(1-o)+o; o=grow(5); bg=bg*(1-o)+h('1a0c22')*o
img=bg*(1-m)+fg*m
# 칼이 부딪친 곳의 불꽃: 가운데 번쩍임, 가시, 튀는 불똥
def over(pts,col,soft=0):
    L=Image.new('L',(W*A,H*A)); dr=ImageDraw.Draw(L); [dr.polygon([(x*A,y*A) for x,y in p],fill=255) for p in pts]; L=L.resize((W,H),3)
    m=np.asarray(L.filter(ImageFilter.GaussianBlur(soft)) if soft else L,np.float32)[...,None]/255; global img; img=img*(1-m)+h(col)*m
def spikes(R,r,n,seed):
    g=np.random.default_rng(seed); return [[(cx+math.cos(i/(2*n)*math.tau+.2)*q,cy+math.sin(i/(2*n)*math.tau+.2)*q) for i in range(2*n) for q in [R*g.uniform(.6,1.3) if i%2==0 else r]]]
g0=np.clip(1-np.hypot(xx-cx,yy-cy)/330,0,1)[...,None]**2; img=img+g0*h('ffb030')*.85
over(spikes(205,62,11,4),'ff8a00',3); over(spikes(170,54,11,4),'ffe23a',1); over(spikes(112,40,11,4),'ffffff',1)
g=np.random.default_rng(8); fly=[]
for _ in range(34):
    t=g.uniform(0,math.tau); q=g.uniform(150,470); x,y=cx+math.cos(t)*q,cy+math.sin(t)*q*.85; L=g.uniform(10,34);
    if y<H*.56: continue   # 얼굴은 가리지 않게
    w=g.uniform(3,7); ux,uy=math.cos(t),math.sin(t)
    fly.append([(x-ux*L,y-uy*L),(x-uy*w,y+ux*w),(x+ux*L*1.5,y+uy*L*1.5),(x+uy*w,y-ux*w)])
over(fly,'ff9a1a',3); over(fly,'fff3a0')
v=1-.25*np.clip((np.hypot((xx-W/2)/W,(yy-H/2)/H)-.5)/.25,0,1); img*=v[...,None]
out=Image.fromarray(np.uint8(np.clip(img,0,1)*255))
out.save('duel_icon.png'); out.resize((512,512),3).filter(ImageFilter.UnsharpMask(1,45,2)).save('duel_icon_512.png')
