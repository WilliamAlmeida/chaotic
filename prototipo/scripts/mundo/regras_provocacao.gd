class_name RegrasProvocacao
extends RefCounted
## Regras puras da Provocação (design/gdd/provocacao-e-estimulos.md, Formulas e regras 3, 8, 16).
## Funções estáticas: os números chegam por parâmetro (AjustesExploracao emite, AjustesCriatura consome).

## Faixas da escala de intensidade percebida (regra 3).
const NENHUMA: StringName = &"nenhuma"
const NOTAR: StringName = &"notar"
const INVESTIGAR: StringName = &"investigar"
const REAGIR: StringName = &"reagir"
## O estímulo chegou com a criatura "Reagindo": descartado, mas conta para a habituação (regra 16, A5).
const DESCARTADO: StringName = &"descartado"


## intensidade_percebida = intensidade × (1 − d / raio) × base_habito^n. raio <= 0 (impacto_direto): d = 0.
static func intensidade_percebida(intensidade: float, distancia: float, raio: float, n_anteriores: int,
		base_habito: float) -> float:
	var f_dist: float = 1.0
	if raio > 0.0:
		f_dist = clampf(1.0 - distancia / raio, 0.0, 1.0)
	return clampf(intensidade * f_dist * pow(base_habito, float(maxi(0, n_anteriores))), 0.0, 1.0)


## Faixa da intensidade percebida: < limiar_investigar notar; < limiar_reagir investigar; senão reagir.
static func faixa(percebida: float, limiar_investigar: float, limiar_reagir: float) -> StringName:
	if percebida <= 0.0:
		return NENHUMA
	if percebida < limiar_investigar:
		return NOTAR
	if percebida < limiar_reagir:
		return INVESTIGAR
	return REAGIR


## Quantos estímulos de `tempos` caem na janela [agora − janela, agora] (habituação, regra 16).
static func contar_recentes(tempos: PackedFloat64Array, agora: float, janela: float) -> int:
	var n: int = 0
	for t: float in tempos:
		if agora - t <= janela:
			n += 1
	return n


## Distância até onde um estímulo de raio `raio` ainda chega a `limiar` (sem habituação): raio × (1 − limiar / i).
static func distancia_limite(intensidade: float, raio: float, limiar: float) -> float:
	if intensidade <= 0.0 or limiar > intensidade:
		return 0.0
	return raio * (1.0 - limiar / intensidade)


## v0 = sqrt(g × alcance_max): velocidade fixa do arremesso (alcance máximo a 45°).
static func velocidade_inicial(gravidade: float, alcance_max: float) -> float:
	return sqrt(maxf(0.0, gravidade * alcance_max))


## Ponto de queda preso em alcance_max no plano, na direção da mira (Edge Cases).
static func limitar_alvo(origem: Vector3, alvo: Vector3, alcance_max: float) -> Vector3:
	var plano := Vector2(alvo.x - origem.x, alvo.z - origem.z)
	var d: float = plano.length()
	if d <= alcance_max or d <= 0.0:
		return alvo
	var k: float = alcance_max / d
	return Vector3(origem.x + plano.x * k, alvo.y, origem.z + plano.y * k)


## Velocidade de lançamento para a pedra cair em `alvo` com v0 fixo (arco baixo). Sem solução (alvo alto ou
## longe demais): 45° na direção do alvo.
static func velocidade_lancamento(origem: Vector3, alvo: Vector3, v0: float, gravidade: float) -> Vector3:
	var d: Vector3 = alvo - origem
	var dx: float = Vector2(d.x, d.z).length()
	if dx < 0.05 or v0 <= 0.0 or gravidade <= 0.0:
		return Vector3.ZERO
	var v2: float = v0 * v0
	var disc: float = v2 * v2 - gravidade * (gravidade * dx * dx + 2.0 * d.y * v2)
	var tangente: float = 1.0
	if disc >= 0.0:
		tangente = (v2 - sqrt(disc)) / (gravidade * dx)
	var angulo: float = atan(tangente)
	var h := Vector3(d.x, 0.0, d.z) / dx
	return h * (v0 * cos(angulo)) + Vector3.UP * (v0 * sin(angulo))


## Posição balística no tempo t.
static func ponto_trajetoria(origem: Vector3, velocidade: Vector3, gravidade: float, t: float) -> Vector3:
	return origem + velocidade * t + Vector3.DOWN * (0.5 * gravidade * t * t)


## Tempo de voo até a distância plana do alvo (s).
static func tempo_voo(origem: Vector3, alvo: Vector3, velocidade: Vector3) -> float:
	var vh: float = Vector2(velocidade.x, velocidade.z).length()
	if vh <= 0.001:
		return 0.0
	return Vector2(alvo.x - origem.x, alvo.z - origem.z).length() / vh
