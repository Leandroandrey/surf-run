// Monta uma cópia só para teste no Studio: não morre, a praia muda a cada 100 m e começa com estrelinhas.
// Uso: node testes/copia-de-teste.js pasta-fora-do-projeto   (o jogo de verdade não muda)
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const raiz = path.join(__dirname, '..'), destino = path.join(process.argv[2], 'surfrun-teste'); fs.mkdirSync(destino, { recursive: true });
fs.cpSync(path.join(raiz, 'src'), path.join(destino, 'src'), { recursive: true }); fs.copyFileSync(path.join(raiz, 'default.project.json'), path.join(destino, 'default.project.json'));
const troca = (f, a, b) => { const p = path.join(destino, 'src', f), s = fs.readFileSync(p, 'utf8'); if (!s.includes(a)) throw new Error('não achei: ' + a); fs.writeFileSync(p, s.replace(a, b)); };
troca('shared/Config.luau', 'METROS_POR_ZONA = 400', 'METROS_POR_ZONA = 100');
troca('server/Perfil.luau', 'numero(bruto.estrelas, 0,', 'numero(bruto.estrelas, 9000,');
troca('client/Main.client.luau', 'c.invencivel = math.max(0, c.invencivel - dt)', 'c.invencivel = 1');
troca('client/Main.client.luau', 'corredor:visivel(estado ~= "correndo" or', 'corredor:visivel(true or');
execFileSync(process.env.LOCALAPPDATA + '/Programs/Rojo/rojo.exe', ['build', destino, '-o', path.join(destino, 'SurfRunTeste.rbxlx')], { stdio: 'inherit' });
