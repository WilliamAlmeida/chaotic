class_name MarcadoresDeck
extends Control
## Os espaços do deck como marcadores: um por carta até o máximo, cheios conforme a quantidade. Os do mínimo
## vêm primeiro, sublinhados e com a legenda "mínimo"; os que ainda faltam para o mínimo ficam em vermelho.
## Passou do máximo: tudo vermelho e "+N" no fim.

const PASSO := 34.0
const RAIO := 12.0
## Folga entre o grupo do mínimo e os demais.
const FOLGA := 12.0

var _quantidade := 0
var _minimo := 3
var _maximo := 8


## Quantidade de poderes no deck e os limites dos ajustes.
func definir(quantidade: int, minimo: int, maximo: int) -> void:
	_quantidade = quantidade
	_minimo = minimo
	_maximo = maximo
	custom_minimum_size.x = _maximo * PASSO + FOLGA + 44.0
	queue_redraw()


func _centro(i: int) -> Vector2:
	var x := RAIO + 2.0 + i * PASSO
	if i >= _minimo:
		x += FOLGA
	return Vector2(x, RAIO + 2.0)


func _draw() -> void:
	var estourou := _quantidade > _maximo
	for i in _maximo:
		var c := _centro(i)
		var forma := Icones.octogono(c, RAIO)
		if i < _quantidade:
			draw_colored_polygon(forma, EstiloPasta.COR_ERRO if estourou else EstiloPasta.COR_DECK)
			draw_polyline(Icones.fechar(forma), Icones.CONTORNO, 2.0, true)
		else:
			var falta := i < _minimo
			draw_colored_polygon(forma, Color("#0a0f17"))
			draw_polyline(Icones.fechar(forma), EstiloPasta.COR_ERRO if falta else Color(Tema.TEXTO_SUAVE, 0.55),
				2.5 if falta else 2.0, true)
	# Sublinhado e legenda do mínimo.
	var inicio := _centro(0).x - RAIO
	var fim := _centro(_minimo - 1).x + RAIO if _minimo > 0 else inicio
	var y := RAIO * 2.0 + 8.0
	var cor_minimo := EstiloPasta.COR_ERRO if _quantidade < _minimo else Color(Tema.OURO, 0.8)
	if _minimo > 0:
		draw_line(Vector2(inicio, y), Vector2(fim, y), cor_minimo, 2.0)
		draw_line(Vector2(inicio, y - 4), Vector2(inicio, y), cor_minimo, 2.0)
		draw_line(Vector2(fim, y - 4), Vector2(fim, y), cor_minimo, 2.0)
	if estourou:
		Tema.texto(self, Tema.fonte("numero"), Vector2(_centro(_maximo - 1).x + RAIO + 8.0, RAIO + 12.0),
			"+%d" % (_quantidade - _maximo), 28, EstiloPasta.COR_ERRO)
