--[[
	Main (aparelho do jogador): a corrida em si.

	Estados:
	  "ilha"      -> parado na praia, com o ranking atrás
	  "aquecendo" -> já está correndo, esperando o servidor liberar a pista (bem rápido)
	  "correndo"  -> valendo!
	  "pausado"
	  "fim"       -> bateu e acabou
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Regras = require(ReplicatedStorage.Shared.Regras)
local Pista = require(ReplicatedStorage.Shared.Pista)
local Tela = require(ReplicatedStorage.Shared.Tela)
local Modelos = require(script.Parent:WaitForChild("Modelos"))
local Corredor = require(script.Parent:WaitForChild("Corredor"))
local Mundo = require(script.Parent:WaitForChild("Mundo"))
local Controles = require(script.Parent:WaitForChild("Controles"))
local Sons = require(script.Parent:WaitForChild("Sons"))
local Interface = require(script.Parent:WaitForChild("Interface"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local remoteCorrida = remotes:WaitForChild("Corrida")
local remoteProgresso = remotes:WaitForChild("Progresso")
local remoteLoja = remotes:WaitForChild("Loja")
local remoteRanking = remotes:WaitForChild("Ranking")

local C = Config.CORRIDA
local V = Vector3.new
local CF = CFrame.new
local G_PULO = 8 * C.alturaPulo / C.tempoPulo ^ 2
local G_MOLA = 8 * C.alturaMola / C.tempoMola ^ 2

local jogador = Players.LocalPlayer

-- o jogo usa os próprios controles, então esconde os do Roblox
GuiService.TouchControlsEnabled = false
jogador:WaitForChild("PlayerGui").ScreenOrientation = Enum.ScreenOrientation.Sensor
task.spawn(function()
	for _ = 1, 10 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

local mundo = Mundo.novo()
local interface = nil
local corredor = nil
local pranchaAtual = ""

local estado = "ilha"
local vez = 0 -- muda a cada corrida: respostas atrasadas de corridas antigas são ignoradas
local relogio = 0
local cameraCF = CF(0, 9, 16) -- onde a câmera está
local olharPara = CF(0, 9, 16) -- a mesma coisa, medida a partir do corredor

-- tudo o que muda durante uma corrida
local c = {}

local function zerar()
	c = {
		id = 0,
		r = 0, -- posição na pista
		x = 0,
		faixa = 2,
		faixaAntes = 2,
		y = 0,
		vy = 0,
		g = G_PULO,
		noAr = false,
		querPular = 0, -- apertou pular pouco antes de cair: pula assim que tocar o chão
		girando = false,
		giro = 0,
		deslizando = 0, -- tempo que falta deslizando
		deslizarAoCair = false,
		fase = 0,
		freio = 1, -- volta para 1 depois de uma batida
		vidas = 0,
		estrelas = 0,
		poderes = {},
		invencivel = 0,
		tropeco = 0,
		impulso = 0, -- até onde vai a Largada na Onda
		gerador = nil,
		enviado = 0,
		niveis = {},
		fimEm = 0,
		dica = nil,
		zona = 1,
		batida = 0,
	}
end
zerar()

------------------------------------------------------------------ efeitos

local peFalso = Modelos.peca(workspace, "bloco", V(1, 1, 1), CF(), Color3.new(1, 1, 1))
peFalso.Name = "Efeitos"
peFalso.Transparency = 1

local function particulas(cor, tamanho, vida, velocidade)
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(cor)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, tamanho), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0.15, 1)
	e.Lifetime = NumberRange.new(vida * 0.6, vida)
	e.Speed = NumberRange.new(velocidade * 0.5, velocidade)
	e.SpreadAngle = Vector2.new(180, 180)
	e.LightEmission = 0.5
	e.Rate = 0
	e.Parent = peFalso
	return e
end
local brilhoEstrela = particulas(Color3.fromRGB(255, 225, 110), 0.9, 0.45, 12)
local brilhoBatida = particulas(Color3.fromRGB(255, 255, 255), 2.4, 0.8, 26)

local sombra = Modelos.peca(workspace, "cilindro", V(3.2, 0.06, 3.2), CF(), Color3.fromRGB(50, 40, 90))
sombra.Transparency = 0.6

-- respingos dos lados quando está na onda, e poeira ao cair
local respingo = particulas(Color3.fromRGB(225, 255, 252), 1.6, 0.55, 20)
respingo.SpreadAngle = Vector2.new(70, 20)
respingo.Acceleration = V(0, -40, 0)
local poeira = particulas(Color3.fromRGB(255, 236, 196), 1.5, 0.4, 14)
poeira.SpreadAngle = Vector2.new(90, 12)

-- rastro com a cor da prancha
local pontaE, pontaD = Instance.new("Attachment"), Instance.new("Attachment")
pontaE.Position, pontaD.Position = V(-0.35, -1.6, 0.8), V(0.35, -1.6, 0.8)
pontaE.Parent, pontaD.Parent = peFalso, peFalso
local rastro = Instance.new("Trail")
rastro.Attachment0, rastro.Attachment1 = pontaE, pontaD
rastro.Lifetime = 0.16
rastro.LightEmission = 0.5
rastro.Transparency = NumberSequence.new(0.65, 1)
rastro.Parent = peFalso

-- riscos de vento que passam do lado quando está rápido
local riscos = {}
for i = 1, 10 do
	local p = Modelos.peca(workspace, "bloco", V(0.07, 0.07, 9), CF(0, -500, 0), Color3.fromRGB(255, 255, 255), Enum.Material.Neon)
	p.Name = "Vento"
	p.Transparency = 1
	riscos[i] = { peca = p, z = -i * 14, x = 0, y = 6 }
end

local zAntes = 0
local ondaLargada = Modelos.criar.ondaLargada()

local function vestir(id)
	if pranchaAtual == id then
		return
	end
	pranchaAtual = id
	local spec = Regras.prancha(id) or Config.PRANCHAS[1]
	corredor:trocarPrancha(spec)
	rastro.Color = ColorSequence.new(spec.cor, spec.faixa)
end
corredor = Corredor.novo(workspace)
vestir(Config.PRANCHAS[1].id)

-- Troca o boneco simples pelo avatar do jogador, montado pelo servidor
local function buscarAvatar()
	local pasta = ReplicatedStorage:WaitForChild("Avatares", 10)
	local molde = pasta and pasta:WaitForChild(tostring(jogador.UserId), 20)
	if not molde then
		warn("[Surf Run] O avatar não chegou; usando o boneco simples.")
		return
	end
	local limite = os.clock() + 5
	while #molde:GetDescendants() < (molde:GetAttribute("Pecas") or 0) and os.clock() < limite do
		task.wait(0.1)
	end
	corredor:usar(molde:Clone(), 2)
end

------------------------------------------------------------------ servidor

local function chamar(remoto, ...)
	local pacote = table.pack(...)
	local ok, resposta = pcall(function()
		return remoto:InvokeServer(table.unpack(pacote, 1, pacote.n))
	end)
	if not ok then
		warn("[Corrida] O servidor não respondeu:", resposta)
		return nil
	end
	return resposta
end

local avisouSemSalvar = false
local function receberPerfil(perfil)
	if not perfil then
		return
	end
	interface:definirPerfil(perfil)
	vestir(perfil.prancha)
	if perfil.salva == false and not avisouSemSalvar then
		avisouSemSalvar = true
		interface:avisar("Modo teste: o progresso não está sendo salvo.")
	end
end

local function pedirRanking()
	local lista = chamar(remoteRanking)
	if lista then
		interface:definirRanking(lista)
	end
end

------------------------------------------------------------------ começar e terminar

local function mostrarChat(sim)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, sim)
	end)
end

local function prepararPista()
	zerar()
	mundo:reiniciar()
	interface:usarPlaca(mundo:placa())
	corredor:visivel(true)
	corredor:mostrarBolha(false)
end

local terminar

local function correr()
	if estado == "correndo" or estado == "aquecendo" or estado == "pausado" then
		return
	end
	vez += 1
	local minha = vez
	prepararPista()
	estado = "aquecendo"
	interface:modo("corrida")
	mostrarChat(false)
	task.spawn(function()
		local dados = chamar(remoteCorrida, "comecar")
		if vez ~= minha then
			return
		end
		if not dados then
			-- sem servidor dá para brincar, mas não vale recorde
			dados = { id = 0, semente = math.random(1, 1000000), impulso = 0, tutorial = false, vidas = 0 }
			interface:avisar("Sem conexão: esta corrida não vai ser salva.")
		else
			receberPerfil(dados.perfil)
			c.niveis = dados.perfil.melhorias
		end
		c.id = dados.id
		c.vidas = dados.vidas
		c.impulso = dados.impulso
		c.gerador = Pista.nova(dados.semente, dados.impulso, dados.tutorial)
		mundo:comecarContagem(c.r)
		c.enviado = os.clock()
		estado = "correndo"
	end)
end

local function irParaIlha()
	vez += 1
	prepararPista()
	estado = "ilha"
	cameraCF = CFrame.lookAt(V(6, 11, -27), V(0, 9, 10))
	interface:modo("ilha")
	mostrarChat(true)
end

function terminar()
	if estado ~= "correndo" and estado ~= "pausado" then
		return
	end
	estado = "fim"
	c.fimEm = os.clock()
	c.impulso = 0
	c.poderes = {}
	corredor:mostrarBolha(false)
	corredor:visivel(true)
	local minha = vez
	local id, dist, estrelas = c.id, c.r - mundo.desloc, c.estrelas
	local metros = Regras.metros(dist)
	interface:resultado(metros, estrelas, nil)
	-- espera só o tombo aparecer
	task.delay(0.55, function()
		if vez == minha then
			interface:modo("fim")
		end
	end)
	task.spawn(function()
		local dados = nil
		if id > 0 then
			dados = chamar(remoteCorrida, "terminar", id, dist, estrelas)
		end
		if dados then
			receberPerfil(dados.perfil)
			if dados.novoRecorde then
				pedirRanking()
			end
		else
			dados = { valida = false, motivo = "Sem conexão: esta corrida não foi salva." }
		end
		if vez == minha then
			interface:resultado(metros, estrelas, dados)
			if dados.novoRecorde then
				Sons.acorde({ 0, 4, 7, 12, 16, 19 })
			end
		end
	end)
end

local function pausar()
	if estado == "correndo" then
		estado = "pausado"
		interface:modo("pausa")
	elseif estado == "pausado" then
		estado = "correndo"
		interface:modo("corrida")
	end
end

------------------------------------------------------------------ batidas

local function explodir(cor)
	brilhoBatida.Color = ColorSequence.new(cor)
	brilhoBatida:Emit(22)
end

-- Bateu de frente: a bolha salva, depois as vidas extras, depois acaba
local function bater(fileira, faixa)
	if c.poderes.bolha then
		c.poderes.bolha = nil
		c.invencivel = 1
		mundo:quebrar(fileira, faixa)
		explodir(Color3.fromRGB(140, 220, 255))
		Sons.tocar("estoura")
	elseif fileira.dica then
		-- obstáculo de aprendizado: errar aqui não acaba a corrida
		c.invencivel = 1
		c.freio = 0.6
		mundo:quebrar(fileira, faixa)
		explodir(Color3.fromRGB(255, 240, 180))
		Sons.tocar("estoura")
		interface:avisar("Quase! Espere o AGORA para se mexer.")
	elseif c.vidas > 0 then
		c.vidas -= 1
		c.invencivel = 2
		c.freio = 0.55
		mundo:quebrar(fileira, faixa)
		explodir(Color3.fromRGB(255, 130, 160))
		Sons.tocar("estoura")
		Sons.acorde({ 0, 7, 12 })
	else
		explodir(Color3.fromRGB(255, 255, 255))
		Sons.tocar("bate")
		terminar()
		c.r -= 3 -- cai um pouco antes do obstáculo (só visual, a distância já foi contada)
	end
end

local MEIO = { baixo = 1.4, alto = 1.2, cheio = 2 }

local function encosta(celula)
	if celula == "baixo" then
		return c.y < 2.4
	elseif celula == "alto" then
		return c.deslizando <= 0 and c.y < 9
	end
	return celula == "cheio" and c.y < 11
end

local function conferirBatidas(antes)
	for _, fileira in ipairs(mundo.fileiras) do
		if fileira.r - 6 > c.r then
			break
		end
		if fileira.mola and not fileira.molaUsada and c.y < 2.5 and c.r >= fileira.r - 2 and antes <= fileira.r + 2 then
			if math.abs(c.x - Mundo.xDaFaixa(fileira.mola)) < 3.8 then
				fileira.molaUsada = true
				c.g = G_MOLA
				c.vy = G_MOLA * C.tempoMola / 2
				c.noAr, c.girando, c.giro, c.deslizando, c.deslizarAoCair = true, true, 0, 0, false
				Sons.tocar("mola")
			end
		end
		for faixa = 1, 3 do
			local celula = fileira.celulas[faixa]
			if celula ~= "" and fileira.ignorar ~= faixa and math.abs(c.x - Mundo.xDaFaixa(faixa)) < 3.7 then
				local meio = MEIO[celula] + 0.7
				-- confere o caminho todo do quadro (não atravessa se o celular engasgar)
				if c.r >= fileira.r - meio and antes <= fileira.r + meio and encosta(celula) and c.invencivel <= 0 then
					local deLado = antes > fileira.r - meio and faixa == c.faixa and c.faixa ~= c.faixaAntes
						and math.abs(c.x - Mundo.xDaFaixa(faixa)) > 1.5
					if deLado and c.tropeco <= 0 then
						-- raspou de lado: só um susto, volta para a pista de antes
						c.faixa, c.faixaAntes = c.faixaAntes, c.faixa
						fileira.ignorar = faixa
						c.tropeco = 2.5
						c.freio = 0.75
						Sons.tocar("pouso")
						explodir(Color3.fromRGB(255, 240, 180))
					else
						bater(fileira, faixa)
					end
					return
				end
			end
		end
	end
end

------------------------------------------------------------------ comandos do jogador

local function pular()
	c.noAr = true
	c.g = G_PULO
	c.vy = G_PULO * C.tempoPulo / 2
	c.deslizando = 0
	c.querPular = 0
	Sons.tocar("pulo")
end

local function comando(acao)
	if estado == "fim" or estado == "ilha" then
		if (acao == "pular" or acao == "confirmar") and not interface:janelaAberta() then
			-- no celular recomeça pelo botão; deslizar o dedo aqui não faz nada
			if UserInputService:GetLastInputType() == Enum.UserInputType.Touch then
				return false
			end
			if estado == "ilha" or os.clock() - c.fimEm > 0.6 then
				correr()
				return true
			end
		end
		return false
	end
	if estado == "pausado" then
		if acao == "confirmar" then
			pausar()
		end
		return true
	end
	if acao == "esquerda" or acao == "direita" then
		local nova = math.clamp(c.faixa + (if acao == "esquerda" then -1 else 1), 1, 3)
		if nova ~= c.faixa then
			c.faixaAntes = c.faixa
			c.faixa = nova
		end
	elseif acao == "pular" then
		if c.noAr then
			c.querPular = 0.22
			c.deslizarAoCair = false
		else
			pular()
		end
	elseif acao == "deslizar" then
		if c.noAr then
			-- desce rápido e já cai deslizando
			c.vy = math.min(c.vy, -48)
			c.querPular = 0
			c.g = G_PULO
			c.girando = false
			c.deslizarAoCair = true
		else
			c.deslizando = C.tempoDeslizar
			Sons.tocar("desliza")
		end
	end
	return true
end

------------------------------------------------------------------ cada quadro

local DICAS = {
	baixo = { "⬆️ AGORA! Dedo para CIMA!", "⬆️ AGORA! Seta para CIMA!" },
	alto = { "⬇️ AGORA! Dedo para BAIXO!", "⬇️ AGORA! Seta para BAIXO!" },
	cheio = { "⬅️ Deslize o dedo para os LADOS ➡️", "⬅️ Use as setas dos LADOS ➡️" },
}

-- a dica chega em dois tempos: quem pula assim que lê "AGORA" passa por cima
local PREPARE = { baixo = "Olha o obstáculo... espere!", alto = "Olha para cima... espere!" }
local HORA_DE_AGIR = 32 -- studs antes do obstáculo

local function mostrarDica()
	local texto = nil
	for _, fileira in ipairs(mundo.fileiras) do
		if fileira.dica and fileira.r > c.r then
			local falta = fileira.r - c.r
			if falta < 95 then
				texto = DICAS[fileira.dica][if UserInputService.TouchEnabled then 1 else 2]
				if falta > HORA_DE_AGIR and PREPARE[fileira.dica] then
					texto = PREPARE[fileira.dica]
				end
			end
			break
		end
	end
	if texto ~= c.dica then
		c.dica = texto
		interface:dica(texto)
	end
end

local function andar(dt)
	local d = if estado == "correndo" then c.r - mundo.desloc else 0
	local voando = d < c.impulso
	local antes = c.r

	c.freio = math.min(1, c.freio + dt * 0.5)
	c.invencivel = math.max(0, c.invencivel - dt)
	c.tropeco = math.max(0, c.tropeco - dt)
	c.querPular = math.max(0, c.querPular - dt)
	local vel = Regras.velocidade(d) * c.freio
	if voando then
		vel = C.velImpulso
		c.y = c.y + (6 - c.y) * math.min(1, dt * 6)
		c.noAr, c.vy, c.g = true, 0, G_PULO
		c.deslizando = 0
		c.invencivel = 1
		respingo:Emit(3)
	end
	c.r += vel * dt
	c.fase += vel * dt * 0.27

	-- trocar de pista
	local alvo = Mundo.xDaFaixa(c.faixa)
	local passo = C.velTroca * dt
	c.x += math.clamp(alvo - c.x, -passo, passo)
	if c.x == alvo or math.abs(c.x - alvo) < 0.01 then
		c.x = alvo
		c.faixaAntes = c.faixa
	end

	-- pular, cair e deslizar
	if c.noAr and not voando then
		c.y += c.vy * dt - c.g * dt * dt / 2
		c.vy -= c.g * dt
		if c.girando then
			c.giro += dt * math.pi * 4 / C.tempoMola
		end
		if c.y <= 0 then
			c.batida = math.min(1, -c.vy / 60) -- a câmera sente a queda
			c.y, c.vy, c.noAr, c.girando = 0, 0, false, false
			poeira:Emit(8)
			if c.querPular > 0 then
				pular()
			elseif c.deslizarAoCair then
				c.deslizarAoCair = false
				c.deslizando = C.tempoDeslizar
				Sons.tocar("desliza")
			else
				Sons.tocar("pouso")
			end
		end
	elseif c.deslizando > 0 then
		c.deslizando = math.max(0, c.deslizando - dt)
	end

	if estado ~= "correndo" then
		return
	end

	-- desenha o que vem pela frente
	while c.gerador.d + mundo.desloc < c.r + 540 do
		mundo:fileira(c.gerador:proxima())
	end

	-- poderes acabando
	for tipo, p in pairs(c.poderes) do
		p.resta -= dt
		if p.resta <= 0 then
			c.poderes[tipo] = nil
		end
	end

	conferirBatidas(antes)
	if estado ~= "correndo" then
		return
	end

	-- estrelas e poderes
	local altura = if c.deslizando > 0 then 1.2 else 2.6
	local centro = V(c.x, c.y + altura, mundo:z(c.r))
	local pegas, pegou = mundo:recolher(c.r, centro, dt, c.poderes.ima ~= nil)
	if pegas > 0 then
		c.estrelas += pegas * (if c.poderes.dobro then 2 else 1)
		brilhoEstrela:Emit(4)
		Sons.estrela()
	end
	for _, tipo in ipairs(pegou) do
		local total = Regras.duracao(tipo, c.niveis[tipo] or 0)
		c.poderes[tipo] = { resta = total, total = total }
		explodir(Color3.fromRGB(255, 240, 150))
		Sons.acorde({ 7, 12, 16 })
	end
	corredor:mostrarBolha(c.poderes.bolha ~= nil)

	-- céu novo a cada 400 m
	local zona = mundo:zonaEm(c.r)
	if zona ~= c.zona then
		c.zona = zona
		mundo:mudarZona(zona, false)
		interface:mostrarZona(Config.ZONAS[zona])
	end

	mostrarDica()

	-- conta para o servidor onde está
	if c.id > 0 and os.clock() - c.enviado > 5 then
		c.enviado = os.clock()
		remoteProgresso:FireServer(c.id, c.r - mundo.desloc, c.estrelas)
	end
end

local function moverCamera(dt, z)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	local emPe = Tela.emPe()
	local campo = if emPe then 82 else 68
	local alvo
	local suave = 9
	if estado == "ilha" then
		local balanco = math.sin(relogio * 0.4)
		alvo = CFrame.lookAt(V(balanco * 2.5, 8, z - (if emPe then 26 else 19)), V(0, if emPe then 9 else 8, z + 10))
		suave = 4
	elseif estado == "fim" then
		local a = relogio * 0.25
		alvo = CFrame.lookAt(V(c.x + math.sin(a) * 9, 8, z + 13), V(c.x, 2, z))
		suave = 3
	else
		local vel = Regras.velocidade(math.max(c.r - mundo.desloc, 0))
		local rapido = (vel - C.velInicial) / (C.velMaxima - C.velInicial)
		campo += rapido * 9
		if c.r - mundo.desloc < c.impulso then
			campo += 14
		end
		local longe = if emPe then 19 else 14.5
		local sobe = c.y * 0.45
		alvo = CFrame.lookAt(V(c.x * 0.72, 9.4 + sobe - c.batida * 0.7, z + longe), V(c.x * 0.8, 3 + sobe * 0.9, z - 16))
	end
	local k = 1 - math.exp(-suave * dt)
	if estado == "ilha" or estado == "fim" then
		cameraCF = cameraCF:Lerp(alvo, k)
	else
		-- para a frente acompanha sem atraso; para os lados é macio
		local relativo = CF(0, 0, -z) * alvo
		olharPara = olharPara:Lerp(relativo, k)
		cameraCF = CF(0, 0, z) * olharPara
	end
	if estado == "ilha" or estado == "fim" then
		olharPara = CF(0, 0, -z) * cameraCF
	end
	camera.CFrame = cameraCF
	camera.FieldOfView += (campo - camera.FieldOfView) * math.min(1, dt * 5)
end

-- Riscos de vento: aparecem aos poucos conforme acelera
local function soprarVento(dt, z)
	local d = c.r - mundo.desloc
	local forca = 0
	if estado == "correndo" then
		forca = if d < c.impulso then 1 else math.clamp((Regras.velocidade(d) - C.velInicial - 8) / 40, 0, 1)
	end
	for _, risco in ipairs(riscos) do
		if estado ~= "pausado" then
			risco.z += (70 + 130 * forca) * dt
		end
		if risco.z > 14 then
			risco.z = -120 - math.random(0, 40)
			risco.x = (if math.random() < 0.5 then -1 else 1) * math.random(13, 26)
			risco.y = math.random(3, 18)
		end
		risco.peca.CFrame = CF(risco.x, risco.y, z + risco.z)
		risco.peca.Transparency = 1 - forca * 0.45
	end
end

local function quadro(dt)
	dt = math.min(dt, 0.1) -- se o aparelho travar, não dá um salto enorme
	if estado ~= "pausado" then
		relogio += dt
		if estado == "aquecendo" or estado == "correndo" then
			andar(dt)
		end
		if estado == "fim" and c.y > 0 then
			c.y = math.max(0, c.y - 30 * dt)
		end
		mundo:atualizar(c.r, dt, false)
	end

	local z = mundo:z(c.r)
	local raiz = CF(c.x, c.y, z)
	local modo = "correndo"
	local fase = c.fase
	if estado == "ilha" then
		modo = "parado"
	elseif estado == "fim" then
		modo = "caido"
	else
		local falta = Mundo.xDaFaixa(c.faixa) - c.x
		raiz = raiz * CFrame.Angles(0, -falta * 0.06, -falta * 0.035)
		if c.r - mundo.desloc < c.impulso then
			modo = "surfando"
		elseif c.girando then
			modo, fase = "girando", c.giro
		elseif c.noAr then
			modo = "pulando"
		elseif c.deslizando > 0 then
			modo = "deslizando"
		end
	end
	corredor:pose(raiz, modo, fase, relogio)
	if estado ~= "fim" then
		corredor:visivel(estado ~= "correndo" or c.invencivel <= 0 or modo == "surfando" or math.floor(relogio * 12) % 2 == 0)
	end
	peFalso.CFrame = CF(c.x, c.y + 2.6, z - 1)
	c.batida = math.max(0, c.batida - dt * 5)
	-- quando tudo volta para perto do zero, o rastro não pode riscar a tela
	if math.abs(z - zAntes) > 60 then
		rastro:Clear()
	end
	zAntes = z
	local naOnda = modo == "surfando"
	if naOnda then
		ondaLargada:PivotTo(CF(c.x, c.y, z))
	end
	ondaLargada.Parent = if naOnda then workspace else nil
	sombra.CFrame = CF(c.x, 0.08, z) * CFrame.Angles(0, 0, math.pi / 2)
	sombra.Transparency = math.clamp(0.55 + c.y * 0.02, 0, 0.9)

	moverCamera(dt, z)
	soprarVento(dt, z)

	if estado == "correndo" or estado == "aquecendo" then
		local d = if estado == "correndo" then c.r - mundo.desloc else 0
		interface:atualizarPlacar(Regras.metros(d), c.estrelas, c.vidas, c.poderes)
	end
end

------------------------------------------------------------------ ligar tudo

local comprando = false
interface = Interface.novo({
	correr = correr,
	ilha = irParaIlha,
	pausar = pausar,
	desistir = terminar,
	som = Sons.alternar,
	pedirRanking = function()
		task.spawn(pedirRanking)
	end,
	comprar = function(tipo, id)
		if comprando then
			return
		end
		comprando = true
		local resposta = chamar(remoteLoja, tipo, id)
		comprando = false
		if not resposta then
			interface:avisar("Sem conexão. Tente de novo.")
			return
		end
		receberPerfil(resposta.perfil)
		interface:avisar(resposta.mensagem)
		if resposta.ok then
			Sons.acorde({ 0, 4, 7, 12 })
		end
	end,
})

Controles.iniciar(comando)

-- celular: se sair do jogo (ligação, outro app), pausa sozinho
UserInputService.WindowFocusReleased:Connect(function()
	if estado == "correndo" then
		pausar()
	end
end)

Sons.musica(function()
	return (Regras.velocidade(math.max(c.r - mundo.desloc, 0)) - C.velInicial) / (C.velMaxima - C.velInicial)
end, function()
	return estado == "correndo" or estado == "aquecendo" or estado == "ilha"
end)

task.spawn(function()
	while true do
		pedirRanking()
		task.wait(Config.RANKING.atualizar)
	end
end)

RunService:BindToRenderStep("Corrida", Enum.RenderPriority.Camera.Value + 1, quadro)
mundo:reiniciar()

-- entrou no jogo: assim que o avatar chega (no máximo 6 s), já sai correndo!
local chegou = false
task.spawn(function()
	buscarAvatar()
	chegou = true
end)
local limiteAbertura = os.clock() + 6
while not chegou and os.clock() < limiteAbertura do
	task.wait(0.05)
end
correr()
interface:fecharAbertura()
