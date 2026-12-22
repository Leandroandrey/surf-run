--[[
	Interface: placar, loja, ranking, resultado e botões.

	Cada modo mostra só o que precisa, para nada ficar em cima de nada:
	  "ilha"    -> botão CORRER, Loja e Ranking
	  "corrida" -> placar em cima; o resto da tela fica livre para o dedo
	  "pausa"   -> continuar ou voltar para a praia
	  "fim"     -> resultado e CORRER DE NOVO
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Regras = require(ReplicatedStorage.Shared.Regras)
local Tela = require(ReplicatedStorage.Shared.Tela)
local Modelos = require(script.Parent.Modelos)

local jogador = Players.LocalPlayer
local rgb = Color3.fromRGB
local FONTE = Enum.Font.FredokaOne

local COR = {
	branco = rgb(255, 255, 255),
	texto = rgb(20, 62, 98),
	suave = rgb(96, 128, 150),
	fundo = rgb(255, 249, 236),
	cartao = rgb(255, 234, 200),
	verde = rgb(20, 184, 166),
	azul = rgb(40, 128, 190),
	rosa = rgb(255, 98, 88),
	amarelo = rgb(255, 180, 40),
	cinza = rgb(160, 172, 180),
	escuro = rgb(12, 44, 76),
}

local Interface = {}
Interface.__index = Interface

------------------------------------------------------------------ peças básicas

local function criar(classe, props, pai)
	local item = Instance.new(classe)
	for nome, valor in pairs(props) do
		item[nome] = valor
	end
	item.Parent = pai
	return item
end

local function canto(pai, raio)
	return criar("UICorner", { CornerRadius = UDim.new(0, raio) }, pai)
end

local function contorno(pai, cor, grossura, transparencia)
	return criar("UIStroke", { Color = cor, Thickness = grossura, Transparency = transparencia or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pai)
end

local function quadro(pai, props)
	props.BorderSizePixel = 0
	props.BackgroundColor3 = props.BackgroundColor3 or COR.fundo
	return criar("Frame", props, pai)
end

local function texto(pai, props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or FONTE
	props.TextColor3 = props.TextColor3 or COR.texto
	props.TextSize = props.TextSize or 22
	return criar("TextLabel", props, pai)
end

-- texto claro com borda escura, para ler em cima do cenário
local function textoSolto(pai, props)
	props.TextColor3 = props.TextColor3 or COR.branco
	local t = texto(pai, props)
	criar("UIStroke", { Color = COR.escuro, Thickness = 2.5, Transparency = 0.15 }, t)
	return t
end

local function botao(pai, props, cor, aoTocar)
	props.BackgroundColor3 = cor
	props.BorderSizePixel = 0
	props.AutoButtonColor = true
	props.Font = FONTE
	props.TextColor3 = COR.branco
	props.TextSize = props.TextSize or 24
	local b = criar("TextButton", props, pai)
	canto(b, 18)
	contorno(b, COR.branco, 3)
	criar("UIGradient", { Rotation = 90, Color = ColorSequence.new(COR.branco, rgb(228, 214, 214)) }, b)
	b.Activated:Connect(aoTocar)
	return b
end

------------------------------------------------------------------ montagem

function Interface.novo(acoes)
	local self = setmetatable({}, Interface)
	self.acoes = acoes
	self.modoAtual = ""
	self.perfil = nil
	self.lista = {}
	self.aba = "melhorias"

	self.gui = criar("ScreenGui", {
		Name = "Corrida", ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, jogador:WaitForChild("PlayerGui"))

	self:montarPlacar()
	self:montarIlha()
	self:montarPausa()
	self:montarFim()
	self:montarLoja()
	self:montarRanking()
	self:montarAvisos()
	self:montarAbertura()
	return self
end

local function pilula(pai, props)
	props.BackgroundColor3 = COR.escuro
	props.BackgroundTransparency = 0.3
	local q = quadro(pai, props)
	canto(q, 20)
	return q
end

-- Logotipo: letras em plaquinhas tortas, cada uma num balanço, com ondinhas embaixo
local function logo(pai, onde, escala)
	local q = quadro(pai, { AnchorPoint = Vector2.new(0.5, 0.5), Position = onde, Size = UDim2.fromOffset(600, 120), BackgroundTransparency = 1 })
	criar("UIScale", { Scale = escala }, q)
	local sol = quadro(q, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(300, 56), Size = UDim2.fromOffset(132, 132), BackgroundColor3 = COR.amarelo })
	canto(sol, 66)
	local cores = { COR.rosa, COR.amarelo, COR.verde, COR.azul }
	local letras = { "S", "U", "R", "F", "", "R", "U", "N" }
	for i, letra in ipairs(letras) do
		if letra ~= "" then
			local placa = quadro(q, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(300 + (i - 4.5) * 70, 58 + (if i % 2 == 0 then 8 else -6)), Size = UDim2.fromOffset(66, 86), BackgroundColor3 = cores[(i - 1) % 4 + 1], Rotation = if i % 2 == 0 then 6 else -7 })
			canto(placa, 22)
			contorno(placa, COR.fundo, 5)
			texto(placa, { Size = UDim2.fromScale(1, 1), Text = letra, TextColor3 = COR.fundo, TextSize = 74 })
		end
	end
	for i = 0, 15 do
		local gota = quadro(q, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(38 + i * 35, 112 + (if i % 2 == 0 then 4 else -2)), Size = UDim2.fromOffset(38, 16), BackgroundColor3 = COR.fundo })
		canto(gota, 8)
	end
	return q
end

function Interface:montarPlacar()
	local tela = quadro(self.gui, { Name = "Placar", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	self.placar = tela

	-- esquerda: estrelinhas, vidas e poderes
	local esquerda = quadro(tela, { Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(150, 230), BackgroundTransparency = 1 })
	Tela.escalar(esquerda)
	local p1 = pilula(esquerda, { Size = UDim2.fromOffset(140, 44) })
	self.txtEstrelas = texto(p1, { Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(12, 0), Text = "⭐ 0", TextColor3 = COR.branco, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Left })
	self.pilulaVidas = pilula(esquerda, { Position = UDim2.fromOffset(0, 50), Size = UDim2.fromOffset(120, 38) })
	self.txtVidas = texto(self.pilulaVidas, { Size = UDim2.fromScale(1, 1), Text = "", TextSize = 22 })
	self.barras = {}
	for i, tipo in ipairs(Config.ORDEM_PODERES) do
		local info = Config.PODERES[tipo]
		local barra = pilula(esquerda, { Position = UDim2.fromOffset(0, 94 + (i - 1) * 42), Size = UDim2.fromOffset(140, 36), Visible = false })
		texto(barra, { Size = UDim2.fromOffset(38, 36), Text = info.icone, TextSize = 22 })
		local trilho = quadro(barra, { Position = UDim2.fromOffset(40, 12), Size = UDim2.fromOffset(88, 12), BackgroundColor3 = COR.branco, BackgroundTransparency = 0.7 })
		canto(trilho, 6)
		local cheio = quadro(trilho, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = COR.amarelo })
		canto(cheio, 6)
		self.barras[tipo] = { quadro = barra, cheio = cheio }
	end

	-- centro: distância e quem é o próximo do ranking
	local centro = quadro(tela, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(240, 92), BackgroundTransparency = 1 })
	Tela.escalar(centro)
	self.txtDistancia = textoSolto(centro, { Size = UDim2.new(1, 0, 0, 52), Text = "0 m", TextSize = 48 })
	self.txtRival = textoSolto(centro, { Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 0, 26), Text = "", TextSize = 18 })

	-- direita: pausa e som
	local direita = quadro(tela, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(136, 64), BackgroundTransparency = 1 })
	Tela.escalar(direita)
	self.botaoSom = botao(direita, { Size = UDim2.fromOffset(64, 60), Text = "🔊", TextSize = 28 }, COR.azul, function()
		self.botaoSom.Text = if self.acoes.som() then "🔊" else "🔇"
	end)
	botao(direita, { Position = UDim2.fromOffset(72, 0), Size = UDim2.fromOffset(64, 60), Text = "II", TextSize = 28 }, COR.azul, self.acoes.pausar)
