class_name EstadoAtordoado
extends Estado
## Atordoado: não se move nem age até o tempo acabar.

var restante := 0.0


## Define a duração antes de entrar; com o lutador já atordoado, só aumenta o tempo restante.
func preparar(duracao: float, prolongar: bool) -> void:
	restante = maxf(restante, duracao) if prolongar else duracao


func fisica(delta: float) -> Vector3:
	restante -= delta
	if restante <= 0.0:
		maquina.ir(&"Livre")
		return maquina.atual.fisica(delta)
	return Vector3.ZERO
