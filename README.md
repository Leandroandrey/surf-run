![Surf Run](divulgacao/capa-principal.jpg)

# Surf Run

Corrida infinita na praia, feita em Luau para o Roblox. Quem corre é o avatar do próprio jogador, com uma prancha nas costas. Entrou, já está correndo.

**[Jogar no Roblox](https://www.roblox.com/games/87093672799831)** (por enquanto, para maiores de 16 anos)

## Como joga

| | Celular | PC |
|---|---|---|
| Trocar de pista | dedo para os lados | ← → ou A D |
| Pular | dedo para cima | ↑, W ou Espaço |
| Deslizar | dedo para baixo | ↓ ou S |

Pule os castelos de areia, deslize por baixo dos toldos e desvie do polvo e dos barcos. As estrelinhas compram melhorias e pranchas, e nada custa Robux.

A praia muda conforme você avança: fim de tarde, lagoa, noite e amanhecer.

![As quatro praias](previas/praias.png)

## Como funciona por dentro

**A mesma pista nos dois lados.** O servidor sorteia só um número. Com ele, o aparelho do jogador desenha a pista e o servidor refaz a mesma pista para saber quantas estrelas existiam no caminho.

**Recorde conferido no servidor.** O aparelho informa a distância e as estrelas, e o servidor confere se aquilo cabe no tempo de corrida. O que não cabe é recusado e não entra no ranking.

**Sempre tem saída.** O sorteio dos obstáculos guarda um caminho livre, que muda no máximo uma pista por fileira.

**Teste sem abrir o Roblox.** Os scripts em `testes/` simulam o jogo no Node: um robô corre, compra pranchas e tenta trapacear.

## Rodar

Abra `SurfRun.rbxlx` no Roblox Studio e aperte F5. Para editar com sincronia, use o [Rojo](https://rojo.space) com o `default.project.json`.

```bash
node testes/simular.js        # testes
node testes/foto.js previas   # imagens das cenas
```

| Pasta | O que tem |
|---|---|
| `src/client` | controles, interface, sons e desenho do mundo |
| `src/server` | salvamento, ranking e conferência das corridas |
| `src/shared` | configuração, regras e sorteio da pista |
