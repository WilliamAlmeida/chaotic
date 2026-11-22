class_name PreLuta
extends TelaPasta
## Pré-luta (fluxo-de-cenas.md, UI; tela-da-pasta.md regra 10): a Tela da pasta no modo PRE_LUTA, com a faixa do
## oponente no topo (retrato, nome, formato e os dois candidatos a Local) e o Lutar, bloqueado com o motivo no
## aviso ao lado dele quando a montagem é inválida (A6).


## Foco no Lutar quando a montagem está pronta; senão, no painel do monstro.
func foco_inicial() -> void:
	if lutar_habilitado():
		%Lutar.grab_focus()
	else:
		super()
