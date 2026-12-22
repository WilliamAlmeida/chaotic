@tool
class_name PilarSolto
extends Obstaculo
## O corpo do PilarInstavel: bloqueia e dá cobertura como qualquer obstáculo, mas no fim da resistência não quebra: cede,
## e a armadilha decide para onde ele tomba.

## A resistência acabou (uma vez).
signal cedeu

var _cedendo := false
## Inclinação (rad) em repouso: torto = por um fio (rodada em que os pilares racham).
var _torto := 0.0


func danificar(dano: float) -> void:
	if _cedendo:
		return
	vida -= dano
	if vida <= 0.0:
		_cedendo = true
		cedeu.emit()
		return
	# Cada golpe o faz balançar.
	_novo_tween()
	_tween.tween_method(_inclinar.bind(Vector3.RIGHT), _torto, _torto + 0.07, 0.06)
	_tween.tween_method(_inclinar.bind(Vector3.RIGHT), _torto + 0.07, _torto - 0.05, 0.1)
	_tween.tween_method(_inclinar.bind(Vector3.RIGHT), _torto - 0.05, _torto, 0.12)


## Entorta o visual (a colisão continua em pé).
func entortar(angulo: float) -> void:
	_torto = angulo
	_inclinar(angulo, Vector3.RIGHT)


## Aviso: começa a pender na direção da queda.
func pender(direcao: Vector3, tempo: float) -> void:
	_novo_tween()
	_tween.tween_method(_inclinar.bind(direcao), 0.0, 0.16, maxf(tempo, 0.01)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## Queda: deixa de bloquear, tomba em `tempo` s e, já no chão, afunda e some.
func tombar(direcao: Vector3, tempo: float) -> void:
	vida = 0.0
	collision_layer = 0
	destruido.emit(self)
	_novo_tween()
	_tween.tween_method(_inclinar.bind(direcao), 0.16, PI * 0.5, maxf(tempo, 0.01)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_tween.tween_interval(1.0)
	_tween.tween_property(self, "position:y", -raio * 2.2, 0.8).set_ease(Tween.EASE_IN)
	_tween.tween_callback(queue_free)


func _novo_tween() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)


## Gira o visual sobre a beirada da base (a colisão fica em pé; na queda ela já está desligada).
func _inclinar(angulo: float, direcao: Vector3) -> void:
	var pe := direcao * raio
	var giro := Basis(Vector3.UP.cross(direcao).normalized(), angulo)
	for filho: Node in get_children():
		if filho is MeshInstance3D:
			(filho as MeshInstance3D).transform = Transform3D(giro, pe - giro * pe)
