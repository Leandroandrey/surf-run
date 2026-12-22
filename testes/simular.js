// Confere o jogo sem abrir o Roblox:  node testes/simular.js
//   1) lê todos os .luau (erros de sintaxe e nomes não declarados)
//   2) roda servidor + cliente com um Roblox de mentirinha e um robô que joga
// Não substitui dar Play no Studio: aqui não dá para ver o visual nem ouvir os sons.
'use strict';
const fs = require('fs'), path = require('path');
const { compile, Table } = require('./luau.js');
const raiz = path.join(__dirname, '..', 'src');
let agora = 1000; const fila = []; class Espera extends Error { }
const usados = new Map(); const avisos = [];

// ---------- tipos do Roblox
class V3 { constructor(x = 0, y = 0, z = 0) { this.X = x; this.Y = y; this.Z = z; } get Magnitude() { return Math.hypot(this.X, this.Y, this.Z); } Lerp(b, a) { return new V3(this.X + (b.X - this.X) * a, this.Y + (b.Y - this.Y) * a, this.Z + (b.Z - this.Z) * a); } }
class V2 { constructor(x = 0, y = 0) { this.X = x; this.Y = y; } get Magnitude() { return Math.hypot(this.X, this.Y); } }
const mm = (a, b) => { const r = []; for (let i = 0; i < 3; i++) for (let j = 0; j < 3; j++) r.push(a[i * 3] * b[j] + a[i * 3 + 1] * b[3 + j] + a[i * 3 + 2] * b[6 + j]); return r; };
class CFr { constructor(p = new V3(), m = [1, 0, 0, 0, 1, 0, 0, 0, 1]) { this.Position = p; this.m = m; } get Rotation() { return new CFr(new V3(), this.m); } v(b) { const m = this.m, p = this.Position; return new V3(m[0] * b.X + m[1] * b.Y + m[2] * b.Z + p.X, m[3] * b.X + m[4] * b.Y + m[5] * b.Z + p.Y, m[6] * b.X + m[7] * b.Y + m[8] * b.Z + p.Z); } Lerp(b, a) { return new CFr(this.Position.Lerp(b.Position, a), a > .5 ? b.m : this.m); } }
class C3 { constructor(r, g, b) { this.R = r; this.G = g; this.B = b; } Lerp(b, a) { return new C3(this.R + (b.R - this.R) * a, this.G + (b.G - this.G) * a, this.B + (b.B - this.B) * a); } }
class Dado { constructor(t, a) { this.tipo = t; if (t === 'UDim2') { this.X = { Scale: a[0], Offset: a[1] }; this.Y = { Scale: a[2], Offset: a[3] }; } this.a = a; } }
class EnumItem { constructor(n) { this.Name = n; this.Value = 0; } }
const enums = {}; const Enum = { $enum: 1 };
class Sinal { constructor() { this.f = []; } Connect(f) { this.f.push(f); return { Disconnect: () => { this.f = this.f.filter(x => x !== f); return []; } }; } fire(...a) { for (const f of [...this.f]) f(...a); } }
const EVENTOS = new Set('Activated InputBegan InputChanged InputEnded PlayerAdded PlayerRemoving WindowFocusReleased OnServerEvent'.split(' '));
const PECAS = new Set(['Part', 'WedgePart']);
const PADRAO = { Transparency: 0, Visible: true, Text: '', FieldOfView: 70, TimePosition: 0, Name: '' };
let vivos = 0;
class Inst {
  constructor(c) { this.c = c; this.p = { Name: c }; if (c === 'Part') this.p.Size = new V3(2, 2, 1); this.ch = []; this.par = undefined; this.sinais = {}; vivos++; }
  dentro(o) { let x = this; while ((x = x.par)) if (x === o) return true; return false; }
  todos() { return this.ch.flatMap(x => [x, ...x.todos()]); }
  ler(k) {
    if (k === 'Parent') return this.par; if (k === 'ClassName') return this.c;
    if (k in this.p) return this.p[k]; if (METODOS[k]) return METODOS[k];
    const f = this.ch.find(x => x.p.Name === k); if (f) return f;
    if (EVENTOS.has(k)) return this.sinais[k] ??= new Sinal();
    if (k in PADRAO) return PADRAO[k];
    if (['Character', 'OnServerInvoke'].includes(k)) return undefined;
    throw new Error(`"${k}" não existe em ${this.c} ${this.p.Name}`);
  }
  escrever(k, v) {
    if (v === undefined && k !== 'Parent' && k !== 'CurrentCamera') throw new Error(`nil em ${this.c}.${k}`);
    (usados.get(this.c) ?? usados.set(this.c, new Set()).get(this.c)).add(k);
    if (k === 'Parent') { if (this.par) this.par.ch.splice(this.par.ch.indexOf(this), 1); this.par = v; if (v) { if (!(v instanceof Inst)) throw new Error('Parent inválido'); v.ch.push(this); } return; }
    if (typeof v === 'number' && v !== v) throw new Error('NaN em ' + k); this.p[k] = v;
  }
}
const metodo = o => Object.fromEntries(Object.entries(o).map(([k, f]) => [k, (...a) => { const r = f(...a); return r === undefined ? [] : [r]; }]));
const clone = o => { const n = new Inst(o.c); n.p = { ...o.p }; n.at = { ...o.at }; for (const x of o.ch) clone(x).escrever('Parent', n); return n; };
function avatar() { const m = new Inst('Model'); const h = new Inst('Humanoid'); h.p.HipHeight = 2; h.escrever('Parent', m); new Inst('Animator').escrever('Parent', h); for (const n of ['HumanoidRootPart', 'LowerTorso', 'UpperTorso', 'Head']) { const p = new Inst('Part'); p.p.Name = n; p.escrever('Parent', m); } for (const n of ['Waist', 'Neck', 'LeftHip', 'RightHip', 'LeftKnee', 'RightKnee', 'LeftShoulder', 'RightShoulder', 'LeftElbow', 'RightElbow']) { const j = new Inst('Motor6D'); j.p.Name = n; j.escrever('Parent', m.ch[1]); } return m; }
const METODOS = metodo({
  Destroy: s => { s.escrever('Parent', undefined); }, GetChildren: s => Table.of(s.ch), GetDescendants: s => Table.of(s.todos()),
  FindFirstChild: (s, n) => s.ch.find(x => x.p.Name === n), FindFirstChildOfClass: (s, n) => s.ch.find(x => x.c === n),
  WaitForChild: (s, n, lim) => { const r = s.ch.find(x => x.p.Name === n); if (!r && !lim) throw new Error('WaitForChild eterno: ' + n); return r; },
  SetAttribute: (s, k, v) => { (s.at ??= {})[k] = v; }, GetAttribute: (s, k) => s.at?.[k], Clone: s => clone(s), ScaleTo: () => { }, FillBlock: () => { }, GetHumanoidDescriptionFromUserId: () => new Inst('HumanoidDescription'), CreateHumanoidModelFromDescriptionAsync: () => { if (process.env.BONECO) throw new Error('sem avatar'); return avatar(); },
  IsDescendantOf: (s, o) => s.dentro(o), IsA: (s, n) => s.c === n || (n === 'BasePart' && PECAS.has(s.c)) || (n === 'GuiObject' && /^(Frame|Text|Scrolling|Viewport)/.test(s.c)),
  GetPropertyChangedSignal: (s, n) => s.sinais['$' + n] ??= new Sinal(),
  PivotTo: (s, cf) => { const a = s.p.$piv ?? new CFr(); const inv = new CFr(new V3(), [0, 3, 6, 1, 4, 7, 2, 5, 8].map(i => a.m[i])); const d = inv.v(new V3(-a.Position.X, -a.Position.Y, -a.Position.Z)); const t = R.op('*', cf, new CFr(d, inv.m)); for (const x of s.todos()) if (PECAS.has(x.c)) x.p.CFrame = R.op('*', t, x.p.CFrame); s.p.$piv = cf; },
  Emit: () => { }, Play: () => { }, Stop: () => { }, Cancel: () => { }, Clear: () => { },
  BulkMoveTo: (s, a, b) => { if (a.len() !== b.len()) throw new Error('BulkMoveTo: listas diferentes'); for (let i = 1; i <= a.len(); i++) a.get(i).p.CFrame = b.get(i); },
  GetService: (s, n) => servico(n), BindToClose: () => { }, GetGuiInset: undefined, IsStudio: () => false, GenerateGUID: () => 'guid', SetCoreGuiEnabled: () => { }, GetLastInputType: () => enumItem('UserInputType', 'Keyboard'),
  Create: (s, o, i, props) => { for (const [k, v] of props.m) o.escrever(k, v); return new Inst('Tween'); }, GetPlayers: () => Table.of([jogador]), GetNameFromUserIdAsync: (s, id) => 'Fulano' + id,
  GetDataStore: (s, n) => banco(n), GetOrderedDataStore: (s, n) => banco(n), BindToRenderStep: (s, n, p, f) => { sim.quadro = f; }, BindActionAtPriority: (s, n, f) => { sim.tecla = f; },
  InvokeServer: undefined, FireServer: (s, ...a) => { s.ler('OnServerEvent').fire(jogador, ...clonar(a)); },
});
METODOS.GetGuiInset = () => [new V2(0, 58), new V2(0, 0)];
METODOS.InvokeServer = (s, ...a) => { const r = s.p.OnServerInvoke(jogador, ...clonar(a)); return clonar(r.slice(0, 1)); };
// o que passa pela rede ou pelo DataStore vira cópia, e só aceita dados simples
const clonar = v => { if (Array.isArray(v)) return v.map(clonar); if (v instanceof Table) { const t = new Table(); let n = 0, s = 0; for (const [k, x] of v.m) { typeof k === 'number' ? n++ : s++; t.set(k, clonar(x)); } if (n && s) throw new Error('tabela mista na rede/DataStore'); return t; } if (v !== undefined && !['number', 'string', 'boolean'].includes(typeof v)) throw new Error('dado proibido na rede: ' + v); return v; };
const bancos = {}; const banco = n => { if (!bancos[n]) { const b = new Inst('DataStore'); b.dados = new Map(); bancos[n] = b; b.p.UpdateAsync = (s, k, f) => { const [v] = f(clonar(b.dados.get(k))); if (v !== undefined) b.dados.set(k, clonar(v)); return [v]; }; b.p.GetSortedAsync = () => { const pg = new Inst('Pages'); pg.p.GetCurrentPage = () => [Table.of([...b.dados].sort((x, y) => y[1] - x[1]).map(([k, v]) => { const t = new Table(); t.set('key', k); t.set('value', v); return t; }))]; return [pg]; }; } return bancos[n]; };
const enumItem = (a, b) => (enums[a + '.' + b] ??= new EnumItem(b));

