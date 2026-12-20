extends "res://ferramentas/capturar_g3.gd"
## Capturas da frente H3 (poderes de Maré e golpes escondidos atrás do alvo), sempre na câmera da luta (atrás do
## jogador, a que o jogador usa): aviso, golpe e três instantes do impacto (no acerto, +0,25 s e +0,6 s, para ver
## o respingo, a onda e a poça que some). Rodar com janela (sem --headless):
##   godot --path prototipo res://ferramentas/capturar_h3.tscn -- --saida=C:/pasta [--poder=<id>] [--poderes=a,b]
##   godot --path prototipo res://ferramentas/capturar_h3.tscn -- --folha=C:/antes,C:/depois,C:/saida --poderes=a,b
## --folha monta, para cada poder, a folha antes x depois (linha de cima = antes, de baixo = depois; mesmos quadros,
## mesma câmera), recortada em volta do alvo, em <saida>/v1-h3-<id>.webp. --recorte=x,y,larg,alt (frações da tela)
## troca o recorte (o alvo longe do projétil pede um recorte mais fechado).

## Instantes extras (s de jogo) depois da foto do impacto.
const EXTRAS: Array[float] = [0.25, 0.6]
## Recorte da folha (fração da tela): o alvo fica longe, no meio da imagem.
const RECORTE := Rect2(0.28, 0.2, 0.44, 0.56)
const MOMENTOS: Array[String] = ["1-aviso", "2-golpe", "3-impacto", "4-depois", "5-resto"]
const ROTULOS: Array[String] = ["aviso", "golpe", "impacto", "+0,25 s", "+0,6 s"]

var _lista: PackedStringArray = []
var _recorte := RECORTE


func _ready() -> void:
	var folha := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--folha="):
			folha = arg.get_slice("=", 1)
		elif arg.begins_with("--poderes="):
			_lista = arg.get_slice("=", 1).split(",")
		elif arg == "--quem=oponente":
			_oponente = true
		elif arg.begins_with("--recorte="):
			var v := arg.get_slice("=", 1).split_floats(",")
			if v.size() == 4:
				_recorte = Rect2(v[0], v[1], v[2], v[3])
	if folha != "":
		await _montar_folhas(folha.split(","))
		get_tree().quit()
		return
	_camera_luta = true
	if _lista.is_empty():
		super._ready()
		return
	# Vários poderes escolhidos: mesma luta, um depois do outro.
	_pasta = ProjectSettings.globalize_path("res://capturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	await _montar_luta()
	for id in _lista:
		var p: PoderDados = Dados.poder(StringName(id))
		if p == null:
			push_warning("capturar_h3: poder %s não existe" % id)
			continue
		await _capturar_poder(p)
	get_tree().quit()


func _nome_arquivo(p: PoderDados, momento: String) -> String:
	return _pasta.path_join("h3-%s-%s.png" % [p.id, momento])


func _foto(p: PoderDados, momento: String) -> void:
	await super._foto(p, momento)
	if not momento.begins_with("3-impacto"):
		return
	var inicio: float = _relogio
	for k in EXTRAS.size():
		await _ate(inicio, EXTRAS[k])
		await super._foto(p, _momento(MOMENTOS[3 + k]))


## Folha antes x depois de cada poder da lista (`pastas` = antes, depois, saída).
func _montar_folhas(pastas: PackedStringArray) -> void:
	if pastas.size() != 3:
		push_error("capturar_h3: --folha=<antes>,<depois>,<saida>")
		return
	DirAccess.make_dir_recursive_absolute(pastas[2])
	await get_tree().process_frame
	for id in _lista:
		await _folha(id, pastas[0], pastas[1], pastas[2])


func _folha(id: String, antes: String, depois: String, saida: String) -> void:
	var p: PoderDados = Dados.poder(StringName(id))
	var nome: String = p.nome if p else id
	var camada := CanvasLayer.new()
	add_child(camada)
	var fundo := ColorRect.new()
	fundo.color = Color(0.08, 0.08, 0.1)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(fundo)
	var tela: Vector2 = get_viewport().get_visible_rect().size
	var topo := 34.0
	var margem := 70.0
	var largura: float = (tela.x - margem) / MOMENTOS.size()
	var altura: float = largura * (_recorte.size.y * 9.0) / (_recorte.size.x * 16.0)
	var titulo := Label.new()
	var quem := "o oponente usa no jogador" if _oponente else "o jogador usa"
	titulo.text = "%s (%s) — câmera da luta, %s — em cima: antes; embaixo: depois" % [nome, id, quem]
	titulo.position = Vector2(8, 4)
	titulo.add_theme_font_size_override("font_size", 20)
	camada.add_child(titulo)
	for linha in 2:
		var pasta: String = antes if linha == 0 else depois
		var y: float = topo + 26.0 + linha * (altura + 30.0)
		var rot := Label.new()
		rot.text = "antes" if linha == 0 else "depois"
		rot.position = Vector2(6, y + altura * 0.5 - 12.0)
		rot.add_theme_font_size_override("font_size", 18)
		camada.add_child(rot)
		for k in MOMENTOS.size():
			var x: float = margem + k * largura
			if linha == 0:
				var cab := Label.new()
				cab.text = ROTULOS[k]
				cab.position = Vector2(x + 4, topo)
				cab.add_theme_font_size_override("font_size", 18)
				camada.add_child(cab)
			var caminho := pasta.path_join("h3-%s-%s-luta%s.webp" % [id, MOMENTOS[k], "-oponente" if _oponente else ""])
			var img := Image.load_from_file(caminho) if FileAccess.file_exists(caminho) else null
			if img == null:
				continue
			var tam := Vector2(img.get_width(), img.get_height())
			var r := Rect2i(Vector2i(tam * _recorte.position), Vector2i(tam * _recorte.size))
			var tr := TextureRect.new()
			tr.texture = ImageTexture.create_from_image(img.get_region(r))
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_SCALE
			tr.position = Vector2(x + 2, y)
			tr.size = Vector2(largura - 4, altura)
			camada.add_child(tr)
	await _segundos(0.2)
	await RenderingServer.frame_post_draw
	var altura_total: int = int(topo + 26.0 + 2 * (altura + 30.0))
	var imagem := get_viewport().get_texture().get_image()
	imagem = imagem.get_region(Rect2i(0, 0, imagem.get_width(), mini(altura_total, imagem.get_height())))
	var destino := saida.path_join("v1-h3-%s%s.png" % [id, "-oponente" if _oponente else ""])
	imagem.save_webp(Captura.webp(destino), true, Captura.QUALIDADE)
	print("Folha: ", Captura.webp(destino))
	camada.queue_free()
	await get_tree().process_frame
