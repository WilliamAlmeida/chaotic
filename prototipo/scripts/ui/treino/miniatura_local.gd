class_name MiniaturaLocalTreino
extends Control
## Miniatura clicável de um Local (cena miniatura_local.tscn): uma paisagem pequena pintada com as cores da
## carta do Local (céu, horizonte e chão). A escolhida ganha moldura dourada.

## Clique ou A/Enter: escolhe este Local.
signal escolhido(local: LocalDados)
## Ganhou o foco ou o mouse (a tela mostra o nome e os bônus).
signal realcado(local: LocalDados)
## Perdeu o foco e o mouse.
signal solto(local: LocalDados)

var local: LocalDados
## É o Local escolhido.
var selecionado := false:
	set(valor):
		selecionado = valor
		queue_redraw()

var _mouse := false


func _ready() -> void:
	mouse_entered.connect(func() -> void:
		_mouse = true
		queue_redraw()
		realcado.emit(local))
	mouse_exited.connect(func() -> void:
		_mouse = false
		queue_redraw()
		if not has_focus():
			solto.emit(local))
	focus_entered.connect(func() -> void:
		queue_redraw()
		realcado.emit(local))
	focus_exited.connect(func() -> void:
		queue_redraw()
		if not _mouse:
			solto.emit(local))


## Liga a miniatura ao Local `l`.
func definir(l: LocalDados) -> void:
	local = l
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var botao := event as InputEventMouseButton
	if botao != null and botao.pressed and botao.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		escolhido.emit(local)
		accept_event()
	elif event.is_action_pressed(&"ui_accept"):
		escolhido.emit(local)
		accept_event()


func _draw() -> void:
	if local == null:
		return
	var r := Rect2(Vector2.ZERO, size).grow(-2.0)
	var foto := ArteLocal.textura(local)
	if foto != null:
		ArteLocal.cobrir(self, r, foto)
	else:
		_paisagem(r)
	if not selecionado and not _mouse and not has_focus():
		draw_rect(r, Color(0.03, 0.05, 0.08, 0.3))
	_borda(r)


## Paisagem pintada com as cores da carta (só para um Local sem foto da arena).
func _paisagem(r: Rect2) -> void:
	var horizonte := r.position.y + r.size.y * 0.56
	Tema.gradiente(self, Rect2(r.position, Vector2(r.size.x, horizonte - r.position.y)), local.cor_ceu_topo, local.cor_ceu_horizonte)
	Tema.brilho_radial(self, Vector2(r.position.x + r.size.x * 0.72, horizonte - 5.0), r.size.y * 0.3,
		Color(local.cor_ceu_horizonte.lightened(0.6), 0.9), 6)
	var montanhas := PackedVector2Array([Vector2(r.position.x, horizonte)])
	for i in 7:
		var x := r.position.x + r.size.x * float(i) / 6.0
		montanhas.append(Vector2(x, horizonte - r.size.y * (0.06 + 0.16 * absf(sin(i * 1.9 + 0.5)))))
	montanhas.append(Vector2(r.end.x, horizonte))
	draw_colored_polygon(montanhas, local.cor_ceu_horizonte.darkened(0.45))
	Tema.gradiente(self, Rect2(r.position.x, horizonte, r.size.x, r.end.y - horizonte), local.cor_chao.lightened(0.22),
		local.cor_chao.darkened(0.3))
	# A arena: elipse clara no chão.
	var arena := PackedVector2Array()
	var centro := Vector2(r.get_center().x, horizonte + (r.end.y - horizonte) * 0.52)
	for i in 24:
		var a := TAU * float(i) / 24.0
		arena.append(centro + Vector2(cos(a) * r.size.x * 0.36, sin(a) * (r.end.y - horizonte) * 0.3))
	draw_colored_polygon(arena, Color(local.cor_chao.lightened(0.38), 0.9))
	if local.vento:
		for i in 2:
			var pts := PackedVector2Array()
			for k in 8:
				pts.append(Vector2(r.position.x + 8.0 + k * 5.0, r.position.y + 8.0 + i * 7.0 + sin(k * 0.9 + i) * 2.0))
			draw_polyline(pts, Color(1, 1, 1, 0.6), 1.5, true)


func _borda(r: Rect2) -> void:
	var borda := Color(Tema.MEDIO, 1.0)
	var largura := 2
	var brilho := Color(0, 0, 0, 0)
	var tamanho_brilho := 0
	if has_focus():
		borda = Tema.OURO_CLARO
		largura = 4
	elif selecionado:
		borda = Tema.OURO
		largura = 3
		brilho = Color(Tema.OURO, 0.45)
		tamanho_brilho = 6
	elif _mouse:
		borda = Tema.OURO_ESCURO.lightened(0.3)
	draw_style_box(Tema.caixa(Color(0, 0, 0, 0), borda, largura, 6, brilho, tamanho_brilho, false), Rect2(Vector2.ZERO, size))
	if selecionado:
		Tema.visto(self, Vector2(size.x - 11.0, 11.0), 9.0, Color("#b8862b"))
