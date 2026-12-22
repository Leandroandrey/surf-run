--[[
	Corridas: o SERVIDOR confere cada corrida.

	O movimento acontece no aparelho do jogador (para ficar liso), mas aqui a gente confere:
	  - DISTÂNCIA: não pode passar do que dá para correr no tempo que se passou;
	  - ESTRELAS: não pode passar das que existiam na pista (mesma semente, mesma pista).
	Corrida impossível não vale nada: nem estrelinhas, nem recorde.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Regras = require(ReplicatedStorage.Shared.Regras)
local Pista = require(ReplicatedStorage.Shared.Pista)
local Perfil = require(script.Parent.Perfil)
local Ranking = require(script.Parent.Ranking)

local Corridas = {}

local FOLGA_TEMPO = 2 -- segundos de tolerância (internet lenta)
local FOLGA_PISTA = 60 -- studs: o ímã puxa estrelas um pouco à frente

local ativas = {} -- [player] = corrida
local sorteio = Random.new()
local contador = 0

local function numeroBom(n)
	return typeof(n) == "number" and n == n and n >= 0 and n < 1e9
end

-- Quantas estrelas dava para pegar até a distância (com x2 depois do primeiro poder x2)
local function maximoEstrelas(corrida, dist)
	local ate = dist + FOLGA_PISTA
	while corrida.gerador.d < ate + 400 do
		local fileira = corrida.gerador:proxima()
		if fileira.poder and fileira.poder.tipo == "dobro" and not corrida.dobroEm then
			corrida.dobroEm = fileira.poder.d
		end
		for _, estrela in ipairs(fileira.estrelas) do
			table.insert(corrida.fila, estrela.d)
		end
	end
	local resto = {}
	for _, d in ipairs(corrida.fila) do
		if d <= ate then
			corrida.maximo += if corrida.dobroEm and d + FOLGA_PISTA >= corrida.dobroEm then 2 else 1
		else
			table.insert(resto, d)
		end
	end
	corrida.fila = resto
	return corrida.maximo
end

local function conferir(corrida, dist, estrelas)
	if not numeroBom(dist) or not numeroBom(estrelas) then
		return false
	end
	local tempo = os.clock() - corrida.inicio + FOLGA_TEMPO
	local limite = Regras.distanciaEm(tempo + corrida.adianto) * 1.03
	if dist > limite or dist < corrida.dist or estrelas < corrida.estrelas then
		return false
	end
	return estrelas <= maximoEstrelas(corrida, dist)
end

-- Entrega o prêmio. Não pode ter espera aqui dentro (evita prêmio em dobro).
local function pagar(player, corrida)
	local dados = Perfil.dados(player)
	if ativas[player] == corrida then
		ativas[player] = nil
	end
	if not dados or corrida.paga then
		return { valida = false, metros = 0, premio = 0, novoRecorde = false }
	end
	corrida.paga = true
	local metros = Regras.metros(corrida.dist)
	local premio = math.floor(corrida.estrelas)
	local novoRecorde = metros > dados.recorde
	dados.estrelas = math.min(dados.estrelas + premio, 1e9)
	dados.corridas += 1
	if novoRecorde then
		dados.recorde = metros
		Ranking.recorde(player, metros)
	end
	return { valida = true, metros = metros, premio = premio, novoRecorde = novoRecorde }
end

function Corridas.comecar(player)
	local dados = Perfil.esperar(player, 15)
	if not dados then
		return nil
	end
	-- recomeçou sem terminar: vale o que já tinha sido conferido
	if ativas[player] then
		pagar(player, ativas[player])
	end
	contador += 1
	local semente = sorteio:NextInteger(1, 2000000000)
	local impulso = dados.melhorias.impulso * Config.IMPULSO_METROS * Config.STUDS_POR_METRO
	local tutorial = dados.recorde < 150
	ativas[player] = {
		id = contador,
		inicio = os.clock(),
		adianto = Regras.tempoPara(impulso),
		gerador = Pista.nova(semente, impulso, tutorial),
		fila = {},
		maximo = 0,
		dobroEm = nil,
		dist = 0,
		estrelas = 0,
		paga = false,
	}
	return {
		id = contador,
		semente = semente,
		impulso = impulso,
		tutorial = tutorial,
		vidas = dados.melhorias.vida,
		perfil = Perfil.resumo(player),
	}
end

-- De tempos em tempos o aparelho conta onde está. Se o jogador sair, vale até aqui.
function Corridas.progresso(player, id, dist, estrelas)
	local corrida = ativas[player]
	if corrida and corrida.id == id and conferir(corrida, dist, estrelas) then
		corrida.dist = dist
		corrida.estrelas = estrelas
	end
end

function Corridas.terminar(player, id, dist, estrelas)
	local corrida = ativas[player]
	if not corrida or corrida.id ~= id then
		return nil
	end
	local resultado
	if conferir(corrida, dist, estrelas) then
		corrida.dist = dist
		corrida.estrelas = estrelas
		resultado = pagar(player, corrida)
	else
		ativas[player] = nil
		warn("[Corridas] Corrida recusada de " .. player.Name)
		resultado = { valida = false, metros = 0, premio = 0, novoRecorde = false }
	end
	resultado.perfil = Perfil.resumo(player)
	return resultado
end

function Corridas.sair(player)
	if ativas[player] then
		pagar(player, ativas[player])
	end
end

return Corridas
