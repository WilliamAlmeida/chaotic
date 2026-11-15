# PROTOTYPE - NOT FOR PRODUCTION
# Question: escanear por observação (aproximar, provocar, ver os poderes) é divertido ou vira espera?
# Date: 2026-11-15
# Controles de toque só para testar o protótipo no celular (o jogo é de PC).
# Iteração 2: analógico FIXO (só o círculo move); arrastar em qualquer outro lugar gira a câmera;
# cada botão tem legenda; botão "?" abre a ajuda.
extends Control

var main: Node
var ativo := false
var escanear := false

const RAIO_STICK := 110.0
const RAIO_TOQUE_STICK := 170.0

var _dedo_stick := -1
var _stick_pos := Vector2.ZERO
var _dedos_cam := {}          # dedo -> última posição
var _dedo_scan := -1
var _scan_ultimo := Vector2.ZERO
var _dedo_correr := -1
var _piscar := {}
var _toque_inicio := Vector2.ZERO             # botão -> tempo de destaque

# nome -> [deslocamento a partir do canto inferior direito, raio, legenda]
const BOTOES := {
	"ESCANEAR": [Vector2(-150, -175), 90.0, "segure e arraste p/ mirar"],
	"PEDRA": [Vector2(-335, -110), 60.0, "barulho / acertar"],
	"ECO": [Vector2(-320, -265), 56.0, "água no alvo"],
	"AGACHAR": [Vector2(-135, -385), 54.0, "silencioso / esconde"],
	"CORRER": [Vector2(-490, -80), 50.0, "toque: liga/desliga"],
}
# nome -> [deslocamento a partir do canto superior direito, legenda]
const BOTOES_TOPO := {
	"?": [Vector2(-60, 60), "ajuda"],
	"MOMENTO": [Vector2(-170, 60), "noite/chuva/dia"],
	"NOVA": [Vector2(-280, 60), "recomeçar"],
}


func _ready() -> void:
	ativo = DisplayServer.is_touchscreen_available()
	visible = ativo
	set_process_input(ativo)


func _tela() -> Vector2:
	return get_viewport().get_visible_rect().size


func _centro_stick() -> Vector2:
	return Vector2(190, _tela().y - 190)


func _centro(nome: String) -> Vector2:
	var t := _tela()
	if BOTOES.has(nome):
		return t + BOTOES[nome][0]
	return Vector2(t.x, 0) + BOTOES_TOPO[nome][0]


func _raio(nome: String) -> float:
	return BOTOES[nome][1] if BOTOES.has(nome) else 42.0


func _botao_em(p: Vector2) -> String:
	for nome in BOTOES:
		if p.distance_to(_centro(nome)) <= _raio(nome) + 14.0:
			return nome
	for nome in BOTOES_TOPO:
		if p.distance_to(_centro(nome)) <= _raio(nome) + 14.0:
			return nome
	return ""


func _input(event: InputEvent) -> void:
	if not ativo:
		return
	if event is InputEventScreenTouch:
		var p: Vector2 = event.position
		if event.pressed:
			if main._painel_ajuda.visible:
				main._painel_ajuda.visible = false
				get_viewport().set_input_as_handled()
				return
			var b := _botao_em(p)
			_toque_inicio = p
			if b != "":
				_apertar(b, event.index)
			elif p.distance_to(_centro_stick()) <= RAIO_TOQUE_STICK and _dedo_stick == -1:
				_dedo_stick = event.index
				_stick_pos = p
				_atualizar_stick()
			else:
				_dedos_cam[event.index] = p
		else:
			if event.index == _dedo_stick:
				_dedo_stick = -1
				main.jogador.entrada_toque = Vector2.ZERO
			_dedos_cam.erase(event.index)
			if event.index == _dedo_scan:
				_dedo_scan = -1
				escanear = false
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == _dedo_stick:
			_stick_pos = event.position
			_atualizar_stick()
		elif event.index == _dedo_scan:
			# Segurando ESCANEAR: arrastar o mesmo dedo gira a câmera (acompanhar a criatura).
			var ds: Vector2 = event.position - _scan_ultimo
			_scan_ultimo = event.position
			main.girar_camera(ds * 0.006)
		elif _dedos_cam.has(event.index):
			var d: Vector2 = event.position - _dedos_cam[event.index]
			_dedos_cam[event.index] = event.position
			main.girar_camera(d * 0.006)
		get_viewport().set_input_as_handled()


