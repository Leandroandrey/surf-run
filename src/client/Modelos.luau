--[[
	Modelos: todos os desenhos 3D do jogo, feitos só com código.

	Cada função devolve um Model montado em volta do ponto (0,0,0).
	Peças com nome "@algo" são pintadas com a cor "algo" da zona (Config.ZONAS).
	A pista vai para -Z, então a câmera vê o lado +Z das coisas.
]]

local Modelos = {}

local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local PI = math.pi
local LISO = Enum.Material.SmoothPlastic
local NEON = Enum.Material.Neon

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local BRANCO = rgb(255, 255, 255)
local PRETO = rgb(35, 32, 50)

--[[ Faz uma peça. forma:
	"bloco"
	"bola"     -> pode ser oval
	"cilindro" -> em pé: tamanho = (largura, altura, largura)
	"cunha"
]]
local function peca(pai, forma, tamanho, onde, cor, material)
	local p
	if forma == "cunha" then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = material or LISO
	if typeof(onde) == "Vector3" then
		onde = CF(onde)
	end
	if forma == "cilindro" then
		p.Shape = Enum.PartType.Cylinder
		p.Size = V(tamanho.Y, tamanho.X, tamanho.Z)
		onde = onde * ANG(0, 0, PI / 2)
	elseif forma == "bola" then
		p.Size = tamanho
		local malha = Instance.new("SpecialMesh")
		malha.MeshType = Enum.MeshType.Sphere
		malha.Parent = p
	else
		p.Size = tamanho
	end
	p.CFrame = onde
	if typeof(cor) == "string" then
		p.Name = "@" .. cor
	else
		p.Color = cor
	end
	p.Parent = pai
	return p
end
Modelos.peca = peca

local function novo(nome)
	local m = Instance.new("Model")
	m.Name = nome
	m.WorldPivot = CF()
	return m
end

local CREME = rgb(255, 246, 226)
local CORAL = rgb(255, 98, 88)
local AMARELO = rgb(255, 200, 60)
local TURQUESA = rgb(28, 186, 186)
local MADEIRA = rgb(170, 108, 72)
local PAU = Enum.Material.Wood
local TECIDO = Enum.Material.SmoothPlastic -- a textura Fabric deixa o branco cinza-escuro

local criar = {}
Modelos.criar = criar

------------------------------------------------------------------ PRANCHA

-- Prancha em pé (bico para +Y, frente para -Z). Também é usada nas costas do avatar.
-- fazer(forma, tamanho, onde, cor, material) cria cada peça.
function Modelos.montarPrancha(spec, fazer)
	local brilho = if spec.brilha then NEON else LISO
	fazer("bola", V(1.7, 5.4, 0.3), CF(), spec.cor, LISO)
	fazer("bola", V(1.2, 1.5, 0.33), CF(0, 1.75, 0), spec.ponta, LISO)
	fazer("bola", V(0.22, 5, 0.34), CF(), spec.faixa, brilho)
	if spec.desenho == "lista" then
		for i = -1, 1, 2 do
			fazer("bola", V(1.5, 0.22, 0.34), CF(0, -0.5 + i * 0.3, 0) * ANG(0, 0, 0.35), spec.faixa, brilho)
		end
	elseif spec.desenho == "ondas" then
		for i = 0, 3 do
			fazer("bola", V(0.75, 0.3, 0.35), CF((i % 2) * 0.5 - 0.25, -1.3 + i * 0.55, 0) * ANG(0, 0, 0.5 - i % 2), spec.faixa, brilho)
		end
	elseif spec.desenho == "pintas" then
		for i = 0, 6 do
			fazer("bola", V(0.3, 0.3, 0.35), CF((i % 2) * 0.7 - 0.35, -1.7 + i * 0.45, 0), spec.faixa, brilho)
		end
	else -- sol
		fazer("bola", V(1, 1, 0.35), CF(0, -0.2, 0), spec.faixa, brilho)
		for i = 0, 5 do
			fazer("bola", V(0.14, 0.5, 0.35), CF(0, -0.2, 0) * ANG(0, 0, i * PI / 3) * CF(0, 0.75, 0), spec.faixa, brilho)
		end
	end
	-- quilhas
	fazer("bola", V(0.12, 0.7, 0.7), CF(0, -2, 0.3), spec.ponta, LISO)
	for lado = -1, 1, 2 do
		fazer("bola", V(0.1, 0.5, 0.5), CF(lado * 0.45, -1.6, 0.25), spec.ponta, LISO)
	end
end

-- prancha gigante de enfeite
local function pranchao(m, onde, escala, cor, faixa)
	peca(m, "bola", V(1.7, 5.4, 0.34) * escala, onde, cor)
	peca(m, "bola", V(0.26, 5, 0.38) * escala, onde, faixa)
	peca(m, "bola", V(1.2, 1.5, 0.37) * escala, onde * CF(0, 1.75 * escala, 0), faixa)
end

------------------------------------------------------------------ CHÃO

Modelos.TRECHO = 60

