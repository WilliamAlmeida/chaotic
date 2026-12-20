class_name MiniaturaMonstroTreino
extends Control
## Miniatura clicável de uma espécie (cena miniatura_monstro.tscn): o retrato pintado (ui/retratos/, ArteHud) ou,
## sem ele, o rosto renderizado pelo CacheRetratosTreino sobre a cor da facção. A escolhida ganha moldura dourada; foco e mouse acendem a borda e emitem `realcada`.

## Clique ou A/Enter: escolhe esta espécie.
signal escolhida(monstro: MonstroDados)
## Ganhou o foco ou o mouse (o painel mostra o nome).
signal realcada(monstro: MonstroDados)
## Perdeu o foco e o mouse.
signal solta(monstro: MonstroDados)

var monstro: MonstroDados
## É a espécie escolhida no painel.
var selecionada := false:
	set(valor):
		selecionada = valor
		queue_redraw()

var _textura: Texture2D
var _mouse := false


func _ready() -> void:
	mouse_entered.connect(func() -> void:
		_mouse = true
		queue_redraw()
		realcada.emit(monstro))
	mouse_exited.connect(func() -> void:
		_mouse = false
		queue_redraw()
		if not has_focus():
			solta.emit(monstro))
	focus_entered.connect(func() -> void:
		queue_redraw()
		realcada.emit(monstro))
	focus_exited.connect(func() -> void:
		queue_redraw()
		if not _mouse:
			solta.emit(monstro))


var _pintado: Texture2D


## Liga a miniatura a uma espécie e à textura do rosto (null = desenho reserva até a textura chegar). Com retrato
## pintado da espécie, ele ganha da textura renderizada (pedido de 2026-12-20).
func definir(m: MonstroDados, textura: Texture2D) -> void:
	monstro = m
	_pintado = ArteHud.retrato(m.id) if m != null else null
	_textura = textura
	queue_redraw()


## Troca a textura do rosto (o CacheRetratosTreino avisa quando fica pronta).
func definir_textura(textura: Texture2D) -> void:
	_textura = textura
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var botao := event as InputEventMouseButton
	if botao != null and botao.pressed and botao.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		escolhida.emit(monstro)
		accept_event()
	elif event.is_action_pressed(&"ui_accept"):
		escolhida.emit(monstro)
		accept_event()


func _draw() -> void:
	if monstro == null:
		return
	var r := Rect2(Vector2.ZERO, size)
	var f: FaccaoDados = monstro.faccao
	var escura: Color = f.cor_escura if f != null else Tema.PAINEL
	var viva: Color = f.cor if f != null else Tema.MEDIO
	var fundo := escura.lerp(Tema.CARVAO, 0.35)
	if selecionada:
		fundo = escura.lerp(viva, 0.3)
	elif _mouse or has_focus():
		fundo = escura.lerp(viva, 0.18)
	draw_style_box(Tema.caixa(fundo, Color(0, 0, 0, 0), 0, 8), r)
	if _pintado != null:
		draw_texture_rect(_pintado, r.grow(-3.0), false)
	elif _textura != null:
		draw_texture_rect(_textura, r.grow(-3.0), false)
	else:
		# Desenho reserva: disco na cor do monstro com a inicial.
		var c := r.get_center()
		draw_circle(c, size.x * 0.3, monstro.cor, true, -1.0, true)
		draw_string(Tema.fonte("titulo"), Vector2(0, c.y + size.y * 0.13), monstro.nome.left(1), HORIZONTAL_ALIGNMENT_CENTER,
			size.x, int(size.y * 0.36), Tema.TEXTO)
	var borda := Color(viva, 0.55)
	var largura := 2
	if has_focus():
		borda = Tema.OURO_CLARO
		largura = 4
	elif selecionada:
		borda = Tema.OURO
		largura = 3
	elif _mouse:
		borda = viva.lightened(0.4)
	if selecionada:
		draw_style_box(Tema.caixa(Color(0, 0, 0, 0), borda, largura, 8, Color(Tema.OURO, 0.45), 6, false), r)
		Tema.visto(self, Vector2(size.x - 11.0, 11.0), 9.0, Color("#b8862b"))
	else:
		draw_style_box(Tema.caixa(Color(0, 0, 0, 0), borda, largura, 8, Color(0, 0, 0, 0), 0, false), r)
