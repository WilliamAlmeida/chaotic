class_name Telegrafo
extends Node3D
## Aviso no chão (cena telegrafo.tscn): o disco cresce até o anel, onde o golpe vai cair.

@onready var _disco: MeshInstance3D = $Disco
@onready var _anel: MeshInstance3D = $Anel


func iniciar(cor: Color, raio: float, duracao: float) -> void:
	_disco.material_override = Efeitos.material(cor, 1.0, 0.3, true)
	_disco.scale = Vector3(raio * 0.1, 1.0, raio * 0.1)
	_anel.material_override = Efeitos.material(cor, 2.0, 0.9, true)
	_anel.scale = Vector3(raio, 1.0, raio)
	var tw := create_tween()
	tw.tween_property(_disco, "scale", Vector3(raio, 1.0, raio), duracao)
	tw.tween_callback(queue_free)
