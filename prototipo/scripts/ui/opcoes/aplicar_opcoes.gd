class_name AplicarOpcoes
extends RefCounted
## Põe em vigor as opções que dependem da janela do jogo. Os volumes são aplicados pelo Som ao iniciar e a câmera lê
## as preferências na hora, então aqui só sobra a tela cheia. Sem janela (testes e ferramentas headless) nada é
## aplicado: a preferência só fica guardada.


## Aplica o que está gravado em Preferencias (main.gd chama ao abrir o jogo).
static func aplicar_ao_abrir() -> void:
	tela_cheia(Preferencias.tela_cheia())


## Tela cheia ou janela. Não grava a preferência (quem muda a opção grava).
static func tela_cheia(ligada: bool) -> void:
	if not tem_janela():
		return
	var modo := DisplayServer.WINDOW_MODE_FULLSCREEN if ligada else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != modo:
		DisplayServer.window_set_mode(modo)


## Existe janela de verdade (não é headless).
static func tem_janela() -> bool:
	return DisplayServer.get_name() != "headless"
