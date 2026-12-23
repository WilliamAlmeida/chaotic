class_name CenaAParte
extends CanvasLayer
## Cena de câmera num mundo 3D próprio, por cima do Salão (o quarto da abertura, o céu da luneta). Enquanto dura, o
## Salão não é desenhado; no fim, uma cor cobre a tela e se abre de volta nele.

## Acabou (vista ou pulada); a tela está coberta e vai se abrindo.
signal terminada

## Acima do HUD e abaixo das camadas do Fluxo (a legenda e o "pular").
const CAMADA := 4

## Duração (s) da cor se abrindo no Salão.
var abrir := 1.6
var diretor: DiretorCena

var _moldura: SubViewportContainer
## Cor que cobre a tela no fim.
var _cobertura: ColorRect


## Monta o mundo e começa a cena. `alvos` como em DiretorCena; `chao` = altura que a lente não passa.
func comecar(salao: Salao, cena: CenaDados, mundo: Node3D, alvos: Dictionary, cor: Color, chao := 0.0) -> void:
	layer = CAMADA
	salao.add_child(self)
	_moldura = SubViewportContainer.new()
	_moldura.stretch = true
	_moldura.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_moldura)
	var tela := SubViewport.new()
	tela.own_world_3d = true
	tela.handle_input_locally = false
	tela.msaa_3d = get_viewport().msaa_3d
	_moldura.add_child(tela)
	tela.add_child(mundo)
	_enfeitar()
	_cobertura = ColorRect.new()
	_cobertura.color = Color(cor, 0.0)
	_cobertura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cobertura.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_cobertura)
	get_viewport().disable_3d = true
	diretor = DiretorCena.tocar(PalcoAParte.criar_em(mundo, salao, chao), cena, alvos)
	diretor.evento.connect(_ao_evento)
	diretor.terminada.connect(_ao_terminar, CONNECT_ONE_SHOT)
	# O primeiro plano começou antes da ligação acima.
	if cena.planos[0].evento != &"":
		_ao_evento(cena.planos[0].evento)


## O que fica entre o mundo e a cobertura (a lente da luneta).
func _enfeitar() -> void:
	pass


func _ao_evento(_nome: StringName) -> void:
	pass


func _exit_tree() -> void:
	# Saiu no meio (voltou ao menu): o 3D do jogo volta a ser desenhado.
	get_viewport().disable_3d = false


func _ao_terminar(_completa: bool) -> void:
	diretor = null
	_moldura.queue_free()
	_moldura = null
	_cobertura.color.a = 1.0
	get_viewport().disable_3d = false
	var t := create_tween()
	t.tween_property(_cobertura, ^"color:a", 0.0, abrir).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)
	terminada.emit()
