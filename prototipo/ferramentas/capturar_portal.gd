extends Node
## Evidência do Portal da Rede (EscolhaNo): o momento atual (período, clima e região) e a previsão do próximo
## período com os ícones. Grava portal-rede.webp. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_portal.tscn -- --saida=C:/caminho/production/qa/evidence
## Sem --saida, grava em production/qa/evidence do repositório.

const CENA_ESCOLHA := "res://cenas/ui/escolha_no.tscn"


func _ready() -> void:
	var pasta := ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(pasta)
	get_tree().create_timer(30.0).timeout.connect(func() -> void: get_tree().quit(1))
	var camada := CanvasLayer.new()
	add_child(camada)
	var fundo := ColorRect.new()
	fundo.color = Color("#2a3a4a")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(fundo)
	var escolha := (load(CENA_ESCOLHA) as PackedScene).instantiate() as EscolhaNo
	camada.add_child(escolha)
	var b := Dados.regiao(&"rocha")
	escolha.mostrar(b.nome_no if b and b.nome_no != "" else "Portal da Rocha", b.nome if b else "Colmeia de Rocha",
			RegrasTempo.NOITE, &"vento", RegrasTempo.AMANHECER, {&"limpo": 0.55, &"nevoa": 0.2, &"vento": 0.25}, &"rocha")
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_gravar(pasta.path_join("portal-rede.png"))
	# Foco no segundo botão: a tag do Confirmar acompanha o foco.
	var botoes := escolha.find_children("*", "Button", true, false)
	(botoes[1] as Button).grab_focus()
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_gravar(pasta.path_join("portal-rede-foco.png"))
	get_tree().quit()


func _gravar(caminho: String) -> void:
	get_viewport().get_texture().get_image().save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
	print("Captura: ", caminho)