end

function Interface:montarIlha()
	local tela = quadro(self.gui, { Name = "Ilha", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	self.ilha = tela
	local fila = quadro(tela, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(640, 88), BackgroundTransparency = 1 })
	Tela.caber(fila, 640, 88, 1)
	botao(fila, { Position = UDim2.fromOffset(4, 10), Size = UDim2.fromOffset(150, 72), Text = "🛒 Loja", TextSize = 26 }, COR.rosa, function()
		self:abrir("loja")
	end)
	botao(fila, { Position = UDim2.fromOffset(170, 0), Size = UDim2.fromOffset(300, 86), Text = "▶ CORRER", TextSize = 42 }, COR.verde, self.acoes.correr)
	botao(fila, { Position = UDim2.fromOffset(486, 10), Size = UDim2.fromOffset(150, 72), Text = "🏆 Ranking", TextSize = 26 }, COR.azul, function()
		self:abrir("ranking")
	end)

	local topo = pilula(tela, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(170, 80) })
	Tela.escalar(topo)
	self.txtIlhaEstrelas = texto(topo, { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 34), TextColor3 = COR.branco, Text = "⭐ 0", TextSize = 26 })
	self.txtIlhaRecorde = texto(topo, { Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 28), TextColor3 = COR.branco, Text = "Recorde: 0 m", TextSize = 19 })