func _atualizar_stick() -> void:
	var v: Vector2 = (_stick_pos - _centro_stick()) / RAIO_STICK
	main.jogador.entrada_toque = v.limit_length(1.0)


func _apertar(b: String, dedo: int) -> void:
	_piscar[b] = 0.25
	match b:
		"ESCANEAR":
			escanear = true
			_dedo_scan = dedo
			_scan_ultimo = _toque_inicio
		"PEDRA":
			main.arremessar_pedra()
		"ECO":
			main.usar_eco()
		"AGACHAR":
			main.alternar_agachar()
		"CORRER":
			main.alternar_correr()
		"MOMENTO":
			main.trocar_momento()
		"NOVA":
			main._reiniciar(false)
		"?":
			main.alternar_ajuda()


func _process(delta: float) -> void:
	if not ativo:
		return
	for k in _piscar.keys():
		_piscar[k] -= delta
		if _piscar[k] <= 0.0:
			_piscar.erase(k)
	queue_redraw()


func _texto_centro(pos: Vector2, texto: String, tam: int, cor: Color) -> void:
	var fonte := get_theme_default_font()
	var w := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	draw_string_outline(fonte, pos + Vector2(-w / 2.0, tam / 3.0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0, 0, 0, 0.8))
	draw_string(fonte, pos + Vector2(-w / 2.0, tam / 3.0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _draw() -> void:
	if not ativo:
		return
	# Analógico fixo.
	var c := _centro_stick()
	draw_circle(c, RAIO_STICK, Color(1, 1, 1, 0.12))
	draw_arc(c, RAIO_STICK, 0, TAU, 48, Color(1, 1, 1, 0.45), 3.0)
	var bolinha := c
	if _dedo_stick != -1:
		bolinha = c + (_stick_pos - c).limit_length(RAIO_STICK)
	draw_circle(bolinha, 42, Color(1, 1, 1, 0.5))
	_texto_centro(c + Vector2(0, RAIO_STICK + 26), "mover", 18, Color(1, 1, 1, 0.8))
	_texto_centro(Vector2(_tela().x * 0.5, _tela().y - 24), "arraste em qualquer lugar livre para girar a câmera", 16, Color(1, 1, 1, 0.55))
	var todos := BOTOES.keys() + BOTOES_TOPO.keys()
	for nome in todos:
		var p := _centro(nome)
		var r := _raio(nome)
		var cor := Color(0.08, 0.1, 0.16, 0.6)
		if nome == "ESCANEAR" and escanear:
			cor = Color(0.2, 0.8, 0.4, 0.8)
		if nome == "AGACHAR" and main.jogador.agachado:
			cor = Color(0.9, 0.7, 0.2, 0.75)
		if nome == "CORRER" and main.jogador.correr_fixo:
			cor = Color(0.95, 0.55, 0.15, 0.85)
		if _piscar.has(nome):
			cor = Color(1, 1, 1, 0.6)
		var recarga := 0.0
		if nome == "PEDRA":
			recarga = main._pedra_t / 1.5
		elif nome == "ECO":
			recarga = main._eco_t / 3.0
		draw_circle(p, r, cor)
		draw_arc(p, r, 0, TAU, 40, Color(1, 1, 1, 0.7), 2.0)
		if recarga > 0.0:
			draw_arc(p, r - 6, -PI / 2, -PI / 2 + TAU * recarga, 40, Color(1, 0.6, 0.2, 0.9), 6.0)
		var rotulo: String = nome
		var legenda: String = BOTOES[nome][2] if BOTOES.has(nome) else BOTOES_TOPO[nome][1]
		if nome == "CORRER" and main.jogador.correr_fixo:
			rotulo = "ANDAR"
			legenda = "correndo: toque p/ andar"
		_texto_centro(p, rotulo, 20 if r >= 60 else 17, Color.WHITE)
		_texto_centro(p + Vector2(0, r + 18), legenda, 14, Color(1, 1, 0.85, 0.9))
