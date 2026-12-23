extends Node
## Capturas da Pausa e do painel Opções (evidência da F2 do plano de finalização e de jogo-e-fluxo/003).
## Rodar com janela (sem --headless), uma vez por modo e tamanho:
##   godot --path prototipo res://ferramentas/capturar_pausa.tscn -- --modo=pausa --tam=1280x720
##   godot --path prototipo res://ferramentas/capturar_pausa.tscn -- --modo=inicial --tam=1920x1080
## Argumentos: --modo=pausa (Pausa no Salão e Opções aberto pela Pausa) ou inicial (tela inicial e Opções aberto por
## ela) ou luta (Pausa e guia de controles sobre uma luta de treino com o log aberto); --tam=LARGURAxALTURA da janela; --saida=PASTA (padrão production/qa/evidence); --prefixo=v1-f2-.
## O save de captura da tela inicial, as preferências e os volumes ficam em caminhos próprios em user:// (apagados ao
## fim): as capturas saem com os valores padrão e não tocam o que o jogador escolheu.

const CAMINHO_SAVE := "user://captura_pausa_save.json"
const CAMINHO_PREFERENCIAS := "user://captura_pausa_preferencias.cfg"
const CAMINHO_SOM := "user://captura_pausa_som.cfg"

var _pasta := ""
var _prefixo := "v1-f2-"
var _tam := "1280x720"


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	var modo := "pausa"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--modo="):
			modo = arg.get_slice("=", 1)
		elif arg.begins_with("--tam="):
			_tam = arg.get_slice("=", 1)
		elif arg.begins_with("--prefixo="):
			_prefixo = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	var lado := _tam.split("x")
	get_window().size = Vector2i(int(lado[0]), int(lado[1]))
	Fluxo.fades_zero = true
	_limpar_arquivos()
	Preferencias.caminho = CAMINHO_PREFERENCIAS
	Preferencias.recarregar()
	Som.caminho_cfg = CAMINHO_SOM
	for b in Som.BARRAMENTOS_GRAVADOS:
		Som.definir_volume(b, 1.0, false)
	Jogo.novo_jogo(11)
	if modo == "inicial":
		await _capturar_inicial()
	elif modo == "luta":
		await _capturar_luta()
	else:
		await _capturar_pausa()
	_limpar_arquivos()
	get_tree().quit()


func _limpar_arquivos() -> void:
	for c in [CAMINHO_PREFERENCIAS, CAMINHO_SOM]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(c))


func _capturar_pausa() -> void:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	# O guia de controles da 1ª visita abriria sozinho atrás da Pausa.
	Preferencias.marcar_guia_visto(RegrasGuia.SALAO)
	add_child(main)
	await Fluxo.cena_trocada
	await _quadros(40)
	Fluxo.pausar()
	await _quadros(20)
	await _foto("pausa-salao")
	var menu := Fluxo.menu_pausa()
	menu.abrir_opcoes()
	await _quadros(15)
	await _foto("opcoes-pausa")
	# Foco num botão do painel (a tag do A) para a captura mostrar o estado de botão.
	menu.painel_opcoes().abrir_pagina(1)
	menu.painel_opcoes().botao_inverter_y().grab_focus()
	await _quadros(10)
	await _foto("opcoes-pausa-botao")


func _capturar_luta() -> void:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	Preferencias.marcar_guia_visto(RegrasGuia.SALAO)
	Preferencias.marcar_guia_visto(&"luta")
	add_child(main)
	await Fluxo.cena_trocada
	var tela := TreinoConfig.new()
	Fluxo.iniciar_luta(tela.padrao().montar_partida(3))
	tela.free()
	await Fluxo.cena_trocada
	await _quadros(240)
	await _foto("luta")
	Fluxo.pausar()
	await _quadros(50)
	await _foto("pausa-luta")
	Fluxo.menu_pausa().abrir_guia()
	await _quadros(50)
	await _foto("guia-luta")


func _capturar_inicial() -> void:
	var s := Salvamento.new(CAMINHO_SAVE)
	if s.salvar(Jogo.estado) != OK:
		push_error("capturar_pausa: não gravou o save de captura (%s)" % s.mensagem)
		return
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.set(&"forcar_tela_inicial", true)
	main.set(&"caminho_save", CAMINHO_SAVE)
	add_child(main)
	await _quadros(90)
	var tela: TelaInicial = main.call(&"tela_inicial")
	await _foto("inicial")
	tela.abrir_opcoes()
	await _quadros(15)
	await _foto("opcoes-inicial")
	s.apagar()
	Jogo.salvamento = null


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var caminho := _pasta.path_join("%s%s-%s.png" % [_prefixo, nome, _tam])
	var img := get_viewport().get_texture().get_image()
	var erro := img.save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
	if erro != OK:
		push_error("capturar_pausa: não gravou %s (%s)" % [caminho, error_string(erro)])
	print("Captura: ", Captura.webp(caminho), " ", img.get_size())