-- Píer de madeira pintada, com corda e lampiões
function criar.pier()
	local m = novo("Pier")
	local L = Modelos.TRECHO
	for i = 1, 3 do
		peca(m, "bloco", V(6.8, 0.9, L), V((i - 2) * 7, -0.45, -L / 2), "faixa" .. i, Enum.Material.WoodPlanks)
	end
	for lado = -1, 1, 2 do
		peca(m, "bloco", V(0.34, 0.95, L), V(lado * 3.5, -0.44, -L / 2), "linha")
		peca(m, "bloco", V(1.6, 1.5, L), V(lado * 11.3, -0.5, -L / 2), "madeira", PAU)
		for k = 0, 3 do
			local z = -L * (k + 0.5) / 4
			peca(m, "cilindro", V(0.75, 3.6, 0.75), V(lado * 11.5, 1.6, z), "madeira", PAU)
			peca(m, "bola", V(1, 0.6, 1), V(lado * 11.5, 3.5, z), "linha")
			-- corda frouxa entre os postes
			for metade = -1, 1, 2 do
				peca(m, "bloco", V(0.22, 0.22, L / 8 + 0.1), CF(lado * 11.5, 2.65, z + metade * L / 16) * ANG(metade * 0.1, 0, 0), "corda")
			end
		end
		for k = 0, 1 do
			local z = -L * (k * 2 + 0.5) / 4
			peca(m, "cilindro", V(0.22, 3.4, 0.22), V(lado * 11.5, 5, z), "madeira")
			peca(m, "bola", V(1.5, 1.8, 1.5), V(lado * 11.5, 6.6, z), "luz", NEON)
			peca(m, "cilindro", V(1.2, 0.3, 1.2), V(lado * 11.5, 7.5, z), "madeira")
			-- pilares dentro da água
			peca(m, "cilindro", V(1.7, 11, 1.7), V(lado * 9, -6, z), "madeira", PAU)
			peca(m, "bola", V(4.4, 0.7, 4.4), V(lado * 9, -7.6, z), "espuma")
		end
	end
	-- vãos entre as tábuas: passam rápido e dão sensação de velocidade
	for k = 0, 9 do
		peca(m, "bloco", V(21, 0.05, 0.22), V(0, 0.02, -L * (k + 0.5) / 10), "madeira")
	end
	return m
end

-- Banco de areia com espuma nas beiradas
function criar.areia()
	local m = novo("Areia")
	local L = Modelos.TRECHO
	peca(m, "bloco", V(27, 9, L), V(0, -4.55, -L / 2), "areia2", Enum.Material.Sand)
	for i = 1, 3 do
		peca(m, "bloco", V(6.7, 0.5, L), V((i - 2) * 7, -0.25, -L / 2), "faixa" .. i, Enum.Material.Sand)
		for k = 0, 4 do
			-- pegadas
			local z = -L * (k + 0.5) / 5
			peca(m, "bola", V(0.6, 0.08, 1.2), V((i - 2) * 7 - 0.6, 0, z), "areia2")
			peca(m, "bola", V(0.6, 0.08, 1.2), V((i - 2) * 7 + 0.6, 0, z - 4), "areia2")
		end
	end
	for lado = -1, 1, 2 do
		for k = 0, 2 do
			local z = -L * (k + 0.5) / 3
			peca(m, "bola", V(9, 8, 23), V(lado * (13.5 + k % 2), -4.6, z), "areia", Enum.Material.Sand)
			peca(m, "bola", V(8, 1.2, 22), V(lado * (17.5 + k % 2 * 1.5), -7.7, z + 3), "espuma")
		end
		-- tochas e conchas
		peca(m, "cilindro", V(0.5, 5.4, 0.5), CF(lado * 12.4, 2.4, -L * 0.25) * ANG(0, 0, -lado * 0.08), "madeira", PAU)
		peca(m, "bola", V(1.3, 1.9, 1.3), V(lado * 12.6, 5.7, -L * 0.25), "luz", NEON)
		peca(m, "bola", V(1.5, 0.8, 1.3), V(lado * 12, 0, -L * 0.6), "destaque")
		peca(m, "bola", V(0.9, 0.6, 0.9), V(lado * 12.8, 0, -L * 0.8), "linha")
		for i = -1, 1 do
			peca(m, "bola", V(0.35, 2.6, 0.7), CF(lado * 13.4 + i * 0.4, 0.8, -L * 0.72) * ANG(0, 0, -i * 0.5), "folha")
		end
	end
	return m
end

-- Portal de pranchas gigantes: marca a chegada em uma praia nova
function criar.portal()
	local m = novo("Portal")
	for lado = -1, 1, 2 do
		pranchao(m, CF(lado * 14.5, 11, 0) * ANG(0, 0, lado * 0.12), 5, if lado < 0 then CORAL else TURQUESA, CREME)
		peca(m, "bola", V(9, 5, 8), V(lado * 15.5, -1.5, 0), "areia", Enum.Material.Sand)
	end
	for i = 0, 8 do
		-- cordão de bandeirinhas em curva
		local x = -12 + i * 3
		local y = 17 + (x * x) * 0.022
		peca(m, "bloco", V(1.9, 1.9, 0.2), CF(x, y - 0.9, 0) * ANG(0, 0, PI / 4), if i % 3 == 0 then CORAL elseif i % 3 == 1 then AMARELO else TURQUESA, TECIDO)
		peca(m, "bloco", V(3.3, 0.35, 0.35), CF(x, y + 0.2, 0) * ANG(0, 0, x * 0.044), CREME)
	end
	return m
end

------------------------------------------------------------------ OBSTÁCULOS

--[[ Regra do desenho: dá para saber o que fazer só de olhar a forma.
	PULAR    -> baixo e largo, colado no chão
	DESLIZAR -> alto, com um vão embaixo e coisas apontando para baixo
	DESVIAR  -> parede: grande, do chão até em cima
]]

local ROXO = rgb(132, 74, 200)
local LILAS = rgb(226, 150, 255)
local AZUL = rgb(24, 66, 118)
local VERMELHO = rgb(236, 52, 58)
local VINHO = rgb(150, 24, 48)

-- sombra no chão: prende o obstáculo na pista e deixa ver de longe onde ele está
local function sombra(m, largura, fundo)
	local s = peca(m, "cilindro", V(largura, 0.06, fundo), V(0, 0.06, 0), PRETO)
	s.Transparency = 0.6
end

-- triângulo em pé, com a ponta para cima
local function triangulo(m, onde, largura, altura, grossura, cor, material)
	peca(m, "cunha", V(grossura, altura, largura / 2), onde * CF(-largura / 4, 0, 0) * ANG(0, PI / 2, 0), cor, material)
	peca(m, "cunha", V(grossura, altura, largura / 2), onde * CF(largura / 4, 0, 0) * ANG(0, -PI / 2, 0), cor, material)
end

-- disco virado para o jogador
local function disco(m, onde, largura, grossura, cor, material)
	peca(m, "cilindro", V(largura, grossura, largura), onde * ANG(PI / 2, 0, 0), cor, material)
