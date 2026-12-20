class_name RegrasTransformacao
extends RefCounted
## Regra pura da transformação na entrada da luta (H6): se ela roda, quanto dura e o que cada peça mostra num
## instante. Sem nó, sem cena e sem relógio: TransformacaoEntrada e TransformacaoLutador só aplicam o resultado,
## e os testes chamam estas funções direto.

enum Modo {
	## Sem efeito: simulação, headless ou duração zerada (os testes de luta não mudam nada).
	DESLIGADA,
	## Pessoa, varredura, grade, clarão e criatura (começo da luta).
	COMPLETA,
	## Só a criatura montando e sendo revelada (Sala de Treino).
	RAPIDA,
}


## Qual versão roda. `duracao_completa` <= 0 desliga o efeito (parâmetro dos testes e das capturas).
static func modo(simulacao: bool, headless: bool, modo_treino: bool, aj: AjustesTransformacao,
		reentrada := false) -> Modo:
	if simulacao or headless:
		return Modo.DESLIGADA
	# Reentrada (começo dos rounds 2 e 3): sempre a versão rápida, a criatura "recarrega".
	if modo_treino or reentrada:
		return Modo.RAPIDA if aj.duracao_rapida > 0.0 else Modo.DESLIGADA
	return Modo.COMPLETA if aj.duracao_completa > 0.0 else Modo.DESLIGADA


## Duração do efeito (s). Nunca passa da `janela` (a espera da abertura que já existe: o nome do Local), então o
## controle é liberado no mesmo instante de sempre.
static func duracao(m: Modo, aj: AjustesTransformacao, janela: float) -> float:
	match m:
		Modo.COMPLETA:
			return clampf(aj.duracao_completa, 0.0, maxf(janela, 0.0))
		Modo.RAPIDA:
			return clampf(aj.duracao_rapida, 0.0, maxf(janela, 0.0))
	return 0.0


## Fração (0 a 1) da sequência depois de `decorrido` segundos; pular leva direto ao fim.
static func fracao(decorrido: float, duracao_total: float, pulada: bool) -> float:
	if pulada or duracao_total <= 0.0:
		return 1.0
	return clampf(decorrido / duracao_total, 0.0, 1.0)


## O A só pula depois da carência (o A que confirmou a luta não pula sem querer) e antes do fim.
static func pode_pular(decorrido: float, aj: AjustesTransformacao, concluida: bool) -> bool:
	return not concluida and decorrido >= aj.carencia_pular


## A espera da abertura termina quando o tempo acaba ou quando o jogador pulou a transformação.
static func espera_acabou(restante: float, pulada: bool) -> bool:
	return restante <= 0.0 or pulada


## O que cada peça mostra na fração `u` (0 a 1). Chaves:
## - pessoa_visivel (bool); varredura_pessoa (0 = linha nos pés, 1 = na cabeça); pixels_pessoa (0 a 1, quanto da
##   grade da pessoa já se desfez)
## - clarao (0 a 1)
## - criatura_visivel (bool); montagem (0 a 1, quanto da grade da criatura já se montou); revelacao (0 = toda grade,
##   1 = toda criatura de verdade; a linha desce da cabeça aos pés)
## - aneis (0 a 1, força dos anéis, do círculo no chão e da coluna); altura_aneis (0 = pés, 1 = cabeça)
## - camera (0 = câmera da abertura, 1 = câmera da luta)
## - concluida (bool)
static func estado(u: float, m: Modo, aj: AjustesTransformacao) -> Dictionary:
	u = clampf(u, 0.0, 1.0)
	if m == Modo.DESLIGADA or u >= 1.0:
		return _final()
	if m == Modo.RAPIDA:
		return _estado_rapido(u, aj)
	var e := {}
	var varre := _faixa(u, aj.fim_pose, aj.fim_varredura_pessoa)
	e["pessoa_visivel"] = u < aj.pico_clarao
	e["varredura_pessoa"] = varre
	e["pixels_pessoa"] = _faixa(u, aj.fim_varredura_pessoa, aj.fim_pixels_pessoa)
	e["clarao"] = _pulso(u, aj.pico_clarao, aj.largura_clarao)
	e["criatura_visivel"] = u >= aj.pico_clarao
	e["montagem"] = _faixa(u, aj.pico_clarao, aj.fim_montagem)
	var revela := _faixa(u, aj.fim_montagem, aj.fim_revelacao)
	e["revelacao"] = revela
	# Os anéis acendem com a varredura, seguem a linha (sobem na pessoa, descem na criatura) e se apagam no fim.
	var entra := _faixa(u, 0.0, aj.fim_pose)
	var sai := 1.0 - _faixa(u, aj.fim_revelacao, 1.0)
	e["aneis"] = entra * sai
	e["altura_aneis"] = varre if u < aj.pico_clarao else 1.0 - revela
	e["camera"] = _suave(_faixa(u, aj.inicio_volta_camera, 1.0))
	e["concluida"] = false
	return e


static func _estado_rapido(u: float, aj: AjustesTransformacao) -> Dictionary:
	var revela := _faixa(u, aj.rapida_fim_montagem, aj.rapida_fim_revelacao)
	return {
		"pessoa_visivel": false,
		"varredura_pessoa": 0.0,
		"pixels_pessoa": 1.0,
		"clarao": _pulso(u, aj.rapida_pico_clarao, aj.rapida_pico_clarao),
		"criatura_visivel": true,
		"montagem": _faixa(u, 0.0, aj.rapida_fim_montagem),
		"revelacao": revela,
		"aneis": 1.0 - _faixa(u, aj.rapida_fim_revelacao, 1.0),
		"altura_aneis": 1.0 - revela,
		"camera": 1.0,
		"concluida": false,
	}


static func _final() -> Dictionary:
	return {
		"pessoa_visivel": false, "varredura_pessoa": 1.0, "pixels_pessoa": 1.0, "clarao": 0.0,
		"criatura_visivel": true, "montagem": 1.0, "revelacao": 1.0, "aneis": 0.0, "altura_aneis": 0.0,
		"camera": 1.0, "concluida": true,
	}


## Cor da grade digital de um lado, a partir da cor da criatura: viva e clara; criatura cinzenta usa a cor neutra.
static func cor_digital(cor_criatura: Color, aj: AjustesTransformacao) -> Color:
	if cor_criatura.s < 0.15:
		return aj.cor_neutra
	return Color.from_hsv(cor_criatura.h, clampf(cor_criatura.s, 0.72, 0.9), 1.0)


## 0 antes de `a`, 1 depois de `b`, linear entre os dois.
static func _faixa(u: float, a: float, b: float) -> float:
	if b <= a:
		return 1.0 if u >= a else 0.0
	return clampf((u - a) / (b - a), 0.0, 1.0)


## Pulso triangular com pico 1 em `centro` e meia largura `largura`.
static func _pulso(u: float, centro: float, largura: float) -> float:
	if largura <= 0.0:
		return 0.0
	return clampf(1.0 - absf(u - centro) / largura, 0.0, 1.0)


static func _suave(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)
