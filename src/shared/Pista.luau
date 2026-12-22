--[[
	Pista: sorteia os pedaços da corrida (obstáculos, estrelas, poderes).

	A mesma "semente" sempre dá a mesma pista. O cliente usa para desenhar e o
	servidor usa para saber quantas estrelas existiam até onde o jogador chegou.

	Sempre existe um caminho seguro: ele muda no máximo uma pista por fileira e
	nunca passa por um obstáculo "cheio".

	Tipos de obstáculo:
	  "baixo" -> pule      "alto" -> deslize      "cheio" -> troque de pista
]]

local Config = require(script.Parent.Config)
local Regras = require(script.Parent.Regras)
local C = Config.CORRIDA

local Pista = {}
Pista.__index = Pista

Pista.VARIANTES = {
	baixo = { "castelo", "caranguejo" },
	alto = { "toldo", "tubarao" },
	cheio = { "salvaVidas", "barco", "polvo" },
}

function Pista.nova(semente, inicio, tutorial)
	local self = setmetatable({}, Pista)
	self.estado = semente % 2147483646 + 1
	self.d = inicio
	self.n = 0
	self.seguro = 2
	self.tutorial = tutorial
	self.respiro = true
	self.proximoPoder = 7
	self.proximaMola = 16
	return self
end

-- sorteio próprio (0 até 1): dá igual em qualquer aparelho
function Pista:sorte()
	self.estado = self.estado * 16807 % 2147483647
	return self.estado / 2147483647
end

function Pista:inteiro(a, b)
	return a + math.floor(self:sorte() * (b - a + 1))
end

function Pista:proxima()
	self.n = self.n + 1
	local dificuldade = math.clamp(self.d / C.distanciaDificil, 0, 1)
	local vel = Regras.velocidade(self.d)
	local intervalo = vel * (C.intervaloFacil + (C.intervaloDificil - C.intervaloFacil) * dificuldade)
	if self.respiro then
		intervalo = vel * 2.2
		self.respiro = false
	end
	local d = self.d + intervalo
	local antes = self.seguro
	self.d = d

	local fileira = { d = d, celulas = { "", "", "" }, variantes = { "", "", "" }, estrelas = {}, poder = nil, mola = nil, dica = nil }

	-- BOIA-MOLA: pulo gigante com um arco de estrelas no céu
	if self.n >= self.proximaMola then
		self.proximaMola = self.n + self:inteiro(16, 24)
		self.respiro = true
		fileira.mola = antes
		local g = 8 * C.alturaMola / C.tempoMola ^ 2
		for k = 1, 9 do
			local t = C.tempoMola * k / 10
			local altura = g * C.tempoMola / 2 * t - g * t * t / 2
			table.insert(fileira.estrelas, { faixa = antes, d = d + vel * t, y = altura + 2 })
		end
		return fileira
	end

	-- caminho seguro: fica ou anda uma pista
	local seguro = math.clamp(antes + self:inteiro(-1, 1), 1, 3)
	self.seguro = seguro

	local sorteado = self:sorte()
	local chanceAcao = 0.4 + 0.3 * dificuldade
	if sorteado < chanceAcao * 0.55 then
		fileira.celulas[seguro] = "baixo"
	elseif sorteado < chanceAcao then
		fileira.celulas[seguro] = "alto"
	end
	local chanceCheio = 0.4 + 0.3 * dificuldade
	for faixa = 1, 3 do
		local s = self:sorte()
		if faixa ~= seguro then
			if s < chanceCheio then
				fileira.celulas[faixa] = "cheio"
			elseif s < chanceCheio + 0.15 then
				fileira.celulas[faixa] = "baixo"
			elseif s < chanceCheio + 0.27 then
				fileira.celulas[faixa] = "alto"
			end
		end
	end

	-- primeiras fileiras para quem está aprendendo
	if self.tutorial and self.n <= 3 then
		if self.n == 1 then
			fileira.celulas = { "baixo", "baixo", "baixo" }
			fileira.dica = "baixo"
		elseif self.n == 2 then
			fileira.celulas = { "alto", "alto", "alto" }
			fileira.dica = "alto"
		else
			fileira.celulas = { "cheio", "cheio", "cheio" }
			fileira.celulas[seguro] = ""
			fileira.dica = "cheio"
		end
		if self.n < 3 then
			self.seguro = antes
			seguro = antes
		end
	end

	for faixa = 1, 3 do
		local opcoes = Pista.VARIANTES[fileira.celulas[faixa]]
		local s = self:sorte()
		if opcoes then
			fileira.variantes[faixa] = opcoes[1 + math.floor(s * #opcoes)]
		end
	end

	-- estrelas mostram o caminho seguro (em arco quando é para pular)
	if self:sorte() < 0.75 then
		local celula = fileira.celulas[seguro]
		local g = 8 * C.alturaPulo / C.tempoPulo ^ 2
		for k = -2, 2 do
			local t = k * 0.09
			local y = 2.2
			if celula == "baixo" then
				y = C.alturaPulo - g * t * t / 2 + 1.5
			elseif celula == "alto" then
				y = 1.3
			end
			table.insert(fileira.estrelas, { faixa = seguro, d = d + vel * t, y = y })
		end
	end

	if self.n >= self.proximoPoder then
		self.proximoPoder = self.n + self:inteiro(10, 16)
		local tipo = Config.ORDEM_PODERES[self:inteiro(1, #Config.ORDEM_PODERES)]
		fileira.poder = { tipo = tipo, faixa = antes, d = d - intervalo * 0.55, y = 3 }
	end
	return fileira
end

return Pista
