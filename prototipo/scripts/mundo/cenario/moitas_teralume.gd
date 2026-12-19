class_name MoitasTeralume
extends RefCounted
## Moitas de capim alto do Bosque de Teralume (nó `Capim`): esconderijos do Explorador (MoitaCapim).

## Moitas: (x, z, raio).
const MOITAS: Array[Vector3] = [Vector3(9, -9, 2.8), Vector3(19, -21, 3.0), Vector3(16, 14, 2.6), Vector3(-22, 9, 3.0),
	Vector3(25, 6, 2.6), Vector3(-6, 24, 2.8), Vector3(31, -30, 3.2), Vector3(-38, -2, 3.0), Vector3(-17, -34, 2.8),
	Vector3(6, -40, 3.0), Vector3(40, 18, 2.8), Vector3(-30, 30, 3.0)]

var _ctx: ContextoCenario


func _init(contexto: ContextoCenario) -> void:
	_ctx = contexto


func montar() -> void:
	var grupo := Node3D.new()
	grupo.name = "Capim"
	_ctx.raiz.add_child(grupo)
	for i: int in MOITAS.size():
		var m: Vector3 = MOITAS[i]
		var moita := MoitaCapim.new()
		moita.name = "Capim%d" % (i + 1)
		moita.raio = m.z
		moita.quantidade = int(70.0 * m.z * m.z / 6.8)
		moita.altura = 1.35
		moita.cor = Color(0.3, 0.5, 0.24)
		moita.position = Vector3(m.x, _ctx.altura(m.x, m.y) - 0.05, m.y)
		moita.visibility_range_end = 90.0
		grupo.add_child(moita)
