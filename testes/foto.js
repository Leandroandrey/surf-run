// Desenha cenas do jogo em PNG, sem abrir o Roblox:  node testes/foto.js pasta-de-saida
// É só uma prévia das formas e cores: sem água de verdade, texturas, brilho nem interface.
'use strict';
process.env.BONECO = '1';
const fs = require('fs'), zlib = require('zlib'), path = require('path');
const s = require('./simular.js'); const { R, requerer, mod, V3 } = s; const saida = process.argv[2] || '.';
const Mundo = requerer(mod(s.client, 'Mundo')), Corredor = requerer(mod(s.client, 'Corredor')), Config = requerer(mod(s.shared, 'Config'));
let mundo; const o = Mundo.get('novo'); Mundo.set('novo', () => { const r = o(); mundo = r[0]; return r; });
let corredor; const oc = Corredor.get('novo'); Corredor.set('novo', (...a) => { const r = oc(...a); corredor = r[0]; return r; });
requerer(mod(s.server, 'Main')); requerer(mod(s.client, 'Main'));
const W = 800, H = 450;
const inv = c => { const m = c.m, t = [m[0], m[3], m[6], m[1], m[4], m[7], m[2], m[5], m[8]], p = c.Position; return q => { const x = q.X - p.X, y = q.Y - p.Y, z = q.Z - p.Z; return [t[0] * x + t[1] * y + t[2] * z, t[3] * x + t[4] * y + t[5] * z, t[6] * x + t[7] * y + t[8] * z]; }; };
const CX = [[-1, -1, -1], [1, -1, -1], [1, 1, -1], [-1, 1, -1], [-1, -1, 1], [1, -1, 1], [1, 1, 1], [-1, 1, 1]].map(v => v.map(x => x / 2));
const caixa = [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [3, 2, 6, 7], [0, 3, 7, 4], [1, 2, 6, 5]].flatMap(([a, b, c, d]) => [[CX[a], CX[b], CX[c]], [CX[a], CX[c], CX[d]]]);
const cunha = (() => { const a = [-.5, -.5, -.5], b = [.5, -.5, -.5], c = [-.5, -.5, .5], d = [.5, -.5, .5], e = [-.5, .5, .5], f = [.5, .5, .5]; return [[a, b, d], [a, d, c], [c, d, f], [c, f, e], [a, b, f], [a, f, e], [a, c, e], [b, d, f]]; })();
const grade = (n, m, f) => { const t = []; for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) { const a = f(i, j), b = f(i + 1, j), c = f(i + 1, j + 1), d = f(i, j + 1); t.push([a, b, c], [a, c, d]); } return t; };
const bola = grade(14, 8, (i, j) => { const a = i / 14 * 2 * Math.PI, b = j / 8 * Math.PI; return [Math.sin(b) * Math.cos(a) / 2, Math.cos(b) / 2, Math.sin(b) * Math.sin(a) / 2]; });
const cil = [...grade(16, 1, (i, j) => { const a = i / 16 * 2 * Math.PI; return [j - .5, Math.cos(a) / 2, Math.sin(a) / 2]; }), ...[-.5, .5].flatMap(x => [...Array(16)].map((_, i) => { const a = i / 8 * Math.PI, b = (i + 1) / 8 * Math.PI; return [[x, 0, 0], [x, Math.cos(a) / 2, Math.sin(a) / 2], [x, Math.cos(b) / 2, Math.sin(b) / 2]]; }))];
function ossos() { // posições do boneco pelas juntas (no jogo quem faz isso é o Roblox)
  const m = corredor.get('modelo'); const inversa = c => { const f = inv(c), z = f(new V3()); const k = c.m; return R.op('+', new (c.constructor)(new V3(), [k[0], k[3], k[6], k[1], k[4], k[7], k[2], k[5], k[8]]), new V3(...z)); };
  for (let v = 0; v < 6; v++) for (const j of m.todos()) if (j.c === 'Motor6D') { let c = R.op('*', j.p.Part0.p.CFrame ?? new (corredor.get('tronco').p.CFrame.constructor)(), j.p.C0); if (j.p.Transform) c = R.op('*', c, j.p.Transform); j.p.Part1.p.CFrame = R.op('*', c, inversa(j.p.C1)); }
}
function foto(nome, cam, fov, zona) {
  ossos(); const z = Config.get('ZONAS').get(zona), ar = z.get('ar'), po = z.get('poente'); const cor = c => [c.R, c.G, c.B];
  const px = new Float32Array(W * H * 3), zb = new Float32Array(W * H).fill(1e9), F = H / 2 / Math.tan(fov * Math.PI / 360), ver = inv(cam);
  for (let y = 0; y < H; y++) { const k = Math.min(1, y / H * 1.7); for (let x = 0; x < W; x++) for (let i = 0; i < 3; i++) px[(y * W + x) * 3 + i] = cor(ar)[i] * (1 - k) * .8 + cor(po)[i] * k; }
  const desenha = [], claro = z.get('brilho') < 2 ? .75 : 1;
  for (const p of s.workspace.todos()) if ((p.c === 'Part' || p.c === 'WedgePart') && p.p.CFrame && (p.p.Transparency ?? 0) < .95) desenha.push(p); desenha.sort((a, b) => (a.p.Transparency ?? 0) - (b.p.Transparency ?? 0));
  for (const p of desenha) {
    const S = p.p.Size, cf = p.p.CFrame, c = cor(p.p.Color ?? { R: 1, G: 1, B: 1 }), neon = p.p.Material?.Name === 'Neon', al = 1 - (p.p.Transparency ?? 0);
    const g = p.c === 'WedgePart' ? cunha : p.ch.some(x => x.c === 'SpecialMesh') ? bola : p.p.Shape?.Name === 'Cylinder' ? cil : caixa;
    for (const t of g) {
      const w = t.map(v => cf.v(new V3(v[0] * S.X, v[1] * S.Y, v[2] * S.Z))), v = w.map(ver); if (v.every(q => q[2] > -.5)) continue;
      const u = [w[1].X - w[0].X, w[1].Y - w[0].Y, w[1].Z - w[0].Z], q = [w[2].X - w[0].X, w[2].Y - w[0].Y, w[2].Z - w[0].Z]; let n = [u[1] * q[2] - u[2] * q[1], u[2] * q[0] - u[0] * q[2], u[0] * q[1] - u[1] * q[0]]; const l = Math.hypot(...n) || 1; n = n.map(x => x / l);
      const vis = cam.Position; if (n[0] * (vis.X - w[0].X) + n[1] * (vis.Y - w[0].Y) + n[2] * (vis.Z - w[0].Z) < 0) n = n.map(x => -x);
      const luz = neon ? 1.1 : (.62 + .4 * Math.max(0, n[0] * .35 + n[1] * .85 + n[2] * .3)) * claro;
      // recorta na frente da câmera
      const pol = []; for (let i = 0; i < 3; i++) { const a = v[i], b = v[(i + 1) % 3]; if (a[2] < -.5) pol.push(a); if ((a[2] < -.5) !== (b[2] < -.5)) { const k = (-.5 - a[2]) / (b[2] - a[2]); pol.push(a.map((x, j) => x + (b[j] - x) * k)); } }
      for (let i = 1; i + 1 < pol.length; i++) {
        const T = [pol[0], pol[i], pol[i + 1]].map(a => [W / 2 + a[0] / -a[2] * F, H / 2 - a[1] / -a[2] * F, 1 / -a[2]]); const [A, B, C] = T; const ar2 = (B[0] - A[0]) * (C[1] - A[1]) - (C[0] - A[0]) * (B[1] - A[1]); if (Math.abs(ar2) < 1e-6) continue;
        const x0 = Math.max(0, Math.floor(Math.min(A[0], B[0], C[0]))), x1 = Math.min(W - 1, Math.ceil(Math.max(A[0], B[0], C[0]))), y0 = Math.max(0, Math.floor(Math.min(A[1], B[1], C[1]))), y1 = Math.min(H - 1, Math.ceil(Math.max(A[1], B[1], C[1])));
        for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
          const b1 = ((x - A[0]) * (C[1] - A[1]) - (C[0] - A[0]) * (y - A[1])) / ar2, b2 = ((B[0] - A[0]) * (y - A[1]) - (x - A[0]) * (B[1] - A[1])) / ar2; if (b1 < 0 || b2 < 0 || b1 + b2 > 1) continue;
          const d = 1 / (A[2] + b1 * (B[2] - A[2]) + b2 * (C[2] - A[2])), k = y * W + x; if (d >= zb[k]) continue; if (al > .9) zb[k] = d; const nev = p.p.Name === 'Sol' ? .15 : 1 - Math.exp(-d / 900);
          for (let j = 0; j < 3; j++) { const f = Math.min(1, c[j] * luz) * (1 - nev) + (cor(ar)[j] + cor(po)[j]) / 2 * nev; px[k * 3 + j] = px[k * 3 + j] * (1 - al) + f * al; }
        }
      }
    }
  }
  const cru = Buffer.alloc(H * (W * 3 + 1)); for (let y = 0; y < H; y++) for (let x = 0; x < W * 3; x++) cru[y * (W * 3 + 1) + 1 + x] = Math.min(255, px[y * W * 3 + x] * 255);
  const bloco = (t, d) => { const b = Buffer.concat([Buffer.from(t), d]), l = Buffer.alloc(4), c = Buffer.alloc(4); l.writeUInt32BE(d.length); c.writeUInt32BE(zlib.crc32(b)); return Buffer.concat([l, b, c]); }; const ih = Buffer.alloc(13); ih.writeUInt32BE(W); ih.writeUInt32BE(H, 4); ih[8] = 8; ih[9] = 2;
  fs.writeFileSync(path.join(saida, nome + '.png'), Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), bloco('IHDR', ih), bloco('IDAT', zlib.deflateSync(cru)), bloco('IEND', Buffer.alloc(0))])); console.log(nome, desenha.length, 'peças');
}
module.exports = { s, foto, mundo: () => mundo, corredor: () => corredor, V3, R, G: s.G };
if (require.main === module) {
  const CF = (a, b) => s.G.CFrame.get('lookAt')(new V3(...a), new V3(...b))[0]; const novo = p => s.G.CFrame.get('new')(...p)[0]; const V = (...a) => new V3(...a);
  const m = mundo, cena = (z, r) => { R.mcall(m, 'reiniciar', 0, []); R.mcall(m, 'comecarContagem', 0, [0]); R.mcall(m, 'mudarZona', 0, [z, true]); };
  const catalogo = [['castelo', 'baixo'], ['toldo', 'alto'], ['salvaVidas', 'cheio']], cat2 = [['polvo', 'cheio'], ['caranguejo', 'baixo'], ['barco', 'cheio']], cat3 = [['', ''], ['tubarao', 'alto'], ['castelo', 'baixo']];
  const linha = (r, l, mola) => { const { Table } = s; const t = new Table(); t.set('d', r - m.get('desloc')); t.set('celulas', Table.of(l.map(x => x[1]))); t.set('variantes', Table.of(l.map(x => x[0]))); if (mola) t.set('mola', mola); const es = new Table(); for (let i = 0; i < 6; i++) { const e = new Table(); e.set('faixa', 1); e.set('d', r - m.get('desloc') + 12 + i * 5); e.set('y', 2.2); es.set(i + 1, e); } t.set('estrelas', es); R.mcall(m, 'fileira', 0, [t]); };
  [[1, 'correndo', 0], [2, 'deslizando', 0], [3, 'pulando', 4], [4, 'surfando', 6]].forEach(([z, modo, y], i) => {
    cena(z, 0); const r = (z - 1) * 1200 + 90; for (let x = 0; x <= r; x += 30) R.mcall(m, 'atualizar', 0, [x, .1, true]); R.mcall(m, 'mudarZona', 0, [z, true]); const zz = R.mcall(m, 'z', 0, [r])[0]; for (let k = 0; k < 1; k++) R.mcall(m, 'atualizar', 0, [r, .1, true]);
    linha(r + 38, [catalogo, cat2, cat3, catalogo][i]); linha(r + 90, [cat2, cat3, catalogo, cat2][i]); linha(r + 140, [['', ''], ['', ''], ['', '']], 2);
    R.mcall(corredor, 'pose', 0, [novo([V(0, y, zz)]), modo, 1.2, 1]); foto('zona' + z, CF([0, 9.4 + y * .45, zz + 14.5], [0, 3 + y * .4, zz - 16]), 68, z); foto('perto' + z, CF([4, 6 + y, zz + 8], [0, 2.6 + y, zz]), 50, z);
  });
  // catálogo dos obstáculos, de perto
  [catalogo, cat2, [['tubarao', 'alto'], ['castelo', 'baixo'], ['caranguejo', 'baixo']]].forEach((l, i) => { cena(1, 0); for (let x = 0; x <= 90; x += 30) R.mcall(m, 'atualizar', 0, [x, .1, true]); linha(110, l); R.mcall(m, 'atualizar', 0, [90, .1, true]); R.mcall(corredor, 'pose', 0, [novo([V(0, 0, 40)]), 'correndo', 1.2, 1]); foto('obstaculos' + (i + 1), CF([0, 8, -110 + 17], [0, 5, -110]), 62, 1); });
  cena(1, 0); R.mcall(m, 'atualizar', 0, [0, .1, true]); R.mcall(corredor, 'pose', 0, [novo([V(0, 0, 0)]), 'parado', 0, 1]); foto('praia', CF([2, 8, -19], [0, 8, 10]), 68, 1);
}
