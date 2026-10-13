class_name Explosao
extends Node3D
## Impacto (cena explosao.tscn): esfera que cresce e some + anel de choque no plano do chão.

@onready var _esfera: MeshInstance3D = $Esfera
@onready var _anel: MeshInstance3D = $Anel


func iniciar(cor: Color, raio: float, duracao: float) -> void:
	var mat := Efeitos.material(cor, 1.5, 0.3, true)
	_esfera.material_override = mat
	_esfera.scale = Vector3.ONE * raio * 0.2
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_esfera, "scale", Vector3.ONE * raio, duracao).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, duracao)

	var raio_anel := raio * 1.3
	var duracao_anel := duracao * 1.2
	var mat_anel := Efeitos.material(cor.lightened(0.35), 2.5, 0.9, true)
	_anel.material_override = mat_anel
	_anel.scale = Vector3(raio_anel * 0.15, 1.0, raio_anel * 0.15)
	tw.tween_property(_anel, "scale", Vector3(raio_anel, 1.0, raio_anel), duracao_anel).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat_anel, "albedo_color:a", 0.0, duracao_anel)
	tw.chain().tween_callback(queue_free)
