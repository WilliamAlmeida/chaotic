class_name Fantasma
extends MeshInstance3D
## Imagem residual translúcida (cena fantasma.tscn): rastro da esquiva, da investida e do salto,
## e a passiva Duplo Horizonte. Com o modelo do lutador, copia a silhueta dele na pose do momento
## (playtest 2026-12-19: antes era sempre uma cápsula); sem modelo, desenha a cápsula.


## Cápsula da altura dada (quando não há modelo para copiar).
func iniciar(cor: Color, altura: float, duracao: float) -> void:
	var capsula := mesh.duplicate() as CapsuleMesh
	capsula.height = altura
	mesh = capsula
	position.y += altura / 2.0
	_sumir(_material(cor), duracao)


## Copia as malhas visíveis de `modelo` (pose atual, inclusive das malhas com esqueleto) no lugar onde estão.
## Devolve false se não achou nenhuma malha (quem chama cai na cápsula).
func copiar(modelo: Node3D, cor: Color, duracao: float) -> bool:
	var mat := _material(cor)
	var copiou := false
	for no: Node in modelo.find_children("*", "MeshInstance3D", true, false):
		var m := no as MeshInstance3D
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var malha: Mesh = m.mesh
		if m.skin != null or not m.skeleton.is_empty():
			var congelada := m.bake_mesh_from_current_skeleton_pose()
			if congelada != null:
				malha = congelada
		var copia := MeshInstance3D.new()
		copia.mesh = malha
		copia.material_override = mat
		copia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(copia)
		copia.global_transform = m.global_transform
		copiou = true
	if not copiou:
		return false
	mesh = null
	_sumir(mat, duracao)
	return true


static func _material(cor: Color) -> StandardMaterial3D:
	return Efeitos.material(cor.lightened(0.1), 1.2, 0.6, true)


func _sumir(mat: StandardMaterial3D, duracao: float) -> void:
	material_override = mat
	var tw := create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, duracao)
	tw.tween_callback(queue_free)
