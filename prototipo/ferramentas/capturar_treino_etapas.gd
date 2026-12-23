extends Node
## Evidência da Sala de Treino em etapas (direção D, design/ux/acervo-treino-conceitos.md): o resumo (faixa da luta
## e quatro cartões) e cada etapa (Lutadores, Deck, Cenário, Regras). Grava treino-v3-*.webp. Rodar com janela:
##   godot --path prototipo --resolution 1920x1080 res://ferramentas/capturar_treino_etapas.tscn -- --saida=C:/pasta

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	Fluxo.fades_zero = true
	add_child((load("res://main.tscn") as PackedScene).instantiate())
	await Fluxo.cena_trocada
	await _quadros(20)
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	get_viewport().gui_disable_input = true
	await _quadros(5)
	var tela := salao.abrir_treino()
	tela.config.local_id = &"caldeira_rubra"
	tela.config.camera_lenta = true
	tela.atualizar()
	await _quadros(150)
	await _foto("treino-v3-resumo.png")
	for id: StringName in [&"lutadores", &"deck", &"cenario", &"regras"]:
		tela.abrir_etapa(id)
		await _quadros(30)
		await _foto("treino-v3-etapa-%s.png" % id)
		if id == &"lutadores":
			# Melhorias P3: no controle, o foco num atributo mostra a caixinha de ajuda (DicaFoco).
			Entrada.dispositivo = Entrada.CONTROLE
			var barras := tela.find_children("*", "BarraAtributoTreino", true, false)
			for b: Node in barras:
				if (b as Control).is_visible_in_tree():
					(b as Control).grab_focus()
					break
			await _quadros(10)
			await _foto("treino-v3-dica-foco.png")
			Entrada.dispositivo = Entrada.TECLADO_MOUSE
	get_tree().quit()


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)
	print("foto ", nome)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame
