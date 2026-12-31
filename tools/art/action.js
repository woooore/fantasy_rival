// 액션 썸네일용 장면. scene.js의 캐릭터에 새 표정, 포즈, 무기를 입혀 GLB로 내보내고 render.py(블렌더)가 그립니다
import * as THREE from 'three';
import { GLTFExporter } from 'three/addons/exporters/GLTFExporter.js';
import { warrior, archer, rogue, mage, V, marks, mat, metal, glow, add, box, star, taper, two } from './scene.js';
const UP = V(0, 1, 0);

// ---------- 표정 ----------
function face(kind, iris, brow) {
  const c = document.createElement('canvas'); c.width = c.height = 1024;
  const g = c.getContext('2d'); g.lineCap = g.lineJoin = 'round';
  const el = (x, y, a, b, f, r = 0) => { g.fillStyle = f; g.beginPath(); g.ellipse(x, y, a, b, r, 0, 7); g.fill(); };
  const path = (f, st, w, fn) => { g.beginPath(); fn(); if (f) { g.fillStyle = f; g.fill(); } if (st) { g.strokeStyle = st; g.lineWidth = w; g.stroke(); } };
  if (kind === 'king') {
    for (const s of [-1, 1]) for (const [k, col] of [[1.5, 'rgba(150,40,255,.35)'], [1.2, '#a33bff'], [.86, '#f0c8ff'], [.55, '#ffffff']])
      path(col, null, 0, () => { const x = 512 + s * 205, y = 430, w = 150 * k, h = 78 * k; g.moveTo(x - s * w, y + h * .55); g.quadraticCurveTo(x, y - h * .1, x + s * w, y - h * 1.35); g.quadraticCurveTo(x + s * w * .8, y + h * 1.05, x - s * w, y + h * .55); });
    const teeth = (k, col) => path(col, null, 0, () => { const n = 9; for (let i = 0; i <= n; i++) { const t = i / n * 2 - 1, y = 690 + (1 - t * t) * 78; g[i ? 'lineTo' : 'moveTo'](512 + t * 285, y + (i % 2 ? 42 : -26) * k); } for (let i = n; i >= 0; i--) { const t = i / n * 2 - 1, y = 690 + (1 - t * t) * 78; g.lineTo(512 + t * 285, y + (i % 2 ? 62 : 2) * k + 14); } g.closePath(); });
    teeth(1.35, '#8a2cff'); teeth(1, '#f3d2ff');
    return c;
  }
  const big = kind === 'scream' || kind === 'hit', rage = kind === 'rage' || kind === 'evil';
  for (const s of [-1, 1]) {
    const x = 512 + s * 208, y = 420, a = big ? 150 : 132, b = big ? 188 : 150;
    if (kind === 'hit' && s > 0) { // 한쪽 눈은 질끈
      path(null, '#1a0d12', 44, () => { g.moveTo(x + 120, y - 90); g.lineTo(x - 90, y + 5); g.lineTo(x + 120, y + 100); });
    } else {
      g.save(); g.beginPath(); g.ellipse(x, y, a, b, 0, 0, 7); g.clip();
      g.fillStyle = kind === 'evil' ? '#f0d6ff' : '#fff'; g.fillRect(0, 0, 1024, 1024);
      const k = big ? .5 : 1, ix = x - s * (big ? 6 : 30), iy = y + (big ? 0 : 22);
      const r = g.createRadialGradient(ix, iy + 40 * k, 4, ix, iy, 104 * k); r.addColorStop(0, '#fff6d8'); r.addColorStop(.32, iris); r.addColorStop(1, iris);
      el(ix, iy, 92 * k, 116 * k, '#160a10'); el(ix, iy, 82 * k, 106 * k, r); el(ix, iy, 42 * k, 60 * k, '#0b0710');
      el(ix - 28 * k, iy - 46 * k, 28 * k, 34 * k, '#fff'); el(ix + 30 * k, iy + 50 * k, 14 * k, 17 * k, '#fff');
      if (rage) path('rgba(20,6,20,.30)', null, 0, () => { g.moveTo(x - s * 160, y - 30); g.lineTo(x + s * 170, y - 170); g.lineTo(x, y - 260); g.closePath(); });
      if (big) { g.strokeStyle = '#ff5a5a'; g.lineWidth = 7; for (const [p, q] of [[-1, -.5], [-1, .3], [1, .5], [1, -.2]]) { g.beginPath(); g.moveTo(x + p * a, y + q * b); g.lineTo(x + p * a * .74, y + q * b * .8); g.lineTo(x + p * a * .62, y + q * b * .95); g.stroke(); } }
      g.restore();
      path(null, '#160a10', 24, () => g.ellipse(x, y, a, b, 0, big ? 0 : Math.PI * 1.0, big ? 7 : Math.PI * 2));
      if (!big) path(null, 'rgba(60,20,20,.55)', 10, () => g.ellipse(x, y, a, b, 0, .25, Math.PI - .25));
    }
    g.fillStyle = brow; g.beginPath(); // 눈썹
    if (big) { g.moveTo(x - s * 130, 150); g.quadraticCurveTo(x, 95, x + s * 150, 205); g.lineTo(x + s * 142, 245); g.quadraticCurveTo(x, 150, x - s * 128, 212); }
    else { g.moveTo(x - s * 158, 372); g.lineTo(x - s * 140, 292); g.quadraticCurveTo(x + s * 40, 188, x + s * 196, 176); g.quadraticCurveTo(x + s * 60, 262, x - s * 158, 372); }
    g.closePath(); g.fill();
  }
  if (rage) { path('rgba(120,30,10,.45)', null, 0, () => { g.moveTo(488, 300); g.lineTo(500, 372); g.lineTo(508, 300); g.moveTo(516, 300); g.lineTo(526, 372); g.lineTo(538, 300); }); }
  const mouth = fn => { path('#3d0710', null, 0, fn); g.save(); g.beginPath(); fn(); g.clip(); };
  if (kind === 'rage') { // 이를 악물고 소리치는 입
    const f = () => { g.moveTo(318, 690); g.quadraticCurveTo(512, 628, 706, 690); g.quadraticCurveTo(742, 800, 668, 888); g.quadraticCurveTo(512, 930, 356, 888); g.quadraticCurveTo(282, 800, 318, 690); g.closePath(); };
    mouth(f); el(512, 900, 130, 70, '#e8545c'); g.fillStyle = '#fff'; g.beginPath(); g.moveTo(280, 600); g.lineTo(750, 600); g.lineTo(750, 728); g.quadraticCurveTo(512, 706, 280, 728); g.fill(); g.beginPath(); g.moveTo(330, 940); g.lineTo(700, 940); g.lineTo(690, 858); g.quadraticCurveTo(512, 880, 340, 858); g.fill();
    g.strokeStyle = '#c9b8c4'; g.lineWidth = 6; for (let i = -3; i <= 3; i++) { g.beginPath(); g.moveTo(512 + i * 62, 640); g.lineTo(512 + i * 60, 722); g.stroke(); } g.restore(); path(null, '#1d0709', 20, f);
  }
  if (big) { // 찢어질 듯 벌린 입
    const f = () => { g.moveTo(330, 690); g.quadraticCurveTo(512, 610, 694, 690); g.quadraticCurveTo(748, 1000, 512, 1004); g.quadraticCurveTo(276, 1000, 330, 690); g.closePath(); };
    mouth(f); el(512, 985, 150, 105, '#e8545c'); el(512, 960, 60, 60, '#f27c80'); g.fillStyle = '#fff'; g.beginPath(); g.moveTo(300, 600); g.lineTo(730, 600); g.lineTo(730, 735); g.quadraticCurveTo(512, 700, 300, 735); g.fill(); g.restore(); path(null, '#1d0709', 20, f);
  }
  if (kind === 'joy') {
    const f = () => { g.moveTo(300, 668); g.quadraticCurveTo(512, 720, 724, 668); g.quadraticCurveTo(720, 948, 512, 950); g.quadraticCurveTo(304, 948, 300, 668); g.closePath(); };
    mouth(f); el(512, 945, 140, 90, '#e8545c'); g.fillStyle = '#fff'; g.beginPath(); g.moveTo(290, 640); g.lineTo(734, 640); g.lineTo(724, 758); g.quadraticCurveTo(512, 800, 300, 758); g.fill(); g.restore(); path(null, '#1d0709', 20, f);
  }
  return c;
}
// 표정을 바꾸고 머리를 키웁니다
function setFace(ch, kind, iris, brow, size = 1.22, emi = 0) {
  let f; ch.traverse(o => { if (o.material?.map) f = o; });
  const t = new THREE.CanvasTexture(face(kind, iris, brow)); t.colorSpace = THREE.SRGBColorSpace;
  f.material = new THREE.MeshStandardMaterial({ map: t, transparent: true, roughness: .45, name: 'face' });
  if (emi) { f.material.emissive = new THREE.Color(0xffffff); f.material.emissiveMap = t; f.material.emissiveIntensity = emi; }
  const h = f.parent; h.position.y = 1.05 + .71 * size; h.scale.setScalar(size); return h;
}
const drops = (h, list, m) => { for (const [x, y, z, s] of list) { const d = add(h, new THREE.SphereGeometry(.1 * s, 20, 14), m, x, y, z); d.scale.y = 1.5; } };

