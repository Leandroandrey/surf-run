--[[
	Controles: teclado (setas ou WASD), controle de videogame e dedo na tela.
	No celular o movimento vale assim que o dedo desliza, sem esperar soltar.
	Ações: "esquerda", "direita", "pular", "deslizar", "confirmar"
]]

local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")

local Controles = {}

local K = Enum.KeyCode
local TECLAS = {
	[K.Left] = "esquerda", [K.A] = "esquerda", [K.DPadLeft] = "esquerda",
	[K.Right] = "direita", [K.D] = "direita", [K.DPadRight] = "direita",
	[K.Up] = "pular", [K.W] = "pular", [K.DPadUp] = "pular", [K.Space] = "pular", [K.ButtonA] = "pular",
	[K.Down] = "deslizar", [K.S] = "deslizar", [K.DPadDown] = "deslizar", [K.ButtonB] = "deslizar",
	[K.Return] = "confirmar",
}

-- fn(acao) devolve true se usou a tecla
function Controles.iniciar(fn)
	local teclas = {}
	for tecla in pairs(TECLAS) do
		table.insert(teclas, tecla)
	end
	-- com prioridade alta e sem atrapalhar quem está digitando no chat
	ContextActionService:BindActionAtPriority("CorridaTeclas", function(_, estado, objeto)
		if estado ~= Enum.UserInputState.Begin then
			return Enum.ContextActionResult.Pass
		end
		local usou = fn(TECLAS[objeto.KeyCode])
		return if usou then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass
	end, false, 3000, table.unpack(teclas))

	local toques = {} -- [toque] = onde começou
	local function mexeu(objeto)
		local inicio = toques[objeto]
		if not inicio then
			return
		end
		local dif = Vector2.new(objeto.Position.X, objeto.Position.Y) - inicio
		local minimo = 26
		if dif.Magnitude < minimo then
			return
		end
		if math.abs(dif.X) > math.abs(dif.Y) then
			fn(if dif.X > 0 then "direita" else "esquerda")
		else
			fn(if dif.Y > 0 then "deslizar" else "pular")
		end
		-- um gesto por deslizada: precisa levantar o dedo para o próximo
		toques[objeto] = nil
	end
	UserInputService.InputBegan:Connect(function(objeto, noBotao)
		if objeto.UserInputType == Enum.UserInputType.Touch and not noBotao then
			toques[objeto] = Vector2.new(objeto.Position.X, objeto.Position.Y)
		end
	end)
	UserInputService.InputChanged:Connect(function(objeto)
		if objeto.UserInputType == Enum.UserInputType.Touch then
			mexeu(objeto)
		end
	end)
	UserInputService.InputEnded:Connect(function(objeto)
		toques[objeto] = nil
	end)
end

return Controles
