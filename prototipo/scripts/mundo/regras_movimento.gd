class_name RegrasMovimento
extends RefCounted
## Regras puras do movimento do Explorador (movimento-do-explorador.md, Formulas e Core Rules 1–4, 6;
## entrada-e-controle.md, regra 3). Sem estado: o Explorador e os testes chamam as mesmas funções.

enum Ritmo { PARADO, ANDAR, CORRER }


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


## Ritmo do quadro. Mirando nunca corre (regra 4).
static func ritmo(intensidade: float, correr: bool, mirando: bool) -> Ritmo:
	if intensidade <= 0.0:
		return Ritmo.PARADO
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