// ---------- 무기 ----------
function greatsword(edge, core, trim, shard, horn = 1) { // 게임의 Great 모양: 넓은 날과 옆으로 솟은 조각
  const g = new THREE.Group(), s = new THREE.Shape();
  s.moveTo(-.3, 0); s.lineTo(-.46, 1.0); s.lineTo(-.4, 3.9); s.lineTo(0, 5.1); s.lineTo(.4, 3.9); s.lineTo(.46, 1.0); s.lineTo(.3, 0); s.closePath();
  const e = new THREE.ExtrudeGeometry(s, { depth: .1, bevelEnabled: true, bevelSize: .12, bevelThickness: .12, bevelSegments: 1 }); e.translate(0, .55, -.05);
  add(g, e, edge); const cm = core; cm.name = 'blade'; add(g, box(.34, 3.9, .4, .1), cm, 0, 2.65, 0);
  for (let i = 0; i < 6; i++) { const q = add(g, new THREE.OctahedronGeometry(.3), shard, (i % 2 ? 1 : -1) * .66, 1.35 + i * .58, 0); q.scale.set(1.15, .8, .4); q.rotation.z = (i % 2 ? 1 : -1) * .5; }
  add(g, box(1.7, .36, .5, .12), trim, 0, .42, 0); for (const x of [-1, 1]) add(g, taper([V(x * .7, .42, 0), V(x * (.75 + .4 * horn), .42 + .18 * horn, 0), V(x * (.8 + .6 * horn), .42 + .73 * horn, 0)], [.24, .2, .02]), trim);
  add(g, new THREE.OctahedronGeometry(.3), cm, 0, .42, .22); add(g, new THREE.CylinderGeometry(.16, .16, 1.7, 20), mat(0x2a1420), 0, -.45, 0); add(g, new THREE.SphereGeometry(.27, 24, 16), trim, 0, -1.35, 0); return g;
}
function tuna() { // 거대 냉동 참치. 손잡이(꼬리)가 원점, 머리가 +Y
  const g = new THREE.Group(), c = document.createElement('canvas'); c.width = 1024; c.height = 512; const q = c.getContext('2d');
  // 둘레 방향 색: 등은 남색, 옆은 하늘 은빛, 배는 흰색
  const gr = q.createLinearGradient(0, 0, 1024, 0); [[0, '#1d4f9c'], [.13, '#2f78c9'], [.2, '#8fd0f2'], [.34, '#eef8ff'], [.5, '#ffffff'], [.66, '#eef8ff'], [.8, '#8fd0f2'], [.87, '#2f78c9'], [1, '#1d4f9c']].forEach(a => gr.addColorStop(...a)); q.fillStyle = gr; q.fillRect(0, 0, 1024, 512);
  q.strokeStyle = 'rgba(255,255,255,.35)'; q.lineWidth = 5; for (let i = 0; i < 9; i++) for (const s of [0, 1]) { q.beginPath(); q.arc(s ? 860 : 164, 90 + i * 30, 26, -1.2, 1.2); q.stroke(); }
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace;
  const P = [[0, .16], [.6, .2], [1.3, .52], [2.2, .92], [3.2, 1.1], [4.1, 1.02], [4.9, .76], [5.45, .4], [5.65, 0]], cv = new THREE.CatmullRomCurve3(P.map(p => V(p[1], p[0], 0))), pts = cv.getPoints(50).map(p => new THREE.Vector2(Math.max(0, p.x), p.y));
  const b = add(g, new THREE.LatheGeometry(pts, 64), new THREE.MeshPhysicalMaterial({ map: t, roughness: .16, metalness: .15, clearcoat: 1, side: 2, name: 'fish' })); b.scale.x = .72;
  const fin = mat(0x1d4f9c, { roughness: .25 }), yel = mat(0xffc52e, { roughness: .3 });
  // 등(+Z)과 배(-Z) 지느러미, 꼬리
  for (const s of [-1, 1]) { const tl = add(g, taper([V(0, .25, 0), V(0, -.15, s * .75), V(0, -.95, s * 1.45)], [.3, .3, .02], .3), fin); add(g, taper([V(0, 3.4, s * .9), V(0, 2.9, s * 1.55), V(0, 2.1, s * 1.75)], [.42, .3, .02], .25), s > 0 ? fin : yel); for (let i = 0; i < 4; i++) add(g, new THREE.ConeGeometry(.13, .36, 4), yel, 0, 1.0 + i * .32, s * (.48 + i * .1), s * 1.1); }
  for (const s of [-1, 1]) {
    add(g, taper([V(s * .7, 3.9, -.15), V(s * 1.0, 3.2, -.3), V(s * 1.05, 2.5, -.35)], [.3, .22, .02], .3), fin);
    add(g, new THREE.SphereGeometry(.34, 32, 24), mat(0xffffff, { roughness: .1 }), s * .47, 4.72, .22); add(g, new THREE.SphereGeometry(.19, 32, 24), mat(0x0a0a12, { roughness: .05 }), s * .69, 4.8, .22); add(g, new THREE.SphereGeometry(.055, 16, 12), glow(0xffffff, 5), s * .86, 4.88, .28);
    add(g, taper([V(s * .02, 5.62, -.12), V(s * .3, 5.3, -.3), V(s * .5, 4.95, -.42)], [.05, .06, .03]), mat(0x5b1f2c));
  }
  const ice = new THREE.MeshPhysicalMaterial({ color: 0xbfefff, roughness: .06, clearcoat: 1, name: 'ice' });
  for (let i = 0; i < 26; i++) { const r = k => { const q = Math.sin(i * 91.7 + k * 37.3) * 9631.7; return q - Math.floor(q); }, y = .9 + r(1) * 3.4, a = r(2) * 6.28, R = 1.0 * Math.sin(Math.min(1, y / 3.2) * 1.57), d = V(Math.cos(a) * .72, 0, Math.sin(a)), o = add(g, new THREE.ConeGeometry(.1 + r(3) * .14, .35 + r(4) * .6, 5), ice); o.position.copy(d).multiplyScalar(R).setY(y); o.quaternion.setFromUnitVectors(UP, d.clone().add(V(0, -.5, 0)).normalize()); }
  return g;
}
const swapWeapon = (ch, w, s = 1) => { const sw = marks.sword.parent; sw.clear(); w.scale.setScalar(s); sw.add(w); return sw; };

