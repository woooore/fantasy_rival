import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { WebGLPathTracer } from 'three-gpu-pathtracer';
const V=(x,y,z)=>new THREE.Vector3(x,y,z), UP=V(0,1,0);
const mat=(c,o={})=>new THREE.MeshPhysicalMaterial({color:c,roughness:.42,metalness:0,clearcoat:.35,clearcoatRoughness:.3,...o});
const metal=(c,r=.24)=>new THREE.MeshPhysicalMaterial({color:c,roughness:r,metalness:.92});
const glow=(c,i=3)=>new THREE.MeshPhysicalMaterial({color:0x000000,emissive:c,emissiveIntensity:Math.min(1.35,.55+i*.2),roughness:1});
function fireMat(){const c=document.createElement('canvas');c.width=4;c.height=256;const g=c.getContext('2d'),q=g.createLinearGradient(0,256,0,0);[[0,'#fff3a0'],[.3,'#ffd21c'],[.55,'#ff8a00'],[.8,'#ff3b00'],[1,'#d81400']].forEach(x=>q.addColorStop(...x));g.fillStyle=q;g.fillRect(0,0,4,256);const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;return new THREE.MeshPhysicalMaterial({color:0,emissive:0xffffff,emissiveMap:t,emissiveIntensity:1.25,roughness:1})}
const GOLD=()=>metal(0xffb52e,.22), STEEL=()=>metal(0xe3e9f5,.2);
function add(p,g,m,x=0,y=0,z=0,rx=0,ry=0,rz=0){const o=new THREE.Mesh(g,m);o.position.set(x,y,z);o.rotation.set(rx,ry,rz);o.castShadow=o.receiveShadow=true;p.add(o);return o}
const box=(w,h,d,r=.12)=>new RoundedBoxGeometry(w,h,d,5,Math.min(r,w/2.01,h/2.01,d/2.01));
const star=(n,R,r,depth,bev=.04)=>{const s=new THREE.Shape();for(let i=0;i<n*2;i++){const a=i/n*Math.PI+Math.PI/2,q=i%2?r:R;s[i?'lineTo':'moveTo'](Math.cos(a)*q,Math.sin(a)*q)}s.closePath();const g=new THREE.ExtrudeGeometry(s,{depth,bevelEnabled:true,bevelSize:bev,bevelThickness:bev,bevelSegments:3});g.translate(0,0,-depth/2);return g};
// 굵기가 변하는 관: 머리카락, 깃털, 모자, 불꽃, 활
function taper(pts,radii,flat=1,seg=20){
  const c=new THREE.CatmullRomCurve3(pts),N=28,F=c.computeFrenetFrames(N,false),pos=[],idx=[];
  for(let i=0;i<=N;i++){const t=i/N,p=c.getPointAt(t),k=t*(radii.length-1),a=Math.floor(Math.min(k,radii.length-1.001)),r=radii[a]+(radii[a+1]-radii[a])*(k-a);
    for(let j=0;j<seg;j++){const an=j/seg*Math.PI*2,q=p.clone().addScaledVector(F.normals[i],Math.cos(an)*r).addScaledVector(F.binormals[i],Math.sin(an)*r*flat);pos.push(q.x,q.y,q.z)}}
  for(let i=0;i<N;i++)for(let j=0;j<seg;j++){const a=i*seg+j,b=i*seg+(j+1)%seg,d=a+seg,e=b+seg;idx.push(a,b,d,b,e,d)}
  const s0=pos.length/3;const p0=c.getPointAt(0),p1=c.getPointAt(1);pos.push(p0.x,p0.y,p0.z,p1.x,p1.y,p1.z);
  for(let j=0;j<seg;j++){idx.push(s0,(j+1)%seg,j,s0+1,N*seg+j,N*seg+(j+1)%seg)}
  const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(pos,3));g.setAttribute('uv',new THREE.Float32BufferAttribute(Array.from({length:pos.length/3*2},(_,k)=>{const v=k>>1;return k%2?(v>=(N+1)*seg?(v-(N+1)*seg):Math.floor(v/seg)/N):.5}),2));g.setIndex(idx);g.computeVertexNormals();return g}
const two=m=>{m.side=THREE.DoubleSide;return m};
function seg(p,a,b,w,m,over=.3,d=w){const v=b.clone().sub(a),L=v.length();const o=add(p,box(w,L+w*over*2,d,.13),m);o.position.copy(a).lerp(b,.5);o.quaternion.setFromUnitVectors(UP,v.normalize());return o}
// 어깨에서 손까지. 팔꿈치는 pole 쪽으로 굽습니다
function limb(p,a,b,pole,m1,m2,hand,w=.92,L=1.02){
  let v=b.clone().sub(a),d=Math.min(v.length(),L*2-.02);v.normalize();b=a.clone().addScaledVector(v,d);
  const h=Math.sqrt(Math.max(0,L*L-d*d/4)),q=pole.clone().addScaledVector(v,-pole.dot(v)).normalize(),e=a.clone().addScaledVector(v,d/2).addScaledVector(q,h);
  seg(p,a,e,w,m1,.25);seg(p,e,b,w*.97,m2,.2);if(hand){const o=add(p,box(w*1.04,w*.8,w*1.04,.2),hand);o.position.copy(b);o.quaternion.setFromUnitVectors(UP,b.clone().sub(e).normalize())}
  return b}