end

-- fundo escurinho que cobre a tela toda
local function cortina(gui, nome, camada)
	return criar("TextButton", {
		Name = nome, Text = "", AutoButtonColor = false, BorderSizePixel = 0, Visible = false, ZIndex = camada,
		Position = UDim2.fromOffset(-200, -200), Size = UDim2.new(1, 400, 1, 400),
		BackgroundColor3 = COR.escuro, BackgroundTransparency = 0.5,
	}, gui)
end

local function cartao(pai, largura, altura)
	local c = quadro(pai, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(largura, altura) })
	canto(c, 26)
	contorno(c, COR.branco, 4)
	return c
end

function Interface:montarPausa()
	self.pausa = cortina(self.gui, "Pausa", 2)
	local c = cartao(self.pausa, 340, 270)
	Tela.caber(c, 340, 270, 1)
	texto(c, { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 46), Text = "Pausa", TextSize = 38 })
	botao(c, { Position = UDim2.fromOffset(30, 78), Size = UDim2.fromOffset(280, 78), Text = "▶ Continuar", TextSize = 32 }, COR.verde, self.acoes.pausar)
	botao(c, { Position = UDim2.fromOffset(30, 176), Size = UDim2.fromOffset(280, 64), Text = "Terminar corrida", TextSize = 24 }, COR.cinza, self.acoes.desistir)
end