end

-- olhos bravos
local function olhos(m, onde, separa, tamanho, corSobrancelha)
	for lado = -1, 1, 2 do
		peca(m, "bola", V(tamanho, tamanho * 1.15, tamanho * 0.8), onde * CF(lado * separa, 0, 0), BRANCO)
		peca(m, "bola", V(tamanho * 0.5, tamanho * 0.62, tamanho * 0.4), onde * CF(lado * (separa - tamanho * 0.12), -tamanho * 0.08, tamanho * 0.3), PRETO)
		peca(m, "bola", V(tamanho * 0.17, tamanho * 0.17, tamanho * 0.14), onde * CF(lado * separa, tamanho * 0.14, tamanho * 0.45), BRANCO)
		peca(m, "bloco", V(tamanho * 1.25, tamanho * 0.32, tamanho * 0.5), onde * CF(lado * separa, tamanho * 0.58, tamanho * 0.22) * ANG(0, 0, lado * 0.42), corSobrancelha)
	end
end

-- PULAR: castelo de areia
function criar.castelo()
	local m = novo("Castelo")
	local AREIA = Enum.Material.Sand
	local clara, media, escura = rgb(255, 214, 128), rgb(240, 180, 92), rgb(186, 116, 58)
	sombra(m, 7, 4)
	peca(m, "bola", V(6.6, 1, 3.6), V(0, 0.1, 0), media, AREIA)
	peca(m, "bloco", V(4.2, 1.5, 1.7), V(0, 1, 0), clara, AREIA)
	peca(m, "bloco", V(4.3, 0.22, 1.8), V(0, 1.62, 0), escura, AREIA)
	for i = -1, 1, 2 do
		peca(m, "bloco", V(0.6, 0.45, 1.7), V(i * 1.15, 1.95, 0), clara, AREIA)
	end
	-- porta
	peca(m, "bloco", V(1, 0.9, 0.2), V(0, 0.75, 0.85), escura)
	disco(m, CF(0, 1.2, 0.85), 1, 0.2, escura)
	-- torres com telhado de bico
	for lado = -1, 1, 2 do
		peca(m, "cilindro", V(1.7, 2, 1.7), V(lado * 2.3, 1.1, 0.1), clara, AREIA)
		peca(m, "cilindro", V(2, 0.3, 2), V(lado * 2.3, 2.1, 0.1), escura, AREIA)
		triangulo(m, CF(lado * 2.3, 2.85, 0.1), 1.9, 1.2, 1.3, VERMELHO)
		peca(m, "bloco", V(0.4, 0.6, 0.2), V(lado * 2.3, 1.3, 0.95), escura)
	end
	peca(m, "cilindro", V(1.5, 1.2, 1.5), V(0, 2.2, -0.2), clara, AREIA)
	peca(m, "cilindro", V(0.14, 1.3, 0.14), V(0, 3.3, -0.2), CREME)
	peca(m, "bloco", V(1.1, 0.6, 0.1), V(0.6, 3.6, -0.2), TURQUESA)
	return m
end

-- PULAR: caranguejo bravo com as garras para cima
function criar.caranguejo()
	local m = novo("Caranguejo")
	sombra(m, 7, 4)
	for lado = -1, 1, 2 do
		for i = -1, 1 do
			-- pernas dobradas
			peca(m, "bola", V(1.7, 0.42, 0.42), CF(lado * 2, 0.95, i * 0.8) * ANG(0, 0, lado * 0.5), VINHO)
			peca(m, "bola", V(0.36, 1.2, 0.36), CF(lado * 2.75, 0.6, i * 0.95) * ANG(0, 0, lado * 0.25), VINHO)
		end
		-- braço e garra aberta
		peca(m, "bola", V(1.3, 0.7, 0.7), CF(lado * 2, 1.6, 0.9) * ANG(0, 0, lado * 0.6), VERMELHO)
		peca(m, "bola", V(1.5, 1.3, 1), V(lado * 2.6, 2.1, 0.9), VERMELHO)
		peca(m, "bola", V(0.6, 1.4, 0.7), CF(lado * 3, 2.75, 0.9) * ANG(0, 0, lado * 0.25), VERMELHO)
		peca(m, "bola", V(0.5, 1.2, 0.6), CF(lado * 2.2, 2.75, 0.9) * ANG(0, 0, -lado * 0.3), VERMELHO)
		peca(m, "bola", V(0.3, 0.5, 0.4), V(lado * 3.05, 3.25, 0.95), CREME)
		peca(m, "bola", V(0.28, 0.45, 0.36), V(lado * 2.1, 3.15, 0.95), CREME)
		-- hastes dos olhos
		peca(m, "cilindro", V(0.28, 1, 0.28), V(lado * 0.7, 2.25, 0.7), VINHO)
	end
	peca(m, "bola", V(4.4, 2.3, 3), V(0, 1.35, 0), VERMELHO)
	peca(m, "bola", V(3.6, 1.2, 2.7), V(0, 0.95, 0.3), rgb(255, 176, 130))
	for i = -1, 1 do
		peca(m, "bola", V(0.5, 0.25, 0.5), V(i * 1.1, 2.4 - math.abs(i) * 0.2, -0.2), rgb(255, 120, 100))
	end
	olhos(m, CF(0, 2.8, 0.8), 0.7, 0.95, VINHO)
	-- boca brava
	peca(m, "bola", V(1.5, 0.5, 0.3), V(0, 1.25, 1.55), PRETO)
	for lado = -1, 1, 2 do
		triangulo(m, CF(lado * 0.35, 1.3, 1.7) * ANG(0, 0, PI), 0.35, 0.35, 0.1, BRANCO)
	end
	return m
end

