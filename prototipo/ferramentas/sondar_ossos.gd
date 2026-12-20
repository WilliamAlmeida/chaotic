extends Node
## Lista os ossos de cada espécie (nome e altura/posição no modelo) e a caixa do modelo, para ajustar o retrato de rosto.

func _ready() -> void:
	for m: MonstroDados in Dados.catalogo.monstros:
		var modelo: ModeloMonstro = m.cena.instantiate()
		modelo.escala_base = m.escala
		add_child(modelo)
		var aabb := AABB()
		var primeiro := true
		for mi in modelo.find_children("*", "MeshInstance3D", true, false):
			var caixa := (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			aabb = caixa if primeiro else aabb.merge(caixa)
			primeiro = false
		var linhas := PackedStringArray()
		for sk in modelo.find_children("*", "Skeleton3D", true, false):
			var s := sk as Skeleton3D
			for i in s.get_bone_count():
				var n := s.get_bone_name(i).to_lower()
				if n.contains("cabe") or n.contains("head") or n.contains("pesc") or n.contains("neck") or n.contains("focin"):
					linhas.append("%s=%s" % [s.get_bone_name(i), (s.global_transform * s.get_bone_global_pose(i)).origin])
		print("%s escala=%s caixa=%s..%s ossos: %s" % [m.id, m.escala, aabb.position, aabb.end, ", ".join(linhas)])
		modelo.queue_free()
	get_tree().quit()
