class_name Fantasma
extends MeshInstance3D
## Imagem residual translúcida (cena fantasma.tscn), usada pela passiva Duplo Horizonte.


func iniciar(cor: Color, altura: float, duracao: float) -> void:
	var capsula := mesh.duplicate() as CapsuleMesh
	capsula.height = altura
	mesh = capsula
	position.y += altura / 2.0
	var mat := Efeitos.material(cor.lightened(0.3), 1.2, 0.45, true)
	material_override = mat
	var tw := create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, duracao)
	tw.tween_callback(queue_free)
