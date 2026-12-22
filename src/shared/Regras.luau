--[[
	Regras: contas usadas pelo CLIENTE (para correr) e pelo SERVIDOR (para conferir).
	A velocidade depende só da distância, então o servidor sabe até onde
	dá para chegar em um certo tempo.
]]

local Config = require(script.Parent.Config)
local C = Config.CORRIDA

local Regras = {}

-- velocidade (studs/s) quando já se correu d studs
function Regras.velocidade(d)
	return math.min(C.velMaxima, math.sqrt(C.velInicial ^ 2 + 2 * C.aceleracao * math.max(d, 0)))
end

-- a maior distância possível (studs) em t segundos
function Regras.distanciaEm(t)
	t = math.max(t, 0)
	local ate = (C.velMaxima - C.velInicial) / C.aceleracao
	if t <= ate then
		return C.velInicial * t + C.aceleracao * t * t / 2
	end
	return C.velInicial * ate + C.aceleracao * ate * ate / 2 + C.velMaxima * (t - ate)
end

-- o contrário: em quanto tempo se chega à distância d
function Regras.tempoPara(d)
	local ate = (C.velMaxima - C.velInicial) / C.aceleracao
	local dAte = Regras.distanciaEm(ate)
	if d <= dAte then
		return (math.sqrt(C.velInicial ^ 2 + 2 * C.aceleracao * math.max(d, 0)) - C.velInicial) / C.aceleracao
	end
	return ate + (d - dAte) / C.velMaxima
end

function Regras.metros(studs)
	return math.floor(studs / Config.STUDS_POR_METRO)
end

function Regras.melhoria(id)
	for _, m in ipairs(Config.MELHORIAS) do
		if m.id == id then
			return m
		end
	end
	return nil
end

function Regras.prancha(id)
	for _, p in ipairs(Config.PRANCHAS) do
		if p.id == id then
			return p
		end
	end
	return nil
end

function Regras.duracao(poder, nivel)
	local p = Config.PODERES[poder]
	return p.base + p.porNivel * nivel
end

-- 12345 -> "12.345"
function Regras.numero(n)
	local texto = tostring(math.floor(n))
	local saida = ""
	while #texto > 3 do
		saida = "." .. string.sub(texto, -3) .. saida
		texto = string.sub(texto, 1, -4)
	end
	return texto .. saida
end

return Regras
