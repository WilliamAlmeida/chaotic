class_name MarcasTelescopio
extends Control
## Marcas desenhadas sobre a lente (TelaTelescopio): um "?" em cima de cada ilha à vista e, na beira da lente, uma seta
## para a ilha mais próxima de cada lado que está fora dela. A ilha centralizada não leva marca (o painel já fala dela).

const LADO := 15.0

var palco: PalcoTelescopio
## Raio da lente (px).
var raio_lente := 400.0

var _tempo := 0.0


func _process(delta: float) -> void:
	_tempo += delta
	queue_redraw()


## A ilha `i` aparece dentro da lente?
func a_vista(i: int) -> bool:
	return palco.na_frente(i) and palco.ponto(i).distance_to(size * 0.5) < raio_lente * 0.92


## Ilha para onde a seta do `lado` (-1 esquerda, 1 direita) aponta (-1 se não há).
func ilha_da_seta(lado: int) -> int:
	var melhor := -1
	var menor := INF
	for i in palco.quantas():
		var dx := palco.desvio(i).x * lado
		if dx > 0.0 and dx < menor and not a_vista(i):
			menor = dx
			melhor = i
	return melhor


func _draw() -> void:
	if palco == null:
		return
	var centro := size * 0.5
	for i in palco.quantas():
		if i != palco.centralizada() and a_vista(i):
			var p := palco.ponto_acima(i)
			if p.distance_to(centro) < raio_lente * 0.9:
				_interrogacao(p + Vector2(0, sin(_tempo * 2.2 + i) * 4.0))
	for lado: int in [-1, 1]:
		var i := ilha_da_seta(lado)
		if i >= 0:
			var d := palco.desvio(i)
			_seta(centro, Vector2(d.x, -d.y).normalized())


func _interrogacao(p: Vector2) -> void:
	var l := LADO * 1.35
	var pontos := PackedVector2Array([p + Vector2(0, -l), p + Vector2(l, 0), p + Vector2(0, l), p + Vector2(-l, 0)])
	draw_colored_polygon(pontos, Color(Tema.CARVAO, 0.85))
	pontos.append(pontos[0])
	draw_polyline(pontos, Tema.OURO, 2.0, true)
	var f := Tema.fonte("titulo")
	draw_string(f, p + Vector2(-l, 8), "?", HORIZONTAL_ALIGNMENT_CENTER, l * 2.0, 23, Tema.OURO_CLARO)


func _seta(centro: Vector2, dir: Vector2) -> void:
	var p := centro + dir * (raio_lente * 0.9 + sin(_tempo * 3.0) * 5.0)
	var t := dir.orthogonal()
	var pontos := PackedVector2Array([p + dir * LADO, p + t * LADO - dir * LADO * 0.6, p - dir * LADO * 0.15,
		p - t * LADO - dir * LADO * 0.6])
	draw_colored_polygon(pontos, Tema.OURO)
