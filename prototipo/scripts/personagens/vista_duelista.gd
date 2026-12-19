class_name VistaDuelista
extends SubViewportContainer
## Figura 3D viva de um rival dentro da interface (plano de finalização v1, G1): mundo próprio com a luz dos retratos,
## câmera de corpo inteiro em três quartos e a FiguraDuelista animada (espera; `gesto` toca o gesto de escolhido).
## Trocar de rival reaproveita as figuras já montadas (uma por rival, as outras ficam escondidas). Bloqueado aparece em
## silhueta. Usada no painel do rival em foco da escada.

## Giro da figura (graus) para a câmera ver em três quartos.
@export var giro_graus := -24.0
## Altura (m, antes da escala do rival) para onde a câmera olha e distância dela.
@export var altura_foco := 0.98
@export var distancia := 3.95

var npc: NpcDados
var silhueta := false

var _vp: SubViewport
var _camera: Camera3D
var _palco: Node3D
var _figuras := {}


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.6, 0.75)
	env.ambient_light_energy = 0.55
	amb.environment = env
	_vp.add_child(amb)
	var luz := DirectionalLight3D.new()
	# A luz dos retratos (RetratoDuelista), virada para a frente da figura.
	luz.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3(-0.9396926, 0, 0.34202015),
		Vector3(0.19617471, 0.81915206, 0.53898555), Vector3(-0.2801665, 0.57357645, -0.76975113)), Vector3.ZERO)
	luz.light_energy = 1.15
	_vp.add_child(luz)
	_palco = Node3D.new()
	_vp.add_child(_palco)
	_camera = Camera3D.new()
	_camera.fov = 30.0
	_vp.add_child(_camera)


## Mostra o rival (null = vazio). `em_silhueta` apaga a figura (rival bloqueado).
func mostrar(novo: NpcDados, em_silhueta := false) -> void:
	npc = novo
	silhueta = em_silhueta
	for f: FiguraDuelista in _figuras.values():
		f.visible = false
		f.definir_animar(false)
	if novo == null:
		return
	var fig: FiguraDuelista = _figuras.get(novo.id)
	if fig == null:
		fig = FiguraDuelista.do_npc(novo)
		if fig == null:
			return
		fig.rotation.y = deg_to_rad(giro_graus)
		_palco.add_child(fig)
		fig.definir_sombra(false)
		_figuras[novo.id] = fig
	fig.visible = true
	fig.definir_animar(not em_silhueta)
	fig.definir_aparencia(FiguraDuelista.Aparencia.SILHUETA if em_silhueta else FiguraDuelista.Aparencia.NORMAL)
	if em_silhueta:
		fig.posar(2.0)
	var a := fig.visual.altura
	_camera.position = Vector3(0.0, (altura_foco + 0.3) * a, -distancia * a)
	_camera.look_at(Vector3(0.0, altura_foco * a, 0.0), Vector3.UP)


## Figura do rival mostrado (null se nenhum).
func figura() -> FiguraDuelista:
	return _figuras.get(npc.id) if npc != null else null


## Toca o gesto de escolhido do rival mostrado (nada em silhueta).
func gesto() -> void:
	var f := figura()
	if f != null and not silhueta:
		f.gesto_escolhido()
