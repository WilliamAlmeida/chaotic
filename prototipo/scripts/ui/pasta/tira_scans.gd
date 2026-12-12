class_name TiraScans
extends Control
## Tira de miniaturas das cartas de monstro da coleção (emblema da facção de cada scan), com a escolhida
## em destaque e o contador "2 de 5". Clicar numa miniatura escolhe aquela carta. Com o foco (controle e teclado,
## ADR-0006), esquerda/direita escolhem a vizinha e A/Enter passa para a próxima (dá a volta); o foco é desenhado
## com o contorno dourado da Pasta.

## Clicou na miniatura de índice `indice` (ordem de EstadoTelaPasta.opcoes_monstro()).
signal escolhido(indice: int)

const PASSO := 52.0
const RAIO := 19.0
const LARGURA_CONTADOR := 96.0
const CORES_ESTADO := {&"auge": Color("#ffe3a0"), &"ferida": Color("#ff8a78")}

var _opcoes: Array[ScanDados] = []
var _atual := -1
var _monstros: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## Cartas da coleção, o índice da escolhida e o catálogo de espécies (id -> MonstroDados).
func definir(opcoes: Array[ScanDados], atual: int, monstros: Dictionary) -> void:
	_opcoes = opcoes
	_atual = atual
	_monstros = monstros
	queue_redraw()


## Quantas miniaturas cabem e qual é a primeira mostrada (janela em volta da escolhida).
func _janela() -> Vector2i:
	var cabem := maxi(1, int((size.x - LARGURA_CONTADOR) / PASSO))
	var visiveis := mini(cabem, _opcoes.size())
	var inicio := clampi(_atual - visiveis / 2, 0, maxi(0, _opcoes.size() - visiveis))
	return Vector2i(inicio, visiveis)


func _centro(posicao: int) -> Vector2:
	return Vector2(RAIO + 6.0 + posicao * PASSO, size.y / 2.0)


## Índice escolhido agora (para teste).
func atual() -> int:
	return _atual


func _gui_input(event: InputEvent) -> void:
	if has_focus() and _entrada_foco(event):
		accept_event()
		return
	var botao := event as InputEventMouseButton
	if botao == null or not botao.pressed or botao.button_index != MOUSE_BUTTON_LEFT:
		return
	var janela := _janela()
	for k in janela.y:
		if botao.position.distance_to(_centro(k)) <= RAIO + 5.0:
			escolhido.emit(janela.x + k)
			accept_event()
			return


## Setas/D-pad e A com o foco. Esquerda e direita param nas pontas sem tirar o foco da tira (os vizinhos de foco
## dela são só em cima e embaixo). true = o evento era da tira.
func _entrada_foco(event: InputEvent) -> bool:
	var n := _opcoes.size()
	if event.is_action_pressed(&"ui_left", true):
		if n > 0 and _atual > 0:
			escolhido.emit(_atual - 1)
		return true
	if event.is_action_pressed(&"ui_right", true):
		if n > 0 and _atual < n - 1:
			escolhido.emit(_atual + 1)
		return true
	if event.is_action_pressed(&"ui_accept"):
		if n > 1:
			escolhido.emit(wrapi(_atual + 1, 0, n))
		return true
	return false


func _draw() -> void:
	if has_focus():
		draw_style_box(Tema.caixa(Color(0, 0, 0, 0), Tema.OURO_CLARO, 3, 10), Rect2(Vector2.ZERO, size).grow(-1))
	if _opcoes.is_empty():
		return
	var janela := _janela()
	for k in janela.y:
		var i := janela.x + k
		var scan := _opcoes[i]
		var c := _centro(k)
		var m: MonstroDados = _monstros.get(String(scan.especie_id))
		if i == _atual:
			draw_colored_polygon(Icones.octogono(c, RAIO + 6.0), Color(Tema.OURO_CLARO, 0.9))
		if m != null and m.faccao != null:
			Icones.emblema(self, m.faccao, c, RAIO)
		else:
			Icones.chip(self, c, RAIO, Tema.MEDIO)
		if i != _atual:
			draw_colored_polygon(Icones.octogono(c, RAIO), Color(0.04, 0.06, 0.09, 0.45))
		if CORES_ESTADO.has(scan.estado):
			var ponto := c + Vector2(RAIO - 3.0, -RAIO + 3.0)
			draw_circle(ponto, 7.0, Icones.CONTORNO)
			draw_circle(ponto, 5.0, CORES_ESTADO[scan.estado])
	var texto := "%d de %d" % [_atual + 1, _opcoes.size()]
	Tema.texto(self, Tema.fonte("texto_negrito"), Vector2(size.x - LARGURA_CONTADOR, size.y / 2.0 + 8.0), texto, 22,
		EstiloPasta.COR_SECUNDARIA, LARGURA_CONTADOR, HORIZONTAL_ALIGNMENT_RIGHT)