// 참치에 맞고 깜짝 놀란 얼굴: 한쪽 눈은 튀어나오고 한쪽은 질끈, 입은 크게
function shocked(){const c=document.createElement('canvas');c.width=c.height=1024;const g=c.getContext('2d');g.lineCap='round';g.lineJoin='round';const K='#1a0c10';
  const bl=(x,y,r)=>{const q=g.createRadialGradient(x,y,10,x,y,r);q.addColorStop(0,'rgba(255,70,60,.75)');q.addColorStop(1,'rgba(255,70,60,0)');g.fillStyle=q;g.fillRect(x-r,y-r,2*r,2*r)};bl(150,640,210);bl(860,660,150);
  g.fillStyle='#fff';g.strokeStyle=K;g.lineWidth=26;g.beginPath();g.ellipse(300,385,172,198,-.06,0,7);g.fill();g.stroke();
  g.strokeStyle='#ff5a50';g.lineWidth=9;for(const[a,b,d,e]of[[150,330,205,350],[160,455,215,435],[300,205,305,255],[415,255,380,295],[450,440,400,425]]){g.beginPath();g.moveTo(a,b);g.lineTo((a+d)/2+8,(b+e)/2-10);g.lineTo(d,e);g.stroke()}
  g.fillStyle='#1c8f3e';g.beginPath();g.arc(318,395,62,0,7);g.fill();g.fillStyle='#08060a';g.beginPath();g.arc(318,395,34,0,7);g.fill();g.fillStyle='#fff';g.beginPath();g.arc(298,372,18,0,7);g.fill();
  g.strokeStyle=K;g.lineWidth=46;g.beginPath();g.moveTo(880,300);g.lineTo(650,395);g.lineTo(870,490);g.stroke();
  g.strokeStyle='#8a2c0c';g.lineWidth=58;g.beginPath();g.moveTo(140,150);g.quadraticCurveTo(290,60,450,120);g.stroke();g.beginPath();g.moveTo(620,215);g.quadraticCurveTo(740,160,900,190);g.stroke();
  g.fillStyle='#4a0712';g.strokeStyle=K;g.lineWidth=26;const lips=()=>{g.beginPath();g.moveTo(330,690);g.quadraticCurveTo(540,590,760,650);g.quadraticCurveTo(800,800,720,930);g.quadraticCurveTo(560,1010,410,940);g.quadraticCurveTo(310,830,330,690);g.closePath();};lips();g.fill();g.save();g.clip();g.fillStyle='#fff';g.beginPath();g.moveTo(300,600);g.lineTo(800,580);g.lineTo(790,720);g.quadraticCurveTo(550,690,330,765);g.closePath();g.fill();g.fillStyle='#ff5b6b';g.beginPath();g.ellipse(565,965,150,110,0,0,7);g.fill();g.restore();lips();g.stroke();
  const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;t.anisotropy=8;return t}
function face(kind){if(kind==='shock')return shocked();const c=document.createElement('canvas');c.width=c.height=1024;const g=c.getContext('2d');g.lineCap='round';g.lineJoin='round';
  const K={warrior:{iris:'#c8461e',brow:'#4a2412',mouth:'shout'},archer:{iris:'#1f9d4a',brow:'#7a2a10',mouth:'smirk'},rogue:{iris:'#b04bff',brow:'#1b1026',mouth:null,glow:1},mage:{iris:'#1d7bff',brow:'#e8ecff',mouth:'grin'}}[kind];
  for(const s of[-1,1]){const x=512+s*205,y=440;g.save();g.translate(x,y);
    g.beginPath();g.ellipse(0,0,112,142,0,0,7);g.save();g.clip();g.fillStyle=K.glow?'#f3dcff':'#fff';g.fillRect(-200,-200,400,400);
    const ix=-s*22,iy=14;let r=g.createRadialGradient(ix,iy+25,10,ix,iy,92);r.addColorStop(0,'#ffffff');r.addColorStop(.25,K.iris);r.addColorStop(1,K.iris);g.fillStyle=r;g.beginPath();g.ellipse(ix,iy,80,104,0,0,7);g.fill();
    g.fillStyle='#0b0710';g.beginPath();g.ellipse(ix,iy,43,62,0,0,7);g.fill();g.fillStyle='#fff';g.beginPath();g.ellipse(ix-24,iy-42,25,30,0,0,7);g.fill();g.beginPath();g.ellipse(ix+28,iy+46,12,15,0,0,7);g.fill();
    g.fillStyle=kind==='rogue'?'#e9b98f':(kind==='mage'?'#ffd9b8':'#f4c08e');g.restore();
    g.lineWidth=20;g.strokeStyle='#120a10';g.beginPath();g.ellipse(0,0,112,142,0,Math.PI*1.02,Math.PI*1.98);g.stroke();g.restore();
    g.strokeStyle=K.brow;g.lineWidth=58;g.beginPath();g.moveTo(512+s*82,330);g.quadraticCurveTo(512+s*200,235,512+s*345,232);g.stroke()}
  if(K.mouth==='shout'){g.fillStyle='#4a0d14';g.strokeStyle='#1d0709';g.lineWidth=16;const lip=()=>{g.beginPath();g.moveTo(375,690);g.quadraticCurveTo(512,655,650,690);g.quadraticCurveTo(640,868,512,872);g.quadraticCurveTo(384,868,375,690);g.closePath();};lip();g.fill();g.save();g.clip();g.fillStyle='#fff';g.fillRect(360,650,310,72);g.fillStyle='#e8545c';g.beginPath();g.ellipse(512,872,92,58,0,0,7);g.fill();g.restore();lip();g.stroke()}
  if(K.mouth==='smirk'){g.strokeStyle='#2a0f0a';g.lineWidth=26;g.beginPath();g.moveTo(420,752);g.quadraticCurveTo(540,800,650,700);g.stroke()}
  if(K.mouth==='grin'){g.fillStyle='#fff';g.strokeStyle='#2a0f0a';g.lineWidth=18;g.beginPath();g.moveTo(370,700);g.quadraticCurveTo(512,740,668,680);g.quadraticCurveTo(650,838,520,838);g.quadraticCurveTo(400,834,370,700);g.closePath();g.fill();g.stroke();g.lineWidth=9;g.beginPath();g.moveTo(388,768);g.quadraticCurveTo(520,790,655,752);g.stroke()}
  const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;t.anisotropy=8;return t}
