class_name FundoTitulo
extends SubViewportContainer
## Fundo da tela inicial (guia de interface, "Tela inicial"): uma arena do jogo sorteada, com duas criaturas se
## encarando no centro e a câmera girando devagar em volta, num SubViewport com mundo próprio (some junto com a
## tela). Em headless (testes) fica vazio: é só visual.

const ARENAS: Array[String] = ["bosque_sussurrante", "terraco_mares", "caldeira_rubra", "pedreira_viva",
	"dunas_vidro", "jardim_condutores"]
const ESPECIES: Array[StringName] = [&"fumarel", &"velamar", &"craguil", &"sirocal", &"miralume", &"nacarim",
	&"cindravil", &"talhuno", &"braseonte", &"abissarca"]
## Raio (m), altura (m) e velocidade (rad/s) da câmera.
const RAIO := 10.5
const ALTURA := 3.4
const GIRO := 0.06

## Semente do sorteio (-1 = aleatório; as capturas fixam).
var semente := -1
var _camera: Camera3D
var _modelos: Array[Node3D] = []
var _angulo := 0.0


## true se o fundo 3D é montado (há tela).
static func ligado() -> bool:
	return DisplayServer.get_name() != "headless"


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not ligado():
		set_process(false)
		return
	var g := RandomNumberGenerator.new()
	if semente >= 0:
		g.seed = semente
	else:
		g.randomize()
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	var arena := load("res://cenas/arenas/%s.tscn" % ARENAS[g.randi() % ARENAS.size()]) as PackedScene
	if arena != null:
		vp.add_child(arena.instantiate())
	var a := ESPECIES[g.randi() % ESPECIES.size()]
	var b := ESPECIES[(ESPECIES.find(a) + 1 + g.randi() % (ESPECIES.size() - 1)) % ESPECIES.size()]
	_criatura(vp, a, Vector3(-2.6, 0.0, 0.0), -PI * 0.5)
	_criatura(vp, b, Vector3(2.6, 0.0, 0.0), PI * 0.5)
	_camera = Camera3D.new()
	_camera.fov = 50.0
	vp.add_child(_camera)
	_angulo = g.randf() * TAU
	_posicionar()


func _criatura(vp: SubViewport, id: StringName, pos: Vector3, yaw: float) -> void:
	var m := Dados.monstro(id)
	if m == null or m.cena == null:
		return
	var no := m.cena.instantiate() as Node3D
	if "escala_base" in no:
		no.set(&"escala_base", m.escala)
	no.position = pos
	no.rotation.y = yaw
	vp.add_child(no)
	_modelos.append(no)


func _process(delta: float) -> void:
	_angulo += GIRO * delta
	_posicionar()
	for m: Node3D in _modelos:
		if m.has_method(&"animar_mundo"):
			m.call(&"animar_mundo", Vector3.ZERO, "")


func _posicionar() -> void:
	if _camera == null:
		return
	_camera.position = Vector3(cos(_angulo) * RAIO, ALTURA, sin(_angulo) * RAIO)
	_camera.look_at(Vector3(0.0, 1.1, 0.0))
