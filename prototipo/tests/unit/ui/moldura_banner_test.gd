extends GdUnitTestSuite
## Letreiro da luta (MolduraBanner, H7): todo texto que a Batalha põe no Banner cabe na faixa (texto + margens
## dentro da moldura, faixa dentro da tela, fonte acima do mínimo, no máximo 2 linhas na altura da faixa); a faixa
## acompanha o texto e desliza entre um tamanho e outro.

const PASTA_LOCAIS := "res://dados/locais/"
const PASTA_MONSTROS := "res://dados/monstros/"
const LARGURA_TELA := 1920.0
## Altura de uma linha em relação ao tamanho da fonte (Cinzel, com folga).
const ALTURA_LINHA := 1.4


func _fonte() -> Font:
	var l: Label = auto_free(Label.new())
	l.theme_type_variation = &"Banner"
	add_child(l)
	return l.get_theme_font(&"font")


func _nomes(pasta: String) -> Array[String]:
	var nomes: Array[String] = []
	for arq in DirAccess.get_files_at(pasta):
		if arq.ends_with(".tres"):
			var r: Resource = load(pasta + arq)
			nomes.append(str(r.get("nome")))
	return nomes


## Os textos da Batalha (batalha.gd: _comecar_round, _encerrar_round, _finalizar, treino, vento), com todos os
## Locais, criaturas e atributos de iniciativa.
func _textos() -> Array[String]:
	var t: Array[String] = ["Equipamentos revelados!", "LUTEM!", "VITÓRIA!", "DERROTA", "Rajada de vento!",
		"EMPATE — rodada refeita", "Reiniciado", "QUEDA! — reiniciando", "KO — reiniciando"]
	for local in _nomes(PASTA_LOCAIS):
		t.append(local)
		t.append("%s (sorteado)" % local)
	for criatura in _nomes(PASTA_MONSTROS):
		t.append("%s vence a rodada!" % criatura)
		t.append("QUEDA! %s vence a rodada" % criatura)
		for attr: String in Regras.ATRIBUTOS.values():
			t.append("RODADA 3 · Iniciativa (%s): %s" % [attr, criatura])
	return t


func test_todos_os_textos_cabem_na_moldura() -> void:
	# Arrange
	var fonte := _fonte()
	var textos := _textos()
	assert_int(textos.size()).is_greater(100)
	for texto in textos:
		# Act
		var m := MolduraBanner.medir(texto, fonte)
		# Assert
		var cabe: float = float(m["largura_moldura"]) - 2.0 * MolduraBanner.MARGEM
		assert_float(float(m["largura_texto"])).override_failure_message("não cabe: " + texto).is_less_equal(cabe)
		assert_float(float(m["largura_moldura"])).is_less_equal(LARGURA_TELA - 2.0 * 60.0)
		assert_int(int(m["tamanho"])).is_greater_equal(MolduraBanner.TAMANHO_MIN)
		assert_int(int(m["linhas"])).is_less_equal(2)
		assert_float(int(m["linhas"]) * int(m["tamanho"]) * ALTURA_LINHA).override_failure_message(
				"alto demais: " + texto).is_less_equal(MolduraBanner.ALTURA_TEXTO)


func test_o_texto_mais_longo_nao_passa_da_moldura_fixa_antiga() -> void:
	# A moldura antiga tinha 1200 px fixos; a iniciativa mais longa no tamanho cheio passava disso.
	var fonte := _fonte()
	var mais_longo := ""
	for texto in _textos():
		if fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, MolduraBanner.TAMANHO_CHEIO).x \
				> fonte.get_string_size(mais_longo, HORIZONTAL_ALIGNMENT_LEFT, -1, MolduraBanner.TAMANHO_CHEIO).x:
			mais_longo = texto
	assert_float(fonte.get_string_size(mais_longo, HORIZONTAL_ALIGNMENT_LEFT, -1, MolduraBanner.TAMANHO_CHEIO).x).is_greater(1200.0)
	var m := MolduraBanner.medir(mais_longo, fonte)
	assert_float(float(m["largura_texto"])).is_less_equal(float(m["largura_moldura"]) - 2.0 * MolduraBanner.MARGEM)


func test_texto_curto_usa_o_tamanho_cheio_e_a_largura_minima() -> void:
	var m := MolduraBanner.medir("LUTEM!", _fonte())
	assert_int(int(m["tamanho"])).is_equal(MolduraBanner.TAMANHO_CHEIO)
	assert_float(float(m["largura_moldura"])).is_equal(MolduraBanner.LARGURA_MIN)
	assert_int(int(m["linhas"])).is_equal(1)


func test_faixa_desliza_entre_um_texto_e_outro() -> void:
	# Arrange: letreiro aceso com um texto curto.
	var moldura: MolduraBanner = auto_free(MolduraBanner.new())
	var rotulo: Label = auto_free(Label.new())
	rotulo.theme_type_variation = &"Banner"
	add_child(rotulo)
	add_child(moldura)
	moldura.rotulo = rotulo
	moldura.mostrar("LUTEM!")
	rotulo.modulate.a = 1.0
	var curta := moldura.largura
	# Act: texto longo com o letreiro aceso, um quadro.
	moldura.mostrar("Jardim dos Condutores (sorteado)")
	moldura._process(1.0 / 60.0)
	# Assert: no meio do caminho, sem pular.
	assert_float(moldura.largura).is_greater(curta)
	assert_float(moldura.largura).is_less(moldura.largura_alvo)
	for i in 30:
		moldura._process(1.0 / 60.0)
	assert_float(moldura.largura).is_equal(moldura.largura_alvo)
