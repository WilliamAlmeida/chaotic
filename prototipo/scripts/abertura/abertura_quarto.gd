class_name AberturaQuarto
extends CanvasLayer
## Abertura do jogo novo (cena "abertura"): mostra o Quarto, num mundo 3D próprio, por cima do Salão, e termina num
## clarão que se abre no prólogo. Enquanto dura, o Salão não é desenhado nem tem música.

## Acabou (vista ou pulada); a tela está branca e vai se abrindo.
signal terminada

const CENA := "res://cenas/abertura/quarto.tscn"
const ID: StringName = &"abertura"
## Acima do HUD e abaixo das camadas do Fluxo (a legenda e o "pular").
const CAMADA := 4
## Duração (s) do branco se abrindo no Salão e a música voltando.
const ABRIR := 1.6

var quarto: Quarto
var diretor: DiretorCena

var _moldura: SubViewportContainer
var _branco: ColorRect


static func criar(salao: Salao, cena: CenaDados) -> AberturaQuarto:
	var a := AberturaQuarto.new()
	a.name = "AberturaQuarto"
	a.layer = CAMADA
	salao.add_child(a)
	a._comecar(salao, cena)
	return a


func _comecar(salao: Salao, cena: CenaDados) -> void:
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
	quarto = (load(CENA) as PackedScene).instantiate() as Quarto
	tela.add_child(quarto)
	_branco = ColorRect.new()
	_branco.color = Color(1, 1, 1, 0)
	_branco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_branco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_branco)
	get_viewport().disable_3d = true
	Som.parar_musica()
	var alvos := {}
	for nome: StringName in [&"jogador", &"tablet", &"relogio"]:
		alvos[nome] = quarto.alvo.bind(nome)
	diretor = DiretorCena.tocar(PalcoQuarto.do_quarto(quarto, salao), cena, alvos)
	diretor.evento.connect(_ao_evento)
	diretor.terminada.connect(_ao_terminar, CONNECT_ONE_SHOT)


func _exit_tree() -> void:
	# Saiu no meio (voltou ao menu): o 3D do jogo volta a ser desenhado.
	get_viewport().disable_3d = false


func _ao_evento(nome: StringName) -> void:
	quarto.ao_evento(nome)
	if nome == Quarto.EVENTO_TOCAR and is_inside_tree():
		var t := create_tween()
		t.tween_interval(1.1)
		t.tween_property(_branco, ^"color:a", 1.0, 0.7)


func _ao_terminar(_completa: bool) -> void:
	diretor = null
	_moldura.queue_free()
	_moldura = null
	_branco.color.a = 1.0
	get_viewport().disable_3d = false
	Som.trocar_musica(&"musica_salao", ABRIR * 2.0)
	var t := create_tween()
	t.tween_property(_branco, ^"color:a", 0.0, ABRIR).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)
	terminada.emit()
