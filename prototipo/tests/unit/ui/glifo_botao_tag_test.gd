extends GdUnitTestSuite
## Tag fixa dentro de um botão (GlifoBotao.no_botao): fica colada à esquerda do texto, também depois de trocar de
## dispositivo várias vezes (revisão de 2026-12-19: na segunda ida de "Esc" para "B" a tag encolhia, mas a área
## dela ficava com a largura antiga e o desenho saía 8 px para a direita, encostando no texto).

var _anterior: StringName


func before_test() -> void:
	_anterior = Entrada.dispositivo


func after_test() -> void:
	Entrada.dispositivo = _anterior
	Entrada.dispositivo_mudou.emit(_anterior)


func _trocar(dispositivo: StringName) -> void:
	Entrada.dispositivo = dispositivo
	Entrada.dispositivo_mudou.emit(dispositivo)
	await get_tree().process_frame
	await get_tree().process_frame


func _inicio_do_texto(b: Button) -> float:
	var fonte := b.get_theme_font(&"font")
	var texto := fonte.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size(&"font_size")).x
	return (b.size.x - texto) * 0.5


func test_tag_acompanha_o_texto_depois_de_trocar_de_dispositivo_duas_vezes() -> void:
	# Arrange: botão largo com a tag do B/Esc, no teclado ("Esc" é a tag larga).
	var b: Button = auto_free(Button.new())
	b.text = "Voltar ao Salão"
	b.custom_minimum_size = Vector2(460, 64)
	add_child(b)
	var tag := GlifoBotao.no_botao(b, &"voltar")
	await _trocar(Entrada.TECLADO_MOUSE)
	var largura_teclado := tag.size.x

	# Act: vai ao controle ("B" é um círculo, mais estreito), volta ao teclado e vai de novo. O defeito só aparecia
	# a partir da segunda ida: a posição gravada com a tag larga prendia a largura.
	await _trocar(Entrada.CONTROLE)
	await _trocar(Entrada.TECLADO_MOUSE)
	await _trocar(Entrada.CONTROLE)

	# Assert: a área da tag encolheu junto e a borda direita dela fica a GAP_TEXTO do começo do texto.
	assert_float(tag.size.x).is_less(largura_teclado)
	assert_float(tag.size.x).is_equal_approx(tag.get_combined_minimum_size().x, 0.5)
	var folga := _inicio_do_texto(b) - (tag.position.x + tag.size.x)
	assert_float(folga).is_equal_approx(GlifoBotao.GAP_TEXTO, 1.0)


func test_mover_e_desenhado_em_duas_fileiras_de_teclas_e_como_alavanca_no_controle() -> void:
	var tag: GlifoBotao = auto_free(GlifoBotao.criar(&"mover", 40.0))
	add_child(tag)
	await _trocar(Entrada.TECLADO_MOUSE)
	# Três teclas de largura e duas de altura, sem sobrar chip de texto.
	var teclado := tag.get_combined_minimum_size()
	assert_float(teclado.x).is_equal_approx(40.0 * 2.54, 1.0)
	assert_float(teclado.y).is_equal_approx(40.0 * 1.67, 1.0)
	await _trocar(Entrada.CONTROLE)
	var controle := tag.get_combined_minimum_size()
	assert_float(controle.x).is_equal_approx(controle.y, 0.5)
	# As outras tags continuam na altura pedida.
	var comum: GlifoBotao = auto_free(GlifoBotao.criar(&"voltar", 40.0))
	add_child(comum)
	assert_float(comum.get_combined_minimum_size().y).is_equal(40.0)
