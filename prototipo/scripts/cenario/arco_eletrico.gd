class_name ArcoEletrico
extends MeshInstance3D
## Arco elétrico tremendo entre dois pontos (bobinas, hastes), ligado em rajadas. Só visual:
## usa um gerador próprio com semente fixa e não roda em modo headless (testes e simulação).

## Tempo entre um redesenho e outro do zigue-zague (s).
const PASSO_REDESENHO := 0.05

@export var de := Vector3.ZERO
@export var ate := Vector3(0, 0, 5)
@export var cor := Color(0.6, 0.95, 1.0)
## Quanto o arco se afasta da linha reta (m).
@export var amplitude := 0.6
@export var espessura := 0.07
@export_range(3, 24) var segmentos := 9
@export var semente := 1
@export_group("Rajadas (s)")
@export var ligado_min := 0.25
@export var ligado_max := 0.8
@export var desligado_min := 0.6
@export var desligado_max := 2.4

var _gerador := RandomNumberGenerator.new()
var _malha := ImmediateMesh.new()
var _ligado := false
var _tempo_estado := 0.0
var _tempo_redesenho := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_gerador.seed = semente
	_tempo_estado = _gerador.randf_range(0.0, desligado_max)
	mesh = _malha
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = cor.lightened(0.5)
	material.emission_enabled = true
	material.emission = cor
	material.emission_energy_multiplier = 3.0
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_tempo_estado -= delta
	if _tempo_estado <= 0.0:
		_ligado = not _ligado
		_tempo_estado = _gerador.randf_range(ligado_min, ligado_max) if _ligado else _gerador.randf_range(desligado_min, desligado_max)
		_tempo_redesenho = 0.0
		if not _ligado:
			_malha.clear_surfaces()
	if _ligado:
		_tempo_redesenho -= delta
		if _tempo_redesenho <= 0.0:
			_tempo_redesenho = PASSO_REDESENHO
			_redesenhar()


## Liga o arco agora por `duracao` segundos (usado pelas capturas de tela).
func acender(duracao := 1.0) -> void:
	_ligado = true
	_tempo_estado = duracao
	_redesenhar()


func _redesenhar() -> void:
	_malha.clear_surfaces()
	var pontos := PackedVector3Array()
	for i in segmentos + 1:
		var p := de.lerp(ate, float(i) / segmentos)
		if i > 0 and i < segmentos:
			p += Vector3(_gerador.randf_range(-1.0, 1.0), _gerador.randf_range(-1.0, 1.0), _gerador.randf_range(-1.0, 1.0)) * amplitude
		pontos.append(p)
	var lateral := (ate - de).cross(Vector3.UP)
	lateral = Vector3.RIGHT if lateral.length() < 0.001 else lateral.normalized()
	# Duas fitas cruzadas: o arco aparece de qualquer ângulo.
	for eixo: Vector3 in [Vector3.UP, lateral]:
		_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for p in pontos:
			_malha.surface_add_vertex(p - eixo * espessura)
			_malha.surface_add_vertex(p + eixo * espessura)
		_malha.surface_end()
