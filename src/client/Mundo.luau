--[[
	Mundo: coloca e recicla tudo o que aparece na corrida (ponte, obstáculos, estrelas,
	cenário) e pinta o céu de cada zona.

	Os modelos que ficam para trás voltam para um "estoque" e são usados de novo,
	assim o celular não precisa criar peças o tempo todo.

	Medidas: r = distância ao longo da pista (studs). A pista segue para -Z.
	De tempos em tempos tudo volta para perto do zero (senão a imagem treme muito longe).
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Modelos = require(script.Parent.Modelos)

local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles

local VISTA = 540 -- até onde se enxerga
local TRECHO = Modelos.TRECHO
local VOLTAR = 2000 -- a cada tantos studs traz tudo para perto do zero

local Mundo = {}
Mundo.__index = Mundo

function Mundo.novo()
	local self = setmetatable({}, Mundo)
	self.pasta = Instance.new("Folder")
	self.pasta.Name = "Mundo"
	self.pasta.Parent = workspace
	self.estoque = {}
	self.itens = {}
	self.fileiras = {}
	self.estrelas = {}
	self.poderes = {}
	self.base = 0
	self.desloc = 0
	self.zona = 0
	self.tweens = {}
	self.giro = 0
	self:criarCeu()
	return self
end

------------------------------------------------------------------ céu e luz

local function filho(pai, classe)
	local item = pai:FindFirstChildOfClass(classe)
	if not item then
		item = Instance.new(classe)
		item.Parent = pai
	end
	return item
end

local NIVEL_MAR = -8
local TERRENO = workspace:FindFirstChildOfClass("Terrain")

function Mundo:criarCeu()
	self.ar = filho(Lighting, "Atmosphere")
	self.ar.Glare = 0.2
	self.cor = filho(Lighting, "ColorCorrectionEffect")
	self.cor.Saturation = 0.16
	self.cor.Contrast = 0.08
	local brilho = filho(Lighting, "BloomEffect")
	brilho.Intensity = 0.5
	brilho.Size = 24
	brilho.Threshold = 1.3
	-- o sol do jogo é o nosso, grande e desenhado (criarSol)
	local ceu = filho(Lighting, "Sky")
	ceu.StarCount = 4000
	ceu.SunAngularSize = 0
	ceu.MoonAngularSize = 0
	Lighting.GlobalShadows = false
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.5
	if TERRENO then
		self.nuvens = filho(TERRENO, "Clouds")
		self.nuvens.Cover = 0.5
		self.nuvens.Density = 0.35
	end
	self:criarMar()
	self:criarSol()
end

-- Água de verdade perto da pista e um plano da mesma cor embaixo, que vai até o horizonte
function Mundo:criarMar()
	self.fundo = Modelos.peca(self.pasta, "bloco", V(2048, 1, 2048), CF(0, NIVEL_MAR - 1.5, 0), Color3.new(0, 0.5, 0.6))
	self.fundo.Name = "Mar"
	self.fundo.Reflectance = 0.12
	if not TERRENO then
		return
	end
	TERRENO.WaterWaveSize = 0.14
	TERRENO.WaterWaveSpeed = 12
	TERRENO.WaterReflectance = 0.6
	TERRENO.WaterTransparency = 0.35
	-- se não der para criar água, o plano continua servindo de mar
	local ok, erro = pcall(function()
		for i = 0, 6 do
			TERRENO:FillBlock(CF(0, NIVEL_MAR - 4, 256 - i * 512), V(1024, 8, 512), Enum.Material.Water)
		end
	end)
	if not ok then
		warn("[Mundo] Mar sem ondas:", erro)
	end
end

-- Sol gigante no horizonte, com listras: a marca do Surf Run
function Mundo:criarSol()
	self.solPecas = {}
	self.solLugares = {}
	local R = 80 -- perto o bastante para aparecer também em aparelho fraco
	for i = 0, 25 do
		-- fatias de um círculo; perto do mar elas ficam finas e separadas
		local y = if i < 5 then 4 + i * 12.8 else 68 + (i - 5) * 4
		local dy = y + (if i < 5 then 5 else 2) - R * 0.9
		local largura = 2 * math.sqrt(math.max(R * R - dy * dy, 30))
		local altura = if i < 5 then 5.4 + i * 1.5 else 4.1
		local p = Modelos.peca(self.pasta, "bloco", V(largura, altura, 2), CF(), Color3.new(1, 1, 1), Enum.Material.Neon)
		p.Name = "Sol"
		table.insert(self.solPecas, p)
		table.insert(self.solLugares, V(0, y + altura / 2, 0))
	end
end

function Mundo:mudarZona(indice, naHora)
	if self.zona == indice then
		return
	end
	self.zona = indice
	-- para as mudanças de cor que ainda estavam acontecendo
	for _, tween in ipairs(self.tweens) do
		tween:Cancel()
	end
	table.clear(self.tweens)
	local function mudar(alvo, info, props)
		local tween = TweenService:Create(alvo, info, props)
		table.insert(self.tweens, tween)
		tween:Play()
	end
	local z = Config.ZONAS[indice]
	local info = TweenInfo.new(2.5)
	for _, p in ipairs(self.solPecas) do
		if naHora then
			p.Color = z.cores.sol
		else
			mudar(p, info, { Color = z.cores.sol })
		end
	end
	if naHora then
		self.fundo.Color = z.cores.mar
		if TERRENO then
			TERRENO.WaterColor = z.cores.mar
		end
	else
		mudar(self.fundo, info, { Color = z.cores.mar })
		if TERRENO then
			mudar(TERRENO, info, { WaterColor = z.cores.mar })
		end
	end
	local luz = { Ambient = z.ambiente, OutdoorAmbient = z.ambiente, Brightness = z.brilho }
	local ar = { Density = z.densidade, Haze = z.nevoa, Color = z.ar, Decay = z.poente }
	if naHora then
		Lighting.ClockTime = z.hora
		for k, v in pairs(luz) do
			Lighting[k] = v
		end
		for k, v in pairs(ar) do
			self.ar[k] = v
		end
		self.cor.TintColor = z.tom
		self.cor.Brightness = 0
		if self.nuvens then
			self.nuvens.Color = z.cores.nuvem
		end
		return
	end
	mudar(Lighting, info, luz)
	mudar(self.ar, info, ar)
	if self.nuvens then
		mudar(self.nuvens, info, { Color = z.cores.nuvem })
	end
	-- um clarão suave esconde a troca de horário do céu
	mudar(self.cor, TweenInfo.new(0.5), { Brightness = 0.28 })
	task.delay(0.5, function()
		if self.zona == indice then
			Lighting.ClockTime = z.hora
			mudar(self.cor, TweenInfo.new(1.2), { Brightness = 0, TintColor = z.tom })
		end
	end)
end

function Mundo:zonaEm(r)
	local studs = Config.METROS_POR_ZONA * Config.STUDS_POR_METRO
	return math.floor(math.max(r - self.desloc, 0) / studs) % #Config.ZONAS + 1
end

------------------------------------------------------------------ estoque

function Mundo:z(r)
	return -(r - self.base)
end

local function pintar(item, zona)
	if item.zona == zona then
		return
	end
	item.zona = zona
	local cores = Config.ZONAS[zona].cores
	for _, par in ipairs(item.pintaveis) do
		par[1].Color = cores[par[2]]
	end
end

function Mundo:pegar(tipo, zona)
	local lista = self.estoque[tipo]
	local item = nil
	if lista and #lista > 0 then
		item = table.remove(lista)
	else
		local modelo = Modelos.criar[tipo]()
		item = { tipo = tipo, modelo = modelo, pintaveis = {}, giram = {}, pecas = {}, posicoes = {}, zona = 0 }
		for _, p in ipairs(modelo:GetDescendants()) do
			if p:IsA("BasePart") then
				table.insert(item.pecas, p)
				table.insert(item.posicoes, p.CFrame)
				if string.sub(p.Name, 1, 1) == "@" then
					table.insert(item.pintaveis, { p, string.sub(p.Name, 2) })
				elseif p.Name == "Gira" then
					table.insert(item.giram, { p, p.CFrame })
				end
			end
		end
	end
	pintar(item, zona)
	return item
end

function Mundo:guardar(item)
	item.modelo.Parent = nil
	local lista = self.estoque[item.tipo]
	if not lista then
		lista = {}
		self.estoque[item.tipo] = lista
	end
	table.insert(lista, item)
end

function Mundo:posicionar(item)
	item.modelo:PivotTo(CF(item.x, item.y, self:z(item.r)) * item.rot)
end

-- folga = tamanho do modelo para a frente (só some quando passou inteiro)
function Mundo:colocar(tipo, r, x, y, rot, folga)
	local item = self:pegar(tipo, self:zonaEm(r))
	item.r, item.x, item.y, item.rot, item.folga = r, x, y, rot or CF(), folga or 0
	self:posicionar(item)
	item.modelo.Parent = self.pasta
	table.insert(self.itens, item)
	return item
end

------------------------------------------------------------------ começo de corrida

function Mundo:reiniciar()
	for _, item in ipairs(self.itens) do
		self:guardar(item)
	end
	for _, estrela in ipairs(self.estrelas) do
		self:guardar(estrela.item)
	end
	for _, poder in ipairs(self.poderes) do
		self:guardar(poder.item)
	end
	table.clear(self.itens)
	table.clear(self.estrelas)
	table.clear(self.poderes)
	table.clear(self.fileiras)
	self.base = 0
	self.desloc = 0
	self.proximoTrecho = 10
	self.proximoCenario = 70
	self.proximaOnda = -60
	self.proximoPortal = nil
	self.lado = 1
	self:mudarZona(1, true)
	self.ilha = self:colocar("ilhaInicial", 0, 0, 0, CF(), 90)
	self:atualizar(0, 0, true)
end

function Mundo:placa()
	return self.ilha.modelo:FindFirstChild("Placa")
end

local CENARIO = { "ilhaPalmeiras", "veleiro", "bangalo", "golfinho", "pedraArco", "ilhaPalmeiras", "farol", "golfinho" }

-- O servidor liberou a pista: a contagem dos metros começa em r
function Mundo:comecarContagem(r)
	self.desloc = r
	self.proximoPortal = r + Config.METROS_POR_ZONA * Config.STUDS_POR_METRO
end

function Mundo:atualizar(r, dt, tudo)
	-- volta tudo para perto do zero
	if r - self.base > VOLTAR then
		self.base += VOLTAR
		for _, item in ipairs(self.itens) do
			self:posicionar(item)
		end
		for _, poder in ipairs(self.poderes) do
			poder.pos += V(0, 0, VOLTAR)
		end
		for _, estrela in ipairs(self.estrelas) do
			estrela.pos += V(0, 0, VOLTAR)
			self:moverEstrela(estrela)
		end
	end

	-- novas partes lá na frente (no máximo uma de cada por quadro, para não travar)
	while self.proximoTrecho < r + VISTA do
		local chao = Config.ZONAS[self:zonaEm(self.proximoTrecho)].chao
		self:colocar(chao, self.proximoTrecho, 0, 0, CF(), TRECHO)
		self.proximoTrecho += TRECHO
		if not tudo then
			break
		end
	end
	while self.proximoCenario < r + VISTA do
		local tipo = CENARIO[math.random(1, #CENARIO)]
		local x = self.lado * math.random(58, 120)
		self:colocar(tipo, self.proximoCenario, x, 0, ANG(0, -self.lado * math.random() * 0.6, 0), 25)
		self.lado = -self.lado
		self.proximoCenario += math.random(34, 52)
		if not tudo then
			break
		end
	end
	while self.proximaOnda < r + VISTA do
		self:colocar("ondaMar", self.proximaOnda, math.random(-14, 14), 0, CF(), 10)
		self.proximaOnda += 80
		if not tudo then
			break
		end
	end
	-- portal de pranchas na entrada de cada praia nova
	if self.proximoPortal and self.proximoPortal < r + VISTA then
		self:colocar("portal", self.proximoPortal, 0, 0, CF(), 5)
		self.proximoPortal += Config.METROS_POR_ZONA * Config.STUDS_POR_METRO
	end

	-- o que ficou para trás volta para o estoque
	for i = #self.itens, 1, -1 do
		local item = self.itens[i]
		if item.r + item.folga < r - 45 then
			self:guardar(item)
			self.itens[i] = self.itens[#self.itens]
			self.itens[#self.itens] = nil
		end
	end
	while self.fileiras[1] and self.fileiras[1].r < r - 20 do
		table.remove(self.fileiras, 1)
	end

	self.giro += dt
	-- o mar e o sol acompanham o corredor
	local z = self:z(r)
	self.fundo.CFrame = CF(0, NIVEL_MAR - 1.5, z - 700)
	for i, p in ipairs(self.solPecas) do
		p.CFrame = CF(self.solLugares[i] + V(0, NIVEL_MAR, z - 560))
	end
	-- golfinhos pulam, veleiros balançam e as ondas vão e vêm
	for _, item in ipairs(self.itens) do
		if item.r - r < 330 then
			local t = self.giro + item.r
			local cf = nil
			if item.tipo == "golfinho" then
				local a = t * 1.5 % (math.pi * 2)
				cf = CF(item.x * 0.6, NIVEL_MAR - 5 + math.sin(a) * 15, self:z(item.r) + math.cos(a) * 16) * ANG(math.cos(a) * 1.1, 0, 0)
			elseif item.tipo == "veleiro" then
				cf = CF(item.x, math.sin(t) * 0.5, self:z(item.r)) * item.rot * ANG(0, 0, math.sin(t * 0.8) * 0.05)
			elseif item.tipo == "ondaMar" then
				cf = CF(item.x + math.sin(t * 0.5) * 6, math.sin(t * 0.9) * 0.35, self:z(item.r) + (t * 5) % 40)
			end
			if cf then
				item.modelo:PivotTo(cf)
			end
		end
	end
	-- luz do farol girando
	for _, item in ipairs(self.itens) do
		if #item.giram > 0 and item.r - r < 260 then
			local centro = CF(item.x, item.y, self:z(item.r)) * item.rot
			for _, par in ipairs(item.giram) do
				par[1].CFrame = centro * ANG(0, self.giro * 0.8, 0) * par[2]
			end
		end
	end
end

------------------------------------------------------------------ fileiras (vindas da Pista)

local function xDaFaixa(faixa)
	return (faixa - 2) * Config.CORRIDA.larguraFaixa
end
Mundo.xDaFaixa = xDaFaixa

function Mundo:moverEstrela(estrela)
	local item = estrela.item
	local cf = CF(estrela.pos) * ANG(0, self.giro * 3 + estrela.fase, 0)
	for i, p in ipairs(item.pecas) do
		p.CFrame = cf * item.posicoes[i]
	end
end

function Mundo:fileira(dados)
	local r = dados.d + self.desloc
	local fileira = { r = r, celulas = dados.celulas, itens = {}, mola = dados.mola, dica = dados.dica }
	for faixa = 1, 3 do
		if dados.variantes[faixa] ~= "" then
			fileira.itens[faixa] = self:colocar(dados.variantes[faixa], r, xDaFaixa(faixa), 0)
		end
	end
	if dados.mola then
		self:colocar("mola", r, xDaFaixa(dados.mola), 0)
	end
	for _, e in ipairs(dados.estrelas) do
		local re = e.d + self.desloc
		local estrela = { item = self:pegar("estrela", 1), r = re, pos = V(xDaFaixa(e.faixa), e.y, self:z(re)), fase = re * 0.06, puxada = false }
		self:moverEstrela(estrela)
		estrela.item.modelo.Parent = self.pasta
		table.insert(self.estrelas, estrela)
	end
	if dados.poder then
		local rp = dados.poder.d + self.desloc
		local poder = { item = self:pegar(dados.poder.tipo, 1), tipo = dados.poder.tipo, r = rp, pos = V(xDaFaixa(dados.poder.faixa), dados.poder.y, self:z(rp)) }
		poder.item.modelo:PivotTo(CF(poder.pos))
		poder.item.modelo.Parent = self.pasta
		table.insert(self.poderes, poder)
	end
	table.insert(self.fileiras, fileira)
end

-- Tira o obstáculo da pista (bolha ou vida extra usada)
function Mundo:quebrar(fileira, faixa)
	local item = fileira.itens[faixa]
	fileira.celulas[faixa] = ""
	fileira.itens[faixa] = nil
	if item then
		for i, outro in ipairs(self.itens) do
			if outro == item then
				table.remove(self.itens, i)
				break
			end
		end
		self:guardar(item)
	end
end

-- Move e recolhe estrelas e poderes. Devolve quantas estrelas e quais poderes foram pegos.
function Mundo:recolher(r, centro, dt, ima)
	local pegas = 0
	local pegou = {}
	for i = #self.estrelas, 1, -1 do
		local e = self.estrelas[i]
		local falta = e.r - r
		local tirar = falta < -25
		if falta < 45 and ima and falta > -4 then
			e.puxada = true
		end
		if e.puxada then
			e.pos = e.pos:Lerp(centro, 1 - math.exp(-14 * dt))
		end
		if falta < 6 or e.puxada then
			local dif = e.pos - centro
			if math.abs(dif.X) < 3.2 and math.abs(dif.Y) < 4.2 and math.abs(dif.Z) < 3.2 then
				pegas += 1
				tirar = true
			end
		end
		if tirar then
			self:guardar(e.item)
			self.estrelas[i] = self.estrelas[#self.estrelas]
			self.estrelas[#self.estrelas] = nil
		elseif falta < 230 or e.puxada then
			self:moverEstrela(e)
		end
	end
	for i = #self.poderes, 1, -1 do
		local p = self.poderes[i]
		local dif = p.pos - centro
		if math.abs(dif.X) < 3.6 and math.abs(dif.Y) < 5 and math.abs(dif.Z) < 3.5 then
			table.insert(pegou, p.tipo)
			self:guardar(p.item)
			table.remove(self.poderes, i)
		elseif p.r - r < -25 then
			self:guardar(p.item)
			table.remove(self.poderes, i)
		else
			p.item.modelo:PivotTo(CF(p.pos + V(0, math.sin(self.giro * 3) * 0.4, 0)) * ANG(0, self.giro * 2, 0))
		end
	end
	return pegas, pegou
end

return Mundo
