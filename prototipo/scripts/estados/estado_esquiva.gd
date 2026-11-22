class_name EstadoEsquiva
extends Estado
## Arrancada curta numa direção, com rastro de imagens residuais. A invulnerabilidade é contada à parte
## (Lutador.invulneravel_t). Duração e velocidade vêm dos AjustesCombate.

const PASSO_RASTRO := 0.045
const COR_RASTRO := Color(0.6, 0.9, 1.0)

var _direcao := Vector3.ZERO
var _t := 0.0
var _rastro_t := 0.0


func preparar(direcao: Vector3) -> void:
	_direcao = direcao


func entrar() -> void:
	_t = lutador.ajustes.esquiva_duracao
	_rastro_t = 0.0


func fisica(delta: float) -> Vector3:
	_t -= delta
	if _t <= 0.0:
		maquina.ir(&"Livre")
		return maquina.atual.fisica(delta)
	_rastro_t -= delta
	if _rastro_t <= 0.0:
		_rastro_t = PASSO_RASTRO
		Efeitos.fantasma(lutador.get_parent(), lutador.global_position, COR_RASTRO, 1.8 * lutador.escala, 0.3)
	return _direcao * lutador.ajustes.esquiva_velocidade
