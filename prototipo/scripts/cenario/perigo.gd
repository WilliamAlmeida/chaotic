@tool
class_name Perigo
extends Node3D
## Área especial do chão (cena perigo.tscn), montada a partir de tipo e raio, inclusive no editor:
## lava (dano contínuo), água (deixa lento), capim alto e névoa (escondem quem não está atacando).
## Quem voa passa por cima de lava e água.
## O visual é só leitura: a área que vale é sempre o círculo de `raio` (contem()).

@export_enum("lava", "agua", "mato", "nevoa") var tipo := "lava":
	set(valor):
		tipo = valor
		_montar()
@export_range(0.5, 6.0, 0.1) var raio := 2.0:
	set(valor):
		raio = valor
		_montar()
## Cor da névoa (normalmente o horizonte do céu clareado).
@export var cor_nevoa := Color("#e8eef2"):
	set(valor):
		cor_nevoa = valor
		_montar()
## Semente das folhas do capim e das nuvens da névoa.
@export var semente := 0:
	set(valor):
		semente = valor
		_montar()

## Desligado pelo ativo de um equipamento (Selo de Calma, equipamento-multiuso.md): não vale nem aparece até
## religar. Quem desliga é quem religa (UsoEquipamento guarda o tempo).
var ativo := true:
	set(valor):
		ativo = valor
		visible = valor

var _montado := false


func _ready() -> void:
	add_to_group("perigos")
	_montado = true
	_montar()


func contem(pos: Vector3) -> bool:
	return ativo and Vector2(global_position.x, global_position.z).distance_to(Vector2(pos.x, pos.z)) <= raio


func esconde() -> bool:
	return ativo and tipo in ["mato", "nevoa"]


func _montar() -> void:
	if not _montado:
		return
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	match tipo:
		"mato":
			_montar_mato()
		"nevoa":
			_montar_nevoa()
		_:
			_montar_poca()


func _gerador() -> RandomNumberGenerator:
	var gerador := RandomNumberGenerator.new()
	gerador.seed = semente
	return gerador


func _sem_sombra(no: GeometryInstance3D) -> void:
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Lava e água: poça animada com beirada (crosta/espuma) e uma moldura de pedras em volta.
func _montar_poca() -> void:
	var lava := tipo == "lava"
	var poca := CylinderMesh.new()
	poca.top_radius = raio
	poca.bottom_radius = raio
	poca.height = 0.06
	poca.radial_segments = 40
	var mp := MeshInstance3D.new()
	mp.mesh = poca
	mp.material_override = FormasCenario.material_liquido(tipo, raio)
	mp.position.y = 0.03
	_sem_sombra(mp)
	add_child(mp)

	# Moldura: pedrinhas na beirada (escuras na lava, claras na água), dentro do raio.
	var gerador := _gerador()
	var cor_pedra := Color(0.2, 0.11, 0.1) if lava else Color(0.62, 0.66, 0.68)
	var c := ConstrutorMalha.new()
	var pedras := int(raio * 9.0)
	for i in pedras:
		var ang := TAU * (i + gerador.randf_range(-0.3, 0.3)) / pedras
		var tamanho := gerador.randf_range(0.12, 0.26)
		var r := raio - tamanho * 0.6
		c.esfera(ConstrutorMalha.t(Vector3(cos(ang) * r, 0.05, sin(ang) * r)), Vector3(tamanho * 1.3, tamanho * 0.7, tamanho),
			cor_pedra.darkened(0.25), 5, 3, 0.2, gerador, true, cor_pedra)
	var moldura := MeshInstance3D.new()
	moldura.mesh = c.malha()
	moldura.material_override = FormasCenario.material(true)
	_sem_sombra(moldura)
	add_child(moldura)

	if lava:
		var luz := OmniLight3D.new()
		luz.light_color = Color(1.0, 0.45, 0.12)
		luz.light_energy = 1.6
		luz.omni_range = raio * 2.6
		luz.position.y = 1.0
		add_child(luz)
	_montar_bolhas(Color(1.0, 0.62, 0.15) if lava else Color(0.85, 0.96, 1.0), lava)


## Fagulhas subindo da lava / respingos da água (CPUParticles3D: o renderer é GL Compatibility).
func _montar_bolhas(cor: Color, sobe: bool) -> void:
	if Engine.is_editor_hint() or DisplayServer.get_name() == "headless":
		return
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	var gota := SphereMesh.new()
	gota.radius = 0.06
	gota.height = 0.12
	gota.radial_segments = 6
	gota.rings = 3
	gota.material = material
	var p := CPUParticles3D.new()
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	p.mesh = gota
	p.amount = int(raio * 7.0)
	p.lifetime = 1.6 if sobe else 0.9
	p.preprocess = p.lifetime
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.05
	p.emission_ring_radius = raio * 0.85
	p.emission_ring_inner_radius = 0.0
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 0.8 if sobe else 1.4
	p.initial_velocity_max = 2.2 if sobe else 2.4
	p.gravity = Vector3(0.0, 0.4 if sobe else -6.0, 0.0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.6
	p.color = cor
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1, 1, 1, 1))
	rampa.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = rampa
	p.position.y = 0.1
	_sem_sombra(p)
	add_child(p)


