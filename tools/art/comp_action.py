# 렌더 결과에 빛 번짐, 집중선, 색 보정, 글자를 얹어 완성합니다
# 사용법: python comp_action.py clash|tuna|run [ko|en|none] → ../../art/thumbnail_<이름>[_en].png
import sys, json, math, numpy as np, OpenEXR
from scipy.ndimage import gaussian_filter, distance_transform_edt
from PIL import Image, ImageDraw, ImageFont, ImageFilter
name = sys.argv[1]; lang = sys.argv[2] if len(sys.argv) > 2 else 'ko'; out = sys.argv[3] if len(sys.argv) > 3 else f'../../art/thumbnail_{name}{"" if lang == "ko" else "_"+lang}.png'
W, H = 1920, 1080; rng = np.random.default_rng(5)
def exr(n):
    ch = OpenEXR.File(f'out/{name}_{n}.exr').channels(); a = np.maximum(ch[[k for k in ch if k.startswith('RGB')][0]].pixels[..., :3].astype(np.float32), 0)
    return a if a.shape[0] == H else np.stack([np.asarray(Image.fromarray(a[..., i]).resize((W, H), Image.LANCZOS)) for i in range(3)], -1).clip(0)
L = exr('beauty'); M = exr('mask').clip(0, 1); fg = M.max(2) if name != 'run' else M[..., :2].max(2)
hexc = lambda h: np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], np.float32)/255
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
def blur(a, s):
    k = max(1, int(s/5)); f = lambda c: np.asarray(Image.fromarray(gaussian_filter(np.asarray(Image.fromarray(c).resize((W//k, H//k), Image.BOX)), s/k)).resize((W, H), Image.BICUBIC))
    a = a.astype(np.float32); return f(a) if a.ndim == 2 else np.stack([f(a[..., i]) for i in range(3)], -1)
def spot(x, y, r, c, a, p=2.): return (np.clip(1-np.hypot(xx-x*W, yy-y*H)/(r*H), 0, 1)**p)[..., None]*hexc(c)*a
def rays(x, y, n, r0, sharp, seed=0):
    an = np.arctan2(yy-y*H, xx-x*W)/(2*math.pi)+.5; q = np.random.default_rng(seed); v = q.random(n); w = q.uniform(.25, .75, n); i = (an*n).astype(int) % n; f = an*n-np.floor(an*n)
    return np.clip((w[i]*.5-np.abs(f-.5))*sharp, 0, 1)*v[i]*np.clip((np.hypot(xx-x*W, yy-y*H)/H-r0)*2, 0, 1)
CFG = {'clash': dict(c=(.53, .41), exp=1.25, sat=1.16), 'tuna': dict(c=(.735, .30), exp=1.05, sat=1.2), 'run': dict(c=(.5, .33), exp=1.4, sat=1.15)}[name]; cx, cy = CFG['c']
bgm = (1-fg)[..., None]; halo = blur(fg, 34)[..., None]
if name == 'clash':
    u = np.clip((xx/W-.5)*3+.5, 0, 1)[..., None]; col = hexc('ff6a10')*(1-u)+hexc('7a2cff')*u
    L = L*(1-bgm*.25)+bgm*(col*(.22+.9*rays(cx, cy, 70, .02, 5, 2)[..., None])*.55+halo*col*.35+spot(cx, cy, .75, 'ffb070', .55, 2))
    L += spot(cx, cy, .17, 'fff2d8', 1.7, 2.4)+spot(cx, cy, .5, 'ff9a50', .16, 2)
if name == 'tuna':
    L = L*(1-bgm*.15)+bgm*(rays(.5, .4, 110, .25, 5, 3)[..., None]*hexc('ffffff')*.55+halo*.18)
    st = Image.new('L', (W*2, H*2)); d = ImageDraw.Draw(st); n = 17; pt = []  # 만화 타격 별
    for i in range(n*2): a = i/n*math.pi+.1; R = (rng.uniform(.36, .52) if i % 2 == 0 else .2)*H*2; pt.append((cx*W*2+math.cos(a)*R, cy*H*2+math.sin(a)*R))
    d.polygon(pt, fill=255); a = np.asarray(st.resize((W, H), Image.LANCZOS), np.float32)/255; q = np.clip(np.hypot(xx-cx*W, yy-cy*H)/(.5*H), 0, 1)[..., None]
    a = (a[..., None]*bgm); L = L*(1-a)+a*(hexc('ffffff')*(1-q)+hexc('ffc400')**2.2*q*1.1)
if name == 'run':
    king = M[..., 2:3]; back = np.clip(bgm-king, 0, 1)  # 왕은 어둡게 두고 뒤쪽만 빛나게
    L = L+back*(spot(cx, cy, .95, 'b030ff', .75, 1.4)+rays(cx, cy, 60, .1, 5, 4)[..., None]*hexc('ff50c0')*.22+blur(king[..., 0], 26)[..., None]*hexc('ff60d0')*.5)+(1-back-king).clip(0, 1)*0
lum = L.max(2, keepdims=True); hot = L*np.clip((lum-1.)/.8, 0, 1); hot = np.minimum(hot, 5)
L = L+blur(hot, 9)*.28+blur(hot, 34)*.24+blur(hot, 110)*.18  # 빛 번짐
rim = np.clip(np.asarray(Image.fromarray(np.uint8(fg*255)).filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1.2)), np.float32)/255-fg, 0, 1)[..., None]
L = L*(1-rim*.75)  # 얇은 어두운 외곽선
x = L*CFG['exp']; x = np.where(x < .6, x, .6+.4*(1-np.exp(-(x-.6)/.4)))  # 밝은 곳은 부드럽게 눌러 줍니다
x = np.where(x < .0031, x*12.92, 1.055*np.maximum(x, 1e-6)**(1/2.4)-.055); g = x.mean(2, keepdims=True); x = np.clip(g+(x-g)*CFG['sat'], 0, 1); x = x+(x*x*(3-2*x)-x)*.35
s = blur(x, 2.2); x = np.clip(x+(x-s)*.35, 0, 1)
v = 1-(.30 if name == 'tuna' else .45)*np.clip((np.hypot((xx-W/2)/W, (yy-H/2)/H)-.40)/.32, 0, 1); x *= v[..., None]
im = Image.fromarray(np.uint8(np.clip(x, 0, 1)*255)).convert('RGBA')

# ---------- 글자 ----------
def text(t, size, x, y, top, bot, rot=-4, edge=.085, ext=.09, shear=.12, edgec=(18, 8, 30), inner=(255, 255, 255)):
    S = 2; f = ImageFont.truetype('fonts/BlackHanSans-Regular.ttf', int(size*S)); bb = f.getbbox(t); p = int(size*S*.3); w, h = bb[2]-bb[0]+p*2, bb[3]-bb[1]+p*2
    A = Image.new('L', (w, h)); ImageDraw.Draw(A).text((p-bb[0], p-bb[1]), t, font=f, fill=255); A = A.transform((w, h), Image.AFFINE, (1, shear, -shear*h/2, 0, 1, 0), Image.BICUBIC)
    def grow(r): # 둥근 외곽선
        a = np.asarray(A) > 127; return Image.fromarray(np.uint8(np.clip(r-distance_transform_edt(~a)+.5, 0, 1)*255))
    e1, e2 = grow(size*S*edge), grow(size*S*edge*.42); T = Image.new('RGBA', (w, h)); n = int(size*S*ext)
    for i in range(n, -1, -4): T.paste(edgec+(255,), (0, i), e1)
    T.paste(inner+(255,), (0, 0), e2); gy = np.clip((np.arange(h)-p)/(h-2*p), 0, 1)[:, None, None]; c = hexc(top)*(1-gy)+hexc(bot)*gy; c = np.where(gy < .47, np.clip(c*1.0+.10, 0, 1), c); T.paste(Image.fromarray(np.uint8(np.broadcast_to(c, (h, w, 3))*255)), (0, 0), A)
    T = T.rotate(-rot, Image.BICUBIC, expand=True); T = T.resize((T.width//S, T.height//S), Image.LANCZOS)
    sh = Image.new('RGBA', im.size); at = (int(x*W-T.width/2), int(y*H-T.height/2)); k = Image.new('RGBA', T.size, (0, 0, 0, 0)); k.putalpha(T.getchannel('A').point(lambda q: int(q*.55))); sh.paste(k, (at[0], at[1]+14)); sh = sh.filter(ImageFilter.GaussianBlur(16)); im.alpha_composite(sh); z = Image.new('RGBA', im.size); z.paste(T, at); im.alpha_composite(z)
if lang != 'none':
    if name == 'clash': text('V', 290, .455, .835, 'ffe85a', 'ff4a0a', -4, shear=.2); text('S', 290, .543, .852, 'f0c8ff', '8a2cff', -4, shear=.2)
    if name == 'tuna': text({'ko': '참치가 무기?!', 'en': 'TUNA SWORD?!'}[lang], {'ko': 250, 'en': 235}[lang], .5, .835, 'fff04a', 'ff9a00', -3)
    if name == 'run': text({'ko': '도망쳐!!', 'en': 'RUN!!'}[lang], {'ko': 285, 'en': 300}[lang], .47, .865, 'ffef5a', 'ff3a10', -4)
im = im.convert('RGB'); im.save(out, optimize=True)
import os
if os.path.getsize(out) > 2.9e6: im.save(out.replace('.png', '.jpg'), quality=95, subsampling=0); os.remove(out); out = out.replace('.png', '.jpg')  # 로블록스 용량 제한 3MB
print(out, im.size, os.path.getsize(out)//1024, 'KB')
