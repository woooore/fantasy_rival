import sys,json,math,numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
name=sys.argv[1]; title=len(sys.argv)>2
B=Image.open(f'{name}_beauty.png').convert('RGB'); M=Image.open(f'{name}_mask.png').convert('L').resize(B.size); P=json.load(open(f'{name}_pts.json'))
W,H=B.size; k=H/1024
yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
hexc=lambda h:np.array([int(h[i:i+2],16) for i in(0,2,4)],np.float32)/255
def spot(img,x,y,r,c,a,p=2.): d=np.hypot(xx-x,yy-y)/r; img+=(np.clip(1-d,0,1)**p)[...,None]*hexc(c)*a
def blur(a,s): return np.asarray(Image.fromarray(np.uint8(np.clip(a,0,1)*255)).filter(ImageFilter.GaussianBlur(s)),np.float32)/255
# 배경: 가운데서 뻗는 빛줄기, 왼쪽은 붉은 노을, 오른쪽은 파란 마력
cx,cy=W*.5,H*(.44 if name=='icon' else .42)
u=np.clip((xx/W-.5)*1.5+.5+(yy/H-.5)*.12,0,1)[...,None]; u=u*u*(3-2*u)
bg=hexc('ff7a1a')*(1-u)+hexc('2a5bff')*u; mid=np.exp(-((xx/W-.5)/.2)**2)[...,None]; bg=bg*(1-.75*mid)+hexc('b52cff')*.75*mid
d=np.hypot((xx-cx)/W,(yy-cy)/H); an=np.arctan2(yy-cy,xx-cx)
ray=.5+.5*np.sin(an*22+.6*np.sin(an*5)); ray=np.clip((ray-.42)*5,0,1)*np.clip(d*2.2,0,1)
bg=bg*(1.02-.62*np.clip(d*1.15,0,1))[...,None]+ray[...,None]*(bg*.42+.05)
spot(bg,cx,cy,H*.62,'ffe6b0',.95,1.7)
rng=np.random.default_rng(4)
def sparks(img,n,lo,hi,cols):
    lay=Image.new('RGB',(W,H)); dr=ImageDraw.Draw(lay)
    for _ in range(n):
        a=rng.uniform(0,6.28); q=rng.uniform(.28,.75); x,y=cx+math.cos(a)*q*W,cy+math.sin(a)*q*H; L=rng.uniform(4,26)*k; w=rng.uniform(lo,hi)*k; c=cols[rng.integers(len(cols))]
        ux,uy=math.cos(a),math.sin(a); dr.polygon([(x-ux*L,y-uy*L),(x-uy*w,y+ux*w),(x+ux*L*1.6,y+uy*L*1.6),(x+uy*w,y-ux*w)],fill=c)
    f=np.asarray(lay,np.float32)/255; img+=f+blur(f,7*k)*1.6
sparks(bg,90,2,6,['#ffd27a','#ff9a3c','#9fd0ff','#e0a0ff'])
m=np.asarray(M,np.float32)[...,None]/255
fg=np.asarray(B.filter(ImageFilter.MedianFilter(3)) if '--dn' in sys.argv else B,np.float32)/255
fg=np.clip(fg,0,1)**.94; l=fg.mean(2,keepdims=True); fg=np.clip(l+(fg-l)*1.16,0,1); fg=np.clip((fg-.5)*1.08+.53,0,1)
# 뒤로 번지는 밝은 테두리, 바로 밖의 어두운 선
dil=np.asarray(M.filter(ImageFilter.MaxFilter(2*round(3.2*k)+1)).filter(ImageFilter.GaussianBlur(.9*k)),np.float32)[...,None]/255
halo=np.asarray(M.filter(ImageFilter.GaussianBlur(26*k)),np.float32)[...,None]/255
bg+=halo*np.array([1,.86,.62],np.float32)*.5
img=bg*(1-dil)+hexc('160a26')*dil; img=img*(1-m)+fg*m
# 빛 번짐
s=fg*m; mx,mn=s.max(2,keepdims=True),s.min(2,keepdims=True); hot=np.clip((mx-.86)/.14,0,1)*np.clip((mx-mn-.35)/.4,0,1)*s
img+=blur(hot,8*k)*.22+blur(hot,30*k)*.3
G=[('fire','ff6a10',1.9,.34),('sword','ffb020',1.6,.16),('arrow','4dff80',1.0,.42),('shuriken','a63cff',1.5,.3),('ice','4cc8ff',1.3,.3)]
for n,c,r,a in G:
    if n in P: x,y,z=P[n]; spot(img,x*W,y*H,r*z*H*1.5,c,a,2.4)
def flare(x,y,L,c):
    for ax in(0,1):
        a,b=(xx-x*W,yy-y*H) if ax==0 else (yy-y*H,xx-x*W); img[:]+=(np.exp(-np.abs(a)/(L*H*.3))*np.exp(-(b/(.0035*H))**2))[...,None]*hexc(c)
if 'arrow' in P: flare(P['arrow'][0],P['arrow'][1],.16,'d8ffe2')
if 'swordTip' in P: flare(min(.97,max(.03,P['swordTip'][0]*.85+P['sword'][0]*.15)),max(.04,P['swordTip'][1]*.85+P['sword'][1]*.15),.2,'fff0c8')
sparks(img,16 if name=='icon' else 26,3,7,['#ff9a2c','#ffd66b'])
v=1-.42*np.clip((np.hypot((xx-W/2)/W,(yy-H/2)/H)-.42)/.32,0,1); img*=v[...,None]
if title: g=np.clip((yy/H-.6)/.4,0,1)[...,None]; img*=1-.55*g
out=Image.fromarray(np.uint8(np.clip(img,0,1)*255))
if title:
    S=2; f=ImageFont.truetype('C:/Windows/Fonts/NotoSansKR-VF.ttf',int(H*.225*S)); f.set_variation_by_axes([900])
    def text(t,font,top,bot,cy,edge,shear=-.13):
        bb=font.getbbox(t); pad=int(H*.07*S); w,h=bb[2]-bb[0]+pad*2,bb[3]-bb[1]+pad*2
        A=Image.new('L',(w,h)); ImageDraw.Draw(A).text((pad-bb[0],pad-bb[1]),t,font=font,fill=255)
        A=A.transform((w,h),Image.AFFINE,(1,-shear,shear*h/2,0,1,0),Image.BICUBIC)
        gx=np.linspace(0,1,h)[:,None,None]; col=np.uint8(np.clip(hexc(top)*(1-gx)+hexc(bot)*gx,0,1)*255); fill=Image.fromarray(np.broadcast_to(col,(h,w,3)).copy())
        e1=A.filter(ImageFilter.MaxFilter(int(edge*S)//2*2+1)).filter(ImageFilter.GaussianBlur(S)); e2=A.filter(ImageFilter.MaxFilter(int(edge*S*.42)//2*2+1)).filter(ImageFilter.GaussianBlur(S*.8))
        L=Image.new('RGBA',(w,h)); L.paste((22,8,40,255),(0,0),e1); sh=Image.new('RGBA',(w,h)); sh.paste((22,8,40,255),(0,int(edge*S*.45)),e1); L=Image.alpha_composite(sh,L)
        L.paste((255,255,255,255),(0,0),e2); L.paste(fill,(0,0),A)
        L=L.resize((w//S,h//S),Image.LANCZOS); out.paste(L,((W-L.width)//2,int(cy*H-L.height/2)),L)
    text('판타지 라이벌',f,'ffe95a','ff7a12',.835,H*.035)
out.save(f'{name}_out.png'); print(out.size)
