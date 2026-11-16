class_name PreLuta
extends TelaPasta
## Pré-luta (fluxo-de-cenas.md, UI; tela-da-pasta.md regra 10): a Tela da pasta no modo PRE_LUTA, com o oponente,
## os dois candidatos a Local e o Lutar, bloqueado com o motivo na dica quando a montagem é inválida (A6).


## Foco no Lutar quando a montagem está pronta; senão, na carta de monstro.
func foco_inicial() -> void:
	if lutar_habilitado():
		%Lutar.grab_focus()
	else:
		super()