// ---------- 자리 잡기: 손, 발, 칼끝을 세계 좌표로 적으면 몸 기준으로 바꿔 줍니다 ----------
function actor(make, pos, rot, s, o) {
  const m = new THREE.Matrix4().compose(V(...pos), new THREE.Quaternion().setFromEuler(new THREE.Euler(rot[0], rot[1], rot[2], 'YXZ')), V(s, s, s)), inv = m.clone().invert(), q = {};
  for (const k in o) q[k] = o[k];
  for (const k of ['l', 'r', 'lf', 'rf', 'bow', 'str']) if (Array.isArray(o[k])) q[k] = V(...o[k]).applyMatrix4(inv);
  for (const k of ['dir', 'dd', 'up']) if (Array.isArray(o[k])) q[k] = V(...o[k]).transformDirection(inv);
  const g = make(q); g.applyMatrix4(m); return g;
}
function crown(h, gold, gem) { const g = new THREE.Group(); g.position.y = .55; g.scale.y = .78; h.add(g); add(g, new THREE.CylinderGeometry(.86, .8, .42, 48, 1, true), two(gold)); add(g, new THREE.TorusGeometry(.83, .08, 12, 48), gold, 0, -.18, 0, Math.PI / 2); for (let i = 0; i < 9; i++) { const a = i / 9 * 6.283 + Math.PI / 2, x = Math.cos(a), z = Math.sin(a); add(g, taper([V(x * .82, .05, z * .82), V(x * .92, .5, z * .92), V(x * 1.06, 1.15 + (i === 0 ? .35 : 0), z * 1.06)], [.24, .17, .01], .45), gold); add(g, new THREE.OctahedronGeometry(.12), gem, x * .87, .02, z * .87); } }

