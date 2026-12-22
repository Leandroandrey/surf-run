--[[
	Tela: faz a interface caber em qualquer aparelho (celular deitado, em pé, tablet e PC).
	  Tela.observar(fn)               -> chama fn(tamanho) agora e quando a tela mudar
	  Tela.caber(gui, larg, alt, max) -> encolhe o item para caber em larg x alt
	  Tela.escalar(gui)               -> encolhe um item do placar em telas pequenas
]]

local GuiService = game:GetService("GuiService")

local Tela = {}
local ouvintes = {}

function Tela.tamanho()
	local camera = workspace.CurrentCamera
	local vista = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local cima, baixo = GuiService:GetGuiInset()
	return Vector2.new(math.max(vista.X, 200), math.max(vista.Y - cima.Y - baixo.Y, 150))
end

function Tela.emPe()
	local t = Tela.tamanho()
	return t.Y > t.X
end

function Tela.observar(fn)
	table.insert(ouvintes, fn)
	fn(Tela.tamanho())
end

local function avisar()
	for _, fn in ipairs(ouvintes) do
		fn(Tela.tamanho())
	end
end

local conexao = nil
local function ligar()
	if conexao then
		conexao:Disconnect()
		conexao = nil
	end
	local camera = workspace.CurrentCamera
	if camera then
		conexao = camera:GetPropertyChangedSignal("ViewportSize"):Connect(avisar)
		avisar()
	end
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(ligar)
ligar()

function Tela.caber(gui, largura, altura, maximo)
	local escala = Instance.new("UIScale")
	escala.Parent = gui
	Tela.observar(function(t)
		escala.Scale = math.clamp(math.min((t.X - 16) / largura, (t.Y - 12) / altura), 0.3, maximo or 1)
	end)
	return escala
end

function Tela.escalar(gui)
	local escala = Instance.new("UIScale")
	escala.Parent = gui
	Tela.observar(function(t)
		escala.Scale = math.clamp(math.min(t.X, t.Y) / 650, 0.6, 1)
	end)
	return escala
end

return Tela