function Interface:montarFim()
	self.fim = cortina(self.gui, "Fim", 2)
	self.fim.BackgroundTransparency = 0.7
	local c = cartao(self.fim, 440, 396)
	Tela.caber(c, 448, 404, 1)
	self.txtFimTitulo = texto(c, { Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 36), Text = "", TextSize = 28 })
	self.txtFimDistancia = texto(c, { Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 0, 70), Text = "", TextSize = 64 })
	self.txtFimRecorde = texto(c, { Position = UDim2.fromOffset(0, 126), Size = UDim2.new(1, 0, 0, 28), Text = "", TextSize = 21, TextColor3 = COR.suave })
	local faixa = quadro(c, { Position = UDim2.fromOffset(24, 164), Size = UDim2.new(1, -48, 0, 46), BackgroundColor3 = COR.cartao })
	canto(faixa, 16)
	self.txtFimEstrelas = texto(faixa, { Size = UDim2.fromScale(1, 1), Text = "", TextSize = 23 })
	botao(c, { Position = UDim2.fromOffset(24, 226), Size = UDim2.new(1, -48, 0, 84), Text = "▶ CORRER DE NOVO", TextSize = 34 }, COR.verde, self.acoes.correr)
	botao(c, { Position = UDim2.fromOffset(24, 324), Size = UDim2.fromOffset(122, 54), Text = "🛒 Loja", TextSize = 21 }, COR.rosa, function()
		self:abrir("loja")
	end)
	botao(c, { Position = UDim2.fromOffset(159, 324), Size = UDim2.fromOffset(122, 54), Text = "🏆 Ranking", TextSize = 20 }, COR.azul, function()
		self:abrir("ranking")
	end)
	botao(c, { Position = UDim2.fromOffset(294, 324), Size = UDim2.fromOffset(122, 54), Text = "🏖️ Praia", TextSize = 21 }, COR.amarelo, self.acoes.ilha)
end

-- Janela com título, X e lista que rola. Fica em pé quando a tela está em pé.
function Interface:janela(nome, titulo, topoLista)
	local fundo = cortina(self.gui, nome, 5)
	local c = cartao(fundo, 640, 430)
	local escala = criar("UIScale", {}, c)
	Tela.observar(function(t)
		local largura, altura = 640, 430
		if t.Y > t.X then
			largura, altura = 440, 660
		end
		c.Size = UDim2.fromOffset(largura, altura)
		escala.Scale = math.clamp(math.min((t.X - 16) / largura, (t.Y - 12) / altura), 0.3, 1.15)
	end)
	texto(c, { Position = UDim2.fromOffset(24, 12), Size = UDim2.new(1, -240, 0, 44), Text = titulo, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Left })
	botao(c, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(54, 50), Text = "X", TextSize = 26 }, COR.rosa, function()
		self:fecharJanelas()
	end)
	local lista = criar("ScrollingFrame", {
		Position = UDim2.fromOffset(16, topoLista), Size = UDim2.new(1, -32, 1, -topoLista - 16), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 8, ScrollBarImageColor3 = COR.suave, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, c)
	criar("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, lista)
	criar("UIPadding", { PaddingRight = UDim.new(0, 14), PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8) }, lista)
	return fundo, c, lista
end

function Interface:montarLoja()
	local fundo, c, lista = self:janela("Loja", "Loja", 126)
	self.loja, self.listaLoja = fundo, lista
	self.txtLojaEstrelas = texto(c, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -78, 0, 14), Size = UDim2.fromOffset(150, 42), Text = "⭐ 0", TextSize = 25, TextXAlignment = Enum.TextXAlignment.Right })
	self.abaMelhorias = botao(c, { Position = UDim2.fromOffset(20, 66), Size = UDim2.new(0.5, -28, 0, 50), Text = "Melhorias", TextSize = 22 }, COR.verde, function()
		self.aba = "melhorias"
		self:desenharLoja()
	end)
	self.abaPranchas = botao(c, { Position = UDim2.new(0.5, 8, 0, 66), Size = UDim2.new(0.5, -28, 0, 50), Text = "Pranchas", TextSize = 22 }, COR.cinza, function()
		self.aba = "pranchas"
		self:desenharLoja()
	end)
end

function Interface:montarRanking()
	local fundo, _, lista = self:janela("Ranking", "🏆 Ranking mundial", 70)
	self.ranking, self.listaRanking = fundo, lista
end

