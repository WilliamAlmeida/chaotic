@tool
class_name Obstaculo
extends StaticBody3D
## Obstáculo do cenário (cena obstaculo.tscn): dá cobertura, bloqueia projéteis e quebra com dano.
## A malha e a colisão são montadas a partir de raio, altura e estilo, inclusive no editor.

signal destruido(obstaculo: Obstaculo)

@export_range(0.3, 3.0, 0.05) var raio := 1.0:
	set(valor):
		raio = valor
		_montar()
@export_range(0.5, 8.0, 0.1) var altura := 2.0:
	set(valor):
		altura = valor
		_montar()
@export_enum("rocha", "pilar", "arvore") var estilo := "rocha":
	set(valor):
		estilo = valor
		_montar()
## Cor da rocha (normalmente a cor do chão clareada).
@export var cor_rocha := Color("#7a6a58"):
	set(valor):
		cor_rocha = valor
		_montar()

var vida := 0.0
var _montado := false
var _tween: Tween


func _ready() -> void:
	vida = 40.0 + altura * 12.0 + raio * 25.0
	_montado = true
	_montar()


## Verdadeiro se o ponto está dentro do volume do obstáculo.
func contem(pos: Vector3) -> bool:
	return pos.y <= altura + 0.2 and centro().distance_to(Vector2(pos.x, pos.z)) <= raio


func centro() -> Vector2:
	return Vector2(global_position.x, global_position.z)


func danificar(dano: float) -> void:
	if vida <= 0.0:
		return
	vida -= dano
	# Um tween de escala por vez (acertos seguidos não brigam com a queda).
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if vida <= 0.0:
		collision_layer = 0
		Efeitos.explosao(get_parent(), global_position + Vector3(0, altura * 0.5, 0), Color(0.78, 0.68, 0.52), raio * 2.5, 0.5)
		destruido.emit(self)
		_tween.tween_property(self, "scale", Vector3(1.3, 0.05, 1.3), 0.35).set_ease(Tween.EASE_IN)
		_tween.tween_callback(queue_free)
	else:
		_tween.tween_property(self, "scale", Vector3(0.9, 1.0, 0.9), 0.05)
		_tween.tween_property(self, "scale", Vector3.ONE, 0.12)


func _montar() -> void:
	if not _montado:
		return
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	var forma := CylinderShape3D.new()
	forma.radius = raio
	forma.height = altura
	var col := CollisionShape3D.new()
	col.shape = forma
	col.position.y = altura / 2.0
	add_child(col)

	var tronco := CylinderMesh.new()
	tronco.height = altura
	var mi := MeshInstance3D.new()
	mi.mesh = tronco
	mi.position.y = altura / 2.0
	add_child(mi)
	match estilo:
		"arvore":
			tronco.top_radius = raio * 0.6
			tronco.bottom_radius = raio * 0.8
			mi.material_override = Efeitos.material_toon(Color(0.4, 0.27, 0.16))
			var copa := SphereMesh.new()
			copa.radius = raio * 2.1
			copa.height = raio * 3.0
			var mc := MeshInstance3D.new()
			mc.mesh = copa
			mc.material_override = Efeitos.material_toon(Color(0.22, 0.5, 0.25))
			mc.position.y = altura + raio * 0.6
			add_child(mc)
		"pilar":
			tronco.top_radius = raio
			tronco.bottom_radius = raio
			mi.material_override = Efeitos.material_toon(Color(0.85, 0.85, 0.8))
			var topo := BoxMesh.new()
			topo.size = Vector3(raio * 2.6, 0.4, raio * 2.6)
			var mt := MeshInstance3D.new()
			mt.mesh = topo
			mt.material_override = Efeitos.material_toon(Color(0.9, 0.9, 0.85))
			mt.position.y = altura
			add_child(mt)
		_:
			tronco.top_radius = raio * 0.45
			tronco.bottom_radius = raio
			mi.material_override = Efeitos.material_toon(cor_rocha)
