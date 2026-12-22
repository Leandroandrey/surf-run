--[[
	Avatares: monta uma cópia do avatar de cada jogador (corpo, roupa e acessórios).
	A cópia fica em ReplicatedStorage/Avatares/<UserId>; o aparelho do jogador usa ela na corrida.
	Sempre em R15 (o corpo com joelhos e cotovelos), para as animações funcionarem.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Avatares = {}

local pasta = Instance.new("Folder")
pasta.Name = "Avatares"
pasta.Parent = ReplicatedStorage

local R15 = Enum.HumanoidRigType.R15

local function montar(descricao)
	local ok, modelo = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(descricao, R15)
	end)
	if not ok then
		-- nome antigo da mesma função
		ok, modelo = pcall(function()
			return Players:CreateHumanoidModelFromDescription(descricao, R15)
		end)
	end
	if ok then
		return modelo
	end
	warn("[Avatares] Não montei o avatar:", modelo)
	return nil
end

function Avatares.entrar(player)
	local modelo = nil
	for tentativa = 1, 2 do
		local ok, descricao = pcall(function()
			-- UserId negativo = jogador de teste do Studio
			return Players:GetHumanoidDescriptionFromUserId(math.max(player.UserId, 1))
		end)
		if ok and descricao then
			modelo = montar(descricao)
		end
		if modelo or player.Parent == nil then
			break
		end
		task.wait(tentativa)
	end
	if not modelo then
		modelo = montar(Instance.new("HumanoidDescription"))
	end
	if not modelo or player.Parent == nil then
		return -- o aparelho usa um boneco simples
	end
	for _, item in ipairs(modelo:GetDescendants()) do
		if item:IsA("LuaSourceContainer") then
			item:Destroy()
		end
	end
	modelo.Name = tostring(player.UserId)
	-- o aparelho espera chegar tudo antes de usar
	modelo:SetAttribute("Pecas", #modelo:GetDescendants())
	modelo.Parent = pasta
end

function Avatares.sair(player)
	local modelo = pasta:FindFirstChild(tostring(player.UserId))
	if modelo then
		modelo:Destroy()
	end
end

return Avatares
