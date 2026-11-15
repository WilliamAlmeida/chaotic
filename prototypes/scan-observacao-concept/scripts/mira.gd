# PROTOTYPE - NOT FOR PRODUCTION
# Question: escanear por observação (aproximar, provocar, ver os poderes) é divertido ou vira espera?
# Date: 2026-11-15
# Mira em forma de visor de câmera: quatro cantos [ ], verde com a criatura dentro,
# barra embaixo com o progresso da marcação.
extends Control

const LARGURA := 96.0
const ALTURA := 68.0
const CANTO := 18.0
const ESPESSURA := 4.0

var cor := Color(1, 1, 1, 0.85)
var progresso := 0.0       # 0..1 da marcação
var marcado := false


func _ready() -> void:
	size = Vector2(LARGURA, ALTURA + 20)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _cantos(c: Color, larg: float) -> void:
	var w := LARGURA
	var h := ALTURA
	var linhas := [
		[Vector2(0, 0), Vector2(CANTO, 0)], [Vector2(0, 0), Vector2(0, CANTO)],
		[Vector2(w, 0), Vector2(w - CANTO, 0)], [Vector2(w, 0), Vector2(w, CANTO)],
		[Vector2(0, h), Vector2(CANTO, h)], [Vector2(0, h), Vector2(0, h - CANTO)],
		[Vector2(w, h), Vector2(w - CANTO, h)], [Vector2(w, h), Vector2(w, h - CANTO)],
	]
	for l in linhas:
		draw_line(l[0], l[1], c, larg, true)


func _draw() -> void:
	# Contorno escuro por baixo para ler em qualquer fundo.
	_cantos(Color(0, 0, 0, 0.6), ESPESSURA + 3.0)
	_cantos(cor, ESPESSURA)
	# Ponto central discreto.
	draw_circle(Vector2(LARGURA, ALTURA) * 0.5, 2.5, Color(cor, 0.7))
	# Barra de marcação.
	if progresso > 0.0 or marcado:
		var y := ALTURA + 10.0
		draw_rect(Rect2(0, y, LARGURA, 6), Color(0, 0, 0, 0.6))
		var p := 1.0 if marcado else progresso
		draw_rect(Rect2(0, y, LARGURA * p, 6), Color(0.4, 1, 0.6))
