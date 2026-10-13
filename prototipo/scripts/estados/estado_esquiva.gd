extends Estado
## Arrancada curta numa direção. A invulnerabilidade é contada à parte (Lutador.invulneravel_t).

const DURACAO := 0.2
const VELOCIDADE := 17.0

var _direcao := Vector3.ZERO
var _t := 0.0


func entrar(dados: Dictionary) -> void:
	_direcao = dados["direcao"]
	_t = DURACAO


func fisica(delta: float) -> Vector3:
	_t -= delta
	if _t <= 0.0:
		maquina.ir(&"Livre")
		return maquina.atual.fisica(delta)
	return _direcao * VELOCIDADE
