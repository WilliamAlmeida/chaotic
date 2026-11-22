class_name Telegrafo
extends Node3D
## Aviso no chão (cena telegrafo.tscn): o disco cresce até o anel, onde o golpe vai cair.
## Com `queda`, uma esfera desce do alto até o centro no mesmo tempo (área lançada).

@onready var _disco: MeshInstance3D = $Disco
@onready var _anel: MeshInstance3D = $Anel


func iniciar(cor: Color, raio: float, duracao: float, queda := false) -> void:
	_disco.material_override = Efeitos.material(cor, 1.0, 0.38, true)
	_disco.scale = Vector3(raio * 0.1, 1.0, raio * 0.1)
	_anel.material_override = Efeitos.material(cor.lightened(0.2), 2.0, 0.95, true)
	_anel.scale = Vector3(raio, 1.0, raio)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_disco, "scale", Vector3(raio, 1.0, raio), duracao)
	if queda:
		var esfera: MeshInstance3D = MeshInstance3D.new()
		var malha: SphereMesh = SphereMesh.new()
		malha.radius = 0.45
		malha.height = 0.9
		esfera.mesh = malha
		esfera.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		esfera.material_override = Efeitos.material(cor.lightened(0.4), 3.0, 1.0, true)
		esfera.position = Vector3(0.0, 11.0, 0.0)
		add_child(esfera)
		tw.tween_property(esfera, "position:y", 0.3, duracao).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)
