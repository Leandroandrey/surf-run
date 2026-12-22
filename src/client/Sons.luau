--[[
	Sons: efeitos e a musiquinha do jogo.

	Usa só sons que já vêm dentro do Roblox. A música é ORIGINAL: um bipe curtinho
	tocado em várias alturas, seguindo as notas da tabela MELODIA.
]]

local SoundService = game:GetService("SoundService")

local Sons = { ligado = true }

local pasta = Instance.new("Folder")
pasta.Name = "SonsCorrida"
pasta.Parent = SoundService

local function som(arquivo, volume, velocidade)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/" .. arquivo
	s.Volume = volume
	s.PlaybackSpeed = velocidade or 1
	s.Parent = pasta
	return s
end

local efeitos = {
	pulo = som("action_jump.mp3", 0.35, 1.25),
	pouso = som("action_jump_land.mp3", 0.3, 1.2),
	desliza = som("action_falling.ogg", 0.25, 1.8),
	bate = som("impact_explosion_03.mp3", 0.45, 1.5),
	estoura = som("impact_water.mp3", 0.4, 1.5),
	mola = som("action_jump.mp3", 0.6, 0.8),
}
-- vários iguais para as estrelas não cortarem o som umas das outras
local bipes = {}
for i = 1, 8 do
	bipes[i] = som("volume_slider.ogg", 0.3)
end
local vez = 0

-- nota em semitons (0 = normal, 12 = uma oitava acima)
local function bipe(nota, volume)
	if not Sons.ligado then
		return
	end
	vez = vez % #bipes + 1
	local s = bipes[vez]
	s.PlaybackSpeed = 2 ^ (nota / 12)
	s.Volume = volume
	s:Play()
end

local ESCALA = { 0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24 }
local seguidas = 0
local ultima = 0

-- estrelas seguidas sobem a escala
function Sons.estrela()
	local agora = os.clock()
	seguidas = if agora - ultima < 0.8 then math.min(seguidas + 1, #ESCALA) else 1
	ultima = agora
	bipe(ESCALA[seguidas], 0.4)
end

function Sons.acorde(notas)
	task.spawn(function()
		for _, nota in ipairs(notas) do
			bipe(nota, 0.5)
			task.wait(0.09)
		end
	end)
end

function Sons.tocar(nome)
	if Sons.ligado and efeitos[nome] then
		efeitos[nome].TimePosition = 0
		efeitos[nome]:Play()
	end
	if nome == "desliza" then
		-- o arquivo é comprido: corta depois do escorregão
		task.delay(0.5, function()
			efeitos.desliza:Stop()
		end)
	end
end

function Sons.alternar()
	Sons.ligado = not Sons.ligado
	return Sons.ligado
end

-- -99 = pausa
local MELODIA = {
	0, 4, 7, 4, 9, 7, 4, -99, 2, 4, 7, 9, 7, 4, 2, -99,
	0, 4, 7, 12, 9, 7, 9, -99, 7, 4, 2, 4, 0, -99, 0, -99,
	9, 12, 14, 12, 9, 7, 9, -99, 7, 9, 12, 9, 7, 4, 7, -99,
	4, 7, 9, 7, 4, 2, 0, -99, 2, 4, 2, 0, -3, 0, 0, -99,
}

-- velocidade() devolve de 0 a 1; tocando() diz se é hora de ter música
function Sons.musica(velocidade, tocando)
	task.spawn(function()
		local i = 0
		while true do
			i = i % #MELODIA + 1
			if tocando() then
				if MELODIA[i] ~= -99 then
					bipe(MELODIA[i] - 5, 0.13)
				end
				if i % 4 == 1 then
					bipe(MELODIA[i - i % 16 + 1] - 17, 0.16)
				end
			end
			task.wait(0.21 - 0.05 * velocidade())
		end
	end)
end

return Sons
