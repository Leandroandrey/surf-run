-- Main: liga tudo no servidor. A pista é desenhada no aparelho de cada jogador.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Perfil = require(script.Parent.Perfil)
local Ranking = require(script.Parent.Ranking)
local Corridas = require(script.Parent.Corridas)
local Avatares = require(script.Parent.Avatares)

local remotes = ReplicatedStorage:WaitForChild("Remotes")

-- O avatar não nasce do jeito normal: o módulo Avatares manda uma cópia dele para a corrida
Players.CharacterAutoLoads = false

-- a corrida é no mar: tira o chão que vem no modelo Baseplate
for _, nome in ipairs({ "Baseplate", "SpawnLocation" }) do
	local item = workspace:FindFirstChild(nome)
	if item then
		item:Destroy()
	end
end

remotes.Corrida.OnServerInvoke = function(player, acao, id, dist, estrelas)
	if acao == "comecar" then
		return Corridas.comecar(player)
	elseif acao == "terminar" then
		return Corridas.terminar(player, id, dist, estrelas)
	end
	return nil
end

remotes.Progresso.OnServerEvent:Connect(Corridas.progresso)

remotes.Loja.OnServerInvoke = function(player, tipo, id)
	local ok, mensagem = Perfil.comprar(player, tipo, id)
	return { ok = ok, mensagem = mensagem, perfil = Perfil.resumo(player) }
end

remotes.Ranking.OnServerInvoke = function()
	return Ranking.lista()
end

local function entrou(player)
	if player.Character then
		player.Character:Destroy()
	end
	task.spawn(Avatares.entrar, player)
	Perfil.entrar(player)
end

Players.PlayerAdded:Connect(entrou)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(entrou, player)
end

Players.PlayerRemoving:Connect(function(player)
	Avatares.sair(player)
	Corridas.sair(player)
	Perfil.sair(player)
end)

-- Servidor fechando: salva todo mundo antes
game:BindToClose(function()
	local faltam = 1
	task.spawn(function()
		Ranking.gravar()
		faltam -= 1
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		faltam += 1
		task.spawn(function()
			Corridas.sair(player)
			Perfil.sair(player)
			faltam -= 1
		end)
	end
	local limite = os.clock() + 25
	while faltam > 0 and os.clock() < limite do
		task.wait(0.1)
	end
	Ranking.gravar()
end)

Perfil.iniciar()
Ranking.iniciar()
print("[Surf Run] Servidor pronto!")
