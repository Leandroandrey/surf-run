# 🏄 Surf Run

Corrida infinita original para Roblox: 3 pistas sobre o mar, em píeres e bancos de areia.
Quem corre é o **avatar do próprio jogador**, com uma prancha nas costas.
Entrou, já está correndo. Bateu, um toque e corre de novo.

Este jogo é **separado** do Guardiões da Floresta.

## Como joga

| | Celular | PC |
|---|---|---|
| Trocar de pista | dedo para os lados | ← → ou A D |
| Pular | dedo para cima | ↑, W ou Espaço |
| Deslizar | dedo para baixo | ↓ ou S |
| Correr de novo | botão verde | botão verde, Espaço ou Enter |

- **Pule** castelos de areia e caixas de coco. **Deslize** por baixo de toldos e bandeirolas. **Desvie** de barcos, guarda-sóis e torres de salva-vidas. A boia listrada dá um pulo gigante.
- A cada 400 m a praia muda: fim de tarde, lagoa, noite e amanhecer.
- As **estrelinhas ⭐** são as moedas: compram vida extra, Largada na Onda, poderes mais longos e 5 pranchas.
- Nada custa Robux nesta versão.

## Só quero ver o jogo rapidinho

Dê dois cliques em `SurfRun.rbxlx` (abre no Studio) e aperte **Play** (F5). Não precisa do Rojo e não mexe em nenhum jogo publicado.

## Primeira vez: criar o jogo no Roblox Studio

⚠️ **Nunca conecte este projeto com o Guardiões da Floresta aberto.** Os arquivos entrariam no jogo errado.

1. **Feche** o Guardiões da Floresta no Studio.
2. No Studio, clique em **Novo** e escolha **Baseplate**. Abre um lugar vazio.
3. No PowerShell, dentro da pasta `corrida`, rode o comando abaixo e deixe a janela aberta:

   ```powershell
   & "$env:LOCALAPPDATA\Programs\Rojo\rojo.exe" serve
   ```

4. No Studio, aba **Plugins → Rojo**. Troque a porta para **34890** e clique em **Connect**.
5. Confira se aparece o nome **SurfRun** e clique em **Accept**. Se aparecer outro nome, cancele.
6. Aperte **Play** (F5). Você já sai correndo.

Se algo der errado, abra a janela **Saída** e copie as linhas vermelhas.

## Para salvar o progresso e ter ranking

O Roblox só salva em jogos publicados. Antes disso aparece "Modo teste: o progresso não está sendo salvo", e isso é normal.

1. **Arquivo → Publicar no Roblox como… → Criar nova experiência**. Não escolha o Guardiões da Floresta. O jogo começa privado.
2. Para testar o salvamento no Studio: **Configurações do jogo → Segurança → Permitir acesso do Studio às APIs**.

O Studio usa um salvamento separado, então os testes não entram no ranking de verdade.

## Onde mudar as coisas

- `src/shared/Config.luau`: velocidade, preços, pranchas e cores das praias.
- `src/shared/Pista.luau`: sorteio dos obstáculos.
- `src/client/Modelos.luau`: desenhos 3D.
- `src/server/`: salvamento, ranking e conferência das corridas.

Teste rápido sem abrir o Studio (precisa do Node): `node testes/simular.js`

Para ver as quatro praias no Studio sem morrer: `node testes/copia-de-teste.js PASTA` monta uma cópia de teste numa pasta fora do projeto. Nunca publique essa cópia.

Prévia das cenas em imagem: `node testes/foto.js previas` (mostra formas e cores, sem a água e a luz do Roblox).

## Publicação no Roblox (22/12/2026)

- Experiência nova **Surf Run - Corrida na Praia**: experiência `10792934203`, lugar `87093672799831`
  (https://www.roblox.com/games/87093672799831). Não tem relação com o lugar do Guardiões da Floresta.
- Aberto ao público desde 22/12/2026, só para maiores de 16 anos. Para menores de 16, o Roblox pede: verificação em duas etapas, questionário de classificação, 100 jogadores engajados e taxa reembolsável de 1.000 Robux.
- No ar: ícone, capa principal, descrição e gênero "Obby e plataforma / Corredor".
- Falta: capa da noite (`divulgacao/capa-noite.jpg`) e testar no jogo publicado o salvamento, o ranking, os sons e um celular de verdade.

### Classificação de conteúdo (questionário enviado em 22/12/2026)

Resultado: Brasil **Livre**; no Roblox, "Mild" (violência leve repetida).
Respostas "Sim": desviar de perigos com o avatar (fantástico, infantil, irrealista, visto de longe, sem sangue)
e chat padrão do Roblox (com bloqueio, denúncia, moderação e limite a amigos). Todo o resto: "Não".

**Refazer o questionário se o jogo ganhar:** compras com Robux, itens aleatórios pagos, sustos, IA ou criação livre.
Não usar partículas vermelhas na batida: o Roblox conta como sangue.
