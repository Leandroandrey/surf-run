--[[
	Corredor: o avatar do próprio jogador, com a prancha dele.

	As animações são feitas aqui, girando as juntas do corpo (ombro, joelho...) a cada quadro.
	Assim funcionam em qualquer avatar R15, com qualquer roupa.
	Enquanto o avatar não chega do servidor, aparece um boneco simples.
]]

local Modelos = require(script.Parent.Modelos)
local peca = Modelos.peca

local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local PI = math.pi

local ALTURA_MAXIMA = 5.6 -- avatares muito altos encolhem para caber embaixo dos toldos

local TAMANHO_PRANCHA = 0.68 -- pequena para não esconder o avatar

local Corredor = {}
Corredor.__index = Corredor

------------------------------------------------------------------ boneco simples

local function bonecoSimples()
	local m = Instance.new("Model")
	m.Name = "Boneco"
	local pele, blusa, calca = Color3.fromRGB(255, 205, 160), Color3.fromRGB(28, 186, 186), Color3.fromRGB(255, 98, 88)
	local partes = {}
	local function parte(nome, tamanho, cor)
		local p = Instance.new("Part")
		p.Name = nome
		p.Size = tamanho
		p.Color = cor
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = m
		partes[nome] = p
	end
	local function junta(nome, de, para, c0, c1)
		local j = Instance.new("Motor6D")
		j.Name = nome
		j.Part0 = partes[de]
		j.Part1 = partes[para]
		j.C0 = c0
		j.C1 = c1
		j.Parent = partes[para]
	end
	parte("HumanoidRootPart", V(2, 2, 1), pele)
	partes.HumanoidRootPart.Transparency = 1
	parte("LowerTorso", V(1.9, 0.5, 1), calca)
	parte("UpperTorso", V(2, 1.6, 1), blusa)
	parte("Head", V(1.2, 1.2, 1.2), pele)
	junta("Root", "HumanoidRootPart", "LowerTorso", CF(0, -0.8, 0), CF())
	junta("Waist", "LowerTorso", "UpperTorso", CF(0, 0.2, 0), CF(0, -0.8, 0))
	junta("Neck", "UpperTorso", "Head", CF(0, 0.8, 0), CF(0, -0.6, 0))
	for nome, x in pairs({ Left = -1, Right = 1 }) do
		parte(nome .. "UpperArm", V(0.9, 1.1, 0.9), blusa)
		parte(nome .. "LowerArm", V(0.85, 1.1, 0.85), pele)
		parte(nome .. "UpperLeg", V(0.95, 1.2, 0.95), calca)
		parte(nome .. "LowerLeg", V(0.9, 1.2, 0.9), pele)
		junta(nome .. "Shoulder", "UpperTorso", nome .. "UpperArm", CF(x * 1.45, 0.6, 0), CF(0, 0.4, 0))
		junta(nome .. "Elbow", nome .. "UpperArm", nome .. "LowerArm", CF(0, -0.5, 0), CF(0, 0.45, 0))
		junta(nome .. "Hip", "LowerTorso", nome .. "UpperLeg", CF(x * 0.5, -0.2, 0), CF(0, 0.5, 0))
		junta(nome .. "Knee", nome .. "UpperLeg", nome .. "LowerLeg", CF(0, -0.55, 0), CF(0, 0.5, 0))
	end
	return m, 2
end

------------------------------------------------------------------ montar

function Corredor.novo(pai)
	local self = setmetatable({}, Corredor)
	self.pai = pai
	self.bolha = peca(pai, "bola", V(7.4, 7.4, 7.4), CF(), Color3.fromRGB(140, 236, 240), Enum.Material.Glass)
	self.bolha.Transparency = 1
	self.pranchaPecas = {}
	self.pranchaLugares = {}
	self.pranchaCfs = {}
	local boneco, quadril = bonecoSimples()
	self:usar(boneco, quadril)
	return self
end

