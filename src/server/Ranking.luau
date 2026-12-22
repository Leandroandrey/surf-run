--[[
	Ranking: as melhores distâncias do jogo TODO (de todos os servidores).
	OrderedDataStore é uma lista que o Roblox já guarda em ordem.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Perfil = require(script.Parent.Perfil)

local Ranking = {}

local loja = nil
do
	local ok, erro = pcall(function()
		loja = DataStoreService:GetOrderedDataStore(Config.RANKING.loja .. (if RunService:IsStudio() then "_studio" else ""))
	end)
	if not ok then
		warn("[Ranking] Sem ranking mundial (jogo ainda não publicado?):", erro)
	end
end

local topo = {} -- { {userId, nome, metros} }
local nomes = {}
local pendentes = {} -- [userId] = metros esperando para gravar

local function nomeDe(userId)
	if nomes[userId] then
		return nomes[userId]
	end
	local ok, nome = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok and typeof(nome) == "string" then
		nomes[userId] = nome
		return nome
	end
	return "Corredor " .. userId
end

function Ranking.recorde(player, metros)
	if player.UserId > 0 then
		pendentes[player.UserId] = math.max(pendentes[player.UserId] or 0, metros)
	end
end

function Ranking.gravar()
	if not loja then
		return
	end
	local lista = pendentes
	pendentes = {}
	for userId, metros in pairs(lista) do
		local ok, erro = pcall(function()
			loja:UpdateAsync(tostring(userId), function(antigo)
				if typeof(antigo) == "number" and antigo >= metros then
					return nil
				end
				return metros
			end)
		end)
		if not ok then
			warn("[Ranking] Erro ao gravar, tento de novo depois:", erro)
			pendentes[userId] = math.max(pendentes[userId] or 0, metros)
		end
	end
end

local function ler()
	if not loja then
		return
	end
	local ok, erro = pcall(function()
		local pagina = loja:GetSortedAsync(false, Config.RANKING.quantos):GetCurrentPage()
		local novo = {}
		for _, item in ipairs(pagina) do
			local userId = tonumber(item.key)
			if userId then
				table.insert(novo, { userId = userId, nome = nomeDe(userId), metros = item.value })
			end
		end
		topo = novo
	end)
	if not ok then
		warn("[Ranking] Erro ao ler:", erro)
	end
end

-- Lista mundial misturada com quem está aqui agora (recorde novo aparece na hora)
function Ranking.lista()
	local porId = {}
	for _, item in ipairs(topo) do
		porId[item.userId] = { userId = item.userId, nome = item.nome, metros = item.metros }
	end
	for _, player in ipairs(Players:GetPlayers()) do
		local dados = Perfil.dados(player)
		if dados and dados.recorde > 0 then
			local item = porId[player.UserId]
			if not item or dados.recorde > item.metros then
				porId[player.UserId] = { userId = player.UserId, nome = player.Name, metros = dados.recorde }
			end
		end
	end
	local lista = {}
	for _, item in pairs(porId) do
		table.insert(lista, item)
	end
	table.sort(lista, function(a, b)
		if a.metros ~= b.metros then
			return a.metros > b.metros
		end
		return a.userId < b.userId
	end)
	while #lista > Config.RANKING.quantos do
		table.remove(lista)
	end
	return lista
end

function Ranking.iniciar()
	task.spawn(function()
		while true do
			Ranking.gravar()
			ler()
			task.wait(Config.RANKING.atualizar)
		end
	end)
end

return Ranking
