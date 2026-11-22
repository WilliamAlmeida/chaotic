class_name Energia
extends Node
## Energia (a vida do monstro) e o escudo do Cântico, que absorve dano antes dela.

signal esgotou
signal escudo_mudou(valor: float)

const DURACAO_ESCUDO := 8.0

var maximo := 100.0
var atual := 100.0
var escudo := 0.0
## Sala de Treino: quando a Energia zeraria, volta ao máximo (nunca esgota).
var infinita := false

var _escudo_t := 0.0


func iniciar(valor_maximo: float) -> void:
	maximo = valor_maximo
	atual = valor_maximo


func processar(delta: float) -> void:
	if _escudo_t > 0.0:
		_escudo_t -= delta
		if _escudo_t <= 0.0:
			remover_escudo()


func fracao() -> float:
	return atual / maximo


## O escudo absorve primeiro; retorna o que sobra para a Energia.
func absorver(valor: float) -> float:
	if escudo <= 0.0:
		return valor
	var absorvido := minf(escudo, valor)
	escudo -= absorvido
	if escudo <= 0.0:
		remover_escudo()
	else:
		escudo_mudou.emit(escudo)
	return valor - absorvido


func perder(valor: float) -> void:
	if atual <= 0.0:
		return
	atual = maxf(0.0, atual - valor)
	if atual <= 0.0 and infinita:
		atual = maximo
		return
	if atual <= 0.0:
		esgotou.emit()


func curar(valor: float) -> void:
	atual = minf(maximo, atual + valor)


func aplicar_escudo(valor: float) -> void:
	escudo = valor
	_escudo_t = DURACAO_ESCUDO
	escudo_mudou.emit(escudo)


func remover_escudo() -> void:
	escudo = 0.0
	_escudo_t = 0.0
	escudo_mudou.emit(0.0)
