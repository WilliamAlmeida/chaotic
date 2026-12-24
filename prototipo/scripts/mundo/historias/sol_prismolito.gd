class_name SolPrismolito
extends Node3D
## O ponto onde bate sol na Colmeia, e o Prismolito que o procura: um facho que muda de lugar com o período. Com ele parado no
## meio, a luz se parte em cores no chão. À noite não há sol, e ele fica onde o último bateu.

## Ponto de passeio dele (índice) em que o sol bate em cada período: do Leste para o Oeste.
const PONTO := {&"amanhecer": 2, &"dia": 0, &"entardecer": 1}
const COR := {&"amanhecer": Color(1.0, 0.8, 0.6), &"dia": Color(1.0, 0.96, 0.8), &"entardecer": Color(1.0, 0.62, 0.4)}
const CORES: Array[Color] = [Color(1.0, 0.35, 0.35), Color(1.0, 0.8, 0.3), Color(0.4, 1.0, 0.5), Color(0.35, 0.75, 1.0), Color(0.75, 0.45, 1.0)]
const ALTURA := 9.0
const RAIO := 1.7
const DENTRO := 1.6
const VER := 14.0

var mundo: MundoTeralume
var falas: FalasHistoria
var criatura: Criatura

var _pontos: PackedVector3Array
var _facho: MeshInstance3D
var _cores := Node3D.new()


static func criar(p_mundo: MundoTeralume, p_falas: FalasHistoria, no: NodePath) -> SolPrismolito:
	var c := p_mundo.criaturas.get_node_or_null(no) as Criatura
	if c == null or p_mundo.relogio == null or c.cerebro.pontos.size() < 3:
		return null
	var s := SolPrismolito.new()
	s.name = "Sol_%s" % c.name
	s.mundo = p_mundo
	s.falas = p_falas
	s.criatura = c
	s._pontos = c.cerebro.pontos.duplicate()
	p_mundo.add_child(s)
	s._montar()
	p_mundo.relogio.periodo_mudou.connect(s._ao_virar_periodo)
	s._mudar(true)
	return s


func _ao_virar_periodo(_periodo: StringName) -> void:
	_mudar.call_deferred(false)


## Leva o sol (e a criatura atrás dele) para o ponto do período. `de_uma_vez` = na chegada ao mundo, ela já está lá.
func _mudar(de_uma_vez: bool) -> void:
	var periodo := mundo.relogio.periodo()
	_facho.visible = PONTO.has(periodo)
	if not PONTO.has(periodo):
		return
	global_position = _pontos[PONTO[periodo]]
	(_facho.material_override as ShaderMaterial).set_shader_parameter(&"cor", COR[periodo])
	criatura.origem = global_position
	criatura.cerebro.trocar_pontos(PackedVector3Array([global_position]))
	if de_uma_vez:
		criatura.global_position = global_position + Vector3.UP * 0.05
		criatura.reset_physics_interpolation()


## Ele está parado no meio da luz?
func no_sol() -> bool:
	var d := criatura.global_position - global_position
	return _facho.visible and Vector2(d.x, d.z).length() <= DENTRO


func _process(delta: float) -> void:
	if not is_instance_valid(criatura):
		return
	_cores.visible = no_sol()
	_cores.rotation.y += delta * 0.35
	if _cores.visible and mundo.explorador.global_position.distance_to(global_position) <= VER:
		falas.dizer(&"prismolito")


func _montar() -> void:
	_facho = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = RAIO * 0.75
	c.bottom_radius = RAIO
	c.height = ALTURA
	c.cap_top = false
	c.cap_bottom = false
	_facho.mesh = c
	_facho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/salao_feixe.gdshader")
	m.set_shader_parameter(&"altura", ALTURA)
	m.set_shader_parameter(&"intensidade", 0.6)
	_facho.material_override = m
	_facho.position.y = ALTURA * 0.5
	add_child(_facho)
	add_child(_cores)
	var malha := QuadMesh.new()
	malha.size = Vector2(0.5, 1.5)
	malha.orientation = PlaneMesh.FACE_Y
	for i in CORES.size() * 2:
		var q := MeshInstance3D.new()
		q.mesh = malha
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := VeioMinerio.material_liso(Color(CORES[i % CORES.size()], 0.5))
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		q.material_override = mat
		var a := TAU * i / (CORES.size() * 2.0)
		q.position = Vector3(sin(a) * 2.5, 0.1, cos(a) * 2.5)
		q.rotation.y = a
		_cores.add_child(q)
