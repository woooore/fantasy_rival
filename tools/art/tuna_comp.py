# 참치 아이콘 합치기: node shot.mjs tuna 60 1 다음에 실행 → tuna_icon.png
import json,math,sys,numpy as np
from PIL import Image,ImageDraw,ImageFilter
B=Image.open('tuna_beauty.png').convert('RGB'); M=Image.open('tuna_mask.png').convert('L').resize(B.size); P=json.load(open('tuna_pts.json'))
W=H=1024; A=2; yy,xx=np.mgrid[0:H,0:W].astype(np.float32); cx,cy=P['nose'][0]*W,P['nose'][1]*H
h=lambda c:np.array([int(c[i:i+2],16) for i in(0,2,4)],np.float32)/255
blur=lambda im,s:np.asarray(im.filter(ImageFilter.GaussianBlur(s)),np.float32)/255
d=np.hypot(xx-cx,yy-cy)/W
# 배경: 가운데는 노랑, 가장자리는 빨강. 파란 참치가 확 튀어나와 보입니다
k=np.clip(d/.6,0,1)[...,None]; bg=h('ffe21f')*(1-k)+h('ff6a00')*k; k2=np.clip((d-.42)/.5,0,1)[...,None]; bg=bg*(1-k2)+h('e3122e')*k2
def rays(n,w,col,a,seed,r0=.1):
    L=Image.new('L',(W*A,H*A)); dr=ImageDraw.Draw(L); g=np.random.default_rng(seed)
    for i in range(n):
        t=(i+g.uniform(-.25,.25))/n*math.tau; q=w*g.uniform(.6,1.2); R=2200*A
        dr.polygon([(cx*A+math.cos(t)*r0*W*A,cy*A+math.sin(t)*r0*W*A),(cx*A+math.cos(t-q)*R,cy*A+math.sin(t-q)*R),(cx*A+math.cos(t+q)*R,cy*A+math.sin(t+q)*R)],fill=255)
    m=np.asarray(L.resize((W,H),3),np.float32)[...,None]/255*a; global bg; bg=bg*(1-m)+h(col)*m
rays(18,.085,'fff27a',.55,2); rays(26,.016,'ffffff',.55,5,.3)
# 부딪친 곳의 별 모양 번쩍임
def burst(R,r,n,col,seed):
    g=np.random.default_rng(seed); L=Image.new('L',(W*A,H*A)); pts=[]
    for i in range(n*2):
        t=i/(n*2)*math.tau+.12; q=(R*g.uniform(.82,1.15) if i%2==0 else r)*W*A; pts.append((cx*A+math.cos(t)*q,(cy*A+math.sin(t)*q)))
    ImageDraw.Draw(L).polygon(pts,fill=255); m=np.asarray(L.resize((W,H),3),np.float32)[...,None]/255; global bg; bg=bg*(1-m)+h(col)*m
burst(.5,.27,13,'ffffff',3); burst(.44,.24,13,'fff27a',3)
m=np.asarray(M,np.float32)[...,None]/255; 
# 점 잡티 지우기: 색이 비슷한 이웃끼리만 섞어서 선은 또렷하게 남깁니다
src=np.asarray(B.filter(ImageFilter.MedianFilter(3)),np.float32)/255; guide=blur(B,1.6); tot=np.zeros_like(src); wt=np.zeros((H,W,1),np.float32)
for y in range(-4,5):
    for x in range(-4,5):
        q=np.roll(src,(y,x),(0,1)); e=((np.roll(guide,(y,x),(0,1))-guide)**2).sum(2,keepdims=True); w=np.exp(-e/.0035-(x*x+y*y)/14); tot+=q*w; wt+=w
fg=tot/wt
fg=np.clip(fg*1.06,0,1)**.74; l=fg.mean(2,keepdims=True); fg=np.clip(l+(fg-l)*1.32,0,1); fg=np.clip((fg-.5)*1.08+.52,0,1)
grow=lambda r:np.asarray(M.filter(ImageFilter.MaxFilter(2*r+1)).filter(ImageFilter.GaussianBlur(1.2)),np.float32)[...,None]/255
# 그림자, 흰 테두리, 짙은 선
sh=Image.fromarray(np.uint8(np.roll(np.roll(grow(14)[...,0],14,0),8,1)*255)); s=blur(sh,10)[...,None]*.5; bg=bg*(1-s)+h('7a0a10')*s
o=grow(15); bg=bg*(1-o)+o; o=grow(5); bg=bg*(1-o)+h('1a0c22')*o
img=bg*(1-m)+fg*m
v=1-.25*np.clip((np.hypot((xx-W/2)/W,(yy-H/2)/H)-.5)/.25,0,1); img*=v[...,None]
out=Image.fromarray(np.uint8(np.clip(img,0,1)*255))
out.save('tuna_icon.png'); out.resize((512,512),3).filter(ImageFilter.UnsharpMask(1,45,2)).save('tuna_icon_512.png')
