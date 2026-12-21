class_name MiniaturaLocalTreino
extends Control
## Cartão clicável de um Local (cena miniatura_local.tscn), no padrão dos cartões do Acervo (CartaoArte): a foto da
## arena (ou uma paisagem pintada com as cores da carta), o nome e a linha de ícones (bônus de elemento "+5" e o
## atributo da iniciativa, SlotPasta.icones_local). O escolhido ganha a moldura verde e o visto; o foco do controle,
## a borda ciano com brilho. Pequeno (menos de ALTURA_MIN_TEXTO de altura), mostra só a foto.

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

## Altura (px) da faixa do nome e dos ícones embaixo da foto.
const ALTURA_TEXTO := 78.0
## Abaixo desta altura o cartão mostra só a foto.
const ALTURA_MIN_TEXTO := 140.0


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
	var r := Rect2(Vector2.ZERO, size)
	var com_texto := size.y >= ALTURA_MIN_TEXTO
	var realce := has_focus() or _mouse
	var fundo := Color("#141b26") if not realce else Color("#1c2636")
	draw_style_box(Tema.caixa(fundo, Color(0, 0, 0, 0), 0, 8), r)
	var foto_r := r.grow(-8.0) if not com_texto else Rect2(8, 8, size.x - 16.0, size.y - 16.0 - ALTURA_TEXTO)
	var foto := ArteLocal.textura(local)
	if foto != null:
		ArteLocal.cobrir(self, foto_r, foto)
	else:
		_paisagem(foto_r)
	if not selecionado and not realce:
		draw_rect(foto_r, Color(0.03, 0.05, 0.08, 0.25))
	if com_texto:
		var f := Tema.fonte("texto_negrito")
		var y := foto_r.end.y + 34.0
		Tema.texto(self, f, Vector2(16.0, y), local.nome, 24, Tema.TEXTO, size.x - 32.0)
		_icones(Vector2(16.0, y + 32.0))
	_borda(r)


## Linha de ícones (como CartaoArte._desenhar_icones): elemento com o bônus e o atributo da iniciativa.
func _icones(base: Vector2) -> void:
	var raio := 13.0
	var x := base.x
	var f := Tema.fonte("texto_negrito")
	for item: Dictionary in SlotPasta.icones_local(local):
		var c := Vector2(x + raio, base.y - 7.0)
		if item["tipo"] == &"elemento":
			Icones.elemento(self, String(item["chave"]), c, raio)
		else:
			Icones.atributo(self, String(item["chave"]), c, raio)
		x += raio * 2.0 + 6.0
		var texto: String = item.get("texto", "")
		if texto != "":
			Tema.texto(self, f, Vector2(x, base.y), texto, 20, Tema.TEXTO_SUAVE)
			x += f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		x += 16.0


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
	# Mesmas cores do CartaoArte: verde no escolhido (com o visto), ciano com brilho no foco do controle.
	var base := CartaoArte.VERDE_ESCOLHIDO if selecionado else Tema.OURO
	var borda := Color(base, 0.45)
	var largura := 3 if selecionado else 2
	var brilho := Color(0, 0, 0, 0)
	var tamanho_brilho := 0
	if has_focus():
		borda = ConstrutorTema.CIANO
		largura = 4
		brilho = Color(ConstrutorTema.CIANO, 0.45)
		tamanho_brilho = 6
	elif selecionado:
		borda = base
	elif _mouse:
		borda = base.lightened(0.3)
	draw_style_box(Tema.caixa(Color(0, 0, 0, 0), borda, largura, 8, brilho, tamanho_brilho, false), r)
	if selecionado:
		Tema.visto(self, Vector2(size.x - 20.0, 20.0), 13.0, CartaoArte.VERDE_ESCOLHIDO)