const R=.74,H=1.42;
function head(kind,skin){const g=new THREE.Group(),p=[],b=.3;p.push(new THREE.Vector2(0,-H/2));for(let i=0;i<=10;i++){const a=-Math.PI/2+i/10*Math.PI/2;p.push(new THREE.Vector2(R-b+Math.cos(a)*b,-H/2+b+Math.sin(a)*b))}for(let i=0;i<=10;i++){const a=i/10*Math.PI/2;p.push(new THREE.Vector2(R-b+Math.cos(a)*b,H/2-b+Math.sin(a)*b))}p.push(new THREE.Vector2(0,H/2));
  add(g,new THREE.LatheGeometry(p,64),two(mat(skin,{roughness:.5,clearcoat:.2})));
  const f=new THREE.MeshPhysicalMaterial({map:face(kind),transparent:true,roughness:.45,side:THREE.FrontSide});if(kind==='rogue'){f.emissive=new THREE.Color(0xffffff);f.emissiveMap=f.map;f.emissiveIntensity=.5}
  add(g,new THREE.CylinderGeometry(R*1.008,R*1.008,H*.86,64,1,true,-1.0,2.0),f,0,-.02,0);return g}
function hood(p,m,rim,open=1.9,s=[1.13,1.22,1.16]){const r=.92,g=new THREE.Group();g.scale.set(...s);g.position.z=-.17;p.add(g);const T=2.45;
  const q=add(g,new THREE.SphereGeometry(r,48,32,Math.PI/2+open/2,Math.PI*2-open,0,T),two(m),0,.02,-.02);
  const e=[];for(const sd of[1,-1]){const a=[];for(let i=1;i<=16;i++){const th=T*(1-(i-1)/16),ph=Math.PI/2+sd*open/2;a.push(V(-r*Math.cos(ph)*Math.sin(th),r*Math.cos(th)+.02,r*Math.sin(ph)*Math.sin(th)-.02))}e.push(sd>0?a:a.reverse())}
  // 이마 쪽을 둥글게 이어 줍니다
  const pts=[...e[0],V(0,r+.05,.12),...e[1]];add(g,new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts),80,.085,12),rim);return g}
function body(p,c){add(p,box(2,2,1.05,.14),c.torso);limb(p,V(-.52,-.9,0),c.lf||V(-.75,-2.9,.3),V(0,0,1),c.leg,c.boot,null,.94,1.02);limb(p,V(.52,-.9,0),c.rf||V(.8,-2.85,-.4),V(0,0,1),c.leg,c.boot,null,.94,1.02)}
const marks={};const mark=(o,n,x=0,y=0,z=0)=>{const e=new THREE.Object3D();e.position.set(x,y,z);o.add(e);marks[n]=e};

function sword(){const g=new THREE.Group(),s=new THREE.Shape();s.moveTo(-.2,0);s.lineTo(-.25,3.5);s.lineTo(0,4.35);s.lineTo(.25,3.5);s.lineTo(.2,0);s.closePath();const e=new THREE.ExtrudeGeometry(s,{depth:.06,bevelEnabled:true,bevelSize:.1,bevelThickness:.1,bevelSegments:1});e.translate(0,.55,-.03);
  add(g,e,metal(0xf4f8ff,.14));add(g,box(.13,3.3,.34,.05),glow(0xffb01e,5),0,2.35,0);add(g,box(1.75,.34,.46,.12),GOLD(),0,.42,0);for(const x of[-.88,.88])add(g,new THREE.SphereGeometry(.25,24,16),GOLD(),x,.42,0);add(g,new THREE.OctahedronGeometry(.24),glow(0xff2a1a,4),0,.42,.2);add(g,new THREE.CylinderGeometry(.15,.15,1.1,20),mat(0x5a1c16),0,-.2,0);add(g,new THREE.SphereGeometry(.24,24,16),GOLD(),0,-.82,0);mark(g,'sword',0,2.6,0);mark(g,'swordTip',0,4.7,0);return g}
function warrior(o){const g=new THREE.Group(),red=mat(0xd3201c),dark=mat(0x5a1210),skin=mat(0xf4b98a),st=STEEL(),au=GOLD();
  body(g,{torso:red,leg:dark,boot:st});add(g,box(2.14,1.35,1.24,.22),st,0,.4,0);add(g,box(2.2,.2,1.3,.08),au,0,-.3,0);add(g,star(4,.42,.16,.1),au,0,.42,.66);add(g,box(2.12,.32,1.16,.08),mat(0x3b1a12),0,-.72,0);add(g,box(.5,.44,.2,.08),au,0,-.72,.58);
  const cape=add(g,box(2.1,3.4,.14,.07),mat(0xa80f14),0,-.75,-.75,.22);
  for(const s of[-1,1]){const q=add(g,new THREE.SphereGeometry(.78,40,20,0,7,0,1.6),two(STEEL()),s*1.5,.55,0,0,0,-s*.3);add(g,new THREE.TorusGeometry(.77,.09,14,40),au,s*1.5,.54,0,Math.PI/2,s*.3,0)}
  const h=head('warrior',0xf4b98a);h.position.y=1.76;h.rotation.set(...(o.look||[0,0,0]));if(o.big){h.scale.setScalar(o.big);h.position.y=1.0+.76*o.big}g.add(h);
  const he=new THREE.Group();h.add(he);he.position.z=-.16;const r=.96;add(he,new THREE.SphereGeometry(r,56,36,Math.PI/2+.86,Math.PI*2-1.72,0,2.35),two(STEEL()),0,.05,-.02).scale.set(1,1.1,1.02);
  add(he,new THREE.SphereGeometry(r*1.015,48,16,0,7,0,.82),two(STEEL()),0,.06,-.02).scale.set(1,1.1,1.02);
  const band=add(he,new THREE.TorusGeometry(.79,.1,16,64),au,0,.7,0,Math.PI/2);band.scale.set(.95,.97,1);
  for(const s of[-1,1]){const a=[];for(let i=0;i<=12;i++){const th=.85+i/12*1.5,ph=Math.PI/2+s*.86;a.push(V(-r*Math.cos(ph)*Math.sin(th),r*1.1*Math.cos(th)+.05,r*1.02*Math.sin(ph)*Math.sin(th)-.02))}add(he,new THREE.TubeGeometry(new THREE.CatmullRomCurve3(a),30,.075,12),au)}
  add(he,taper([V(0,1.0,.45),V(0,1.65,.35),V(0,1.95,-.35),V(0,1.55,-1.15),V(0,.6,-1.6)],[.2,.36,.42,.34,.05],.62),mat(0xe8231e,{roughness:.7,clearcoat:0}));
  const L=limb(g,V(-1.5,.6,0),o.l,o.lp||V(-1,-.3,-.4),red,st,st),Rr=limb(g,V(1.5,.6,0),o.r,o.rp||V(1,-.4,-.3),red,st,st);
  if(o.bare)return g;
  const sw=sword();sw.position.copy(o.sh==='l'?L:Rr);sw.quaternion.setFromUnitVectors(UP,o.dir.clone().normalize());sw.rotateY(o.tw||0);g.add(sw);
  if(o.shield){const s=new THREE.Group(),q=new THREE.Shape();q.moveTo(-1.1,1.1);q.quadraticCurveTo(0,1.45,1.1,1.1);q.quadraticCurveTo(1.2,-.6,0,-1.65);q.quadraticCurveTo(-1.2,-.6,-1.1,1.1);const ex=(d,b)=>new THREE.ExtrudeGeometry(q,{depth:d,bevelEnabled:true,bevelSize:b,bevelThickness:.08,bevelSegments:4});add(s,ex(.16,.12),au);add(s,ex(.12,.0),red,0,0,.16).scale.set(.86,.86,1);add(s,star(4,.75,.24,.1),au,0,-.05,.42);s.position.copy(o.sh==='l'?Rr:L).add(V(0,-.1,.55));s.rotation.set(...o.shield);g.add(s)}
  return g}
