@tool
class_name Perigo
extends Node3D
## Área especial do chão (cena perigo.tscn), montada a partir de tipo e raio, inclusive no editor:
## lava (dano contínuo), água (deixa lento), capim alto e névoa (escondem quem não está atacando).
## Quem voa passa por cima de lava e água.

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

var _montado := false


func _ready() -> void:
	add_to_group("perigos")
	_montado = true
	_montar()


func contem(pos: Vector3) -> bool:
	return Vector2(global_position.x, global_position.z).distance_to(Vector2(pos.x, pos.z)) <= raio


func esconde() -> bool:
	return tipo in ["mato", "nevoa"]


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
			var poca := CylinderMesh.new()
			poca.top_radius = raio
			poca.bottom_radius = raio
			poca.height = 0.06
			poca.radial_segments = 40
			var mp := MeshInstance3D.new()
			mp.mesh = poca
			if tipo == "lava":
				mp.material_override = Efeitos.material(Color(1.0, 0.35, 0.08), 1.1)
			else:
				mp.material_override = Efeitos.material(Color(0.2, 0.5, 1.0), 0.3, 0.75)
			mp.position.y = 0.03
			add_child(mp)


func _montar_mato() -> void:
	var base := CylinderMesh.new()
	base.top_radius = raio
	base.bottom_radius = raio
	base.height = 0.04
	var mb := MeshInstance3D.new()
	mb.mesh = base
	mb.material_override = Efeitos.material_toon(Color("#2f5a24"), 0.0, false)
	mb.position.y = 0.03
	add_child(mb)
	# Folhas: um MultiMesh por tom (4 draw calls por moita), todas a partir do mesmo cone.
	var tons := [Color("#4f8f35"), Color("#5fa63f"), Color("#3f7a2c"), Color("#77b84a")]
	var folha := CylinderMesh.new()
	folha.top_radius = 0.0
	folha.bottom_radius = 0.11
	folha.height = 1.75
	folha.radial_segments = 4
	var por_tom: Array[Array] = [[], [], [], []]
	var gerador := RandomNumberGenerator.new()
	gerador.seed = semente
	for i in int(raio * raio * 4.0):
		var ang := gerador.randf() * TAU
		var r := sqrt(gerador.randf()) * raio * 0.95
		var largura := gerador.randf_range(0.08, 0.14)
		var altura := gerador.randf_range(1.4, 2.1)
		var inclinacao := Vector3(gerador.randf_range(-0.2, 0.2), 0.0, gerador.randf_range(-0.2, 0.2))
		var base_folha := Basis.from_euler(inclinacao) * Basis.from_scale(Vector3(largura / 0.11, altura / 1.75, largura / 0.11))
		por_tom[i % tons.size()].append(Transform3D(base_folha, Vector3(cos(ang) * r, altura / 2.0, sin(ang) * r)))
	for t in tons.size():
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = folha
		multi.instance_count = por_tom[t].size()
		for k in por_tom[t].size():
			multi.set_instance_transform(k, por_tom[t][k])
		var mm := MultiMeshInstance3D.new()
		mm.multimesh = multi
		mm.material_override = Efeitos.material_toon(tons[t], 0.0, false)
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mm)


func _montar_nevoa() -> void:
	var gerador := RandomNumberGenerator.new()
	gerador.seed = semente
	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	var material := Efeitos.material(cor_nevoa, 0.2, 0.38, true)
	for i in 7:
		var ang := gerador.randf() * TAU
		var r := gerador.randf() * raio * 0.6
		var mn := MeshInstance3D.new()
		mn.mesh = esfera
		mn.material_override = material
		mn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mn.position = Vector3(cos(ang) * r, gerador.randf_range(0.8, 1.6), sin(ang) * r)
		mn.scale = Vector3(raio * 0.55, raio * 0.35, raio * 0.55) * gerador.randf_range(0.8, 1.2)
		add_child(mn)
		var subir := gerador.randf_range(1.5, 2.5)
		var descer := gerador.randf_range(1.5, 2.5)
		if not Engine.is_editor_hint():
			var tw := mn.create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			tw.tween_property(mn, "position:y", mn.position.y + 0.35, subir).set_trans(Tween.TRANS_SINE)
			tw.tween_property(mn, "position:y", mn.position.y, descer).set_trans(Tween.TRANS_SINE)
