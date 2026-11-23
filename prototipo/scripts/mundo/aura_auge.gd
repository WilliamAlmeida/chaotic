class_name AuraAuge
extends Node3D
## Sinal visível de longe de uma criatura no auge (período e clima favoritos; tempo-e-clima.md, regra 10): uma
## coluna fina de luz dourada que se vê por cima das árvores, um anel girando no chão e fagulhas subindo. Sem luz
## pontual (no renderer Compatibility ela pesaria no chão inteiro); tudo aditivo e sem sombra.

const COR := Color(1.0, 0.82, 0.32)

## Altura (m) da coluna de luz.
@export var altura_coluna := 16.0
## Giro do anel (rad/s).
@export var giro := 1.4

var _anel: MeshInstance3D


## Monta a aura para uma criatura da escala dada.
static func criar(escala: float) -> AuraAuge:
	var a := AuraAuge.new()
	a.name = "AuraAuge"
	a._montar(escala)
	return a


func _process(delta: float) -> void:
	if _anel:
		_anel.rotate_y(giro * delta)


func _montar(escala: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(COR, 0.32)
	var coluna := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.04
	cil.bottom_radius = 0.32 * escala
	cil.height = altura_coluna
	cil.radial_segments = 8
	cil.rings = 1
	cil.cap_top = false
	cil.cap_bottom = false
	cil.material = mat
	coluna.mesh = cil
	coluna.position.y = altura_coluna * 0.5
	coluna.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	coluna.visibility_range_end = 220.0
	add_child(coluna)
	var mat_anel := mat.duplicate() as StandardMaterial3D
	mat_anel.albedo_color = Color(COR, 0.75)
	_anel = MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.95 * escala
	toro.outer_radius = 1.12 * escala
	toro.rings = 24
	toro.ring_segments = 4
	toro.material = mat_anel
	_anel.mesh = toro
	_anel.position.y = 0.08
	_anel.scale = Vector3(1.0, 0.25, 1.0)
	_anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_anel.visibility_range_end = 90.0
	add_child(_anel)
	var f := CPUParticles3D.new()
	var bola := SphereMesh.new()
	bola.radius = 0.06
	bola.height = 0.12
	bola.radial_segments = 6
	bola.rings = 3
	var mat_f := mat.duplicate() as StandardMaterial3D
	mat_f.albedo_color = Color(COR, 1.0)
	mat_f.vertex_color_use_as_albedo = true
	bola.material = mat_f
	f.mesh = bola
	f.amount = 22
	f.lifetime = 1.8
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.8 * escala
	f.direction = Vector3.UP
	f.spread = 18.0
	f.initial_velocity_min = 0.6
	f.initial_velocity_max = 1.4
	f.gravity = Vector3(0, 0.6, 0)
	f.scale_amount_min = 0.7
	f.scale_amount_max = 1.4
	f.color = COR
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1, 1, 1, 1))
	rampa.set_color(1, Color(1, 1, 1, 0))
	f.color_ramp = rampa
	f.position.y = 0.6 * escala
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.visibility_range_end = 90.0
	add_child(f)