-- Tela de entrada: só aparece enquanto o avatar está chegando
function Interface:montarAbertura()
	self.abertura = quadro(self.gui, { Name = "Abertura", Position = UDim2.fromOffset(-200, -200), Size = UDim2.new(1, 400, 1, 400), BackgroundColor3 = COR.branco, ZIndex = 20 })
	criar("UIGradient", { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(255, 150, 120)), ColorSequenceKeypoint.new(0.55, rgb(255, 214, 140)),
		ColorSequenceKeypoint.new(0.56, rgb(28, 170, 180)), ColorSequenceKeypoint.new(1, rgb(16, 90, 140)),
	}) }, self.abertura)
	local meio = quadro(self.abertura, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(640, 220), BackgroundTransparency = 1 })
	Tela.caber(meio, 660, 240, 1.2)
	logo(meio, UDim2.fromScale(0.5, 0.4), 1)
	texto(meio, { Position = UDim2.fromScale(0, 0.8), Size = UDim2.new(1, 0, 0, 40), Text = "Preparando a prancha...", TextColor3 = COR.branco, TextSize = 26 })
end

function Interface:fecharAbertura()
	local tela = self.abertura
	if not tela then
		return
	end
	self.abertura = nil
	TweenService:Create(tela, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0, -200, -1.4, -400) }):Play()
	task.delay(0.6, function()
		tela:Destroy()
	end)
end

function Interface:montarAvisos()
	-- nome da zona nova
	self.txtZona = textoSolto(self.gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.25), Size = UDim2.fromOffset(600, 60), Text = "", TextSize = 40, Visible = false })
	Tela.caber(self.txtZona, 1150, 60, 1)
	-- dicas de como jogar
	self.txtDica = textoSolto(self.gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.91), Size = UDim2.fromOffset(620, 60), Text = "", TextSize = 36, TextColor3 = rgb(255, 240, 140), Visible = false })
	Tela.caber(self.txtDica, 620, 60, 1)
	-- recadinhos (compra feita, sem conexão...)
	self.aviso = pilula(self.gui, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -112), Size = UDim2.fromOffset(500, 46), Visible = false, ZIndex = 9 })
	self.aviso.BackgroundTransparency = 0.1
	self.txtAviso = texto(self.aviso, { Size = UDim2.fromScale(1, 1), Text = "", TextColor3 = COR.branco, TextSize = 21, ZIndex = 9 })
	Tela.caber(self.aviso, 500, 46, 1)
end

------------------------------------------------------------------ mostrar e esconder

function Interface:modo(nome)
	self.modoAtual = nome
	self.placar.Visible = nome == "corrida" or nome == "pausa"
	self.ilha.Visible = nome == "ilha"
	self.pausa.Visible = nome == "pausa"
	self.fim.Visible = nome == "fim"
	self:fecharJanelas()
	if nome ~= "corrida" then
		self.txtDica.Visible = false
		self.txtZona.Visible = false
	end
end

function Interface:abrir(qual)
	self.loja.Visible = qual == "loja"
	self.ranking.Visible = qual == "ranking"
	if qual == "loja" then
		self:desenharLoja()
	else
		self:desenharRanking()
		self.acoes.pedirRanking()
	end
end

function Interface:fecharJanelas()
	self.loja.Visible = false
	self.ranking.Visible = false
end

function Interface:janelaAberta()
	return self.loja.Visible or self.ranking.Visible
end

function Interface:avisar(mensagem)
	self.txtAviso.Text = mensagem
	-- com a loja aberta o aviso sobe, para não tapar os botões de comprar
	local aberta = self:janelaAberta()
	self.aviso.AnchorPoint = Vector2.new(0.5, if aberta then 0 else 1)
	self.aviso.Position = if aberta then UDim2.new(0.5, 0, 0, 6) else UDim2.new(0.5, 0, 1, -112)
	self.aviso.Visible = true
	self.vezAviso = (self.vezAviso or 0) + 1
	local vez = self.vezAviso
	task.delay(3, function()
		if self.vezAviso == vez then
			self.aviso.Visible = false
		end
	end)
end

function Interface:mostrarZona(zona)
	local t = self.txtZona
	t.Text = zona.icone .. " " .. zona.nome
	t.Visible = true
	t.Position = UDim2.fromScale(0.5, 0.24)
	TweenService:Create(t, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.3) }):Play()
	self.vezZona = (self.vezZona or 0) + 1
	local vez = self.vezZona
	task.delay(2.2, function()
		if self.vezZona == vez then
			t.Visible = false
		end
	end)
