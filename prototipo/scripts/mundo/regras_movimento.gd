class_name RegrasMovimento
extends RefCounted
## Regras puras do movimento do Explorador (movimento-do-explorador.md, Formulas e Core Rules 1–4, 6;
## entrada-e-controle.md, regra 3). Sem estado: o Explorador e os testes chamam as mesmas funções.

## AGACHADO no fim para não mudar os valores dos outros (regra 1: agachado tem prioridade sobre correr).
enum Ritmo { PARADO, ANDAR, CORRER, AGACHADO }


## Vetor de movimento após a zona morta: zero abaixo dela, comprimento limitado a 1 (W + D = 1).
## Sem reescala: a intensidade é o quanto o analógico está empurrado (50% do curso = 0,5).
static func direcao_entrada(bruto: Vector2, zona_morta: float) -> Vector2:
	var comprimento := bruto.length()
	if comprimento <= 0.0 or comprimento < zona_morta:
		return Vector2.ZERO
	if comprimento > 1.0:
		return bruto / comprimento
	return bruto


## Pedido de correr (regra 1): Shift no teclado; no controle, analógico >= limiar (fim do curso).
static func quer_correr(intensidade: float, botao_correr: bool, eh_controle: bool, limiar: float) -> bool:
	if intensidade <= 0.0:
		return false
	return botao_correr or (eh_controle and intensidade >= limiar)


## Ritmo do quadro. Agachado tem prioridade (agachado e correndo = agachado); mirando nunca corre (regras 1 e 4).
static func ritmo(intensidade: float, correr: bool, mirando: bool, agachado: bool = false) -> Ritmo:
	if intensidade <= 0.0:
		return Ritmo.PARADO
	if agachado:
		return Ritmo.AGACHADO
	if correr and not mirando:
		return Ritmo.CORRER
	return Ritmo.ANDAR


## velocidade = v_ritmo × intensidade × (fator_mira se mirando). Teclado tem intensidade 1.
static func velocidade_alvo(r: Ritmo, intensidade: float, mirando: bool, aj: AjustesExploracao) -> float:
	var v := 0.0
	match r:
		Ritmo.ANDAR:
			v = aj.v_andar
		Ritmo.CORRER:
			v = aj.v_correr
		Ritmo.AGACHADO:
			v = aj.v_agachado
	return v * clampf(intensidade, 0.0, 1.0) * (aj.fator_mira if mirando else 1.0)


## Direção plana no mundo a partir da entrada 2D e do giro da câmera (frente = -Z girado pelo yaw).
static func direcao_mundo(direcao: Vector2, yaw: float) -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3(direcao.x, 0.0, direcao.y)


## Passo da velocidade horizontal: acelera até o alvo; desacelera quando o alvo é menor (parar sem deslizar).
static func acelerar(atual: Vector2, alvo: Vector2, delta: float, aceleracao: float, desaceleracao: float) -> Vector2:
	var taxa := desaceleracao if alvo.length() < atual.length() else aceleracao
	return atual.move_toward(alvo, taxa * delta)


## Velocidade vertical inicial para um pulo de altura fixa: sqrt(2 g h).
static func velocidade_pulo(altura: float, gravidade: float) -> float:
	return sqrt(2.0 * gravidade * altura)


## raio_ruido = raio_base × nivel_ruido(ritmo): 2,4 m agachado, 7,2 m andando, 16 m correndo; 0 parado.
static func raio_ruido(r: Ritmo, aj: AjustesExploracao) -> float:
	return aj.raio_ruido_base * nivel_ruido(r, aj)


static func nivel_ruido(r: Ritmo, aj: AjustesExploracao) -> float:
	match r:
		Ritmo.AGACHADO:
			return aj.nivel_agachado
		Ritmo.ANDAR:
			return aj.nivel_andar
		Ritmo.CORRER:
			return aj.nivel_correr
	return 0.0


## Segundos entre dois passos (eventos de ruído) no ritmo; 0 parado.
static func intervalo_passo(r: Ritmo, aj: AjustesExploracao) -> float:
	var n := 0.0
	match r:
		Ritmo.AGACHADO:
			n = aj.passos_agachado
		Ritmo.ANDAR:
			n = aj.passos_andar
		Ritmo.CORRER:
			n = aj.passos_correr
	return 1.0 / n if n > 0.0 else 0.0