function archer(o){const g=new THREE.Group(),gr=mat(0x1f9a3c),dk=mat(0x0f5a28),br=mat(0x7a4420),skin=mat(0xf6c79b),au=GOLD();
  body(g,{torso:gr,leg:br,boot:mat(0x4a2a16)});add(g,box(2.1,.34,1.16,.08),br,0,-.7,0);add(g,box(.44,.42,.18,.08),au,0,-.7,.58);add(g,box(.36,2.5,.12,.05),br,0,.05,.54,0,0,.72);
  const h=head(o.face||'archer',0xf6c79b);h.position.y=1.76;h.rotation.set(...(o.look||[0,0,0]));if(o.big){h.scale.setScalar(o.big);h.position.y=1.0+.76*o.big}g.add(h);
  hood(h,mat(0x178a35,{roughness:.6}),mat(0xffc93c,{metalness:.7,roughness:.3}));add(h,taper([V(0,.95,-.45),V(0,1.1,-1.0),V(0,.75,-1.5)],[.55,.34,.04]),gr);
  const hair=mat(0xc8431a,{roughness:.5});for(const[x,y,dx,l,w]of o.face==='shock'?[[-.5,.78,-.12,.2,.17],[-.2,.84,-.1,.24,.2],[.14,.86,.1,.3,.21],[.46,.8,.16,.3,.18]]:[[-.42,.82,-.18,.55,.2],[-.12,.86,-.1,.66,.22],[.2,.86,.16,.52,.21],[.48,.8,.2,.42,.17]])add(h,taper([V(x,y,.45),V(x+dx*.5,y-.1,.82),V(x+dx,y-l,.84)],[w,w*.9,.02],.6),hair);
  const cl=add(g,box(2.3,.5,1.35,.22),dk,0,.86,0);
  const bh=limb(g,V(o.bs*1.5,.6,0),o.bow,V(o.bs,-.6,0),gr,br,skin),sh=limb(g,V(-o.bs*1.5,.6,0),o.str,V(-o.bs,.35,-.7),gr,br,skin);
  if(o.nobow)return g;
  const b=new THREE.Group();b.position.copy(bh);const dir=bh.clone().sub(sh).normalize();b.quaternion.setFromRotationMatrix(new THREE.Matrix4().lookAt(dir,V(0,0,0),(o.up||V(0,1,0))));g.add(b);
  const wood=mat(0x8a4a1c),gl=glow(0x3dff6e,3.2);for(const s of[-1,1]){add(b,taper([V(0,s*.3,.05),V(0,s*1.1,.12),V(0,s*1.85,-.4),V(0,s*2.35,-.75),V(0,s*2.6,-.55)],[.17,.17,.13,.09,.04]),wood);add(b,taper([V(0,s*.5,.2),V(0,s*1.1,.27),V(0,s*1.75,-.2)],[.05,.07,.02]),gl);add(b,new THREE.SphereGeometry(.13,16,12),au,0,s*2.35,-.75)}
  add(b,new THREE.CylinderGeometry(.2,.2,.8,20),au);b.updateMatrixWorld(true);
  const nock=b.worldToLocal(sh.clone());for(const s of[-1,1]){const a=V(0,s*2.35,-.75);const v=nock.clone().sub(a);const c=add(b,new THREE.CylinderGeometry(.03,.03,v.length(),8),glow(0xd8ffe0,1.6));c.position.copy(a).lerp(nock,.5);c.quaternion.setFromUnitVectors(UP,v.normalize())}
  const tip=V(0,0,1.15),A=nock.clone(),v=tip.clone().sub(A);const sf=add(b,new THREE.CylinderGeometry(.055,.055,v.length(),12),mat(0xf0e2c0));sf.position.copy(A).lerp(tip,.5);sf.quaternion.setFromUnitVectors(UP,v.clone().normalize());
  const hd=add(b,new THREE.ConeGeometry(.24,.75,4),glow(0x52ff86,4));hd.position.copy(tip).addScaledVector(v.normalize(),.3);hd.quaternion.setFromUnitVectors(UP,v);const e=new THREE.Object3D();e.position.copy(hd.position);b.add(e);marks.arrow=e;return g}
