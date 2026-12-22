--[[
	Config: todos os números e textos do jogo ficam aqui.
	Quer deixar mais fácil, mais rápido ou mais barato? Mude só este arquivo.
]]

local Config = {}

Config.NOME = "Surf Run"

-- 3 studs (medida do Roblox) = 1 metro mostrado na tela
Config.STUDS_POR_METRO = 3

Config.CORRIDA = {
	velInicial = 46, -- studs por segundo
	velMaxima = 108,
	aceleracao = 0.5, -- quanto a velocidade cresce por segundo
	larguraFaixa = 7,
	velTroca = 50, -- rapidez para trocar de pista
	alturaPulo = 7,
	tempoPulo = 0.64,
	alturaMola = 18, -- boia-mola
	tempoMola = 1.5,
	tempoDeslizar = 0.62,
	velImpulso = 190, -- Largada na Onda
	-- tempo entre obstáculos: começo tranquilo, depois aperta
	intervaloFacil = 1.2,
	intervaloDificil = 0.78,
	distanciaDificil = 9000, -- studs até a dificuldade máxima (3.000 m)
}

-- Poderes que aparecem no caminho. Duração = base + porNivel * nível da melhoria.
Config.PODERES = {
	ima = { nome = "Ímã", icone = "🧲", base = 6, porNivel = 1.5 },
	bolha = { nome = "Bolha", icone = "🫧", base = 8, porNivel = 2 },
	dobro = { nome = "Estrelas x2", icone = "✨", base = 7, porNivel = 1.5 },
}
Config.ORDEM_PODERES = { "ima", "bolha", "dobro" }

-- Melhorias da loja, compradas com estrelinhas (não custam Robux).
-- precos[1] é o preço do nível 1, precos[2] o do nível 2...
Config.MELHORIAS = {
	{ id = "vida", nome = "Vida extra", icone = "❤️", texto = "Bateu? Levanta e continua! +1 vida por corrida.", precos = { 150, 900, 3000 } },
	{ id = "impulso", nome = "Largada na Onda", icone = "🌊", texto = "Começa surfando uma onda: +100 m por nível.", precos = { 250, 1000, 3500 } },
	{ id = "ima", nome = "Ímã mais forte", icone = "🧲", texto = "O ímã puxa estrelas por mais tempo.", precos = { 120, 300, 700, 1500, 3000 } },
	{ id = "bolha", nome = "Bolha resistente", icone = "🫧", texto = "A bolha protetora dura mais.", precos = { 120, 300, 700, 1500, 3000 } },
	{ id = "dobro", nome = "Estrelas x2 longas", icone = "✨", texto = "O poder x2 dura mais.", precos = { 150, 400, 900, 1800, 3500 } },
}
Config.IMPULSO_METROS = 100

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- Pranchas: vão nas costas do avatar e viram "skate" na hora de deslizar.
-- Só mudam o visual: ninguém corre mais por ter comprado uma.
Config.PRANCHAS = {
	{ id = "coral", nome = "Coral", texto = "A prancha de todo começo", preco = 0,
		cor = rgb(255, 104, 92), faixa = rgb(255, 246, 226), ponta = rgb(255, 200, 70), desenho = "lista" },
	{ id = "lagoa", nome = "Lagoa", texto = "Azul como água rasa", preco = 600,
		cor = rgb(32, 190, 190), faixa = rgb(255, 246, 226), ponta = rgb(20, 90, 140), desenho = "ondas" },
	{ id = "abacaxi", nome = "Abacaxi", texto = "Doce e cheia de pintinhas", preco = 1500,
		cor = rgb(255, 196, 50), faixa = rgb(214, 128, 40), ponta = rgb(70, 180, 90), desenho = "pintas" },
	{ id = "luar", nome = "Luar", texto = "Brilha na praia à noite", preco = 3000,
		cor = rgb(44, 48, 110), faixa = rgb(120, 255, 236), ponta = rgb(220, 130, 255), desenho = "lista", brilha = true },
	{ id = "solnascente", nome = "Sol Nascente", texto = "Dourada, para lendas da praia", preco = 6000,
		cor = rgb(255, 160, 60), faixa = rgb(255, 238, 150), ponta = rgb(255, 80, 130), desenho = "sol", brilha = true },
}

Config.RANKING = { loja = "MelhorDistancia_v1", quantos = 50, atualizar = 60 }
Config.SALVAR = { loja = "Perfis_v1", intervalo = 60 }

