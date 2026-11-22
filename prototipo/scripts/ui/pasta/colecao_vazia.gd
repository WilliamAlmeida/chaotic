class_name ColecaoVazia
extends Control
## Bloco que ocupa a área de "Disponíveis" quando não há ficha para mostrar (cena colecao_vazia.tscn):
## moldura tracejada, ícone de scan, título curto e a frase de como conseguir poderes novos.

## O bloco convida a escanear (true) ou só avisa que o filtro escondeu tudo (false).
var _scan := true


func _ready() -> void:
	%Icone.draw.connect(_desenhar_icone)


## Título e frase do bloco; `scan` troca o ícone (mira de scan ou filtro).
func mostrar(novo_titulo: String, novo_texto: String, scan: bool = true) -> void:
	_scan = scan
	%Titulo.text = novo_titulo
	%Texto.text = novo_texto
	%Icone.queue_redraw()


## Título mostrado (testes e capturas).
func titulo() -> String:
	return %Titulo.text


## Frase mostrada (testes e capturas).
func texto() -> String:
	return %Texto.text


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size).grow(-2)
	draw_style_box(Tema.caixa(Color(0.04, 0.06, 0.09, 0.4), Color(0, 0, 0, 0), 0, 12), r)
	EstiloPasta.tracejado(self, r.grow(-1), Color(Tema.OURO, 0.4), 2.0, 10.0)


func _desenhar_icone() -> void:
	var ci: Control = %Icone
	var c := ci.size / 2.0
	var r := minf(ci.size.x, ci.size.y) / 2.0 - 4.0
	Icones.chip(ci, c, r, Tema.OURO)
	var cor := Tema.OURO_CLARO
	if _scan:
		# Mira de scan: anel, cantos e o ponto no centro.
		ci.draw_arc(c, r * 0.5, 0, TAU, 32, cor, 3.0, true)
		ci.draw_circle(c, r * 0.14, cor)
		for i in 4:
			var d := Vector2.RIGHT.rotated(i * PI / 2.0)
			ci.draw_line(c + d * r * 0.36, c + d * r * 0.72, cor, 3.0, true)
	else:
		# Funil do filtro.
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.55, -0.45) * r, c + Vector2(0.55, -0.45) * r,
			c + Vector2(0.12, 0.05) * r, c + Vector2(0.12, 0.55) * r, c + Vector2(-0.12, 0.4) * r,
			c + Vector2(-0.12, 0.05) * r]), cor)
