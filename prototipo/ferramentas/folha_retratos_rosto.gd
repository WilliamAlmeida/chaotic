extends Node
## Folha com o retrato de rosto das 15 espécies (frente H5): cada imagem pronta (res://ui/criaturas/<id>_rosto.webp)
## sobre o fundo escuro da carta, com uma moldura do quadrado de 384 px para ver o que encosta na borda. Marca em
## vermelho as espécies cujo desenho toca a borda esquerda, direita ou de cima (a base cortada é normal num busto).
##   godot --path prototipo res://ferramentas/folha_retratos_rosto.tscn -- --saida=C:/.../v1-h5-retratos-rosto.png [--enq=rosto]

const COLUNAS := 5
const LADO := 256
const RODAPE := 26


func _ready() -> void:
	var saida := ProjectSettings.globalize_path("res://capturas/folha.png")
	var enq := "rosto"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			saida = arg.get_slice("=", 1)
		elif arg.begins_with("--enq="):
			enq = arg.get_slice("=", 1)
	var ids: Array[String] = []
	for m: MonstroDados in Dados.catalogo.monstros:
		ids.append(String(m.id))
	ids.sort()
	var linhas := ceili(ids.size() / float(COLUNAS))
	var folha := Image.create(COLUNAS * LADO, linhas * (LADO + RODAPE), false, Image.FORMAT_RGBA8)
	folha.fill(Color("#181a26"))
	var fonte := ThemeDB.fallback_font
	var cortadas := PackedStringArray()
	var tocam: Dictionary = {}
	for i in ids.size():
		var origem := Vector2i((i % COLUNAS) * LADO, (i / COLUNAS) * (LADO + RODAPE))
		var img := Image.load_from_file(ProjectSettings.globalize_path(RetratoMonstro.caminho_assado(ids[i], enq)))
		if img == null:
			continue
		img.convert(Image.FORMAT_RGBA8)
		var toca := _toca_a_borda(img)
		# A base cortada é natural num busto; cortada de lado ou em cima é o defeito.
		if toca.replace("base", "").replace(",", "") != "":
			cortadas.append("%s (%s)" % [ids[i], toca])
			tocam[ids[i]] = true
		img.resize(LADO, LADO, Image.INTERPOLATE_LANCZOS)
		folha.blend_rect(img, Rect2i(0, 0, LADO, LADO), origem)
		var cor := Color.RED if tocam.has(ids[i]) else Color("#7fe09d")
		for x in LADO:
			folha.set_pixelv(origem + Vector2i(x, 0), cor)
			folha.set_pixelv(origem + Vector2i(x, LADO - 1), cor)
			folha.set_pixelv(origem + Vector2i(0, x), cor)
			folha.set_pixelv(origem + Vector2i(LADO - 1, x), cor)
	# Nomes por cima da folha (via textura) são desenhados num SubViewport simples.
	var vp := SubViewport.new()
	vp.size = folha.get_size()
	vp.transparent_bg = false
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var tr := TextureRect.new()
	tr.texture = ImageTexture.create_from_image(folha)
	vp.add_child(tr)
	for i in ids.size():
		var l := Label.new()
		l.text = ids[i] + (" CORTADA" if tocam.has(ids[i]) else "")
		l.position = Vector2((i % COLUNAS) * LADO + 6, (i / COLUNAS) * (LADO + RODAPE) + LADO + 2)
		l.add_theme_font_size_override(&"font_size", 18)
		vp.add_child(l)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var resultado := vp.get_texture().get_image()
	print("Folha: ", saida, " ", error_string(resultado.save_webp(Captura.webp(saida), true, 0.9)))
	print("Tocam a borda (", enq, "): ", cortadas)
	get_tree().quit()


## Diz em quais bordas do quadrado há pixel opaco (o desenho foi cortado); "" se nenhuma.
static func _toca_a_borda(img: Image) -> String:
	var w := img.get_width()
	var h := img.get_height()
	var lados := PackedStringArray()
	var limite := 0.25
	for par: Array in [["esq", 0, 0, 1, h], ["dir", w - 1, 0, 1, h], ["topo", 0, 0, w, 1], ["base", 0, h - 1, w, 1]]:
		for y in range(par[2], par[2] + par[4]):
			var achou := false
			for x in range(par[1], par[1] + par[3]):
				if img.get_pixel(x, y).a > limite:
					achou = true
					break
			if achou:
				lados.append(par[0])
				break
	return ",".join(lados)
