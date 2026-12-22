--[[
	Perfil: guarda o progresso de cada jogador (estrelinhas, melhorias, recorde).

	Cuidados:
	  - se não deu para LER o salvamento, a gente não grava nada por cima dele;
	  - uma "trava" impede que dois servidores gravem o mesmo jogador ao mesmo tempo;
	  - no Studio usa um salvamento separado do jogo de verdade.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage.Shared.Config)
local Regras = require(ReplicatedStorage.Shared.Regras)

local Perfil = {}

local TRAVA_VELHA = 180 -- segundos: depois disso o outro servidor deve ter caído
local SERVIDOR = if game.JobId ~= "" then game.JobId else HttpService:GenerateGUID(false)

local sessoes = {} -- [player] = { dados, pronto, salva, sujo, salvando }

local loja = nil
do
	local ok, erro = pcall(function()
		loja = DataStoreService:GetDataStore(Config.SALVAR.loja .. (if RunService:IsStudio() then "_studio" else ""))
	end)
	if not ok then
		warn("[Perfil] Sem DataStore (jogo ainda não publicado?). O progresso NÃO será salvo:", erro)
	end
end

local function numero(valor, padrao, minimo, maximo)
	if typeof(valor) ~= "number" or valor ~= valor then
		return padrao
	end
	return math.clamp(math.floor(valor), minimo, maximo)
end

-- Completa e conserta dados antigos ou estranhos
local function arrumar(bruto)
	bruto = if typeof(bruto) == "table" then bruto else {}
	local dados = {
		estrelas = numero(bruto.estrelas, 0, 0, 1e9),
		recorde = numero(bruto.recorde, 0, 0, 1e8),
		corridas = numero(bruto.corridas, 0, 0, 1e9),
		melhorias = {},
		pranchas = {},
		prancha = Config.PRANCHAS[1].id,
	}
	local m = if typeof(bruto.melhorias) == "table" then bruto.melhorias else {}
	for _, item in ipairs(Config.MELHORIAS) do
		dados.melhorias[item.id] = numero(m[item.id], 0, 0, #item.precos)
	end
	local p = if typeof(bruto.pranchas) == "table" then bruto.pranchas else {}
	for _, item in ipairs(Config.PRANCHAS) do
		dados.pranchas[item.id] = item.preco == 0 or p[item.id] == true
	end
	if typeof(bruto.prancha) == "string" and dados.pranchas[bruto.prancha] then
		dados.prancha = bruto.prancha
	end
	return dados
end

local function chave(player)
	return "u_" .. player.UserId
end

local function carregar(player)
	local bruto = nil
	local leu = false
	for tentativa = 1, 5 do
		local ocupado = false
		local ok, erro = pcall(function()
			loja:UpdateAsync(chave(player), function(antigo)
				ocupado = false
				antigo = if typeof(antigo) == "table" then antigo else {}
				local trava = antigo.trava
				local ocupada = typeof(trava) == "table" and trava.servidor ~= SERVIDOR and os.time() - (trava.hora or 0) < TRAVA_VELHA
				-- na última tentativa assume o jogador (o outro servidor já teve ~10 s para soltar)
				if ocupada and tentativa < 5 then
					ocupado = true
					return nil -- não grava nada
				end
				antigo.trava = { servidor = SERVIDOR, hora = os.time() }
				bruto = antigo
				return antigo
			end)
		end)
		if ok and not ocupado then
			leu = true
			break
		end
		if not ok then
			warn("[Perfil] Erro ao carregar " .. player.Name .. ":", erro)
		end
		if player.Parent == nil then
			break
		end
		task.wait(1 + tentativa * 0.5)
	end
	return leu, bruto
end

-- soltar = true quando o jogador está saindo (libera a trava)
function Perfil.salvar(player, soltar)
	local sessao = sessoes[player]
	if not sessao or not sessao.pronto or not sessao.salva or not loja then
		return
	end
	while sessao.salvando do
		task.wait(0.1)
	end
	sessao.salvando = true
	for tentativa = 1, 3 do
		local perdeu = false
		local ok, erro = pcall(function()
			loja:UpdateAsync(chave(player), function(antigo)
				perdeu = false
				local trava = if typeof(antigo) == "table" then antigo.trava else nil
				if typeof(trava) == "table" and trava.servidor ~= SERVIDOR then
					perdeu = true
					return nil -- outro servidor já assumiu este jogador
				end
				local novo = table.clone(sessao.dados)
				novo.trava = if soltar then nil else { servidor = SERVIDOR, hora = os.time() }
				return novo
			end)
		end)
		if perdeu then
			sessao.salva = false
			warn("[Perfil] " .. player.Name .. " está em outro servidor; parei de salvar aqui.")
			break
		end
		if ok then
			break
		end
		warn("[Perfil] Erro ao salvar " .. player.Name .. ":", erro)
		task.wait(tentativa)
	end
	sessao.salvando = false
end

function Perfil.entrar(player)
	if sessoes[player] then
		return
	end
	local sessao = { dados = arrumar(nil), pronto = false, salva = false, salvando = false }
	sessoes[player] = sessao
	-- UserId negativo = jogador de teste do Studio
	if loja and player.UserId > 0 then
		local leu, bruto = carregar(player)
		if leu then
			sessao.dados = arrumar(bruto)
			sessao.salva = true
		end
	end
	sessao.pronto = true
	-- saiu enquanto carregava: solta a trava
	if player.Parent == nil then
		Perfil.salvar(player, true)
		sessoes[player] = nil
	end
end

function Perfil.sair(player)
	local sessao = sessoes[player]
	if not sessao or not sessao.pronto then
		return -- Perfil.entrar termina a limpeza
	end
	Perfil.salvar(player, true)
	sessoes[player] = nil
end

-- Os dados do jogador, ou nil se ainda não carregou
function Perfil.dados(player)
	local sessao = sessoes[player]
	return if sessao and sessao.pronto then sessao.dados else nil
end

function Perfil.esperar(player, segundos)
	local limite = os.clock() + segundos
	while os.clock() < limite and player.Parent do
		local dados = Perfil.dados(player)
		if dados then
			return dados
		end
		task.wait(0.1)
	end
	return Perfil.dados(player)
end

-- Cópia segura para mandar para a tela do jogador
function Perfil.resumo(player)
	local sessao = sessoes[player]
	if not sessao then
		return nil
	end
	local copia = table.clone(sessao.dados)
	copia.salva = sessao.salva
	return copia
end

-- Compra com estrelinhas. O preço vem sempre do servidor.
function Perfil.comprar(player, tipo, id)
	local dados = Perfil.dados(player)
	if not dados or typeof(id) ~= "string" then
		return false, "Seu progresso ainda está carregando."
	end
	if tipo == "melhoria" then
		local item = Regras.melhoria(id)
		if not item then
			return false, "Item não encontrado."
		end
		local nivel = dados.melhorias[id]
		local preco = item.precos[nivel + 1]
		if not preco then
			return false, "Já está no máximo!"
		end
		if dados.estrelas < preco then
			return false, "Faltam " .. Regras.numero(preco - dados.estrelas) .. " estrelinhas."
		end
		dados.estrelas -= preco
		dados.melhorias[id] = nivel + 1
		return true, item.nome .. " nível " .. (nivel + 1) .. "!"
	elseif tipo == "prancha" then
		local item = Regras.prancha(id)
		if not item then
			return false, "Prancha não encontrada."
		end
		if not dados.pranchas[id] then
			if dados.estrelas < item.preco then
				return false, "Faltam " .. Regras.numero(item.preco - dados.estrelas) .. " estrelinhas."
			end
			dados.estrelas -= item.preco
			dados.pranchas[id] = true
		end
		dados.prancha = id
		return true, item.nome .. ": prancha pronta!"
	end
	return false, "Compra inválida."
end

function Perfil.iniciar()
	task.spawn(function()
		while true do
			task.wait(Config.SALVAR.intervalo)
			for _, player in ipairs(Players:GetPlayers()) do
				task.spawn(Perfil.salvar, player, false)
				task.wait(0.2)
			end
		end
	end)
end

return Perfil
