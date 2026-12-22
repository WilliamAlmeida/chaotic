@tool
class_name Obstaculo
extends StaticBody3D
## Obstáculo do cenário (cena obstaculo.tscn): dá cobertura, bloqueia projéteis e quebra com dano.
## A malha e a colisão são montadas a partir de raio, altura e estilo, inclusive no editor.
## A colisão é sempre o cilindro raio x altura; o visual (FormasCenario.obstaculo) cabe nele.

signal destruido(obstaculo: Obstaculo)

@export_range(0.3, 3.0, 0.05) var raio := 1.0:
	set(valor):
		raio = valor
		_montar()
@export_range(0.5, 8.0, 0.1) var altura := 2.0:
	set(valor):
		altura = valor
		_montar()
@export_enum("rocha", "pilar", "arvore", "cristal", "coluna_quebrada", "tronco", "coral", "bobina", "bloco", "basalto",
		"pilone", "coluna_coral", "cogumelo", "toco", "pilar_rachado", "torre_choque") var estilo := "rocha":
	set(valor):
		estilo = valor
		_montar()
## Cor da rocha/base (normalmente a cor do chão clareada).
@export var cor_rocha := Color("#7a6a58"):
	set(valor):
		cor_rocha = valor
		_montar()
## Cor do detalhe do estilo (copa, cristal, coral, luz). Alfa 0 = padrão do estilo.
@export var cor_detalhe := Color(0, 0, 0, 0):
	set(valor):
		cor_detalhe = valor
		_montar()
## Tom da sombra do cel shading (combina com a luz da arena).
@export var cor_sombra := Color(0.5, 0.47, 0.66):
	set(valor):
		cor_sombra = valor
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


## Sobe do chão em `duracao` s (parede do equipamento): a colisão já vale desde o começo.
func erguer(duracao: float) -> void:
	if _tween:
		_tween.kill()
	scale = Vector3(1.0, 0.05, 1.0)
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "scale", Vector3.ONE, maxf(duracao, 0.01)).set_ease(Tween.EASE_OUT) \
		.set_trans(Tween.TRANS_BACK)


## Obstáculo temporário que acabou: para de colidir e afunda no chão.
func recolher(duracao := 0.35) -> void:
	vida = 0.0
	collision_layer = 0
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "scale", Vector3(1.0, 0.05, 1.0), duracao).set_ease(Tween.EASE_IN)
	_tween.tween_callback(queue_free)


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

	# A semente sai da posição: dois obstáculos iguais na mesma arena não ficam idênticos.
	var semente := int(roundf(position.x * 31.0 + position.z * 17.0))
	var mi := MeshInstance3D.new()
	mi.mesh = FormasCenario.obstaculo(estilo, raio, altura, cor_rocha, cor_detalhe, semente)
	# material_override: é ele que a câmera da luta troca para esmaecer o que tapa a visão.
	mi.material_override = FormasCenario.material(true, 2.0, cor_sombra)
	add_child(mi)
