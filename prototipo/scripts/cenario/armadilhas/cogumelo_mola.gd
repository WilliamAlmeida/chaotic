class_name CogumeloMola
extends Armadilha
## Cogumelo vermelho baixo e largo: quem pisa nele é jogado para o alto (passa por cima dos obstáculos e escapa de golpe de
## área). Depois murcha por um tempo. Quem voa passa por cima.

const VERMELHO := Color(0.9, 0.2, 0.16)
const PE := Color(0.95, 0.89, 0.76)
const ALTURA := 0.7
## Altura (fração) enquanto recarrega.
const MURCHO := 0.45

var _corpo: MeshInstance3D
var _tween: Tween


func processar(delta: float, lutadores: Array[Lutador], ajustes: AjustesCombate) -> void:
	if estado == Fase.RECARGA:
		restante -= delta
		if restante <= 0.0:
			_ir(Fase.PRONTA)
		return
	var pulou := false
	for l: Lutador in lutadores:
		if not l.vivo() or l.dados.voa or not l.is_on_floor() or not l.pode_ser_lancado() \
				or distancia(l.global_position) > raio:
			continue
		l.lancar(ajustes.cogumelo_lancamento)
		l.mostrar_texto("Boing!", Color(1.0, 0.55, 0.45), 64)
		pulou = true
	if pulou:
		_ir(Fase.RECARGA, ajustes.cogumelo_recarga)


func _raio_marca() -> float:
	return raio + 0.3


func _montar() -> void:
	var c := ConstrutorMalha.new()
	c.revolucao(Transform3D.IDENTITY, PackedVector2Array([Vector2(raio * 0.5, -0.05), Vector2(raio * 0.44, ALTURA * 0.45)]), 10,
		PackedColorArray([PE.darkened(0.25), PE]))
	c.revolucao(Transform3D.IDENTITY, PackedVector2Array([Vector2(raio * 0.4, ALTURA * 0.42), Vector2(raio * 0.97, ALTURA * 0.34),
		Vector2(raio, ALTURA * 0.5), Vector2(raio * 0.8, ALTURA * 0.8), Vector2(raio * 0.45, ALTURA * 0.96), Vector2(0.0, ALTURA)]), 14,
		PackedColorArray([PE.darkened(0.15), PE.darkened(0.3), VERMELHO.darkened(0.25), VERMELHO, VERMELHO.lightened(0.1),
			VERMELHO.lightened(0.14)]))
	# Pintas: uma no meio e seis em volta.
	c.esfera(ConstrutorMalha.t(Vector3(0, ALTURA * 0.97, 0)), Vector3(raio * 0.2, 0.05, raio * 0.2), Color.WHITE, 8, 3)
	for i: int in 6:
		var a := TAU * i / 6.0
		c.esfera(ConstrutorMalha.t(Vector3(cos(a) * raio * 0.66, ALTURA * 0.86, sin(a) * raio * 0.66)),
			Vector3(raio * 0.14, 0.05, raio * 0.14), Color.WHITE, 7, 3)
	_corpo = _peca("Corpo", c.malha(), FormasCenario.material(true))


func _mostrar(novo: Fase) -> void:
	if _tween:
		_tween.kill()
	_tween = _corpo.create_tween()
	if novo == Fase.RECARGA:
		# Mola: achata, estica e murcha.
		_tween.tween_property(_corpo, "scale", Vector3(1.2, 0.3, 1.2), 0.05)
		_tween.tween_property(_corpo, "scale", Vector3(0.85, 1.6, 0.85), 0.1).set_trans(Tween.TRANS_BACK)
		_tween.tween_property(_corpo, "scale", Vector3(1.0, MURCHO, 1.0), 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		Efeitos.faiscas(get_parent(), global_position + Vector3(0, ALTURA, 0), Color(1.0, 0.85, 0.5), 18, 6.0, 0.5)
	else:
		_tween.tween_property(_corpo, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