-- DESLIZAR: toldo de quiosque com placa de seta para baixo
function criar.toldo()
	local m = novo("Toldo")
	for lado = -1, 1, 2 do
		peca(m, "cilindro", V(0.6, 7.6, 0.6), V(lado * 3.1, 3.8, 0), BRANCO)
		for k = 0, 2 do
			peca(m, "cilindro", V(0.64, 0.8, 0.64), V(lado * 3.1, 1 + k * 1.8, 0), VERMELHO)
		end
		peca(m, "cilindro", V(1.2, 0.5, 1.2), V(lado * 3.1, 0.25, 0), AZUL)
	end
	for i = -2, 2 do
		local cor = if i % 2 == 0 then VERMELHO else BRANCO
		-- telhado caído para a frente, aba e ponta redonda
		peca(m, "bloco", V(1.36, 0.35, 3.8), CF(i * 1.35, 7.5, 0.1) * ANG(0.42, 0, 0), cor)
		peca(m, "bloco", V(1.36, 1.3, 0.35), V(i * 1.35, 6.1, 1.85), cor)
		disco(m, CF(i * 1.35, 5.45, 1.85), 1.36, 0.35, cor)
	end
	peca(m, "bloco", V(6.9, 0.3, 0.5), V(0, 6.8, 1.9), AMARELO)
	-- placa
	peca(m, "bloco", V(3.4, 2.6, 0.3), V(0, 9.4, 0.4), AMARELO)
	peca(m, "bloco", V(3, 2.2, 0.36), V(0, 9.4, 0.42), AZUL)
	peca(m, "bloco", V(0.6, 1, 0.3), V(0, 9.8, 0.55), AMARELO, NEON)
	triangulo(m, CF(0, 8.95, 0.55) * ANG(0, 0, PI), 1.7, 0.95, 0.3, AMARELO, NEON)
	return m
end

-- DESLIZAR: cabeça de tubarão com os dentes para baixo
function criar.tubarao()
	local m = novo("Tubarao")
	local corpo, dorso, barriga = rgb(86, 140, 182), rgb(52, 98, 142), rgb(236, 244, 250)
	for lado = -1, 1, 2 do
		peca(m, "cilindro", V(0.6, 7.4, 0.6), V(lado * 3.15, 3.7, -0.6), MADEIRA, PAU)
		peca(m, "cilindro", V(0.9, 0.5, 0.9), V(lado * 3.15, 4.4, -0.6), CREME)
		peca(m, "bola", V(1.6, 0.8, 1.6), V(lado * 3.15, 0.2, -0.6), rgb(120, 110, 130))
		-- nadadeiras do lado
		triangulo(m, CF(lado * 3.1, 7.4, -0.8) * ANG(0, 0, -lado * 1.9), 1.7, 1.8, 0.3, dorso)
	end
	peca(m, "bola", V(6.4, 5, 4.6), V(0, 8, -0.4), corpo)
	peca(m, "bola", V(5, 2.6, 4.2), V(0, 9.5, -0.6), dorso)
	-- focinho por cima da boca
	peca(m, "bola", V(4.6, 2.2, 2.6), V(0, 7.9, 1.2), corpo)
	for lado = -1, 1, 2 do
		peca(m, "bola", V(0.3, 0.2, 0.2), V(lado * 0.6, 8.1, 2.45), PRETO)
	end
	-- boca aberta
	peca(m, "bola", V(5.6, 2.3, 3.2), V(0, 6.3, 0.5), barriga)
	peca(m, "bola", V(4.9, 1.8, 3), V(0, 6.2, 0.9), VINHO)
	for i = -2, 2 do
		triangulo(m, CF(i * 0.92, 5.75 + math.abs(i) * 0.12, 2.1 - math.abs(i) * 0.22) * ANG(0, 0, PI), 0.9, 1.3, 0.25, BRANCO)
	end
	-- barbatana
	triangulo(m, CF(0, 11.2, -0.8), 2.2, 2.2, 0.5, dorso)
	olhos(m, CF(0, 8.9, 1.55), 1.75, 1, dorso)
	return m
end

-- DESVIAR: posto de salva-vidas fechado, com placa de proibido passar
function criar.salvaVidas()
	local m = novo("SalvaVidas")
	sombra(m, 7.4, 5)
	-- base fechada em listras largas
	for k = 0, 3 do
		peca(m, "bloco", V(5.6 - k * 0.16, 1.3, 3.4), V(0, 0.7 + k * 1.3, 0), if k % 2 == 0 then BRANCO else VERMELHO)
	end
	disco(m, CF(0, 3, 1.8), 3.6, 0.3, BRANCO)
	disco(m, CF(0, 3, 1.88), 3.2, 0.3, VERMELHO)
	peca(m, "bloco", V(2.2, 0.65, 0.3), V(0, 3, 1.98), BRANCO)
	-- varanda
	peca(m, "bloco", V(6.4, 0.45, 4.4), V(0, 5.6, 0), MADEIRA, PAU)
	peca(m, "bloco", V(6.4, 0.25, 0.25), V(0, 6.7, 2), BRANCO)
	for i = -2, 2 do
		peca(m, "bloco", V(0.25, 1, 0.25), V(i * 1.5, 6.2, 2), BRANCO)
	end
	-- cabine
	peca(m, "bloco", V(4.6, 2.9, 3), V(0, 7.2, -0.3), AMARELO)
	peca(m, "bloco", V(2.6, 1.3, 0.2), V(0, 7.6, 1.2), BRANCO)
	peca(m, "bloco", V(2.2, 0.95, 0.24), V(0, 7.6, 1.24), rgb(90, 200, 230))
	triangulo(m, CF(0, 9.55, -0.1), 6.4, 1.9, 4, VERMELHO)
	triangulo(m, CF(0, 9.35, 1.95), 4, 1.1, 0.2, BRANCO)
	-- boia
	disco(m, CF(-2.3, 6.4, 2.2), 1.5, 0.35, rgb(255, 130, 50))
	disco(m, CF(-2.3, 6.4, 2.26), 0.7, 0.35, BRANCO)
	-- bandeira
	peca(m, "cilindro", V(0.16, 2.2, 0.16), V(0, 11.4, 0), BRANCO)
	peca(m, "bloco", V(1.6, 0.9, 0.12), V(0.85, 12, 0), VERMELHO)
	return m
