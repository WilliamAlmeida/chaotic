class_name RespostaSinal
extends Node
## Responder ao sinal da ilha partida: cada aperto cobre a lente da luneta e a abre de novo. Três vezes, e a resposta
## está dada. Usada na cena do final (CenaSinal) e depois, na luneta de sempre (TelaTelescopio).

## A lente foi coberta e aberta pela vez `n` (1 a VEZES).
signal cobriu(n: int)
signal respondeu

const VEZES := 3
const TEXTO := "Cobrir a lente"
const LADO_PONTO := 26.0
const FECHAR := 0.13
const COBERTA := 0.14
const ABRIR := 0.2

var feitas := 0
var dica: DicaInteracao

var _pontos: Control

var _raio := 0.5
## Callable(raio: float) que muda a abertura da lente.
var _abertura: Callable
var _ocupada := false


## `tela` recebe a dica do botão, `acima` px mais alta que a de sempre.
static func criar(pai: Node, tela: Node, raio: float, abertura: Callable, acima := 0.0) -> RespostaSinal:
	var r := RespostaSinal.new()
	r.name = "RespostaSinal"
	r._raio = raio
	r._abertura = abertura
	r.dica = DicaInteracao.criar(tela, &"confirmar")
	r.dica.offset_top -= acima
	r.dica.offset_bottom -= acima
	r._pontos = Control.new()
	r._pontos.custom_minimum_size = Vector2(LADO_PONTO * VEZES, LADO_PONTO)
	r._pontos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r._pontos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r._pontos.draw.connect(r._desenhar_pontos)
	r.dica.acrescentar(r._pontos)
	pai.add_child(r)
	r._escrever()
	return r


## Cobre a lente uma vez. false = ainda está abrindo da última, ou a resposta já foi dada.
func cobrir() -> bool:
	if _ocupada or feitas >= VEZES:
		return false
	_ocupada = true
	Som.tocar(&"ui_foco")
	var t := create_tween()
	t.tween_method(_abertura, _raio, 0.0, FECHAR).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_interval(COBERTA)
	t.tween_method(_abertura, 0.0, _raio, ABRIR).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(_descobriu)
	return true


## Começa outra resposta.
func recomecar() -> void:
	feitas = 0
	_escrever()


func _descobriu() -> void:
	_ocupada = false
	feitas += 1
	_escrever()
	cobriu.emit(feitas)
	if feitas >= VEZES:
		dica.esconder()
		respondeu.emit()


func _escrever() -> void:
	dica.mostrar(TEXTO)
	_pontos.queue_redraw()


## Uma bolinha por vez: cheia = já coberta.
func _desenhar_pontos() -> void:
	for i in VEZES:
		var c := Vector2(LADO_PONTO * (i + 0.5), LADO_PONTO * 0.5)
		if i < feitas:
			_pontos.draw_circle(c, 9.0, Tema.OURO_CLARO, true, -1.0, true)
		else:
			_pontos.draw_arc(c, 8.0, 0.0, TAU, 24, Tema.OURO_CLARO, 2.0, true)
