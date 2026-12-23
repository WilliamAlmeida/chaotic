extends GdUnitTestSuite
## Título das telas cheias (TituloFaixa): o texto inteiro fica dentro da faixa e na mesma inclinação dela.

## Títulos que existem no jogo, do mais curto ao mais comprido, com acento e cedilha.
const TEXTOS: Array[String] = ["PAUSA", "RIVAIS", "OPÇÕES", "VITÓRIA", "PREPARAÇÃO", "RECOMPENSAS", "SALA DE TREINO",
	"PORTAL DA REDE", "CAMPEÃO\nDA REDE"]


func test_texto_fica_dentro_da_faixa_em_todos_os_titulos() -> void:
	for caso: Array in [[0.4, false], [1.0, false], [0.4, true]]:
		var escala: float = caso[0]
		for texto in TEXTOS:
			var t := TituloFaixa.new()
			t.animar = false
			t.reta = caso[1]
			t.texto = texto
			t.escala = escala
			add_child(t)
			for l in t.linhas():
				_conferir_linha(t, l, "%s em %.1f" % [texto.replace("\n", " "), escala])
			t.free()


func _conferir_linha(t: TituloFaixa, l: Label, nome: String) -> void:
	var fonte := l.get_theme_font(&"font")
	var tamanho := l.get_theme_font_size(&"font_size")
	var largura := fonte.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	var base := fonte.get_ascent(tamanho)
	var faixa := t.faixa()
	# Cantos das maiúsculas, levados ao espaço da faixa.
	for x: float in [0.0, largura]:
		for y: float in [base - tamanho * TituloFaixa.MAIUSCULA, base]:
			var p := faixa.get_global_transform().affine_inverse() * (l.get_global_transform() * Vector2(x, y))
			assert_float(p.y).override_failure_message("%s passa de cima" % nome).is_greater(faixa.borda_cima(p.x) + 16.0)
			assert_float(p.y).override_failure_message("%s passa de baixo" % nome).is_less(faixa.borda_baixo(p.x) - 16.0)
			assert_float(p.x).override_failure_message("%s passa da ponta" % nome).is_less(faixa.ponta - 40.0)


func test_texto_tem_a_inclinacao_da_faixa() -> void:
	var t := auto_free(TituloFaixa.new()) as TituloFaixa
	t.texto = "RIVAIS"
	add_child(t)
	assert_float(t.linhas()[0].get_global_transform().get_rotation()).is_equal_approx(-atan(FaixaTitulo.INCLINACAO), 0.001)


func test_acervo_usa_a_faixa_reta() -> void:
	var acervo := auto_free((load("res://cenas/ui/tela_pasta.tscn") as PackedScene).instantiate()) as Node
	add_child(acervo)
	var titulo := acervo.get_node(^"%TituloFaixa") as TituloFaixa
	assert_float(titulo.faixa().inclinacao).is_equal(0.0)
	assert_float(titulo.linhas()[0].get_global_transform().get_rotation()).is_equal_approx(0.0, 0.001)