-- Passa a usar este modelo (o avatar do jogador)
function Corredor:usar(modelo, alturaQuadril)
	local tronco = modelo:FindFirstChild("HumanoidRootPart")
	local cabeca = modelo:FindFirstChild("Head")
	if not tronco or not cabeca then
		modelo:Destroy()
		return false
	end
	local humano = modelo:FindFirstChildOfClass("Humanoid")
	if humano then
		alturaQuadril = humano.HipHeight
		humano.EvaluateStateMachine = false
		humano.RequiresNeck = false
		humano.BreakJointsOnDeath = false
		humano.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humano.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		-- sem o Animator, só as nossas animações mexem nas juntas
		local animador = humano:FindFirstChildOfClass("Animator")
		if animador then
			animador:Destroy()
		end
	end
	local altura = alturaQuadril + tronco.Size.Y + cabeca.Size.Y
	local escala = math.min(1, ALTURA_MAXIMA / altura)
	if escala < 0.99 then
		modelo:ScaleTo(escala)
		alturaQuadril = alturaQuadril * escala
	end

	local juntas, partes = {}, {}
	for _, item in ipairs(modelo:GetDescendants()) do
		if item:IsA("BasePart") then
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
			item.Massless = true
			item.Anchored = item == tronco
			if item ~= tronco then
				table.insert(partes, item)
			end
		elseif item:IsA("Decal") then
			table.insert(partes, item)
		elseif item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			juntas[item.Name] = item
		end
	end
	if self.modelo then
		self.modelo:Destroy()
	end
	self.modelo = modelo
	self.tronco = tronco
	self.juntas = juntas
	self.partes = partes
	self.escondido = nil
	self.quadril = alturaQuadril -- do chão até a parte de baixo do tronco
	self.meioTronco = tronco.Size.Y / 2
	self.costas = 0.5 * tronco.Size.Z + 0.35
	modelo.Name = "Corredor"
	modelo.Parent = self.pai
	return true
end

function Corredor:trocarPrancha(spec)
	for _, p in ipairs(self.pranchaPecas) do
		p:Destroy()
	end
	self.pranchaPecas = {}
	self.pranchaLugares = {}
	self.pranchaCfs = {}
	Modelos.montarPrancha(spec, function(forma, tamanho, onde, cor, material)
		table.insert(self.pranchaPecas, peca(self.pai, forma, tamanho * TAMANHO_PRANCHA, CF(), cor, material))
		table.insert(self.pranchaLugares, onde.Rotation + onde.Position * TAMANHO_PRANCHA)
	end)
end

function Corredor:mostrarBolha(ligada)
	self.bolha.Transparency = if ligada then 0.65 else 1
end

-- pisca quando está invencível
function Corredor:visivel(sim)
	if self.escondido == not sim then
		return
	end
	self.escondido = not sim
	for _, parte in ipairs(self.partes) do
		parte.LocalTransparencyModifier = if sim then 0 else 0.75
	end
	for _, parte in ipairs(self.pranchaPecas) do
		parte.LocalTransparencyModifier = if sim then 0 else 0.75
	end
end

------------------------------------------------------------------ animar

function Corredor:girar(nome, x, y, z)
	local junta = self.juntas[nome]
	if junta then
		junta.Transform = ANG(x, y, z)
	end
end

--[[ raiz: CFrame dos pés    modo: parado, correndo, pulando, girando, deslizando, surfando, caido
	fase: passo da corrida   t: relógio
	Ângulo positivo leva a perna ou o braço para a frente. Joelho dobra com ângulo negativo. ]]