// ---------- máquina
const R = {
  Table, T: v => v !== undefined && v !== false, and: (a, f) => R.T(a) ? f() : a, or: (a, f) => R.T(a) ? a : f(),
  eq: (a, b) => a === b || (a instanceof V3 && b instanceof V3 && a.X === b.X && a.Y === b.Y && a.Z === b.Z),
  neg: (a, l) => a instanceof V3 ? new V3(-a.X, -a.Y, -a.Z) : (typeof a !== 'number' ? R.erro('- em ' + a, l) : -a),
  len: (a, l) => a instanceof Table ? a.len() : typeof a === 'string' ? Buffer.byteLength(a) : R.erro('# em ' + a, l), erro: (m, l) => { throw new Error(`linha ${l}: ${m}`); },
  get(o, k, l) {
    if (o instanceof Table) { const v = o.get(k); if (v === undefined && o.mt) { const i = o.mt.get('__index'); if (i) return R.get(i, k, l); } return v; }
    if (o === undefined) R.erro(`lendo "${k}" de nil`, l);
    if (o === Enum) return { $e: k }; if (o.$e) return enumItem(o.$e, k);
    if (o instanceof Inst) { try { return o.ler(k); } catch (e) { R.erro(e.message, l); } }
    if (typeof o === 'object') { const v = o[k]; if (v === undefined) R.erro(`"${k}" não existe em ${o.constructor.name}`, l); return typeof v === 'function' ? (...a) => { const r = v.apply(a[0], a.slice(1)); return Array.isArray(r) ? r : [r]; } : v; }
    R.erro(`lendo "${k}" de ${typeof o}`, l);
  },
  set(o, k, v, l) { if (o instanceof Table) { if (o.trancada) R.erro('tabela trancada', l); if (k === undefined || k !== k) R.erro('índice nil', l); return o.set(k, v); } if (o instanceof Inst) { try { return o.escrever(k, v); } catch (e) { R.erro(e.message, l); } } R.erro(`gravando "${k}" em ${o}`, l); },
  call(f, l, a) { if (typeof f !== 'function') R.erro('chamando ' + f, l); const r = f(...a); return r === undefined ? [] : r; },
  mcall(o, k, l, a) { const f = R.get(o, k, l); if (typeof f !== 'function') R.erro(`método ${k} não existe`, l); return R.call(f, l, [o, ...a]); },
  iter(l, [f, s, c]) { if (f instanceof Table) return [...f.m]; if (Array.isArray(f)) return f; R.erro('for em ' + f, l); },
  op(o, a, b, l) {
    if (typeof a === 'number' && typeof b === 'number') switch (o) { case '+': return a + b; case '-': return a - b; case '*': return a * b; case '/': return a / b; case '%': return a - Math.floor(a / b) * b; case '^': return a ** b; case '//': return Math.floor(a / b); case '<': return a < b; case '>': return a > b; case '<=': return a <= b; case '>=': return a >= b; case '..': return '' + a + b; }
    if (o === '..' && /string|number/.test(typeof a) && /string|number/.test(typeof b)) return '' + a + b;
    if (a instanceof V3) { if (b instanceof V3 && o === '+') return new V3(a.X + b.X, a.Y + b.Y, a.Z + b.Z); if (b instanceof V3 && o === '-') return new V3(a.X - b.X, a.Y - b.Y, a.Z - b.Z); if (typeof b === 'number' && o === '*') return new V3(a.X * b, a.Y * b, a.Z * b); }
    if (a instanceof V2 && b instanceof V2 && o === '-') return new V2(a.X - b.X, a.Y - b.Y);
    if (a instanceof CFr) { if (b instanceof CFr && o === '*') return new CFr(a.v(b.Position), mm(a.m, b.m)); if (b instanceof V3 && o === '*') return a.v(b); if (b instanceof V3 && o === '+') return new CFr(R.op('+', a.Position, b), a.m); }
    R.erro(`conta inválida: ${a?.constructor?.name ?? a} ${o} ${b?.constructor?.name ?? b}`, l);
  },
};
const lib = o => { const t = new Table(); for (const k in o) t.set(k, typeof o[k] === 'function' ? (...a) => { const r = o[k](...a); return r === undefined ? [] : r instanceof Array ? r : [r]; } : o[k]); return t; };
const rot = (x, y, z) => { const c = Math.cos, s = Math.sin; return mm(mm([1, 0, 0, 0, c(x), -s(x), 0, s(x), c(x)], [c(y), 0, s(y), 0, 1, 0, -s(y), 0, c(y)]), [c(z), -s(z), 0, s(z), c(z), 0, 0, 0, 1]); };
const rodar = (f, ...a) => { try { f(...a); } catch (e) { if (!(e instanceof Espera)) throw e; } };
let semRand = 7; const rand = () => (semRand = semRand * 48271 % 2147483647) / 2147483647;
const dado = t => (...a) => new Dado(t, a);
const servicos = {}; const servico = n => servicos[n] ??= new Inst(n);
const game = new Inst('DataModel'); game.p.JobId = 'sala-1'; const workspace = new Inst('Workspace'); servicos.Workspace = workspace;
const camera = new Inst('Camera'); camera.p.ViewportSize = new V2(844, 390); workspace.p.CurrentCamera = camera; new Inst('Terrain').escrever('Parent', workspace);
const base = new Inst('Part'); base.p.Name = 'Baseplate'; base.escrever('Parent', workspace);
const jogador = new Inst('Player'); Object.assign(jogador.p, { Name: 'Teste', UserId: 55 }); jogador.escrever('Parent', servico('Players')); servico('Players').p.LocalPlayer = jogador;
const pg = new Inst('PlayerGui'); pg.escrever('Parent', jogador); servico('UserInputService').p.TouchEnabled = true;
const G = {
  game, workspace, Enum, math: lib({ floor: Math.floor, abs: Math.abs, sin: Math.sin, cos: Math.cos, sqrt: Math.sqrt, exp: Math.exp, max: Math.max, min: Math.min, pi: Math.PI, clamp: (x, a, b) => { if (typeof x !== 'number' || a > b) throw new Error('clamp ruim'); return Math.min(Math.max(x, a), b); }, random: (a, b) => { if (a !== undefined && (a % 1 || b % 1)) throw new Error('random'); return a === undefined ? rand() : a + Math.floor(rand() * (b - a + 1)); } }),
  table: lib({ insert: (t, ...a) => { if (a.length > 1) throw new Error('insert de 3'); t.set(t.len() + 1, a[0]); }, remove: (t, i) => { const n = t.len(); i ??= n; if (!n) return undefined; const v = t.get(i); for (let k = i; k < n; k++) t.set(k, t.get(k + 1)); t.set(n, undefined); return v; }, clone: t => { const n = new Table(); for (const [k, v] of t.m) n.set(k, v); return n; }, clear: t => { t.m.clear(); t.n = 0; }, unpack: (t, i = 1, j = t.len()) => { const r = []; for (; i <= j; i++) r.push(t.get(i)); return r; }, pack: (...a) => { const t = Table.of(a); t.set('n', a.length); return t; }, sort: (t, f) => { const a = [...Array(t.len())].map((_, i) => t.get(i + 1)); a.sort((x, y) => f(x, y)[0] ? -1 : f(y, x)[0] ? 1 : 0); a.forEach((v, i) => t.set(i + 1, v)); } }),
  string: lib({ sub: (s, i, j = -1) => { const b = Buffer.from(s); if (i < 0) i = Math.max(b.length + i + 1, 1); if (j < 0) j = b.length + j + 1; return b.subarray(i - 1, j).toString(); }, rep: (s, n) => s.repeat(n) }),
  os: lib({ clock: () => agora, time: () => Math.floor(agora) }),
  task: lib({ wait: () => { throw new Espera(); }, spawn: (f, ...a) => rodar(f, ...a), delay: (t, f, ...a) => { fila.push([agora + t, () => rodar(f, ...a)]); } }),
  ipairs: t => { const r = []; const n = t.len(); for (let i = 1; i <= n; i++) r.push([i, t.get(i)]); return [r]; }, pairs: t => [[...t.m]],
  setmetatable: (t, m) => { t.mt = m; return [t]; }, tostring: v => ['' + v], tonumber: v => [Number(v)], typeof: v => [v === undefined ? 'nil' : v instanceof Table ? 'table' : v instanceof V3 ? 'Vector3' : v instanceof CFr ? 'CFrame' : v instanceof C3 ? 'Color3' : typeof v],
  pcall: f => { try { return [true, ...f()]; } catch (e) { if (e instanceof Espera) throw e; return [false, e.message]; } }, warn: (...a) => { avisos.push(a.join(' ')); return []; }, print: () => [],
  Instance: lib({ new: c => new Inst(c) }), Vector3: lib({ new: (...a) => new V3(...a) }), Vector2: lib({ new: (...a) => new V2(...a) }), Color3: lib({ new: (...a) => new C3(...a), fromRGB: (r, g, b) => new C3(r / 255, g / 255, b / 255) }),
  CFrame: lib({ new: (x, y, z) => new CFr(x instanceof V3 ? x : new V3(x, y, z)), Angles: (x, y, z) => new CFr(new V3(), rot(x, y, z)), lookAt: (a, b) => { const n = v => { const l = Math.hypot(...v); return v.map(x => x / l); }, cr = (p, q) => [p[1] * q[2] - p[2] * q[1], p[2] * q[0] - p[0] * q[2], p[0] * q[1] - p[1] * q[0]]; const zz = n([a.X - b.X, a.Y - b.Y, a.Z - b.Z]), xx = n(cr([0, 1, 0], zz)), yy = cr(zz, xx); return new CFr(a, [xx[0], yy[0], zz[0], xx[1], yy[1], zz[1], xx[2], yy[2], zz[2]]); } }),
  UDim: lib({ new: dado('UDim') }), UDim2: lib({ new: dado('UDim2'), fromOffset: (a, b) => new Dado('UDim2', [0, a, 0, b]), fromScale: (a, b) => new Dado('UDim2', [a, 0, b, 0]) }), ColorSequence: lib({ new: dado('CS') }), ColorSequenceKeypoint: lib({ new: dado('CK') }), NumberSequence: lib({ new: dado('NS') }), NumberSequenceKeypoint: lib({ new: dado('NK') }), NumberRange: lib({ new: dado('NR') }), TweenInfo: lib({ new: dado('TI') }),
  Random: lib({ new: () => ({ NextInteger: (a, b) => a + Math.floor(rand() * (b - a + 1)) }) }),
};
const nomes = new Set([...Object.keys(G), 'script', 'require']);