-- A praia muda a cada 400 m. chao: "pier" (madeira) ou "areia"
Config.METROS_POR_ZONA = 400
Config.ZONAS = {
	{
		nome = "Fim de Tarde Dourado", icone = "🌅", chao = "pier", hora = 17.5, brilho = 2.4,
		ambiente = rgb(178, 140, 140), ar = rgb(255, 190, 140), poente = rgb(255, 116, 100), densidade = 0.27, nevoa = 1.6, tom = rgb(255, 244, 230),
		cores = {
			faixa1 = rgb(255, 128, 104), faixa2 = rgb(255, 206, 112), faixa3 = rgb(38, 178, 178), linha = rgb(255, 246, 224),
			madeira = rgb(146, 88, 70), corda = rgb(255, 232, 190), luz = rgb(240, 140, 60), espuma = rgb(255, 240, 224),
			areia = rgb(255, 214, 150), areia2 = rgb(240, 180, 120), folha = rgb(52, 160, 110), folha2 = rgb(120, 190, 90),
			rocha = rgb(140, 92, 100), destaque = rgb(255, 92, 92), mar = rgb(30, 128, 160), sol = rgb(244, 140, 70), nuvem = rgb(255, 206, 180),
		},
	},
	{
		nome = "Lagoa Turquesa", icone = "🏝️", chao = "areia", hora = 14.5, brilho = 1.7,
		ambiente = rgb(130, 146, 156), ar = rgb(180, 236, 255), poente = rgb(255, 240, 200), densidade = 0.24, nevoa = 1, tom = rgb(255, 255, 250),
		cores = {
			faixa1 = rgb(255, 226, 164), faixa2 = rgb(255, 240, 200), faixa3 = rgb(255, 226, 164), linha = rgb(255, 255, 255),
			madeira = rgb(176, 120, 80), corda = rgb(255, 250, 235), luz = rgb(240, 160, 70), espuma = rgb(255, 255, 255),
			areia = rgb(236, 204, 146), areia2 = rgb(222, 182, 120), folha = rgb(40, 190, 110), folha2 = rgb(140, 214, 80),
			rocha = rgb(130, 140, 150), destaque = rgb(255, 110, 90), mar = rgb(20, 196, 204), sol = rgb(214, 160, 70), nuvem = rgb(255, 255, 255),
		},
	},
	{
		nome = "Noite dos Lampiões", icone = "🌙", chao = "pier", hora = 22, brilho = 1.9,
		ambiente = rgb(112, 112, 180), ar = rgb(60, 60, 140), poente = rgb(150, 70, 170), densidade = 0.24, nevoa = 1.1, tom = rgb(234, 234, 255),
		cores = {
			faixa1 = rgb(224, 84, 160), faixa2 = rgb(104, 92, 220), faixa3 = rgb(30, 170, 200), linha = rgb(150, 255, 240),
			madeira = rgb(84, 62, 110), corda = rgb(210, 200, 255), luz = rgb(240, 150, 70), espuma = rgb(110, 255, 236),
			areia = rgb(150, 140, 200), areia2 = rgb(112, 104, 176), folha = rgb(40, 150, 150), folha2 = rgb(70, 190, 170),
			rocha = rgb(76, 70, 124), destaque = rgb(255, 110, 190), mar = rgb(24, 44, 120), sol = rgb(120, 125, 185), nuvem = rgb(120, 116, 200),
		},
	},
	{
		nome = "Amanhecer Rosado", icone = "🌸", chao = "areia", hora = 6.4, brilho = 2.3,
		ambiente = rgb(180, 150, 178), ar = rgb(255, 200, 224), poente = rgb(255, 150, 180), densidade = 0.26, nevoa = 1.5, tom = rgb(255, 244, 250),
		cores = {
			faixa1 = rgb(255, 196, 190), faixa2 = rgb(255, 226, 212), faixa3 = rgb(255, 196, 190), linha = rgb(255, 255, 255),
			madeira = rgb(160, 104, 110), corda = rgb(255, 240, 240), luz = rgb(235, 130, 90), espuma = rgb(255, 250, 255),
			areia = rgb(255, 214, 206), areia2 = rgb(244, 184, 186), folha = rgb(70, 176, 150), folha2 = rgb(255, 140, 170),
			rocha = rgb(150, 110, 146), destaque = rgb(140, 110, 230), mar = rgb(110, 150, 220), sol = rgb(214, 96, 104), nuvem = rgb(255, 220, 232),
		},
	},
}

return Config
