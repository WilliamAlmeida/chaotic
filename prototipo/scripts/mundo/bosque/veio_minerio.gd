class_name VeioMinerio
extends Node3D
## Pedra com um veio de minério, no chão do Bosque: a comida do Craguil. Inteira, brilha; comida, fica partida. Também faz as
## peças pequenas da história dele (a pedra cuspida e a fita da perna).

const PEDRA := Color(0.36, 0.35, 0.33)
const MINERIO := Color(1.0, 0.66, 0.24)
const PANO := Color(0.78, 0.3, 0.26)

var comido := false

var _inteira: Node3D
var _partida: Node3D


static func criar(p_comido: bool) -> VeioMinerio:
	var v := VeioMinerio.new()
	v.name = "VeioMinerio"
	v.comido = p_comido
	return v


func _ready() -> void:
	_inteira = _grupo([[Vector3(0, 0.28, 0), 0.62], [Vector3(0.45, 0.12, 0.25), 0.3]], 6)
	_partida = _grupo([[Vector3(-0.35, 0.12, 0.1), 0.34], [Vector3(0.4, 0.1, -0.2), 0.3], [Vector3(0.1, 0.08, 0.5), 0.22], [Vector3(-0.1, 0.07, -0.45), 0.2]], 1)
	_mostrar()


## Parte daqui a `atraso` s.
func comer(atraso: float) -> void:
	comido = true
	get_tree().create_timer(atraso, false).timeout.connect(func() -> void:
		if is_inside_tree():
			Som.tocar(&"impacto_area_pedra", global_position, 0.0, -8.0)
			_mostrar())


func _mostrar() -> void:
	_inteira.visible = not comido
	_partida.visible = comido


func _grupo(rochas: Array, brilhos: int) -> Node3D:
	var g := Node3D.new()
	add_child(g)
	for r: Array in rochas:
		g.add_child(_pedra(r[0], r[1]))
	for i in brilhos:
		var b := MeshInstance3D.new()
		var m := PrismMesh.new()
		m.size = Vector3(0.07, 0.26, 0.05)
		b.mesh = m
		b.material_override = _material(MINERIO, 1.2)
		var ang := TAU * i / maxi(brilhos, 1)
		b.position = Vector3(cos(ang) * 0.42, 0.3 + 0.12 * sin(ang * 2.0), sin(ang) * 0.42)
		b.rotation = Vector3(0.4, -ang, 0.7)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(b)
	return g


## Pedra solta: a que ele cospe ou, com `minerio`, a que ele come.
static func pedrinha(minerio := false) -> Node3D:
	var n := Node3D.new()
	n.name = "PedraCuspida"
	n.add_child(_pedra(Vector3.ZERO, 0.16))
	if minerio:
		for k in 3:
			var b := MeshInstance3D.new()
			var m := PrismMesh.new()
			m.size = Vector3(0.07, 0.16, 0.05)
			b.mesh = m
			b.material_override = _material(MINERIO, 1.2)
			b.position = Vector3(0.1 * (k - 1), 0.09, 0.06 * (k % 2))
			b.rotation.z = 0.5 * (k - 1)
			n.add_child(b)
	return n


## Fita com o número `n`, para prender num osso da perna.
static func fita(n: String) -> Node3D:
	var f := Node3D.new()
	f.position.y = 0.1
	# O osso da perna aponta para o chão: de cabeça para baixo nele, o número fica de pé.
	f.rotation.x = PI
	var aro := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.17
	t.outer_radius = 0.235
	t.rings = 14
	t.ring_segments = 6
	aro.mesh = t
	aro.scale = Vector3(1, 1.6, 1)
	aro.material_override = _material(PANO)
	f.add_child(aro)
	for lado: float in [-1.0, 1.0]:
		var ponta := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.17, 0.15, 0.012)
		ponta.mesh = b
		ponta.material_override = _material(PANO.lightened(0.55))
		ponta.position = Vector3(lado * 0.25, -0.03, 0.0)
		ponta.rotation.y = PI * 0.5
		f.add_child(ponta)
		var l := Label3D.new()
		l.text = n
		l.font = Tema.fonte("titulo")
		l.font_size = 64
		l.pixel_size = 0.002
		l.outline_size = 0
		l.modulate = Color(0.25, 0.1, 0.1)
		l.position = Vector3(lado * 0.26, -0.03, 0.0)
		l.rotation.y = lado * PI * 0.5
		f.add_child(l)
	return f


static func _pedra(pos: Vector3, raio: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = raio
	e.height = raio * 1.5
	e.radial_segments = 7
	e.rings = 4
	m.mesh = e
	m.material_override = _material(PEDRA)
	m.position = pos
	m.rotation.y = pos.x * 7.0
	return m


## Pedra chata na beira do lago, onde o Velamar dorme.
static func pedra_rasa() -> Node3D:
	var n := Node3D.new()
	n.name = "PedraRasa"
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 1.25
	c.bottom_radius = 1.5
	c.height = 0.5
	c.radial_segments = 9
	c.rings = 1
	m.mesh = c
	m.material_override = _material(PEDRA)
	n.add_child(m)
	return n


## Cor lisa, sem sombra (fumaça, respingo).
static func material_liso(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = cor
	if cor.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func _material(cor: Color, brilho := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/toon.gdshader")
	m.set_shader_parameter(&"cor", cor)
	if brilho > 0.0:
		m.set_shader_parameter(&"emissao", cor)
		m.set_shader_parameter(&"forca_emissao", brilho)
	else:
		m.next_pass = Efeitos.material_contorno()
	return m
