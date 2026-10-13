extends Estado
## Atordoado: não se move nem age até o tempo acabar.

var restante := 0.0


func entrar(dados: Dictionary) -> void:
	restante = dados["duracao"]


## Um novo atordoamento só aumenta o tempo restante.
func prolongar(duracao: float) -> void:
	restante = maxf(restante, duracao)


func fisica(delta: float) -> Vector3:
	restante -= delta
	if restante <= 0.0:
		maquina.ir(&"Livre")
		return maquina.atual.fisica(delta)
	return Vector3.ZERO
