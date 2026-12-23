class_name TelaTelescopio
extends Control
## Olhar pelo telescópio do Observatório (estação Telescopio; pedido do William de 2026-12-22): a câmera do Salão vai até
## a ocular, a íris fecha e abre já dentro da luneta (PalcoTelescopio), onde se veem as terras dos povos
## esquecidos (design/conteudo/historia-completa.md): apagadas, sem nome ("???") e "Sem registro". O Lume estranha na
## primeira que o jogador centraliza, uma vez por save; do ponto que pisca numa delas, ninguém fala. Depois do final, a
## ilha partida fica acesa e dá para responder ao sinal dela outra vez (RespostaSinal).
## Move com WASD, setas, os dois analógicos, o direcional ou o mouse. B/Esc: a íris fecha e a câmera volta.

## Terminou de voltar ao Salão.
signal fechado()

## Fala do Lume na primeira ilha, e com que nome ela fica gravada no save (EstadoJogo.cenas_vistas).
const FALA_INICIO := preload("res://dados/falas/luneta_inicio.tres")
const VISTA_INICIO: StringName = &"fala_luneta_inicio"
## E na primeira ilha que uma lembrança acordou.
const FALA_ACORDOU := preload("res://dados/falas/luneta_acordou.tres")
const VISTA_ACORDOU: StringName = &"fala_luneta_acordou"

## Raio da lente e da íris toda aberta sobre o Salão (fração da altura da tela).
const RAIO_LENTE := 0.45
const RAIO_ABERTA := 1.25
## Graus da luneta por pixel do mouse.
const SENSIBILIDADE_MOUSE := 0.035
## Quanto (s) a ilha partida festeja uma resposta.
const TEMPO_FESTA := 5.0

## Duração (s) da câmera até a ocular e de cada metade da íris.
@export var tempo_camera := 0.75
@export var tempo_iris := 0.32

## Pela luneta (false durante a ida e a volta).
var olhando := false

var _camera_salao: Camera3D
var _camera_ida: Camera3D
var _olho: Transform3D
var _centralizada := -1
var _fechando := false
var _zona_morta := 0.35
var _tween: Tween
var _tween_painel: Tween
var _balao: BalaoCompanheiro
var _voz: VozCena
var _resposta: RespostaSinal

@onready var _janela: SubViewportContainer = %Janela
@onready var _visao: SubViewport = %Visao
@onready var _palco: PalcoTelescopio = %Palco
@onready var _lente: ColorRect = %Lente
@onready var _marcas: MarcasTelescopio = %Marcas
@onready var _painel: Control = %Painel
@onready var _rodape: Control = %Rodape


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var aj := Dados.ajustes(&"entrada") as AjustesEntrada
	if aj != null:
		_zona_morta = aj.zona_morta
	_visao.msaa_3d = get_viewport().msaa_3d
	_marcas.palco = _palco
	_palco.fios().mostrar(Jogo.estado != null and Jogo.estado.cenas_vistas.has(RegrasCena.VIRADA))
	if Jogo.estado != null and RegrasCena.acabou(Jogo.estado.cenas_vistas):
		_partida().definir_acesa(true)
		_resposta = RespostaSinal.criar(self, self, RAIO_LENTE, _abertura, -68.0)
		_resposta.dica.esconder()
		_resposta.respondeu.connect(_ao_responder)
	for par: Array in [["{mover}", "Mover"], ["{voltar}", "Voltar"]]:
		var dica := TextoComGlifos.criar(30, Tema.fonte("texto_negrito"), Tema.TEXTO, 6)
		dica.molde = "%s %s" % par
		_rodape.add_child(dica)
	_painel.modulate.a = 0.0
	resized.connect(_ajustar_lente)
	_ajustar_lente()
	_mostrar_luneta(false)
	_abertura(RAIO_ABERTA)


## Leva a câmera do Salão até `olho` (a ocular, olhando para -Z) e abre a luneta. Sem câmera (testes, capturas) ou com
## tempo zero, abre direto.
func abrir(camera: Camera3D = null, olho := Transform3D.IDENTITY) -> void:
	_camera_salao = camera
	_olho = olho
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if camera == null or tempo_camera <= 0.0:
		_mostrar_luneta(true)
		_abertura(RAIO_LENTE)
		olhando = true
		return
	_camera_ida = Camera3D.new()
	_camera_ida.far = camera.far
	_camera_ida.near = 0.02
	_camera_ida.top_level = true
	_camera_ida.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.get_parent().add_child(_camera_ida)
	_levar_camera(0.0)
	_camera_ida.make_current()
	_tween = create_tween()
	_tween.tween_method(_levar_camera, 0.0, 1.0, tempo_camera).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.parallel().tween_method(_abertura, RAIO_ABERTA, 0.0, tempo_iris * 1.6).set_delay(tempo_camera - tempo_iris * 1.6) \
			.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_tween.tween_callback(_mostrar_luneta.bind(true))
	_tween.tween_method(_abertura, 0.0, RAIO_LENTE, tempo_iris).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_tween.tween_callback(func() -> void: olhando = true)


