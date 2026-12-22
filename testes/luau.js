// Mini-Luau em JavaScript: lê os arquivos .luau, acusa erro de sintaxe e nome não declarado,
// e transforma em JS para a simulação (testes/simular.js). Não vai para dentro do jogo.
'use strict';
const KW = new Set('and break do else elseif end false for function if in local nil not or repeat return then true until while'.split(' '));
function lex(src, file) {
  const t = []; let i = 0, line = 1;
  const err = m => { throw new Error(`${file}:${line}: ${m}`); };
  while (i < src.length) {
    const c = src[i];
    if (c === '\n') { line++; i++; continue; }
    if (/\s/.test(c)) { i++; continue; }
    if (src.startsWith('--', i)) {
      const m = /^--\[(=*)\[/.exec(src.slice(i, i + 20));
      if (m) { const e = src.indexOf(']' + m[1] + ']', i); if (e < 0) err('comentário aberto'); line += src.slice(i, e).split('\n').length - 1; i = e + 2 + m[1].length; }
      else { while (i < src.length && src[i] !== '\n') i++; }
      continue;
    }
    if (c === '`') err('string com crase: não usada neste projeto');
    if (c === '"' || c === "'") {
      let s = '', j = i + 1;
      while (src[j] !== c) {
        if (j >= src.length || src[j] === '\n') err('string aberta');
        if (src[j] === '\\') { j++; s += { n: '\n', t: '\t' }[src[j]] ?? src[j]; } else s += src[j]; j++;
      }
      t.push({ k: 'str', v: s, line }); i = j + 1; continue;
    }
    let m;
    if ((m = /^(0x[0-9a-fA-F]+|\d+\.?\d*(?:[eE][+-]?\d+)?|\.\d+)/.exec(src.slice(i, i + 40)))) { t.push({ k: 'num', v: Number(m[0]), line }); i += m[0].length; continue; }
    if ((m = /^[A-Za-z_]\w*/.exec(src.slice(i, i + 80)))) { t.push({ k: KW.has(m[0]) ? 'op' : 'id', v: m[0], line }); i += m[0].length; continue; }
    if ((m = /^(\.\.\.|\.\.=|\/\/=|\.\.|==|~=|<=|>=|\+=|-=|\*=|\/=|%=|\^=|\/\/|[-+*\/%^#<>=(){}\[\];:,.])/.exec(src.slice(i, i + 4)))) { t.push({ k: 'op', v: m[0], line }); i += m[0].length; continue; }
    err('caractere estranho ' + c);
  }
  t.push({ k: 'eof', v: '<fim>', line }); return t;
}
function compile(src, file, globals) {
  const t = lex(src, file); let p = 0; let scopes = [new Map()], cont = 0;
  const err = m => { throw new Error(`${file}:${t[p].line}: ${m} perto de "${t[p].v}"`); };
  const is = v => t[p].k === 'op' && t[p].v === v;
  const acc = v => is(v) ? (p++, true) : false;
  const exp = v => { if (!acc(v)) err(`esperava "${v}"`); };
  const id = () => { if (t[p].k !== 'id') err('esperava um nome'); return t[p++].v; };
  const decl = n => { scopes[scopes.length - 1].set(n, n + '_' + ++cont); };
  const nm = n => { for (let i = scopes.length - 1; i >= 0; i--) if (scopes[i].has(n)) return scopes[i].get(n); };
  const J = JSON.stringify;
  const scoped = f => { scopes.push(new Map()); const r = f(); scopes.pop(); return r; };
  function block(...ends) { let o = ''; while (!ends.some(is)) { if (t[p].k === 'eof') err('faltou ' + ends.join('/')); const ret = is('return') || is('break'); o += stat() + '\n'; acc(';'); if (ret && !ends.some(is)) err('código depois de return/break'); } return o; }
  const sblock = (...e) => scoped(() => '{' + block(...e) + '}');
  function func(self) {
    exp('('); return scoped(() => {
      const ps = self ? ['self'] : []; let va = false; if (self) decl('self');
      while (!is(')')) { if (acc('...')) { va = true; break; } const n = id(); ps.push(n); decl(n); if (!acc(',')) break; }
      exp(')'); const b = block('end'); exp('end');
      return `(function(${ps.map(nm).concat(va ? ['...$va'] : []).join(',')}){${b}return [];})`;
    });
  }
  function args() {
    if (t[p].k === 'str') return J(t[p++].v);
    if (is('{')) return table();
    exp('('); if (acc(')')) return ''; const a = explist(); exp(')'); return a;
  }
  // último item de uma lista pode devolver vários valores
  function explist() { const l = [expr()]; while (acc(',')) l.push(expr()); return l.map((e, i) => i < l.length - 1 ? one(e) : e.multi ? '...' + e.s : e.s).join(','); }
  const one = e => e.multi ? `(${e.s})[0]` : e.s;
  function table() {
    exp('{'); const a = [];
    while (!is('}')) {
      if (acc('[')) { const k = one(expr()); exp(']'); exp('='); a.push(`$t.set(${k},${one(expr())});`); }
      else if (t[p].k === 'id' && t[p + 1].v === '=' && t[p + 1].k === 'op') { const k = id(); p++; a.push(`$t.set(${J(k)},${one(expr())});`); }
      else { const e = expr(); a.push(`$t.push(${e.multi && !(is(',') || is(';')) ? '...' + e.s : one(e)});`); }
      if (!acc(',') && !acc(';')) break;
    }
    exp('}'); return `(()=>{const $t=new $R.Table();${a.join('')}return $t;})()`;
  }
  function suffixed() {
    let e; const L = t[p].line;
    if (acc('(')) { e = { s: `(${one(expr())})` }; exp(')'); }
    else { const n = id(); if (scopes.some(s => s.has(n))) e = { s: nm(n), v: 1 }; else if (globals.has(n)) e = { s: `$G[${J(n)}]`, v: 1 }; else { p--; err('nome não declarado: ' + n); } }
    for (;;) {
      const ln = t[p].line;
      if (acc('.')) { const k = id(); e = { o: one(e), k: J(k), v: 1 }; e.s = `$R.get(${e.o},${e.k},${ln})`; }
      else if (acc('[')) { const k = one(expr()); exp(']'); e = { o: one(e), k, v: 1 }; e.s = `$R.get(${e.o},${e.k},${ln})`; }
      else if (acc(':')) { const k = id(); e = { s: `$R.mcall(${one(e)},${J(k)},${ln},[${args()}])`, multi: 1, c: 1 }; }
      else if (is('(') || is('{') || t[p].k === 'str') { if (is('(') && ln !== t[p - 1].line) err('( em linha nova é ambíguo'); e = { s: `$R.call(${one(e)},${ln},[${args()}])`, multi: 1, c: 1 }; }
      else return e;
    }
  }
  function simple() {
    const k = t[p];
    if (k.k === 'num') { p++; return { s: '' + k.v }; } if (k.k === 'str') { p++; return { s: J(k.v) }; }
    if (acc('nil')) return { s: 'undefined' }; if (acc('true')) return { s: 'true' }; if (acc('false')) return { s: 'false' };
    if (acc('...')) return { s: '$va', multi: 1 };
    if (is('{')) return { s: table() }; if (acc('function')) return { s: func() };
    if (acc('if')) { let o = '('; const c = one(expr()); exp('then'); o += `$R.T(${c})?${one(expr())}:`; while (acc('elseif')) { const c2 = one(expr()); exp('then'); o += `$R.T(${c2})?${one(expr())}:`; } exp('else'); return { s: o + one(expr()) + ')' }; }
    return suffixed();
  }
  const PR = { or: [1, 1], and: [2, 2], '<': [3, 3], '>': [3, 3], '<=': [3, 3], '>=': [3, 3], '~=': [3, 3], '==': [3, 3], '..': [5, 4], '+': [6, 6], '-': [6, 6], '*': [7, 7], '/': [7, 7], '//': [7, 7], '%': [7, 7], '^': [10, 9] };
  function bin(op, a, b, ln) {
    if (op === 'and') return `$R.and(${a},()=>${b})`; if (op === 'or') return `$R.or(${a},()=>${b})`;
    if (op === '==') return `$R.eq(${a},${b})`; if (op === '~=') return `!$R.eq(${a},${b})`;
    return `$R.op(${J(op)},${a},${b},${ln})`;
  }
  function expr(lim = 0) {
    let l; const ln0 = t[p].line;
    if (acc('not')) l = { s: `!$R.T(${one(expr(8))})` }; else if (acc('-')) l = { s: `$R.neg(${one(expr(8))},${ln0})` }; else if (acc('#')) l = { s: `$R.len(${one(expr(8))},${ln0})` }; else l = simple();
    while (t[p].k === 'op' && PR[t[p].v] && PR[t[p].v][0] > lim) { const o = t[p++]; const r = expr(PR[o.v][1]); l = { s: bin(o.v, one(l), one(r), o.line) }; }
    return l;
  }
  const asg = (l, v, ln) => l.o ? `$R.set(${l.o},${l.k},${v},${ln});` : `${l.s}=${v};`;
  function stat() {
    const ln = t[p].line;
    if (acc('local')) {
      if (acc('function')) { const n = id(); decl(n); return `let ${nm(n)};${nm(n)}=${func()};`; }
      const ns = [id()]; while (acc(',')) ns.push(id());
      const e = acc('=') ? explist() : ''; ns.forEach(decl); return `let [${ns.map(nm).join(',')}]=[${e}];`;
    }
    if (acc('if')) { let o = `if($R.T(${one(expr())}))`; exp('then'); o += sblock('elseif', 'else', 'end'); while (acc('elseif')) { o += `else if($R.T(${one(expr())}))`; exp('then'); o += sblock('elseif', 'else', 'end'); } if (acc('else')) o += 'else' + sblock('end'); exp('end'); return o; }
    if (acc('while')) { const c = one(expr()); exp('do'); const b = sblock('end'); exp('end'); return `while($R.T(${c}))${b}`; }
    if (acc('do')) { const b = sblock('end'); exp('end'); return b; }
    if (acc('for')) {
      const ns = [id()];
      if (acc('=')) { const a = one(expr()); exp(','); const b = one(expr()); const c = acc(',') ? one(expr()) : '1'; exp('do'); return scoped(() => { decl(ns[0]); const bl = block('end'); exp('end'); return `for(let $a=${a},$b=${b},$c=${c},$i=$a;$c>0?$i<=$b:$i>=$b;$i+=$c){let ${nm(ns[0])}=$i;${bl}}`; }); }
      while (acc(',')) ns.push(id()); exp('in'); const e = explist(); exp('do');
      return scoped(() => { ns.forEach(decl); const bl = block('end'); exp('end'); return `for(let [${ns.map(nm).join(',')}] of $R.iter(${ln},[${e}])){${bl}}`; });
    }
    if (acc('function')) {
      const n = id(); if (!scopes.some(s => s.has(n))) err('função global: ' + n); let l = { s: nm(n) }, self = false;
      while (acc('.')) { l = { o: l.s, k: J(id()) }; l.s = `$R.get(${l.o},${l.k},${ln})`; } if (acc(':')) { self = true; l = { o: l.s, k: J(id()) }; }
      return asg(l, func(self), ln);
    }
    if (acc('return')) { if (['end', 'else', 'elseif', 'until'].some(is) || t[p].k === 'eof') return 'return [];'; return `return [${explist()}];`; }
    if (acc('break')) return 'break;';
    if (t[p].k === 'id' && t[p].v === 'continue') { p++; return 'continue;'; }
    const e = suffixed();
    if (e.c && !is('=')) return e.s + ';';
    if (!e.v) err('comando inválido');
    const o = t[p];
    if (o.k === 'op' && /^(\+|-|\*|\/|%|\^|\.\.)=$/.test(o.v)) { p++; return asg(e, bin(o.v.slice(0, -1), e.s, one(expr()), ln), ln); }
    const ls = [e]; while (acc(',')) ls.push(suffixed()); exp('='); const v = explist();
    if (ls.length === 1) return `{const [$v]=[${v}];${asg(e, '$v', ln)}}`;
    return `{const $v=[${v}];${ls.map((l, i) => asg(l, `$v[${i}]`, ln)).join('')}}`;
  }
  let o = ''; while (t[p].k !== 'eof') { const r = is('return'); o += stat() + '\n'; acc(';'); if (r && t[p].k !== 'eof') err('código depois do return'); }
  return o;
}
class Table { constructor() { this.m = new Map(); this.n = 0; } get(k) { return this.m.get(k); } set(k, v) { if (v === undefined) this.m.delete(k); else this.m.set(k, v); } len() { let n = this.n; while (this.m.has(n + 1)) n++; while (n > 0 && !this.m.has(n)) n--; return this.n = n; } push(...v) { for (const x of v) this.set(this.$p = (this.$p ?? 0) + 1, x); } static of(a) { const t = new Table(); a.forEach((v, i) => t.set(i + 1, v)); return t; } }
module.exports = { compile, Table };
