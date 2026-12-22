// O robô: joga várias corridas, compra coisas, tenta trapacear e confere tudo.
'use strict';
const s = require('./simular.js'); const { R, Table, requerer, mod, sim } = s;
const ok = (c, m) => { console.log((c ? 'ok    ' : 'FALHA ') + m); if (!c) process.exitCode = 1; };
const g = (o, k) => R.get(o, k, 0), call = (o, k, ...a) => R.mcall(o, k, 0, a);
const Config = requerer(mod(s.shared, 'Config')), Pista = requerer(mod(s.shared, 'Pista')), Regras = requerer(mod(s.shared, 'Regras'));

// 1) toda pista tem caminho
let ruins = 0, linhas = 0; const cont = {};
for (let semente = 1; semente <= 200; semente++) {
  const p = g(Pista, 'nova')(semente * 7919, 0, semente % 2 === 0)[0]; let antes = [1, 2, 3], dAntes = -1;
  for (let i = 0; i < 150; i++) {
    const f = call(p, 'proxima')[0]; linhas++; const c = [1, 2, 3].map(k => f.get('celulas').get(k)); c.forEach(x => cont[x] = (cont[x] ?? 0) + 1);
    const da = antes.filter(a => 1).flatMap(a => [a - 1, a, a + 1]).filter(a => a > 0 && a < 4 && c[a - 1] !== 'cheio'); antes = [...new Set(da)];
    if (!antes.length || f.get('d') <= dAntes) { ruins++; antes = [1, 2, 3]; } dAntes = f.get('d');
  }
}
ok(!ruins, `${linhas} fileiras sorteadas, todas com caminho ${JSON.stringify(cont)}`);

// 2) servidor e cliente ligados
requerer(mod(s.server, 'Main'));
const Mundo = requerer(mod(s.client, 'Mundo')), Corredor = requerer(mod(s.client, 'Corredor')), Interface = requerer(mod(s.client, 'Interface'));
let mundo, ui, raiz, modo, corredor; const espiar = (T, n, f) => { const o = T.get(n); T.set(n, (...a) => { const r = o(...a); f(a, r); return r; }); };
espiar(Mundo, 'novo', (a, r) => mundo = r[0]); espiar(Interface, 'novo', (a, r) => ui = r[0]); espiar(Corredor, 'pose', a => { raiz = a[1]; modo = a[2]; corredor = a[0]; });
let quebrou = 0; espiar(Mundo, 'quebrar', () => quebrou++);
const modos = new Set();
requerer(mod(s.client, 'Main')); ok(!s.workspace.ch.some(x => x.p.Name === 'Baseplate'), 'jogo abriu e tirou o Baseplate');
const Perfil = requerer(mod(s.server, 'Perfil')); const dados = () => g(Perfil, 'dados')(s.jogador)[0];
const tecla = k => sim.tecla('x', s.enumItem('UserInputState', 'Begin'), { KeyCode: s.enumItem('KeyCode', k) });
const fim = () => ui.get('modoAtual') === 'fim';
function correr(jogar, limite, dt) {
  let usada = null, feito = null, t = 0;
  while (!fim() && t < limite) {
    if (jogar && raiz) {
      const r = -raiz.Position.Z + mundo.get('base'), faixa = Math.round(raiz.Position.X / 7) + 2; const fs = mundo.get('fileiras'); let f;
      for (let i = 1; i <= fs.len(); i++) if (fs.get(i).get('r') > r - 2.8) { f = fs.get(i); break; }
      if (f) {
        const c = [1, 2, 3].map(k => f.get('celulas').get(k)), v = g(Regras, 'velocidade')(r - mundo.get('desloc'))[0], falta = (f.get('r') - r) / v;
        if (usada !== f) { usada = f; feito = null; const livres = [1, 2, 3].filter(k => c[k - 1] !== 'cheio').sort((a, b) => Math.abs(a - faixa) - Math.abs(b - faixa)); for (let k = faixa; k !== livres[0]; k += Math.sign(livres[0] - k)) tecla(livres[0] < faixa ? 'Left' : 'Right'); feito = livres[0]; }
        const alvo = c[feito - 1]; if (alvo === 'baixo' && falta < 0.3 && f !== usada.p) { usada.p = f; tecla('Up'); } if (alvo === 'alto' && falta < 0.3 && usada.q !== f) { usada.q = f; tecla('Down'); }
      }
    }
    s.avancar(dt); sim.quadro(dt); modos.add(modo); t += dt;
  }
  return t;
}
sim.quadro(1 / 60); ok(corredor.get('juntas').get('LeftKnee') && corredor.get('modelo').ch.some(x => x.c === 'Humanoid'), 'usa o avatar do jogador, não o boneco simples');
let t0 = Date.now(); correr(false, 60, 1 / 60); ok(fim(), `sem jogar, bate: ${g(ui.get('txtFimDistancia'), 'Text')} / ${g(ui.get('txtFimRecorde'), 'Text')}`);
for (const [n, dt] of [['60 quadros/s', 1 / 60], ['20 quadros/s', 1 / 20]]) {
  s.avancar(1); tecla('Return'); const antes = dados().get('estrelas'); const t = correr(true, 240, dt);
  if (!fim()) { g(ui.get('acoes'), 'pausar')(); s.avancar(0.1); sim.quadro(dt); g(ui.get('acoes'), 'desistir')(); s.avancar(1); sim.quadro(dt); }
  ok(fim(), `robô a ${n}: ${t.toFixed(0)} s, ${g(ui.get('txtFimDistancia'), 'Text')}, ganhou ${dados().get('estrelas') - antes}, ${g(ui.get('txtFimRecorde'), 'Text')}`);
}
console.log('      poses usadas:', [...modos].join(', '), '| instâncias criadas:', s.vivos(), '| velocidade da simulação:', ((Date.now() - t0) / 1000).toFixed(1) + ' s');
// 2b) pulo: obedecer a dica passa do primeiro obstáculo, com reação rápida ou lenta
const passos = n => { for (let i = 0; i < n && !fim(); i++) { s.avancar(1 / 60); sim.quadro(1 / 60); } };
const alt = () => raiz.Position.Y;
const recordeAntes = dados().get('recorde');
for (const tq of ['Up', 'W', 'Space']) for (const reacao of [0.2, 0.35, 0.5]) {
  dados().set('recorde', 0); s.avancar(1); tecla('Return'); passos(2); const dica = ui.get('txtDica'); let i = 0;
  while (!fim() && !(g(dica, 'Visible') && String(g(dica, 'Text')).includes('AGORA')) && i++ < 600) passos(1);
  quebrou = 0; passos(Math.round(reacao * 60)); tecla(tq); passos(50); ok(!fim() && !quebrou && i < 600, `pulou com ${tq}, ${reacao} s depois da dica`); passos(2000);
}
{ dados().set('recorde', 0); s.avancar(1); tecla('Return'); quebrou = 0; let n = 0; while (!quebrou && n++ < 600) passos(1); passos(5); ok(quebrou === 1 && !fim(), 'errar o primeiro obstáculo de aprendizado não acaba a corrida'); passos(3000); ok(fim(), 'parado, a corrida ainda acaba depois do aprendizado'); }
{ s.avancar(1); tecla('Return'); passos(3); const chao = alt(); tecla('Up'); passos(33); const noAr = alt() - chao; tecla('Up'); let maior = 0; for (let i = 0; i < 25; i++) { passos(1); if (i > 8) maior = Math.max(maior, alt() - chao); }
  ok(noAr > 0.5 && maior > 4, 'pular um pouco antes de cair vale: pula de novo ao tocar o chão'); passos(2000); }