function Corredor:pose(raiz, modo, fase, t)
	local s, k = math.sin(fase), math.cos(fase)
	local alto = self.quadril -- altura do quadril
	local inclina, vira, torce, cabeca = 0, 0, 0, 0
	local pernaE, pernaD, joelhoE, joelhoD = 0, 0, 0, 0
	local bracoE, bracoD, abreE, abreD, cotoveloE, cotoveloD = 0, 0, 0.1, 0.1, 0.1, 0.1
	local prancha = "costas"

	if modo == "correndo" then
		alto = alto + math.abs(k) * 0.3 - 0.1
		inclina = -0.26
		torce = s * 0.18
		pernaE, pernaD = 0.3 + s * 0.95, 0.3 - s * 0.95
		-- o joelho dobra mais quando a perna está voltando para a frente
		joelhoE, joelhoD = -0.35 - math.max(0, k) * 1.25, -0.35 - math.max(0, -k) * 1.25
		bracoE, bracoD = -s * 1.05, s * 1.05
		cotoveloE, cotoveloD = 1.5, 1.5
		cabeca = 0.18
	elseif modo == "pulando" then
		inclina = -0.12
		pernaE, pernaD, joelhoE, joelhoD = 1.35, 0.1, -1.5, -0.9
		bracoE, bracoD, abreE, abreD = 2.5, 1.9, 0.5, 0.7
		cotoveloE, cotoveloD = 0.3, 0.3
	elseif modo == "girando" then
		raiz = raiz * CF(0, 2.6, 0) * ANG(-fase, 0, 0) * CF(0, -2.6, 0)
		pernaE, pernaD, joelhoE, joelhoD = 1.6, 1.6, -2, -2
		bracoE, bracoD, cotoveloE, cotoveloD = 1, 1, 1.2, 1.2
	elseif modo == "deslizando" then
		-- deitado para trás em cima da prancha
		alto, inclina = 0.95, 1.08
		pernaE, pernaD, joelhoE, joelhoD = 1.5, 1.75, -0.1, -0.75
		bracoE, bracoD, abreE, abreD = 0.3, 1.2, 1.1, 0.5
		cabeca = -0.7
		prancha = "chao"
	elseif modo == "surfando" then
		-- de lado, joelhos dobrados e braços abertos
		vira = -1.15
		alto = alto - 0.55 + math.sin(t * 5) * 0.08
		inclina = -0.2 + math.sin(t * 3) * 0.06
		pernaE, pernaD, joelhoE, joelhoD = 0.75, 0.55, -1.15, -1.05
		bracoE, bracoD = 0.2, 0.2
		abreE, abreD = 1.35 + math.sin(t * 4) * 0.2, 1.35 - math.sin(t * 4) * 0.2
		cotoveloE, cotoveloD = 0.25, 0.25
		prancha = "pes"
	elseif modo == "caido" then
		alto, inclina = 0.75, 1.35
		pernaE, pernaD, joelhoE, joelhoD = 1.7, 1.3, -0.5, -0.2
		bracoE, bracoD, abreE, abreD = 0.3, 0.3, 1.3, 1.3
		cabeca = -0.5 + math.sin(t * 5) * 0.12
		prancha = "caida"
	else -- parado, dando tchau
		alto = alto + math.sin(t * 2.2) * 0.03
		torce = math.sin(t * 1.1) * 0.05
		bracoE, abreE, cotoveloE = -0.1, 0.35, 0.5
		bracoD, abreD, cotoveloD = 0, 2.45, 0.35 + math.sin(t * 7) * 0.35
		pernaE, joelhoE = 0.12, -0.2
		prancha = "fincada"
	end

	local quadril = raiz * CF(0, alto, 0)
	local tronco = quadril * ANG(0, vira, 0) * ANG(inclina, 0, 0) * CF(0, self.meioTronco, 0)
	self.tronco.CFrame = tronco
	self:girar("Waist", 0, torce, 0)
	self:girar("Neck", cabeca, -torce - vira * 0.6, 0)
	-- as pernas não se inclinam junto com o tronco
	self:girar("LeftHip", pernaE - inclina, 0, if modo == "surfando" then -0.35 else 0)
	self:girar("RightHip", pernaD - inclina, 0, if modo == "surfando" then 0.35 else 0)
	self:girar("LeftKnee", joelhoE, 0, 0)
	self:girar("RightKnee", joelhoD, 0, 0)
	self:girar("LeftShoulder", bracoE, 0, -abreE)
	self:girar("RightShoulder", bracoD, 0, abreD)
	self:girar("LeftElbow", cotoveloE, 0, 0)
	self:girar("RightElbow", cotoveloD, 0, 0)

	-- a prancha: deitada fica com o bico para a frente (-Z)
	local deitada = ANG(-PI / 2, 0, 0)
	local lugar
	if prancha == "costas" then
		lugar = tronco * CF(0, 0.15, self.costas) * ANG(0, PI, 0.6)
	elseif prancha == "chao" then
		lugar = raiz * CF(0, 0.32, -0.3) * deitada
	elseif prancha == "pes" then
		lugar = raiz * CF(0, 0.05, 0) * ANG(0.08 + math.sin(t * 5) * 0.05, 0, 0) * deitada
	elseif prancha == "caida" then
		lugar = raiz * CF(3, 0.35, 1) * ANG(0, 0.9, 0) * deitada
	else
		lugar = raiz * CF(-2.2, 1.75, 0.2) * ANG(0, 0, 0.08)
	end
	for i, onde in ipairs(self.pranchaLugares) do
		self.pranchaCfs[i] = lugar * onde
	end
	workspace:BulkMoveTo(self.pranchaPecas, self.pranchaCfs, Enum.BulkMoveMode.FireCFrameChanged)
	self.bolha.CFrame = raiz * CF(0, 2.9, 0)
end

return Corredor