end

-- DESVIAR: barco a vela encalhado
function criar.barco()
	local m = novo("Barco")
	sombra(m, 7.4, 4.6)
	-- casco: mais estreito embaixo
	peca(m, "bloco", V(3.6, 2.4, 3), V(0, 1.4, 0), AZUL)
	for lado = -1, 1, 2 do
		peca(m, "cunha", V(3, 2.4, 1.6), CF(lado * 2.6, 1.4, 0) * ANG(0, -lado * PI / 2, 0) * ANG(0, 0, PI), AZUL)
	end
	peca(m, "bloco", V(6, 0.45, 3.05), V(0, 2, 0), BRANCO)
	peca(m, "bloco", V(7, 0.5, 3.4), V(0, 2.75, 0), MADEIRA, PAU)
	for i = -1, 1 do
		disco(m, CF(i * 1.2, 1.1, 1.5), 0.8, 0.2, AMARELO)
		disco(m, CF(i * 1.2, 1.1, 1.56), 0.5, 0.2, rgb(90, 200, 230))
	end
	-- mastro e velas
	peca(m, "cilindro", V(0.4, 9.4, 0.4), V(0.3, 7.4, 0), MADEIRA, PAU)
	peca(m, "bloco", V(6, 0.3, 0.3), V(0, 3.7, 0), MADEIRA, PAU)
	peca(m, "cunha", V(0.3, 7.4, 3.3), CF(-1.5, 7.6, 0.05) * ANG(0, PI / 2, 0), BRANCO)
	peca(m, "cunha", V(0.3, 5.8, 2.6), CF(1.9, 6.8, 0.05) * ANG(0, -PI / 2, 0), VERMELHO)
	disco(m, CF(-1, 6, 0.25), 1.7, 0.12, AMARELO)
	disco(m, CF(-1, 6, 0.3), 1, 0.12, rgb(255, 130, 50))
	peca(m, "bloco", V(1.5, 0.8, 0.12), V(1.1, 11.8, 0), AMARELO)
	return m
end

-- DESVIAR: polvo gigante
function criar.polvo()
	local m = novo("Polvo")
	sombra(m, 7.6, 5.4)
	-- tentáculos do chão, enrolados na ponta
	for i = -1.5, 1.5 do
		local lado = if i < 0 then -1 else 1
		for k = 0, 3 do
			peca(m, "bola", V(1.7 - k * 0.22, 1.5 - k * 0.2, 1.7 - k * 0.2), V(i * (0.9 + k * 0.32), 1.5 - k * 0.32, 0.8 + k * 0.5), ROXO)
		end
		peca(m, "bola", V(0.75, 0.75, 0.75), V(i * 1.85 + lado * 0.15, 1.05, 2.6), LILAS)
	end
	-- dois braços levantados com ventosas
	for lado = -1, 1, 2 do
		for k = 0, 5 do
			local x = lado * (2 + math.sin(k * 0.75) * 0.95)
			peca(m, "bola", V(1.5 - k * 0.15, 1.7 - k * 0.1, 1.5 - k * 0.15), V(x, 2 + k * 1.2, 0.2), ROXO)
			if k > 0 then
				peca(m, "bola", V(0.55, 0.55, 0.4), V(x - lado * 0.1, 2 + k * 1.2, 0.95 - k * 0.07), LILAS)
			end
		end
		peca(m, "bola", V(1, 0.7, 0.7), V(lado * 1.75, 8.5, 0.2), ROXO)
	end
	-- cabeça
	peca(m, "bola", V(4.8, 6, 4.4), V(0, 6.2, -0.4), ROXO)
	peca(m, "bola", V(4.2, 3, 3.8), V(0, 3.4, 0), ROXO)
	for i = -1, 1 do
		peca(m, "bola", V(0.9, 0.7, 0.5), V(i * 1.1, 8 - math.abs(i) * 0.35, 1.1 - math.abs(i) * 0.15), LILAS)
	end
	olhos(m, CF(0, 5.6, 1.6), 1.05, 1.6, rgb(84, 36, 142))
	peca(m, "bola", V(1.7, 1, 0.5), V(0, 3.9, 1.85), PRETO)
	for lado = -1, 1, 2 do
		triangulo(m, CF(lado * 0.4, 4.1, 2.12) * ANG(0, 0, PI), 0.45, 0.5, 0.12, BRANCO)
	end
	return m
end

-- ENFEITE: guarda-sol gigante com cadeira e bola
function criar.guardaSol()
	local m = novo("GuardaSol")
	peca(m, "cilindro", V(0.45, 9, 0.45), V(0, 4.5, 0), CREME, PAU)
	for i = 0, 7 do
		local a = i * PI / 4
		peca(m, "bola", V(3.2, 1.1, 4.4), CF(0, 9, 0) * ANG(0, a, 0) * CF(0, -0.35, 1.7) * ANG(0.42, 0, 0), if i % 2 == 0 then CORAL else CREME, TECIDO)
	end
	peca(m, "bola", V(1.2, 1, 1.2), V(0, 10.1, 0), AMARELO)
	-- cadeira de praia
	peca(m, "bloco", V(2.4, 0.35, 2), CF(-1.3, 1.3, 0.6) * ANG(0.1, 0, 0), TURQUESA, TECIDO)
	peca(m, "bloco", V(2.4, 2.8, 0.35), CF(-1.3, 2.5, -0.6) * ANG(-0.35, 0, 0), TURQUESA, TECIDO)
	peca(m, "bloco", V(2.4, 0.5, 0.4), CF(-1.3, 2.7, -0.55) * ANG(-0.35, 0, 0), CREME, TECIDO)
	for lado = -1, 1, 2 do
		peca(m, "bloco", V(0.25, 1.5, 1.8), V(-1.3 + lado * 1.25, 0.75, 0.4), MADEIRA, PAU)
	end
	-- bola colorida e prancha encostada
	peca(m, "bola", V(2, 2, 2), V(1.7, 1, 1), CREME)
	peca(m, "bola", V(0.9, 2.05, 2.05), V(1.7, 1, 1), CORAL)
	peca(m, "bola", V(2.05, 0.7, 2.05), V(1.7, 1, 1), AMARELO)
	pranchao(m, CF(1.9, 3.4, -0.7) * ANG(-0.1, 0, -0.12), 1.25, AMARELO, CORAL)
	return m