function shuriken(s=1){const g=new THREE.Group();add(g,star(4,.95,.27,.08,.05),metal(0xdfe4f2,.18));add(g,new THREE.TorusGeometry(.2,.07,12,28),glow(0xb23cff,4),0,0,.08);add(g,star(4,.5,.13,.17,.01),glow(0x9a2cff,2.5));g.scale.setScalar(s);return g}
function rogue(o){const g=new THREE.Group(),pu=mat(0x4a2187),dk=mat(0x1d1330),ac=mat(0xa23cff);
  body(g,{torso:dk,leg:dk,boot:pu,lf:o.lf,rf:o.rf});add(g,box(2.08,.3,1.14,.08),ac,0,-.68,0);for(const s of[-1,1])add(g,box(.3,2.3,.12,.05),pu,0,.1,.54,0,0,s*.7);add(g,box(.42,.42,.18,.08),metal(0xdfe4f2),0,.1,.6,0,0,.78);
  const h=head('rogue',0xeab58a);h.position.y=1.76;h.rotation.set(...(o.look||[0,0,0]));if(o.big){h.scale.setScalar(o.big);h.position.y=1.0+.76*o.big}g.add(h);
  add(h,new THREE.CylinderGeometry(R*1.07,R*1.02,.62,64,1,true),two(dk),0,-.4,0);hood(h,mat(0x3a1870,{roughness:.6}),ac,1.95);add(h,taper([V(0,.95,-.4),V(0,1.15,-1.0),V(0,.8,-1.55)],[.55,.34,.04]),pu);
  add(g,box(2.0,.55,1.4,.25),ac,0,.95,0);add(g,taper([V(.3,1,-.6),V(1.2,1.3,-1.5),V(2.3,.9,-2.0),V(3.3,1.5,-2.2)],[.3,.38,.34,.04],.25),ac);
  const L=limb(g,V(-1.5,.6,0),o.l,V(-1,-.2,-.5),dk,pu,dk),Q=limb(g,V(1.5,.6,0),o.r,V(1,-.2,-.5),dk,pu,dk);
  if(o.bare)return g;
  const s=shuriken(o.ss||1);s.position.copy(o.main==='l'?L:Q).add(o.so||V(0,.3,.6));s.rotation.set(...(o.sr||[.2,.3,.3]));g.add(s);mark(s,'shuriken');
  const d=new THREE.Group();add(d,taper([V(0,.2,0),V(0,.9,.02),V(0,1.75,.12)],[.2,.2,.01],.3),metal(0xe8ecfa,.15));add(d,box(.7,.14,.26,.05),GOLD(),0,.18,0);add(d,new THREE.CylinderGeometry(.11,.11,.7,16),ac,0,-.15,0);d.scale.setScalar(o.ds||1);mark(d,'dagger',0,1.1,0);d.position.copy(o.main==='l'?Q:L);d.quaternion.setFromUnitVectors(UP,(o.dd||V(.3,.6,.7)).normalize());g.add(d);return g}
function mage(o){const g=new THREE.Group(),bl=mat(0x1746c9),nv=mat(0x0e2470),sk=0xffd3ae,au=GOLD();
  body(g,{torso:bl,leg:nv,boot:nv,lf:V(-.45,-2.92,-.1),rf:V(.45,-2.92,-.1)});add(g,box(2.08,.28,1.14,.08),au,0,-.6,0);add(g,box(.6,2.02,.14,.05),nv,0,0,.5);for(const x of[-.34,.34])add(g,box(.09,2.02,.1,.04),au,x,0,.56);
  add(g,new THREE.CylinderGeometry(1.12,1.75,2.3,40,1,true),two(bl),0,-1.9,0).scale.z=.75;add(g,box(2.35,.45,1.35,.2),au,0,.88,0);add(g,new THREE.OctahedronGeometry(.27),glow(0x39c6ff,3),0,.72,.74);
  const h=head('mage',sk);h.position.y=1.76;h.rotation.set(...(o.look||[0,0,0]));g.add(h);const hair=mat(0xe9eeff,{roughness:.5});
  for(const[x,y,dx,l,w]of[[-.52,.6,-.2,.62,.22],[-.2,.66,-.12,.48,.22],[.14,.66,.14,.55,.22],[.48,.6,.22,.66,.22]])add(h,taper([V(x,y,.42),V(x+dx*.5,y-.08,.8),V(x+dx,y-l,.84)],[w,w*.9,.02],.6),hair);
  add(h,new THREE.SphereGeometry(.83,40,24,Math.PI/2+.95,Math.PI*2-1.9,0,2.3),two(hair),0,.02,-.02);
  const ht=new THREE.Group();ht.position.y=.62;ht.rotation.set(-.12,0,o.tilt||.08);h.add(ht);const br=[];for(let i=0;i<=16;i++){const t=i/16;br.push(new THREE.Vector2(.6+t*1.0,.12*Math.sin(t*3.1)-t*t*.12))}for(let i=16;i>=0;i--){const t=i/16;br.push(new THREE.Vector2(.6+t*1.0,.12*Math.sin(t*3.1)-t*t*.12-.13))}
  add(ht,new THREE.LatheGeometry(br,72),two(mat(0x1a4fe0,{roughness:.5})));const b=o.bend||1;add(ht,taper([V(0,-.05,0),V(0,.6,-.02),V(b*.1,1.2,-.1),V(b*.45,1.75,-.2),V(b*.95,1.95,-.25)],[.86,.68,.46,.25,.03],1,40),mat(0x1a4fe0,{roughness:.5}));
  add(ht,new THREE.TorusGeometry(.82,.13,16,64),au,0,.16,0,Math.PI/2);add(ht,star(5,.36,.17,.1),glow(0xffd84a,2.2),0,.3,.86,-.12);
  const L=limb(g,V(-1.5,.6,0),o.l,V(-1,-.5,-.3),bl,bl,mat(sk)),Q=limb(g,V(1.5,.6,0),o.r,V(1,-.5,-.3),bl,bl,mat(sk));
  const F=o.main==='l'?L:Q,E=o.main==='l'?Q:L,f=new THREE.Group();f.position.copy(F).add(o.fo||V(0,.95,.35));f.scale.setScalar(o.fs||1);g.add(f);
  add(f,new THREE.SphereGeometry(.5,32,24),glow(0xffd23a,5));const rnd=(i,k)=>{const q=Math.sin(i*127.1+k*311.7)*43758.5453;return q-Math.floor(q)};
  const fm=fireMat();for(let i=0;i<34;i++){const a=i*2.4,y=1-2*(i+.5)/34,q=Math.sqrt(1-y*y),d=V(Math.cos(a)*q,y,Math.sin(a)*q),l=.22+rnd(i,1)*.3+Math.max(0,y)*.75;const t=d.clone().multiplyScalar(.5+l).add(V((rnd(i,2)-.5)*.3,.5,(rnd(i,3)-.5)*.3));add(f,taper([d.clone().multiplyScalar(.25),d.clone().multiplyScalar(.62).add(V(0,.05,0)),t],[.26,.21,.01]),fm)}
  mark(f,'fire');const pl=new THREE.PointLight(0xff7a20,14);pl.position.copy(f.position).add(V(0,.2,1.1));if(!o.nolight)g.add(pl);
  if(o.ice){const c=new THREE.Group();c.position.copy(E).add(V(0,.8,.3));for(const[x,y,z,s,rz]of[[0,.2,0,1,0],[-.35,-.05,.05,.6,.5],[.36,-.05,.05,.65,-.5]]){const q=add(c,new THREE.OctahedronGeometry(.42),mat(0x8fe6ff,{emissive:0x24a8ff,emissiveIntensity:.9,roughness:.08}),x,y,z,0,.4,rz);q.scale.set(s*.6,s*1.7,s*.6)}g.add(c);mark(c,'ice')}
  return g}
