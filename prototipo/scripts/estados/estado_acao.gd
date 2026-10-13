class_name EstadoAcao
extends Estado
## Executando um golpe: básico, projétil, área, investida ou salto. Cada um tem o seu
## instante de acerto e a sua duração; ao terminar, volta para Livre.

var tipo := ""
var t := 0.0
var ataque: AtaqueDados

var _feito := false
var _direcao := Vector3.ZERO
var _inicio := Vector3.ZERO
var _destino := Vector3.ZERO


## direcao: investida. inicio/destino: salto.
func preparar(ataque_: AtaqueDados, direcao := Vector3.ZERO, inicio := Vector3.ZERO, destino := Vector3.ZERO) -> void:
	ataque = ataque_
	_direcao = direcao
	_inicio = inicio
	_destino = destino


func entrar() -> void:
	tipo = ataque.arquetipo
	t = 0.0
	_feito = false
	# O salto move o lutador por uma parábola, sem física.
	usa_fisica = tipo != "salto"


func sair() -> void:
	tipo = ""


func fisica(delta: float) -> Vector3:
	t += delta
	var l := lutador
	var resultado := Vector3.ZERO
	match tipo:
		"basico":
			if not _feito and t >= 0.15:
				_feito = true
				var ponto := l.global_position + l.frente() * 1.2 * l.escala + Vector3(0, 1.0 * l.escala, 0)
				Efeitos.explosao(l.get_parent(), ponto, Color(1, 1, 1), 0.6, 0.2)
				if l.alvo and l.distancia_plana(l.alvo) <= Lutador.ALCANCE_BASICO * maxf(l.escala, l.alvo.escala) \
						and absf(l.alvo.global_position.y - l.global_position.y) < 2.2:
					Combate.aplicar_ataque(ataque, l, l.alvo, l.local)
			if t >= 0.35:
				_terminar()
		"projetil":
			if not _feito and t >= 0.2:
				_feito = true
				l.disparar_projetil(ataque)
			if t >= 0.4:
				_terminar()
		"area":
			if not _feito and t >= 0.5:
				_feito = true
				_impacto_area(l.global_position + Vector3(0, 0.4, 0))
			if t >= 0.75:
				_terminar()
		"investida":
			if t < Lutador.DURACAO_INVESTIDA:
				resultado = _direcao * ataque.velocidade_investida()
				if not _feito and l.alvo \
						and l.global_position.distance_to(l.alvo.global_position) <= 1.9 * maxf(l.escala, l.alvo.escala):
					_feito = true
					Efeitos.explosao(l.get_parent(), l.alvo.centro(), l.cor_ataque(ataque), 1.2)
					Combate.aplicar_ataque(ataque, l, l.alvo, l.local)
			else:
				_terminar()
		"salto":
			var k := clampf(t / 0.7, 0.0, 1.0)
			l.global_position = _inicio.lerp(_destino, k) + Vector3(0, sin(k * PI) * 4.5, 0)
			l.velocity = Vector3.ZERO
			if k >= 1.0 and not _feito:
				_feito = true
				_impacto_area(l.global_position + Vector3(0, 0.3, 0))
				l.passivas.ao_saltar(_inicio)
			if t >= 0.9:
				_terminar()
	return resultado


## Área e Salto: acertam quem estiver no raio e danificam os obstáculos.
func _impacto_area(pos_efeito: Vector3) -> void:
	var l := lutador
	var raio := ataque.raio()
	Efeitos.explosao(l.get_parent(), pos_efeito, l.cor_ataque(ataque), raio, 0.4)
	l.danificar_cenario(l.global_position, raio, ataque.dano_base * 2.0)
	if l.alvo and l.distancia_plana(l.alvo) <= raio + l.alvo.raio_acerto() * 0.5 \
			and absf(l.alvo.global_position.y - l.global_position.y) < 2.5:
		Combate.aplicar_ataque(ataque, l, l.alvo, l.local)


func _terminar() -> void:
	maquina.ir(&"Livre")