end

function Interface:dica(mensagem)
	if mensagem then
		self.txtDica.Text = mensagem
	end
	self.txtDica.Visible = mensagem ~= nil
end

------------------------------------------------------------------ dados

-- só mexe na tela quando o valor muda (mais leve no celular)
local function trocar(rotulo, valor)
	if rotulo.Text ~= valor then
		rotulo.Text = valor
	end
end

function Interface:atualizarPlacar(metros, estrelas, vidas, poderes)
	trocar(self.txtDistancia, Regras.numero(metros) .. " m")
	if estrelas > (self.estrelasAntes or 0) then
		-- o contador dá um pulinho
		self.txtEstrelas.TextSize = 33
		TweenService:Create(self.txtEstrelas, TweenInfo.new(0.22), { TextSize = 26 }):Play()
	end
	self.estrelasAntes = estrelas
	trocar(self.txtEstrelas, "⭐ " .. Regras.numero(estrelas))
	trocar(self.txtVidas, string.rep("❤️", vidas))
	self.pilulaVidas.Visible = vidas > 0
	for tipo, barra in pairs(self.barras) do
		local p = poderes[tipo]
		barra.quadro.Visible = p ~= nil
		if p then
			barra.cheio.Size = UDim2.fromScale(math.clamp(p.resta / p.total, 0, 1), 1)
		end
	end
	-- a pessoa do ranking que está logo à frente
	local rival = nil
	for i = #self.lista, 1, -1 do
		local item = self.lista[i]
		if item.metros > metros and item.userId ~= jogador.UserId then
			rival = item
			break
		end
	end
	if rival then
		trocar(self.txtRival, "🏆 Passe " .. rival.nome .. ": " .. Regras.numero(rival.metros) .. " m")
	elseif #self.lista > 0 and metros > 0 then
		trocar(self.txtRival, "🏆 Você está em 1º lugar!")
	else
		trocar(self.txtRival, "")
	end
end

function Interface:definirPerfil(perfil)
	self.perfil = perfil
	self.txtIlhaEstrelas.Text = "⭐ " .. Regras.numero(perfil.estrelas)
	self.txtIlhaRecorde.Text = "Recorde: " .. Regras.numero(perfil.recorde) .. " m"
	self.txtLojaEstrelas.Text = "⭐ " .. Regras.numero(perfil.estrelas)
	if self.loja.Visible then
		self:desenharLoja()
	end
end

function Interface:resultado(metros, estrelas, dados)
	self.txtFimDistancia.Text = Regras.numero(metros) .. " m"
	self.txtFimEstrelas.Text = "⭐ +" .. Regras.numero(estrelas) .. " estrelinhas"
	self.txtFimTitulo.Text = "Boa corrida!"
	self.txtFimTitulo.TextColor3 = COR.texto
	if not dados then
		self.txtFimRecorde.Text = "Conferindo o resultado..."
		return
	end
	if not dados.valida then
		self.txtFimRecorde.Text = dados.motivo or "Esta corrida não foi salva."
		self.txtFimEstrelas.Text = "⭐ +0 estrelinhas"
		return
	end
	self.txtFimDistancia.Text = Regras.numero(dados.metros) .. " m"
	self.txtFimEstrelas.Text = "⭐ +" .. Regras.numero(dados.premio) .. "   (total " .. Regras.numero(dados.perfil.estrelas) .. ")"
	if dados.novoRecorde then
		self.txtFimTitulo.Text = "🎉 NOVO RECORDE!"
		self.txtFimTitulo.TextColor3 = COR.rosa
	end
	local posicao = nil
	for i, item in ipairs(self.lista) do
		if item.userId == jogador.UserId then
			posicao = i
		end
	end
	self.txtFimRecorde.Text = "Recorde: " .. Regras.numero(dados.perfil.recorde) .. " m" .. (if posicao then "  •  " .. posicao .. "º no mundo" else "")