## Capim alto: base escura, folhas em gradiente num único MultiMesh e um aro de tufos baixos na beirada.
func _montar_mato() -> void:
	var base := CylinderMesh.new()
	base.top_radius = raio
	base.bottom_radius = raio
	base.height = 0.04
	base.radial_segments = 32
	var mb := MeshInstance3D.new()
	mb.mesh = base
	mb.material_override = Efeitos.material_toon(Color("#2a5220"), 0.0, false)
	mb.position.y = 0.03
	_sem_sombra(mb)
	add_child(mb)

	var folha := ConstrutorMalha.new()
	folha.prisma(Transform3D.IDENTITY, 0.11, 0.0, 1.75, 4, Color("#2f6a26"), true, Color("#8fd05a"))
	var gerador := _gerador()
	var total := int(raio * raio * 4.0)
	var aro := int(raio * 10.0)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = folha.malha()
	multi.instance_count = total + aro
	for i in total + aro:
		var no_aro := i >= total
		var ang := gerador.randf() * TAU
		var r := raio * 0.97 if no_aro else sqrt(gerador.randf()) * raio * 0.93
		var largura := gerador.randf_range(0.08, 0.14)
		var altura := gerador.randf_range(0.5, 0.9) if no_aro else gerador.randf_range(1.4, 2.1)
		var inclinacao := Vector3(gerador.randf_range(-0.2, 0.2), gerador.randf() * TAU, gerador.randf_range(-0.2, 0.2))
		var base_folha := Basis.from_euler(inclinacao) * Basis.from_scale(Vector3(largura / 0.11, altura / 1.75, largura / 0.11))
		multi.set_instance_transform(i, Transform3D(base_folha, Vector3(cos(ang) * r, 0.0, sin(ang) * r)))
		var tom := gerador.randf_range(0.72, 1.0)
		multi.set_instance_color(i, Color(tom, tom, tom * gerador.randf_range(0.75, 1.0)))
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = multi
	mm.material_override = FormasCenario.material(false)
	_sem_sombra(mm)
	add_child(mm)


## Névoa: tufos macios que sobem e descem, e um aro pálido no chão marcando a área.
func _montar_nevoa() -> void:
	var gerador := _gerador()
	var aro := ConstrutorMalha.new()
	var segmentos := 48
	for i in segmentos:
		# Tracejado: um gomo sim, um não.
		if i % 2 == 1:
			continue
		var a0 := TAU * i / segmentos
		var a1 := TAU * (i + 1) / segmentos
		var v0 := aro.vertice(Vector3(cos(a0) * (raio - 0.12), 0.0, sin(a0) * (raio - 0.12)), Vector3.UP, Color.WHITE)
		var v1 := aro.vertice(Vector3(cos(a0) * raio, 0.0, sin(a0) * raio), Vector3.UP, Color.WHITE)
		var v2 := aro.vertice(Vector3(cos(a1) * raio, 0.0, sin(a1) * raio), Vector3.UP, Color.WHITE)
		var v3 := aro.vertice(Vector3(cos(a1) * (raio - 0.12), 0.0, sin(a1) * (raio - 0.12)), Vector3.UP, Color.WHITE)
		aro.quad(v0, v1, v2, v3, Vector3.UP)
	var ma := MeshInstance3D.new()
	ma.mesh = aro.malha()
	ma.material_override = Efeitos.material(cor_nevoa, 0.3, 0.55, true)
	ma.position.y = 0.05
	_sem_sombra(ma)
	add_child(ma)
	# Véu rente ao chão: deixa claro onde a névoa começa.
	var veu := SphereMesh.new()
	veu.radius = 1.0
	veu.height = 2.0
	veu.radial_segments = 20
	veu.rings = 8
	var mv := MeshInstance3D.new()
	mv.mesh = veu
	mv.material_override = FormasCenario.material_nevoa(cor_nevoa, 0.5, 1.2)
	mv.scale = Vector3(raio * 1.02, 0.55, raio * 1.02)
	mv.position.y = 0.1
	_sem_sombra(mv)
	add_child(mv)

	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.radial_segments = 16
	esfera.rings = 8
	var material := FormasCenario.material_nevoa(cor_nevoa, 0.5, 1.6)
	for i in 7:
		var ang := gerador.randf() * TAU
		var r := gerador.randf() * raio * 0.6
		var mn := MeshInstance3D.new()
		mn.mesh = esfera
		mn.material_override = material
		_sem_sombra(mn)
		mn.position = Vector3(cos(ang) * r, gerador.randf_range(0.8, 1.6), sin(ang) * r)
		mn.scale = Vector3(raio * 0.55, raio * 0.35, raio * 0.55) * gerador.randf_range(0.8, 1.2)
		add_child(mn)
		var subir := gerador.randf_range(1.5, 2.5)
		var descer := gerador.randf_range(1.5, 2.5)
		if not Engine.is_editor_hint():
			var tw := mn.create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			tw.tween_property(mn, "position:y", mn.position.y + 0.35, subir).set_trans(Tween.TRANS_SINE)
			tw.tween_property(mn, "position:y", mn.position.y, descer).set_trans(Tween.TRANS_SINE)