// 참치: +X가 머리. 길이 방향으로 굵기가 변하는 납작한 몸통
function tuna(){const g=new THREE.Group(),c=document.createElement('canvas');c.width=1024;c.height=512;const q=c.getContext('2d'),G=q.createLinearGradient(0,0,0,512);
  for(const[a,b]of[[0,'#ffffff'],[.13,'#f2fbff'],[.24,'#8fdcff'],[.33,'#2a9bff'],[.42,'#0b4fe0'],[.5,'#0a34a8']]){G.addColorStop(a,b);G.addColorStop(1-a,b)}q.fillStyle=G;q.fillRect(0,0,1024,512);
  q.strokeStyle='rgba(6,40,130,.55)';q.lineWidth=9;for(const y of[135,377]){q.beginPath();q.moveTo(735,y-62);q.quadraticCurveTo(690,y,735,y+62);q.stroke()}
  const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;const N=72,M=56,pos=[],uv=[],id=[];
  const rad=t=>{const k=[[0,.2],[.1,.24],[.28,.72],[.5,1.16],[.68,1.32],[.84,1.18],[.94,.82],[.985,.46],[1,.3]];let i=0;while(i<k.length-2&&t>k[i+1][0])i++;let u=(t-k[i][0])/(k[i+1][0]-k[i][0]);const m=j=>{const a=k[Math.max(0,j-1)],b=k[Math.min(k.length-1,j+1)];return(b[1]-a[1])/(b[0]-a[0])},h=k[i+1][0]-k[i][0];const u2=u*u,u3=u2*u;return(2*u3-3*u2+1)*k[i][1]+(u3-2*u2+u)*h*m(i)+(-2*u3+3*u2)*k[i+1][1]+(u3-u2)*h*m(i+1)};
  for(let i=0;i<=N;i++)for(let j=0;j<=M;j++){const t=i/N,a=-Math.PI/2+j/M*Math.PI*2,r=Math.max(.02,rad(t));pos.push(-3.6+t*6.4,Math.sin(a)*r,Math.cos(a)*r*.74);uv.push(t,j/M)}
  for(let i=0;i<N;i++)for(let j=0;j<M;j++){const a=i*(M+1)+j,b=a+1,d=a+M+1,e=d+1;id.push(a,d,b,b,d,e)}
  const B=new THREE.BufferGeometry();B.setAttribute('position',new THREE.Float32BufferAttribute(pos,3));B.setAttribute('uv',new THREE.Float32BufferAttribute(uv,2));B.setIndex(id);B.computeVertexNormals();
  add(g,B,two(new THREE.MeshPhysicalMaterial({map:t,roughness:.16,metalness:.05,clearcoat:1,clearcoatRoughness:.06})));
  const fm=two(mat(0x0a3cc0,{roughness:.25,clearcoat:.8})),fin=(pts,d=.1)=>{const s=new THREE.Shape();s.moveTo(...pts[0]);for(let i=1;i<pts.length;i+=2)s.quadraticCurveTo(...pts[i],...pts[i+1]);const e=new THREE.ExtrudeGeometry(s,{depth:d,bevelEnabled:true,bevelSize:.05,bevelThickness:.05,bevelSegments:3,curveSegments:16});e.translate(0,0,-d/2);return e};
  add(g,fin([[1.0,1.15],[.5,2.3],[-.7,2.35],[-.1,1.7],[-.5,.9],[.2,1.1],[1.0,1.15]]),fm);
  add(g,fin([[-3.3,0],[-3.9,1.1],[-4.9,1.7],[-4.2,.5],[-4.25,0],[-4.2,-.5],[-4.9,-1.7],[-3.9,-1.1],[-3.3,0]]),fm);
  add(g,fin([[0,0],[-.5,-.9],[-1.75,-1.15],[-1.3,-.4],[-1.1,.3],[-.5,.3],[0,0]]),fm,.95,-.35,.98,.35,-.25,.1);
  const E=new THREE.Group();E.position.set(1.72,.34,.72);E.rotation.set(-.12,.3,0);g.add(E);add(E,new THREE.SphereGeometry(.47,48,32),mat(0xffffff,{roughness:.12,clearcoat:1}),0,0,0).scale.z=.62;add(E,new THREE.SphereGeometry(.24,32,24),mat(0x07060c,{roughness:.08,clearcoat:1}),.1,-.04,.2).scale.z=.5;add(E,new THREE.SphereGeometry(.085,20,16),glow(0xffffff,5),.02,.07,.325);
  const ring=add(E,new THREE.TorusGeometry(.46,.045,12,48),mat(0x082a86),0,0,.02);
  const lip=add(g,new THREE.TorusGeometry(.3,.13,20,40),mat(0x8fd0ff,{roughness:.2,clearcoat:1}),2.8,0,0,0,Math.PI/2);lip.scale.set(.85,1.1,1);add(g,new THREE.SphereGeometry(.26,24,16),mat(0x3a0a1c),2.74,0,0).scale.x=.4;mark(g,'nose',2.9,0,0);
  return g}