dados().set('recorde', recordeAntes);
// 3) loja
dados().set('estrelas', 100000); const comprar = g(ui.get('acoes'), 'comprar');
for (const [, m] of Config.get('MELHORIAS').m) for (let i = 0; i < 6; i++) comprar('melhoria', m.get('id'));
ok([...Config.get('MELHORIAS').m].every(([, m]) => dados().get('melhorias').get(m.get('id')) === m.get('precos').len()), 'melhorias compradas até o máximo e não passam disso');
call(ui, 'abrir', 'loja'); ui.set('aba', 'pranchas'); for (const [, m] of Config.get('PRANCHAS').m) { comprar('prancha', m.get('id')); for (let i = 0; i < 5; i++) { s.avancar(.02); sim.quadro(.02); } }
ok(dados().get('prancha') === 'solnascente', 'pranchas compradas e desenhadas; sobraram ' + dados().get('estrelas'));
dados().set('estrelas', 0); dados().get('pranchas').set('lagoa', false); comprar('prancha', 'lagoa'); ok(!dados().get('pranchas').get('lagoa'), 'sem estrelinhas não compra');
g(ui.get('acoes'), 'ilha')(); for (let i = 0; i < 30; i++) { s.avancar(.02); sim.quadro(.02); } call(ui, 'abrir', 'ranking'); ok(ui.get('modoAtual') === 'ilha', 'ilha e ranking abrem');
tecla('Space'); ok(ui.get('modoAtual') === 'ilha', 'Espaço não começa a corrida com janela aberta'); call(ui, 'fecharJanelas'); tecla('Space'); modos.clear(); const tv = correr(false, 60, 1 / 60); ok(fim() && modos.has('surfando'), `com Largada na Onda e vidas: ${tv.toFixed(0)} s, ${g(ui.get('txtFimRecorde'), 'Text')}`);
// 4) trapaças
const rem = n => mod(mod(s.servico('ReplicatedStorage'), 'Remotes'), n); const inv = (...a) => call(rem('Corrida'), 'InvokeServer', ...a)[0];
const rec = dados().get('recorde');
let c = inv('comecar'); s.avancar(3); ok(!inv('terminar', c.get('id'), 90000, 0).get('valida'), 'distância impossível recusada');
c = inv('comecar'); s.avancar(30); ok(!inv('terminar', c.get('id'), 1500, 5000).get('valida'), 'estrelas demais recusadas');
c = inv('comecar'); s.avancar(3); ok(!inv('terminar', c.get('id'), NaN, 0).get('valida') && !(inv('terminar', c.get('id'), 100, 0)), 'número inválido e prêmio repetido recusados');
ok(dados().get('recorde') === rec, 'trapaça não mudou o recorde');
// 5) sair salva e solta a trava
s.servico('Players').ler('PlayerRemoving').fire(s.jogador); const salvo = s.bancos.Perfis_v1.dados.get('u_55'); ok(salvo.get('recorde') === rec && !salvo.get('trava'), 'saiu: recorde ' + rec + ' salvo');
g(requerer(mod(s.server, 'Ranking')), 'gravar')(); ok(s.bancos.MelhorDistancia_v1.dados.get('55') === rec, 'ranking mundial gravado');
console.log('avisos:', s.avisos); if (process.argv[2]) for (const [k, v] of s.usados) console.log(k, [...v].join(' '));
