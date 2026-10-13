class_name EstadoLivre
extends Estado
## Andando livremente (ou parado antes da luta). Única situação em que o lutador pode agir.


func fisica(delta: float) -> Vector3:
	var l := lutador
	if not l.controles_ativos:
		return Vector3.ZERO
	if l.direcao_movimento.length() > 0.1:
		l.virar_para(l.direcao_movimento, delta)
	elif l.alvo:
		l.virar_para(l.alvo.global_position - l.global_position, delta)
	return l.direcao_movimento * l.velocidade_movimento() * l.mult_velocidade_ambiente