const ice=(s,x,y,z,k,a)=>{const o=add(s,new THREE.OctahedronGeometry(.42),mat(0xb8f4ff,{emissive:0x38c8ff,emissiveIntensity:.55,roughness:.05,clearcoat:1}),x,y,z,a,a*1.7,a*2.3);o.scale.set(k,k*1.5,k)};
// 카메라 앞에 따로 그리는 칼 쥔 손: a는 손, b는 칼끝, e는 화면 밖 팔꿈치
function strike(S,make,a,b,e,sleeve,hand,k=1,tw=0){const s=new THREE.Group();s.userData.front=true;S.add(s);const w=make(),v=b.clone().sub(a).normalize();w.position.copy(a);w.quaternion.setFromUnitVectors(UP,v);w.rotateY(tw);w.scale.setScalar(k);s.add(w);seg(s,e,a,1.0,sleeve,.0);const h=add(s,box(1.12,.95,1.12,.25),hand);h.position.copy(a);h.quaternion.copy(w.quaternion)}
function katana(){const g=new THREE.Group(),s=new THREE.Shape();s.moveTo(-.17,.3);s.quadraticCurveTo(-.34,2.6,.18,5.0);s.quadraticCurveTo(.42,2.6,.25,.3);s.closePath();const e=new THREE.ExtrudeGeometry(s,{depth:.05,bevelEnabled:true,bevelSize:.07,bevelThickness:.08,bevelSegments:1,curveSegments:24});e.translate(0,0,-.03);add(g,e,metal(0xf1ecff,.14));
  const q=new THREE.Shape();q.moveTo(-.12,.5);q.quadraticCurveTo(-.28,2.6,.1,4.5);q.quadraticCurveTo(-.06,2.6,0,.5);q.closePath();add(g,new THREE.ExtrudeGeometry(q,{depth:.3,bevelEnabled:false,curveSegments:24}),glow(0xb43cff,5),0,0,-.15);
  add(g,new THREE.CylinderGeometry(.62,.62,.18,8),GOLD(),0,.28,0);add(g,new THREE.CylinderGeometry(.17,.17,1.4,20),mat(0x5a1fb0),0,-.45,0);add(g,new THREE.SphereGeometry(.24,24,16),GOLD(),0,-1.15,0);return g}
const place=(g,x,y,z,ry=0,rx=0,rz=0,s=1)=>{g.position.set(x,y,z);g.rotation.set(rx,ry,rz,'YXZ');g.scale.setScalar(s);return g};

