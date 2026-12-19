extends Node
## Galeria da biblioteca de ícones (plano G2): todos os ícones em dois tamanhos (24 e 60 px) e dois estados (normal
## e desativado), mais as paletas dos botões dourado e de perigo. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/galeria_icones.tscn -- --saida=C:/caminho/production/qa/evidence
## Grava v1-g2-galeria-icones.webp (1920x1080).

const COLUNAS := 9


func _ready() -> void:
	var pasta := ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			pasta = arg.get_slice("=", 1)
	get_tree().create_timer(60.0).timeout.connect(func() -> void: get_tree().quit(1))
	get_window().size = Vector2i(1920, 1080)
	var fundo := ColorRect.new()
	fundo.color = Tema.CARVAO
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var painel := Control.new()
	painel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	painel.draw.connect(_desenhar.bind(painel))
	add_child(painel)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var caminho := pasta.path_join("v1-g2-galeria-icones.png")
	DirAccess.make_dir_recursive_absolute(pasta)
	var erro := get_viewport().get_texture().get_image().save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
	print("Galeria: ", Captura.webp(caminho), " ", error_string(erro), " ", DesenhosIcone.ids().size(), " ícones")
	get_tree().quit()


func _desenhar(ci: Control) -> void:
	var ids := DesenhosIcone.ids()
	var fonte := Tema.fonte("texto_negrito")
	var largura := 1920.0 / COLUNAS
	var linhas := ceili(float(ids.size()) / COLUNAS)
	var altura := 112.0
	ci.draw_string(Tema.fonte("titulo"), Vector2(28, 40), "BIBLIOTECA DE ÍCONES — %d ícones, 2 tamanhos, 2 estados" % ids.size(),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Tema.OURO)
	for i in ids.size():
		var x := (i % COLUNAS) * largura
		var y := 58.0 + (i / COLUNAS) * altura
		ci.draw_rect(Rect2(x + 4, y + 2, largura - 8, altura - 6), Color(Tema.PAINEL, 0.7))
		# Normal em 56 px e 24 px; desativado em 56 px e 24 px.
		var cy := y + 6.0
		Icone.desenhar(ci, ids[i], Vector2(x + 38, cy + 34), 60.0)
		Icone.desenhar(ci, ids[i], Vector2(x + 84, cy + 34), 24.0)
		Icone.desenhar(ci, ids[i], Vector2(x + 132, cy + 34), 60.0, &"desativado")
		Icone.desenhar(ci, ids[i], Vector2(x + 178, cy + 34), 24.0, &"desativado")
		ci.draw_string(fonte, Vector2(x + 10, cy + 86), String(ids[i]), HORIZONTAL_ALIGNMENT_LEFT, largura - 16, 18, Tema.TEXTO_SUAVE)
	# Paletas dos botões: dourado e de perigo, no tamanho de botão.
	var yb := 58.0 + linhas * altura + 8.0
	ci.draw_string(fonte, Vector2(28, yb + 26), "Paletas de botão:", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Tema.TEXTO_SUAVE)
	var x := 220.0
	for p: Array in [[&"ouro", Color("#c9922e")], [&"perigo", Color("#4a1420")], [&"normal", Color("#212a3a")]]:
		for id: StringName in [&"continuar", &"novo_jogo", &"opcoes", &"sair", &"salvar", &"bestiario"]:
			ci.draw_rect(Rect2(x, yb, 56, 40), p[1])
			Icone.desenhar(ci, id, Vector2(x + 28, yb + 20), 28.0, p[0])
			x += 62.0
		x += 24.0