const SCENES = {
  // 1. 불꽃 대검과 까마귀 단검의 정면충돌
  clash() {
    const W = actor(warrior, [-3.6, -1.95, .1], [.22, .9, .1], 1.2, { l: [-1.75, -1.95, 2.3], r: [-1.05, -1.45, 2.5], sh: 'r', dir: [.52, .85, .05], tw: -.85, look: [-.1, -.42, -.1], lp: V(-1, -.6, .2), rp: V(1, -.8, 0) });
    setFace(W, 'rage', '#ff5a1c', '#4a2010', 1.25); swapWeapon(W, greatsword(metal(0x6a1a10, .25), glow(0xff7a1c, 5), metal(0xffc24a, .2), metal(0xffb52e, .2), .35), .92);
    const R = actor(rogue, [3.55, -1.75, .1], [.2, -.95, -.1], 1.2, { l: [1.35, -.95, 2.6], r: [2.7, -1.5, 2.7], main: 'l', ss: .001, dd: [-.93, .36, .1], look: [-.08, .42, .1] });
    setFace(R, 'evil', '#a63cff', '#1b1026', 1.25, .35);
    // 양손 단검을 게임의 낫 모양(까마귀 단검)으로
    const blade = () => { const g = new THREE.Group(), e = metal(0x3d2a66, .2), gl = glow(0xb04bff, 5); gl.name = 'blade'; add(g, taper([V(0, .2, 0), V(0, 1.4, .04), V(.12, 2.5, 0), V(.75, 3.25, 0)], [.3, .33, .26, .01], .28), e); add(g, taper([V(.2, .35, 0), V(.24, 1.4, .04), V(.34, 2.4, 0), V(.8, 3.2, 0)], [.05, .07, .06, .01], 2.2), gl); add(g, box(1.0, .2, .36, .07), metal(0xd7b4ff), 0, .18, 0); add(g, new THREE.CylinderGeometry(.13, .13, .9, 16), mat(0x2a1340), 0, -.2, 0); add(g, new THREE.OctahedronGeometry(.18), gl, 0, .18, .18); return g; };
    const inv = R.matrixWorld.copy(new THREE.Matrix4().compose(R.position, R.quaternion, R.scale)).clone().invert();
    const kids = R.children, d1 = kids[kids.length - 1]; d1.clear(); d1.add(blade());
    const d2 = marks.shuriken.parent; d2.clear(); d2.scale.setScalar(1); d2.rotation.set(0, 0, 0); d2.position.copy(V(1.35, -.95, 2.6).applyMatrix4(inv)); d2.quaternion.setFromUnitVectors(UP, V(-.52, .85, .06).transformDirection(inv)); d2.add(blade());
    return { group: [W, R], cam: [0, .25, 11.2], at: [0, .22, 0], fov: 35 };
  },
  // 2. 냉동 참치로 따귀
  tuna() {
    const W = actor(warrior, [-4.0, -1.95, -.3], [.12, .55, .16], 1.2, { l: [-2.75, -2.35, 1.9], r: [-1.95, -1.95, 1.9], sh: 'r', dir: [.885, .46, .06], tw: 4.35, look: [-.06, -.2, .04], lp: V(-1, -.6, .2), rp: V(1, -.8, 0), lf: [-5.6, -5, .6], rf: [-2.6, -5, .4] });
    setFace(W, 'joy', '#ff5a1c', '#4a2010', 1.3); swapWeapon(W, tuna(), 1.0);
    const M = actor(mage, [4.55, -1.75, -.2], [-.12, -.42, -.34], 1.2, { l: [2.3, -2.9, 1.6], r: [7.0, -.2, 1.4], main: 'r', fs: .001, nolight: 1, look: [-.02, .2, -.16] });
    const h = setFace(M, 'hit', '#1d7bff', '#c9d2ee', 1.3); h.scale.x *= .93; h.scale.y *= 1.06; marks.fire.parent.visible = false;
    const hat = h.children.find(c => c.type === 'Group'); hat.position.set(.12, 1.42, -.1); hat.rotation.set(.12, .1, .22); hat.scale.setScalar(.8); // 날아가는 모자
    drops(h, [[1.05, .55, .5, 1.1], [1.2, .1, .45, .8]], mat(0x4cc4ff, { roughness: .05 }));
    return { group: [W, M], cam: [0, .2, 13.0], at: [.2, .3, 0], fov: 35 };
  },
  // 3. 그림자 왕에게서 도망
  run() {
    const A = actor(archer, [-2.75, -1.35, 3.0], [.3, .2, .1], 1.12, { bs: -1, bow: [-4.7, .6, 4.6], str: [-1.0, -.9, 5.6], look: [-.24, -.02, -.06] });
    const h = setFace(A, 'scream', '#1f9d4a', '#a03412', 1.28); drops(h, [[-.95, .45, .5, 1.2], [.98, .3, .45, 1], [-.85, .95, .35, .8], [.8, 1.0, .3, .8]], mat(0x4cc4ff, { roughness: .05 }));
    const b = marks.arrow.parent; b.children.slice(-5).forEach(c => b.remove(c)); b.position.set(.2, .5, -.95); b.quaternion.setFromEuler(new THREE.Euler(0, Math.PI, .75)); // 활은 등에
    const M = actor(mage, [3.5, -1.5, 1.4], [.26, -.22, -.12], 1.08, { l: [1.5, -.9, 3.0], r: [5.0, 1.2, 1.9], main: 'l', fs: .001, nolight: 1, look: [-.2, .06, .08] });
    const h2 = setFace(M, 'scream', '#1d7bff', '#c9d2ee', 1.25); marks.fire.parent.visible = false; drops(h2, [[-.98, .1, .5, 1], [1.0, .15, .45, 1.1]], mat(0x4cc4ff, { roughness: .05 }));
    const K = actor(warrior, [.5, -.75, -9.0], [.22, -.05, .04], 2.7, { l: [-5.6, .6, -5.4], r: [4.9, 3.7, -6.6], sh: 'r', dir: [.42, .9, .1], tw: .5, look: [.14, 0, .05], lp: V(-1, -.4, -.2), rp: V(1, -.6, -.2) });
    const kh = setFace(K, 'king', '', '', 1.22, 4); kh.children.filter(c => c.type === 'Group').forEach(c => kh.remove(c));
    const map = { d3201c: 0x2a1030, '5a1210': 0x180c20, e3e9f5: 0x3a2030, f4b98a: 0x0d0714, a80f14: 0x4b1a86, '3b1a12': 0x120a14 };
    K.traverse(o => { if (o.isMesh && o.material.name !== 'face') { const k = map[o.material.color.getHexString()]; if (k !== undefined) { o.material = o.material.clone(); o.material.color.set(k); } } });
    crown(kh, metal(0xffb52e, .2), glow(0xff2a5a, 4)); const sp = metal(0xffb52e, .25);
    for (const s of [-1, 1]) for (const [a, l] of [[.35, 1.0], [.9, 1.25], [1.45, .9]]) { const d = V(s * Math.sin(a), Math.cos(a), 0), p = V(s * 1.5, .55, 0); add(K, taper([p.clone().addScaledVector(d, .6), p.clone().addScaledVector(d, .6 + l * .5), p.clone().addScaledVector(d, .6 + l).add(V(0, .3, 0))], [.26, .2, .01]), sp); }
    swapWeapon(K, greatsword(metal(0x2a1a5e, .2), glow(0x9a5cff, 5), metal(0xffb52e, .2), glow(0x5ce0ff, 4)), 1.05);
    return { group: [A, M, K], cam: [0, -1.1, 12.9], at: [0, 1.15, 0], fov: 40 };
  },
};
window.build = async n => {
  const s = new THREE.Scene(), r = SCENES[n](); r.group.forEach((g, i) => { g.name = 'actor' + i; s.add(g); });
  s.traverse(o => { if (o.isMesh) { const c = o.material.color?.getHexString(); if (['f4b98a', 'f6c79b', 'eab58a', 'ffd3ae'].includes(c)) o.material.name = 'skin'; } if (o.isLight) o.visible = false; });
  s.updateMatrixWorld(true); const pts = {};
  for (const k in marks) { const v = marks[k].getWorldPosition(V(0, 0, 0)); pts[k] = v.toArray(); }
  const heads = []; s.traverse(o => { if (o.material?.name === 'face') heads.push(o.getWorldPosition(V(0, 0, 0)).toArray()); }); const tips = []; s.traverse(o => { if (o.isMesh && o.material.name === 'blade') { o.geometry.computeBoundingBox(); const b = o.geometry.boundingBox; tips.push([V(0, b.min.y, 0), V((b.min.x + b.max.x) / 2, b.max.y, 0)].map(p => p.applyMatrix4(o.matrixWorld).toArray())); } });
  const glb = await new GLTFExporter().parseAsync(s, { binary: true, onlyVisible: true });
  let t = ''; const u = new Uint8Array(glb); for (let i = 0; i < u.length; i += 32768) t += String.fromCharCode(...u.subarray(i, i + 32768));
  return { glb: btoa(t), info: { cam: r.cam, at: r.at, fov: r.fov, pts, tips, heads } };
};
window.ready = true;