export const LAYOUT={
 duel:{w:1024,h:1024,fov:30,cam:[0,0,13],at:[0,0,0],build:s=>{
  s.add(place(warrior({big:1.4,bare:1,l:V(-1.9,-.9,.6),r:V(1.7,-.9,.5),look:[.1,.36,-.1]}),-1.86,-1.72,-.3,.16,.06,-.1,1.16));
  s.add(place(rogue({big:1.4,bare:1,l:V(-1.8,-.9,.5),r:V(1.9,-.9,.6),look:[.1,-.36,.1]}),1.9,-1.72,-.5,-.16,.06,.1,1.18));
  strike(s,sword,V(-2.0,-2.45,2.5),V(2.15,-.2,2.5),V(-3.2,-3.8,1.6),STEEL(),STEEL(),1.02,.25);
  strike(s,katana,V(2.0,-2.45,2.85),V(-2.15,-.2,2.85),V(3.2,-3.8,1.9),mat(0x4a2187),mat(0x1d1330),1.02,-.25);
  {const e=new THREE.Object3D();e.position.set(0,-1.33,2.9);s.add(e);marks.clash=e}}},
 tuna:{w:1024,h:1024,fov:30,cam:[0,0,13],at:[0,0,0],build:s=>{
  s.add(place(archer({face:'shock',nobow:1,big:1.5,bs:1,bow:V(3.4,1.9,.8),str:V(-2.6,-2.4,-1.5),look:[.03,-.16,-.06]}),.68,-3.2,-.7,0,0,-.19,1.62));
  const t=tuna();t.position.set(-2.62,-1.62,2.0);t.rotation.set(.1,.14,.44);t.scale.setScalar(1.06);s.add(t);
  [[-1.45,1.75,2.2,.5,.4],[-.75,1.35,2.9,.3,1.2],[-2.3,2.35,1.2,.42,2.1],[.75,-1.75,3.1,.4,.8],[1.75,-2.2,2.8,.5,1.9],[-2.75,1.0,1.9,.26,2.6],[.5,-2.5,3.0,.3,2.2]].forEach(a=>ice(s,...a))}},
 icon:{w:1024,h:1024,fov:32,cam:[0,.1,16.4],at:[0,.86,0],build:s=>{
  s.add(place(warrior({l:V(-1.7,-.5,1.5),r:V(1.5,-.55,1.75),dir:V(-.9,.42,.2),tw:.35,look:[-.05,-.06,.07]}),-.35,-1.95,3.4,.16,.1,.05,1.08));
  s.add(place(archer({bs:-1,bow:V(-1.05,.3,2.05),str:V(1.05,.8,.75),up:V(-.42,1,0),look:[.02,.16,-.08]}),-2.85,.75,-.2,.22,.08,.13,1.08));
  s.add(place(mage({main:'l',l:V(-1.25,-.75,2.0),r:V(1.5,.1,1.5),fo:V(-.3,.85,.35),fs:.85,ice:1,look:[.05,-.18,.09],bend:.8,tilt:.05}),2.85,.45,-.1,-.24,.08,-.1,1.08));
  s.add(place(rogue({main:'l',l:V(-2.2,1.2,1.4),r:V(2.0,1.5,.7),ss:1.3,look:[.12,.04,-.1],lf:V(-1.1,-2,-.8),rf:V(1.1,-2,-.6),dd:V(.75,.7,.2)}),.15,2.8,-2.4,0,.28,-.08,1.08));}},
 thumb:{w:1920,h:1080,fov:32,cam:[0,-.6,17.9],at:[0,.08,0],build:s=>{
  s.add(place(archer({bs:-1,bow:V(-1.25,.3,1.95),str:V(1.0,.8,.75),up:V(-.42,1,0),look:[0,.22,-.08]}),-6.75,.1,-.3,.36,.05,.12,1.18));
  s.add(place(warrior({l:V(-1.75,-.55,1.7),r:V(1.35,-.5,1.6),sh:'l',dir:V(-.2,1,.12),tw:.35,look:[0,.05,-.06],shield:[.05,.3,-.12],lf:V(-1.1,-2.8,.6),rf:V(1.1,-2.7,-.6)}),-1.75,-.15,1.1,.12,.06,-.04,1.2));
  s.add(place(mage({main:'r',l:V(-1.5,-.35,1.7),r:V(1.6,-.55,1.8),fo:V(.15,.85,.3),fs:.85,ice:1,look:[.03,-.02,.06],bend:-.8,tilt:-.03}),2.35,.1,.7,-.04,.06,.04,1.18));
  s.add(place(rogue({main:'r',l:V(-1.6,-.7,1.2),r:V(1.7,1.0,1.7),ss:1.2,look:[.06,-.2,-.08],lf:V(-1.3,-1.9,-.9),rf:V(1.2,-2.0,.3),dd:V(-.5,.6,.6)}),7.05,.75,-.5,-.36,.15,-.1,1.18));}},
};
const Q=new URLSearchParams(location.search),name=Q.get('l')||'icon',L=LAYOUT[name],Z=+(Q.get('z')||1);L.w=Math.round(L.w*Z);L.h=Math.round(L.h*Z);
export {warrior,archer,rogue,mage,shuriken,place,V};
export async function run(L,samples){
 const r=new THREE.WebGLRenderer({antialias:true,preserveDrawingBuffer:true,alpha:true});r.setPixelRatio(1);r.setSize(L.w,L.h);document.body.appendChild(r.domElement);r.toneMapping=THREE.NeutralToneMapping;r.toneMappingExposure=1.0;
 const s=new THREE.Scene(),c=new THREE.PerspectiveCamera(L.fov,L.w/L.h,.1,200);c.position.set(...L.cam);c.lookAt(...L.at);c.updateMatrixWorld();L.build(s);
 const E=new Float32Array(64*32*4);for(let y=0;y<32;y++)for(let x=0;x<64;x++){const t=y/31,u=x/64,i=(y*64+x)*4;const a=[.34,.28,.52],b=[.75,.88,1.25];const side=.5+.5*Math.cos((u-.0)*6.283);for(let k=0;k<3;k++)E[i+k]=(a[k]+(b[k]-a[k])*t)*(.55+.3*side);E[i+3]=1}
 const env=new THREE.DataTexture(E,64,32,THREE.RGBAFormat,THREE.FloatType);env.mapping=THREE.EquirectangularReflectionMapping;env.needsUpdate=true;env.minFilter=env.magFilter=THREE.LinearFilter;env.wrapS=THREE.RepeatWrapping;s.environment=env;s.environmentIntensity=.95;
 const rect=(col,i,w,h,p,t)=>{const l=new THREE.RectAreaLight(col,i,w,h);l.position.set(...p);l.lookAt(...t);s.add(l)};
 rect(0xfff0dc,15,7,7,[-7,9,14],[0,.5,0]);rect(0xffe9d8,5.5,12,8,[3,-1,17],[0,.8,0]);rect(0xff3fa0,26,5,10,[-11,5,-8],[0,1,0]);rect(0x3f9bff,30,5,10,[11,6,-8],[0,1,0]);
 const T=()=>r.domElement.toDataURL('image/png');const out={};s.updateMatrixWorld(true);
 const pts={};for(const k in marks){const v=marks[k].getWorldPosition(new THREE.Vector3());const d=v.distanceTo(c.position);v.project(c);pts[k]=[(v.x+1)/2,(1-v.y)/2,1/(d*Math.tan(L.fov*Math.PI/360)*2)]}out.pts=pts;
 // 배경과 합칠 가림판
 const keep=[];s.traverse(o=>{if(o.isMesh)keep.push([o,o.material])});const wm=new THREE.MeshBasicMaterial({color:0xffffff,side:THREE.DoubleSide});r.toneMapping=THREE.NoToneMapping;keep.forEach(([o])=>{o.material=wm});const e0=s.environment;r.setClearColor(0,1);r.render(s,c);out.mask=T();const fr=s.children.filter(o=>o.userData.front);if(fr.length){const off=s.children.filter(o=>!o.userData.front&&o.visible);off.forEach(o=>o.visible=false);r.render(s,c);out.front=T();off.forEach(o=>o.visible=true)}keep.forEach(([o,m])=>{o.material=m});r.toneMapping=THREE.NeutralToneMapping;
 r.setClearColor(0,1);
 if(samples<=0){s.background=new THREE.Color(0x33405a);s.add(new THREE.HemisphereLight(0xffffff,0x888888,2));const d=new THREE.DirectionalLight(0xffffff,2);d.position.set(-6,8,12);s.add(d);r.render(s,c);out.beauty=T();out.ms=0;return out}
 const p=new WebGLPathTracer(r);p.bounces=5;p.filterGlossyFactor=.6;p.tiles.set(2,2);p.renderScale=1;p.dynamicLowRes=false;p.rasterizeScene=false;p.renderDelay=0;p.fadeDuration=0;p.minSamples=1;s.background=new THREE.Color(0x000000);p.setScene(s,c);
 const t0=performance.now();while(p.samples<samples){p.renderSample();if((Math.floor(p.samples*4)%8)===0)await new Promise(q=>setTimeout(q))}
 out.beauty=T();out.ms=performance.now()-t0;return out}
window.go=(n)=>run(L,n);window.ready=true;
