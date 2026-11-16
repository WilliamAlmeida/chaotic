extends GdUnitTestSuite
## Tunelamento a 33 m/s com Jolt (ADR-0007 §3, Validation Criteria 1).
## Cena minima: CharacterBody3D (capsula r=0,35) contra parede de 0,3 m e contra ZonaQueda de 4 m.

var _entrou: bool = false


class Corpo extends CharacterBody3D:
	var vel: Vector3 = Vector3(33.0, 0.0, 0.0)

	func _physics_process(_delta: float) -> void:
		velocity = vel
		move_and_slide()


func _montar_corpo(raiz: Node3D) -> Corpo:
	var corpo: Corpo = Corpo.new()
	corpo.collision_layer = Camadas.ATORES
	corpo.collision_mask = Camadas.TERRENO
	corpo.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var forma: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	forma.shape = cap
	corpo.add_child(forma)
	raiz.add_child(corpo)
	return corpo


func _caixa(raiz: Node3D, objeto: CollisionObject3D, tamanho: Vector3, pos: Vector3) -> void:
	var forma: CollisionShape3D = CollisionShape3D.new()
	var caixa: BoxShape3D = BoxShape3D.new()
	caixa.size = tamanho
	forma.shape = caixa
	objeto.add_child(forma)
	objeto.position = pos
	raiz.add_child(objeto)


func _on_entrou(_c: Node3D) -> void:
	_entrou = true


func test_nao_atravessa_parede_de_0_3_m() -> void:
	var raiz: Node3D = auto_free(Node3D.new())
	add_child(raiz)
	var parede: StaticBody3D = StaticBody3D.new()
	parede.collision_layer = Camadas.TERRENO
	_caixa(raiz, parede, Vector3(0.3, 4.0, 4.0), Vector3(5.0, 0.0, 0.0))
	var corpo: Corpo = _montar_corpo(raiz)
	for i: int in 90:
		await get_tree().physics_frame
	assert_float(corpo.global_position.x).is_less(5.0)


func test_entra_na_zona_de_queda_de_4_m() -> void:
	_entrou = false
	var raiz: Node3D = auto_free(Node3D.new())
	add_child(raiz)
	var zona: Area3D = Area3D.new()
	zona.collision_layer = Camadas.ZONAS
	zona.collision_mask = Camadas.ATORES
	zona.body_entered.connect(_on_entrou)
	_caixa(raiz, zona, Vector3(4.0, 4.0, 4.0), Vector3(10.0, 0.0, 0.0))
	_montar_corpo(raiz)
	for i: int in 60:
		await get_tree().physics_frame
	assert_bool(_entrou).is_true()