end

function Interface:definirRanking(lista)
	self.lista = lista
	if self.ranking.Visible then
		self:desenharRanking()
	end
	self:desenharPlaca()
end

------------------------------------------------------------------ loja

local function limpar(lista)
	for _, filho in ipairs(lista:GetChildren()) do
		if filho:IsA("GuiObject") then
			filho:Destroy()
		end
	end
end

local function linha(lista, ordem, altura)
	local q = quadro(lista, { Size = UDim2.new(1, 0, 0, altura), BackgroundColor3 = COR.cartao, LayoutOrder = ordem })
	canto(q, 18)
	return q
end

-- prancha em 3D dentro da loja
local function vitrine(pai, spec)
	local vista = criar("ViewportFrame", {
		Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(96, 104), BackgroundColor3 = rgb(255, 224, 170), BorderSizePixel = 0,
		Ambient = rgb(200, 195, 200), LightColor = COR.branco, LightDirection = Vector3.new(-1, -2, 2),
	}, pai)
	canto(vista, 16)
	local camera = criar("Camera", { FieldOfView = 40, CFrame = CFrame.lookAt(Vector3.new(1.5, 0.6, -8), Vector3.new(0, 0, 0)) }, vista)
	vista.CurrentCamera = camera
	Modelos.montarPrancha(spec, function(forma, tamanho, onde, cor, material)
		Modelos.peca(vista, forma, tamanho, CFrame.Angles(0, 0, 0.3) * onde, cor, material)
	end)
end

