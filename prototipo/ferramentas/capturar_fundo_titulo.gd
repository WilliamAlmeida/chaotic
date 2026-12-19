extends Node
## Folha de capturas do fundo da tela inicial: para cada arena, 8 ângulos espalhados na volta da câmera, em grade 4x2
## (uma imagem por arena). Serve para conferir que nenhum objeto cobre as criaturas. Rodar com janela (sem --headless):
##   godot --path prototipo res://ferramentas/capturar_fundo_titulo.tscn -- --saida=C:/pasta [--arena=id] [--angulos=8]

const SAIDA_PADRAO := "C:/wamp/www/claude/projects/chaotic/production/qa/evidence"
const MINIATURA := Vector2i(480, 270)


func _ready() -> void:
	var pasta := SAIDA_PADRAO
	var so_arena := ""
	var n_angulos := 8
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--arena="):
			so_arena = arg.get_slice("=", 1)
		elif arg.begins_with("--angulos="):
			n_angulos = int(arg.get_slice("=", 1))
	DirAccess.make_dir_recursive_absolute(pasta)
	get_window().size = Vector2i(1280, 720)
	for arena: String in FundoTitulo.ARENAS:
		if so_arena != "" and arena != so_arena:
			continue
		var fundo := FundoTitulo.new()
		fundo.semente = 7
		fundo.arena_fixa = arena
		add_child(fundo)
		var colunas := 4
		var linhas := ceili(float(n_angulos) / colunas)
		var folha := Image.create(MINIATURA.x * colunas, MINIATURA.y * linhas, false, Image.FORMAT_RGB8)
		for i in n_angulos:
			fundo.definir_angulo(TAU * i / n_angulos + 0.3)
			# Tempo para o esmaecer assentar (checagem a cada 0,1 s e rapidez de 3/s).
			await get_tree().create_timer(1.0).timeout
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.resize(MINIATURA.x, MINIATURA.y, Image.INTERPOLATE_BILINEAR)
			folha.blit_rect(img, Rect2i(Vector2i.ZERO, MINIATURA), Vector2i(MINIATURA.x * (i % colunas), MINIATURA.y * (i / colunas)))
		var caminho := pasta.path_join("v1-f4-fundo-%s.png" % arena)
		folha.save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
		print("Captura: ", caminho)
		fundo.free()
	get_tree().quit()
