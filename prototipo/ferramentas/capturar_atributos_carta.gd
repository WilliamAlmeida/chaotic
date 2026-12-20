extends Node
## Evidência da faixa de atributos da carta de monstro com 3 dígitos: a carta real (scan), um scan com 100 em
## tudo e uma espécie com 999 em tudo (sem scan, que limita a 100). Tamanho nativo 280x420.
##   godot --path prototipo res://ferramentas/capturar_atributos_carta.tscn -- --saida=C:/.../atributos.png


func _ready() -> void:
	var saida := ProjectSettings.globalize_path("res://capturas/atributos-carta.png")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			saida = arg.get_slice("=", 1)
	var fundo := ColorRect.new()
	fundo.color = Color("#0b111a")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var base := Dados.monstro(&"sirocal")
	var casos: Array = [[base, _scan(base, -1)], [base, _scan(base, 100)], [_especie_com(base, 999), null]]
	var i := 0
	for caso: Array in casos:
		var c: CartaVisual = (load("res://cenas/ui/carta.tscn") as PackedScene).instantiate()
		c.position = Vector2(40 + i * 310, 40)
		c.size = Vector2(280, 420)
		fundo.add_child(c)
		c.scan = caso[1]
		c.definir("monstro", caso[0])
		i += 1
	for n in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	print(saida, " ", error_string(get_viewport().get_texture().get_image().save_webp(Captura.webp(saida), true, 0.9)))
	get_tree().quit()


func _scan(m: MonstroDados, valor: int) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = m.id
	s.estado = &"auge"
	for chave: String in Regras.ATRIBUTOS:
		s.set(chave, int(m.atributo(chave)) if valor < 0 else valor)
	s.energia = m.energia
	return s


func _especie_com(m: MonstroDados, valor: int) -> MonstroDados:
	var copia := m.duplicate() as MonstroDados
	for chave: String in Regras.ATRIBUTOS:
		copia.set(chave, valor)
	return copia