## Tira o olho da luneta e volta ao Salão.
func fechar() -> void:
	if _fechando or not olhando:
		return
	_fechando = true
	olhando = false
	if not is_instance_valid(_camera_ida):
		fechado.emit()
		return
	_tween = create_tween()
	_tween.tween_method(_abertura, RAIO_LENTE, 0.0, tempo_iris * 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_tween.tween_callback(_mostrar_luneta.bind(false))
	_tween.tween_method(_abertura, 0.0, RAIO_ABERTA, tempo_iris * 1.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tween.parallel().tween_method(_levar_camera, 1.0, 0.0, tempo_camera).set_trans(Tween.TRANS_CUBIC) \
			.set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(fechado.emit)


## O mundo da luneta (testes e capturas).
func palco() -> PalcoTelescopio:
	return _palco


func marcas() -> MarcasTelescopio:
	return _marcas


## O painel "???" está à mostra?
func painel_visivel() -> bool:
	return _centralizada >= 0


func _process(delta: float) -> void:
	if not olhando:
		return
	_palco.mover(_comando(), delta)
	_atualizar_painel()


## Direcional somado dos dois analógicos e do teclado (y para cima).
func _comando() -> Vector2:
	var andar := Input.get_vector(&"mover_esq", &"mover_dir", &"mover_tras", &"mover_frente", _zona_morta)
	var olhar := Input.get_vector(&"camera_esq", &"camera_dir", &"camera_baixo", &"camera_cima", _zona_morta)
	return andar + olhar * Vector2(1.0, Preferencias.sinal_eixo_y())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept") and pode_responder():
		get_viewport().set_input_as_handled()
		_resposta.cobrir()
	elif event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar()


func _input(event: InputEvent) -> void:
	if olhando and event is InputEventMouseMotion:
		var r := (event as InputEventMouseMotion).relative * SENSIBILIDADE_MOUSE * Preferencias.sensibilidade_mouse()
		_palco.girar(Vector2(r.x, -r.y * Preferencias.sinal_eixo_y()))


## A ilha que se partiu, a mais distante.
func _partida() -> IlhaTelescopio:
	return _palco.ilha(_palco.quantas() - 1)


## A ilha partida está no meio da lente e alguém lá espera resposta?
func pode_responder() -> bool:
	return olhando and _resposta != null and _resposta.dica.visible


## Alguém, lá, viu. A festa dura um pouco, e dá para responder de novo.
func _ao_responder() -> void:
	_partida().festejar()
	await get_tree().create_timer(TEMPO_FESTA, false).timeout
	_partida().sossegar()
	_resposta.recomecar()
	_resposta.dica.visible = _centralizada == _palco.quantas() - 1


## O painel aparece com uma ilha no meio da lente e some quando ela sai.
func _atualizar_painel() -> void:
	var i := _palco.centralizada()
	if i == _centralizada:
		return
	if i >= 0:
		Som.tocar(&"ui_foco")
		if Jogo.marcar_cena_vista(VISTA_INICIO):
			_dizer(FALA_INICIO)
		elif i < PalcoTelescopio.LEMBRANCAS.size() and _palco.ilha(i).acesa and Jogo.marcar_cena_vista(VISTA_ACORDOU):
			_dizer(FALA_ACORDOU)
	_centralizada = i
	if _resposta != null:
		_resposta.dica.visible = i == _palco.quantas() - 1 and _resposta.feitas < RespostaSinal.VEZES
	if _tween_painel != null:
		_tween_painel.kill()
	_tween_painel = create_tween()
	_tween_painel.tween_property(_painel, ^"modulate:a", 1.0 if i >= 0 else 0.0, 0.25)


## Fala do Lume ao lado da lente, com voz.
func _dizer(fala: FalaCenaDados) -> void:
	if _balao == null:
		_balao = OuvinteCompanheiro.CENA_BALAO.instantiate() as BalaoCompanheiro
		add_child(_balao)
		_voz = VozCena.new()
		add_child(_voz)
	_balao.mostrar(fala.texto)
	_voz.falar(fala)


## O que o Lume está dizendo aqui ("" = nada).
func fala() -> String:
	return _balao.texto() if _balao != null and _balao.visible else ""


func _levar_camera(t: float) -> void:
	if not is_instance_valid(_camera_ida) or not is_instance_valid(_camera_salao):
		return
	var de := _camera_salao.global_transform
	_camera_ida.global_transform = de.interpolate_with(_olho, t)
	_camera_ida.fov = lerpf(_camera_salao.fov, 40.0, t)


func _abertura(v: float) -> void:
	(_lente.material as ShaderMaterial).set_shader_parameter(&"abertura", maxf(v, 0.0))


## Troca entre o Salão e o mundo da luneta (que cobre a tela toda: o Salão atrás não é desenhado).
func _mostrar_luneta(sim: bool) -> void:
	_janela.visible = sim
	_marcas.visible = sim
	_painel.visible = sim
	_rodape.visible = sim
	_visao.render_target_update_mode = SubViewport.UPDATE_ALWAYS if sim else SubViewport.UPDATE_DISABLED
	(_lente.material as ShaderMaterial).set_shader_parameter(&"vidro", 1.0 if sim else 0.0)
	get_viewport().disable_3d = sim


func _ajustar_lente() -> void:
	(_lente.material as ShaderMaterial).set_shader_parameter(&"tamanho", size)
	_marcas.raio_lente = size.y * RAIO_LENTE


func _exit_tree() -> void:
	get_viewport().disable_3d = false
	if is_instance_valid(_camera_ida):
		_camera_ida.queue_free()
		if is_instance_valid(_camera_salao) and _camera_salao.is_inside_tree():
			_camera_salao.make_current()