end

-- BOIA-MOLA: pise nela para o pulo gigante
function criar.mola()
	local m = novo("Mola")
	for i = 0, 11 do
		local a = i * PI / 6
		peca(m, "bola", V(2, 1.5, 1.8), CF(math.cos(a) * 2.2, 0.75, math.sin(a) * 2.2) * ANG(0, -a, 0), if i % 4 < 2 then CORAL else CREME)
	end
	peca(m, "cilindro", V(3.8, 0.3, 3.8), V(0, 1, 0), rgb(120, 236, 226), NEON)
	for i = 0, 2 do
		for lado = -1, 1, 2 do
			local p = peca(m, "bloco", V(1.8, 0.4, 0.3), CF(lado * 0.6, 3.6 + i * 1.1, 0) * ANG(0, 0, -lado * 0.7), AMARELO, NEON)
			p.Transparency = 0.1 + i * 0.25
		end
	end
	return m
end

------------------------------------------------------------------ COISAS PARA PEGAR

-- Estrela-do-mar dourada
function criar.estrela()
	local m = novo("Estrela")
	for i = 0, 4 do
		local a = i * PI * 2 / 5
		peca(m, "bola", V(0.72, 1.3, 0.42), ANG(0, 0, a) * CF(0, 0.55, 0), AMARELO)
	end
	peca(m, "bola", V(0.8, 0.8, 0.62), CF(), rgb(255, 244, 170), NEON)
	return m
end

local function capsula(m, cor)
	local vidro = peca(m, "bola", V(3.6, 3.6, 3.6), V(0, 0, 0), cor, Enum.Material.Glass)
	vidro.Transparency = 0.65
	local anel = peca(m, "cilindro", V(4.3, 0.25, 4.3), ANG(0.35, 0, 0.2), cor, NEON)
	anel.Transparency = 0.4
end

function criar.ima()
	local m = novo("Ima")
	capsula(m, rgb(255, 110, 120))
	local vermelho = rgb(240, 60, 80)
	peca(m, "bloco", V(1.8, 0.55, 0.55), V(0, -0.6, 0), vermelho)
	for lado = -1, 1, 2 do
		peca(m, "bloco", V(0.55, 1.1, 0.55), V(lado * 0.63, 0, 0), vermelho)
		peca(m, "bloco", V(0.57, 0.4, 0.57), V(lado * 0.63, 0.7, 0), BRANCO)
	end
	return m
end

function criar.bolha()
	local m = novo("Bolha")
	capsula(m, rgb(110, 210, 255))
	peca(m, "bola", V(1.5, 1.5, 1.5), V(-0.2, -0.2, 0), rgb(170, 235, 255), NEON)
	peca(m, "bola", V(0.7, 0.7, 0.7), V(0.8, 0.7, 0), BRANCO, NEON)
	return m
end

function criar.dobro()
	local m = novo("Dobro")
	capsula(m, rgb(255, 215, 90))
	for lado = -1, 1, 2 do
		local centro = CF(lado * 0.55, lado * 0.35, 0)
		peca(m, "bloco", V(1, 1, 0.4), centro, rgb(255, 200, 50), NEON)
		peca(m, "bloco", V(1, 1, 0.4), centro * ANG(0, 0, PI / 4), rgb(255, 180, 40))
	end
	return m
end


------------------------------------------------------------------ CENÁRIO (o mar fica em y = -8)

local function palmeira(m, x, z, h, inclina)
	-- tronco curvo em 4 partes
	local cf = CF(x, 0, z)
	for i = 1, 4 do
		cf = cf * ANG(0, 0, inclina * 0.12)
		peca(m, "cilindro", V(h * (0.1 - i * 0.012), h * 0.27, h * (0.1 - i * 0.012)), cf * CF(0, h * 0.125, 0), "madeira", PAU)
		cf = cf * CF(0, h * 0.25, 0)
	end
	local topo = CF(cf * V(0, 0, 0))
	for i = 0, 6 do
		local folha = topo * ANG(0, i * PI * 2 / 7, 0)
		peca(m, "bola", V(h * 0.15, h * 0.06, h * 0.42), folha * ANG(0.12, 0, 0) * CF(0, h * 0.02, h * 0.18), if i % 2 == 0 then "folha" else "folha2")
		peca(m, "bola", V(h * 0.12, h * 0.05, h * 0.34), folha * CF(0, -h * 0.05, h * 0.44) * ANG(0.7, 0, 0), if i % 2 == 0 then "folha" else "folha2")
	end
	for i = 0, 2 do
		peca(m, "bola", V(h * 0.07, h * 0.07, h * 0.07), topo * CF(math.cos(i * 2.1) * h * 0.05, -h * 0.05, math.sin(i * 2.1) * h * 0.05), rgb(116, 74, 50))
	end
end

local function ilhota(m, raio)
	peca(m, "bola", V(raio * 2.7, 1.1, raio * 2.5), V(0, -7.7, 0), "espuma")
	peca(m, "bola", V(raio * 2.2, 9, raio * 2), V(0, -6.5, 0), "areia", Enum.Material.Sand)
	peca(m, "bola", V(raio * 1.4, 4, raio * 1.2), V(-raio * 0.1, -2.6, 0), "areia", Enum.Material.Sand)
	peca(m, "bola", V(raio * 0.9, 1.6, raio * 0.8), V(raio * 0.1, -1.1, -raio * 0.1), "folha2")
end