function Interface:desenharLoja()
	local perfil = self.perfil
	limpar(self.listaLoja)
	self.abaMelhorias.BackgroundColor3 = if self.aba == "melhorias" then COR.verde else COR.cinza
	self.abaPranchas.BackgroundColor3 = if self.aba == "pranchas" then COR.verde else COR.cinza
	if not perfil then
		texto(self.listaLoja, { Size = UDim2.new(1, 0, 0, 60), Text = "Carregando...", TextSize = 22 })
		return
	end

	if self.aba == "melhorias" then
		for i, item in ipairs(Config.MELHORIAS) do
			local nivel = perfil.melhorias[item.id] or 0
			local preco = item.precos[nivel + 1]
			local q = linha(self.listaLoja, i, 96)
			texto(q, { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(0, 56, 1, 0), Text = item.icone, TextSize = 38 })
			texto(q, { Position = UDim2.fromOffset(72, 8), Size = UDim2.new(1, -220, 0, 26), Text = item.nome, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left })
			texto(q, { Position = UDim2.fromOffset(72, 34), Size = UDim2.new(1, -220, 0, 34), Text = item.texto, TextSize = 15, Font = Enum.Font.GothamMedium, TextColor3 = COR.suave, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
			for n = 1, #item.precos do
				local ponto = quadro(q, { Position = UDim2.new(0, 72 + (n - 1) * 26, 1, -20), Size = UDim2.fromOffset(20, 10), BackgroundColor3 = if n <= nivel then COR.verde else rgb(226, 204, 170) })
				canto(ponto, 5)
			end
			local pode = preco ~= nil and perfil.estrelas >= preco
			botao(q, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(128, 58), Text = if preco then "⭐ " .. Regras.numero(preco) else "Máximo", TextSize = 22 },
				if pode then COR.verde else COR.cinza, function()
					if preco then
						self.acoes.comprar("melhoria", item.id)
					end
				end)
		end
	else
		for i, item in ipairs(Config.PRANCHAS) do
			local tem = perfil.pranchas[item.id]
			local usando = perfil.prancha == item.id
			local q = linha(self.listaLoja, i, 116)
			vitrine(q, item)
			texto(q, { Position = UDim2.fromOffset(116, 26), Size = UDim2.new(1, -262, 0, 30), Text = item.nome, TextSize = 25, TextXAlignment = Enum.TextXAlignment.Left })
			texto(q, { Position = UDim2.fromOffset(116, 56), Size = UDim2.new(1, -262, 0, 40), Text = item.texto, TextSize = 15, Font = Enum.Font.GothamMedium, TextColor3 = COR.suave, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
			local rotulo = if usando then "Usando" elseif tem then "Usar" else "⭐ " .. Regras.numero(item.preco)
			local cor = if usando then COR.amarelo elseif tem then COR.azul elseif perfil.estrelas >= item.preco then COR.verde else COR.cinza
			botao(q, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(128, 58), Text = rotulo, TextSize = 22 }, cor, function()
				if not usando then
					self.acoes.comprar("prancha", item.id)
				end
			end)
		end
	end
end

------------------------------------------------------------------ ranking

local MEDALHAS = { "🥇", "🥈", "🥉" }

function Interface:desenharRanking()
	limpar(self.listaRanking)
	if #self.lista == 0 then
		texto(self.listaRanking, { Size = UDim2.new(1, 0, 0, 80), Text = "Ainda não tem ninguém aqui.\nCorra e seja o primeiro!", TextSize = 22 })
		return
	end
	for i, item in ipairs(self.lista) do
		local eu = item.userId == jogador.UserId
		local q = linha(self.listaRanking, i, 48)
		if eu then
			q.BackgroundColor3 = rgb(255, 232, 160)
		end
		texto(q, { Size = UDim2.fromOffset(64, 48), Text = MEDALHAS[i] or (i .. "º"), TextSize = 23 })
		texto(q, { Position = UDim2.fromOffset(70, 0), Size = UDim2.new(1, -210, 1, 0), Text = item.nome, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
		texto(q, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.fromOffset(120, 48), Text = Regras.numero(item.metros) .. " m", TextSize = 21, TextXAlignment = Enum.TextXAlignment.Right })
	end
end

-- Placa 3D da praia, com os 8 primeiros
function Interface:usarPlaca(placa)
	if self.placaGui then
		self.placaGui.Adornee = placa
		return
	end
	self.placaGui = criar("SurfaceGui", {
		Name = "PlacaRanking", ResetOnSpawn = false, Face = Enum.NormalId.Front, Adornee = placa, LightInfluence = 0,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 30,
	}, jogador:WaitForChild("PlayerGui"))
	self:desenharPlaca()
end

function Interface:desenharPlaca()
	local gui = self.placaGui
	if not gui then
		return
	end
	limpar(gui)
	logo(gui, UDim2.new(0.5, 0, 0, 44), 0.62)
	texto(gui, { Position = UDim2.fromOffset(0, 88), Size = UDim2.new(1, 0, 0, 28), Text = "Os melhores do mundo", TextColor3 = COR.branco, TextSize = 24 })
	if #self.lista == 0 then
		texto(gui, { Position = UDim2.fromOffset(0, 200), Size = UDim2.new(1, 0, 0, 80), Text = "Corra e seja o primeiro!", TextColor3 = COR.branco, TextSize = 42 })
	end
	for i = 1, math.min(8, #self.lista) do
		local item = self.lista[i]
		local cor = if item.userId == jogador.UserId then rgb(255, 224, 130) else COR.branco
		local y = 120 + (i - 1) * 46
		texto(gui, { Position = UDim2.fromOffset(40, y), Size = UDim2.fromOffset(80, 44), Text = MEDALHAS[i] or (i .. "º"), TextColor3 = cor, TextSize = 36 })
		texto(gui, { Position = UDim2.fromOffset(130, y), Size = UDim2.new(1, -390, 0, 44), Text = item.nome, TextColor3 = cor, TextSize = 36, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
		texto(gui, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -40, 0, y), Size = UDim2.fromOffset(210, 44), Text = Regras.numero(item.metros) .. " m", TextColor3 = cor, TextSize = 36, TextXAlignment = Enum.TextXAlignment.Right })
	end
end

return Interface