// ---------- carregar o projeto
const cache = new Map(); let erros = 0; const codigos = {};
function pasta(dir, pai) { for (const f of fs.readdirSync(path.join(raiz, dir))) { const m = new Inst('ModuleScript'); m.p.Name = f.split('.')[0]; m.escrever('Parent', pai); m.arq = dir + '/' + f; try { codigos[m.arq] = compile(fs.readFileSync(path.join(raiz, dir, f), 'utf8'), m.arq, nomes); } catch (e) { erros++; console.log('ERRO', e.message); } } }
const shared = new Inst('Folder'); shared.p.Name = 'Shared'; shared.escrever('Parent', servico('ReplicatedStorage'));
const remotes = new Inst('Folder'); remotes.p.Name = 'Remotes'; remotes.escrever('Parent', servico('ReplicatedStorage'));
for (const n of ['Corrida', 'Progresso', 'Loja', 'Ranking']) { const r = new Inst('Remote'); r.p.Name = n; r.escrever('Parent', remotes); }
const server = new Inst('Folder'), client = new Inst('Folder'); pasta('shared', shared); pasta('server', server); pasta('client', client);
if (erros) process.exit(1);
function requerer(m) { if (!cache.has(m)) { const f = new Function('$R', '$G', codigos[m.arq] + '\nreturn [];'); let r; try { r = f(R, { ...G, script: m, require: x => [requerer(x)] }); } catch (e) { if (!e.arq) { e.arq = m.arq; e.message = m.arq + ' ' + e.message; } throw e; } cache.set(m, r[0]); } return cache.get(m); }
const mod = (p, n) => p.ch.find(x => x.p.Name === n);
const sim = {};
module.exports = { R, Table, requerer, mod, shared, server, client, sim, jogador, bancos, avisos, usados, enumItem, G, avancar: d => { agora += d; for (let i = 0; i < fila.length;) if (fila[i][0] <= agora) fila.splice(i, 1)[0][1](); else i++; }, agora: () => agora, vivos: () => vivos, workspace, camera, pg, servico, Inst, V3 };
if (require.main === module) { require.cache[__filename] = module; require('./robo.js'); }