function criar.ilhaPalmeiras()
	local m = novo("IlhaPalmeiras")
	ilhota(m, 17)
	palmeira(m, -4, 0, 24, 1)
	palmeira(m, 4, 3, 18, -1.3)
	palmeira(m, 1, -5, 14, 0.5)
	peca(m, "bola", V(5, 4, 4.4), V(9, -3.4, 5), "rocha", Enum.Material.Slate)
	peca(m, "bola", V(3, 2.6, 3), V(6.5, -3, 7.5), "rocha", Enum.Material.Slate)
	-- rede entre as palmeiras
	for i = -2, 2 do
		peca(m, "bola", V(1.8, 0.5, 2), V(i * 1.3 - 0.3, 2.4 + i * i * 0.35, 2), "destaque", TECIDO)
	end
	return m
end

function criar.farol()
	local m = novo("Farol")
	peca(m, "bola", V(32, 1.1, 30), V(0, -7.7, 0), "espuma")
	peca(m, "bola", V(24, 13, 22), V(0, -6, 0), "rocha", Enum.Material.Slate)
	peca(m, "bola", V(12, 9, 13), V(-8, -5.5, 4), "rocha", Enum.Material.Slate)
	for i = 0, 5 do
		local largura = 9 - i * 0.75
		peca(m, "cilindro", V(largura, 5.2, largura), V(0, 2.4 + i * 5, 0), if i % 2 == 0 then CREME else CORAL)
	end
	peca(m, "cilindro", V(8, 0.8, 8), V(0, 30.2, 0), rgb(40, 60, 90))
	peca(m, "cilindro", V(4.6, 4, 4.6), V(0, 32.4, 0), "luz", NEON)
	peca(m, "bola", V(6.6, 5, 6.6), V(0, 34.6, 0), CORAL)
	peca(m, "bloco", V(2.2, 3.4, 0.4), V(0, 1.8, 4.5), rgb(40, 100, 130))
	-- facho de luz que gira
	for lado = -1, 1, 2 do
		local facho = peca(m, "bloco", V(1.6, 1.6, 34), CF(0, 32.4, lado * 19), "luz", NEON)
		facho.Name = "Gira"
		facho.Color = rgb(255, 236, 170)
		facho.Transparency = 0.8
	end
	return m
end

-- Bangalôs de palha sobre a água
function criar.bangalo()
	local m = novo("Bangalo")
	local palha = rgb(222, 172, 96)
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			peca(m, "cilindro", V(1, 9, 1), V(x * 6, -5, z * 5), "madeira", PAU)
		end
	end
	peca(m, "bloco", V(17, 1, 14), V(0, -0.6, 0), "madeira", Enum.Material.WoodPlanks)
	peca(m, "bloco", V(10, 6.4, 8), V(0, 3, -1), CREME, Enum.Material.WoodPlanks)
	peca(m, "bloco", V(2.4, 4.4, 0.3), V(-2.4, 2.2, 3.1), "destaque")
	peca(m, "bloco", V(3, 2.2, 0.3), V(2.2, 3.4, 3.1), "luz", NEON)
	-- telhado de palha em camadas
	for i = 0, 3 do
		local l = 15 - i * 3.6
		peca(m, "bola", V(l, 3.4, l * 0.86), V(0, 7 + i * 1.7, -1), if i % 2 == 0 then palha else palha:Lerp(MADEIRA, 0.2))
	end
	palmeira(m, 10, -3, 16, -0.8)
	pranchao(m, CF(6.2, 3, 4) * ANG(-0.15, 0.2, 0.1), 1.2, TURQUESA, CREME)
	for i = -2, 2 do
		peca(m, "bola", V(0.8, 0.9, 0.8), V(i * 3, 5.6 - (4 - i * i) * 0.12, 5.8), "luz", NEON)
	end
	return m
end

-- Arco de pedra no mar
function criar.pedraArco()
	local m = novo("PedraArco")
	peca(m, "bola", V(46, 1.1, 24), V(0, -7.7, 0), "espuma")
	for lado = -1, 1, 2 do
		peca(m, "bola", V(13, 34, 13), V(lado * 13, 2, 0), "rocha", Enum.Material.Slate)
		peca(m, "bola", V(15, 11, 15), V(lado * 14.5, -6, 2), "rocha", Enum.Material.Slate)
	end
	for i = -2, 2 do
		peca(m, "bola", V(13, 9, 12), V(i * 6, 19 - i * i * 0.9, 0), "rocha", Enum.Material.Slate)
		peca(m, "bola", V(9, 3.4, 10), V(i * 6, 22.6 - i * i * 0.9, 0), if i % 2 == 0 then "folha" else "folha2")
	end
	return m
end

function criar.veleiro()
	local m = novo("Veleiro")
	peca(m, "bola", V(28, 0.9, 13), V(0, -7.7, 0), "espuma")
	peca(m, "bola", V(24, 8, 8), V(0, -5.6, 0), CREME)
	peca(m, "bola", V(24.2, 1.6, 8.2), V(0, -4.8, 0), "destaque")
	peca(m, "bola", V(21, 2, 6.4), V(0, -2.6, 0), "madeira", PAU)
	peca(m, "cilindro", V(0.8, 32, 0.8), V(1, 12, 0), "madeira", PAU)
	for i = 0, 8 do
		local l = 15 - i * 1.6
		peca(m, "bloco", V(l, 2.9, 0.4), V(1 - l / 2 - 0.5, 2 + i * 2.85, 0), if i % 3 == 1 then "destaque" else "linha", TECIDO)
	end
	for i = 0, 6 do
		local l = 9 - i * 1.25
		peca(m, "bloco", V(l, 2.9, 0.4), V(1.6 + l / 2, 1.6 + i * 2.85, 0), "luz", TECIDO)
	end
	return m
end

-- Golfinhos (o Mundo faz eles pularem)
function criar.golfinho()
	local m = novo("Golfinho")
	local azul, barriga = rgb(70, 140, 190), rgb(214, 238, 246)
	peca(m, "bola", V(3, 3.2, 10), V(0, 0, 0), azul)
	peca(m, "bola", V(2.5, 2.2, 8), V(0, -0.7, -0.3), barriga)
	peca(m, "bola", V(1.1, 0.9, 3), V(0, -0.3, -5.4), azul)
	peca(m, "bola", V(0.5, 2.4, 2), CF(0, 2, 0.6) * ANG(0.5, 0, 0), azul)
	peca(m, "bola", V(5.4, 0.5, 1.8), V(0, 0.2, 5.4), azul)
	for lado = -1, 1, 2 do
		peca(m, "bola", V(2.6, 0.4, 1.3), CF(lado * 1.9, -0.8, -1.2) * ANG(0, 0, -lado * 0.5), azul)
		peca(m, "bola", V(0.3, 0.45, 0.45), V(lado * 1.25, 0.3, -3.5), PRETO)
	end
	return m
end

-- Ondas compridas que vão e vêm no mar
function criar.ondaMar()
	local m = novo("OndaMar")
	for lado = -1, 1, 2 do
		for i = 0, 2 do
			-- cada onda é uma fileirinha de espuma, mais fina nas pontas
			for k = -1, 1 do
				local p = peca(m, "bola", V(15 - math.abs(k) * 4, 0.9, 2.4), CF(lado * (55 + i * 48) + k * 10, -7.9, i * 13 - 10 + math.abs(k) * 1.6) * ANG(0, -k * 0.2, 0), "espuma")
				p.Transparency = 0.25
			end
		end
	end
	return m
end

-- Onda da largada: o jogador surfa em cima dela
function criar.ondaLargada()
	local m = novo("OndaLargada")
	local claro, fundo = rgb(70, 214, 214), rgb(24, 140, 176)
	peca(m, "bola", V(24, 9, 15), V(0, -4.4, 4), fundo)
	peca(m, "bola", V(19, 7, 10), V(0, -3.2, 0), claro)
	for i = -4, 4 do
		peca(m, "bola", V(3.4, 2.2, 3.4), V(i * 2.4, -0.9 - i * i * 0.2, -3 + math.abs(i) * 0.7), CREME)
	end
	return m
end

------------------------------------------------------------------ PRAIA INICIAL

function criar.ilhaInicial()
	local m = novo("PraiaInicial")
	local AREIA = Enum.Material.Sand
	peca(m, "bola", V(150, 1.2, 128), V(0, -7.7, 14), "espuma")
	peca(m, "bola", V(132, 15, 112), V(0, -7.6, 14), "areia", AREIA)
	-- deque redondo com um sol desenhado
	peca(m, "cilindro", V(34, 1, 34), V(0, -0.55, 4), "madeira", PAU)
	peca(m, "cilindro", V(31, 1, 31), V(0, -0.5, 4), "linha", Enum.Material.WoodPlanks)
	for i = 0, 11 do
		peca(m, "bloco", V(1.6, 1, 4.4), CF(0, -0.47, 4) * ANG(0, i * PI / 6, 0) * CF(0, 0, 10.5), "faixa1")
	end
	peca(m, "cilindro", V(14, 1, 14), V(0, -0.45, 4), "faixa2")

	-- placar do ranking entre duas pranchas gigantes
	for lado = -1, 1, 2 do
		pranchao(m, CF(lado * 18, 14, 26.6) * ANG(0, 0, lado * 0.05), 5.6, if lado < 0 then CORAL else TURQUESA, CREME)
		peca(m, "bola", V(12, 6, 10), V(lado * 18, -0.5, 26), "areia2", AREIA)
		-- tochas
		peca(m, "cilindro", V(0.8, 9, 0.8), V(lado * 15.5, 4, 12), "madeira", PAU)
		peca(m, "bola", V(2, 3, 2), V(lado * 15.5, 9.4, 12), "luz", NEON)
	end
	peca(m, "bloco", V(29.6, 18.6, 1), V(0, 14.5, 27.2), MADEIRA, Enum.Material.WoodPlanks)
	local placa = peca(m, "bloco", V(27.6, 16.6, 0.6), V(0, 14.5, 26.6), rgb(16, 58, 96))
	placa.Name = "Placa"
	for lado = -1, 1, 2 do
		peca(m, "cilindro", V(1.3, 7, 1.3), V(lado * 11, 2.5, 27.2), "madeira", PAU)
	end

	palmeira(m, -30, 10, 30, 1)
	palmeira(m, 31, 14, 27, -1.1)
	palmeira(m, -36, 28, 22, -0.6)
	palmeira(m, 38, 34, 24, 0.7)
	palmeira(m, -20, 46, 26, 0.8)
	palmeira(m, 20, 48, 22, -0.8)

	-- barraca de sucos
	peca(m, "bloco", V(9, 3.6, 4), V(-27, 1.8, -4), "faixa3", Enum.Material.WoodPlanks)
	peca(m, "bloco", V(10, 0.5, 5), V(-27, 3.8, -4), CREME, PAU)
	for i = -3, 3 do
		peca(m, "bloco", V(1.6, 0.35, 7), CF(-27 + i * 1.6, 9, -4) * ANG(0.2, 0, 0), if i % 2 == 0 then CORAL else CREME, TECIDO)
	end
	for lado = -1, 1, 2 do
		peca(m, "cilindro", V(0.5, 9, 0.5), V(-27 + lado * 5, 4.5, -4), "madeira", PAU)
		peca(m, "bola", V(1.5, 1.5, 1.5), V(-27 + lado * 2.6, 4.8, -4), if lado < 0 then AMARELO else rgb(255, 140, 50))
	end
	-- guarda-sol e toalhas
	local sol = criar.guardaSol()
	for _, p in ipairs(sol:GetChildren()) do
		p.CFrame = CF(26, 0, -3) * p.CFrame
		p.Parent = m
	end
	sol:Destroy()
	peca(m, "bloco", V(4, 0.2, 8), CF(27, 0.1, -12) * ANG(0, 0.4, 0), TURQUESA, TECIDO)
	peca(m, "bloco", V(4.05, 0.22, 1.4), CF(27, 0.1, -12) * ANG(0, 0.4, 0), CREME, TECIDO)
	return m
end

return Modelos
