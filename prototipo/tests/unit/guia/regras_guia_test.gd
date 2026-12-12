extends GdUnitTestSuite
## RegrasGuia: um objetivo por vez, na ordem do laço (playtest do Marco A, 2026-11-21), e as teclas do dispositivo.

const TECLADO: StringName = &"teclado_mouse"
const CONTROLE: StringName = &"controle"


func _regiao(extra: Dictionary = {}) -> Dictionary:
	var e: Dictionary = {"cena": RegrasGuia.REGIAO, "cartas": 0, "pasta_vista_cartas": 0}
	e.merge(extra, true)
	return e


func _salao(extra: Dictionary = {}) -> Dictionary:
	var e: Dictionary = {"cena": RegrasGuia.SALAO, "cartas": 0, "pasta_vista_cartas": 0}
	e.merge(extra, true)
	return e


func test_sequencia_do_laco_avanca_um_objetivo_por_vez() -> void:
	assert_str(String(RegrasGuia.objetivo(_salao()))).is_equal("ir_saida")
	assert_str(String(RegrasGuia.objetivo(_regiao()))).is_equal("encontrar")
	assert_str(String(RegrasGuia.objetivo(_regiao({"criatura_perto": true})))).is_equal("marcar")
	assert_str(String(RegrasGuia.objetivo(_regiao({"marcando": true})))).is_equal("marcar")
	assert_str(String(RegrasGuia.objetivo(_regiao({"marcada": true, "total": 2})))).is_equal("provocar")
	assert_str(String(RegrasGuia.objetivo(_regiao({"marcada": true, "provocou": true})))).is_equal("acompanhar")
	assert_str(String(RegrasGuia.objetivo(_regiao({"marcada": true, "registrados": 1})))).is_equal("acompanhar")
	assert_str(String(RegrasGuia.objetivo(_regiao({"cartas": 1})))).is_equal("voltar_no")
	assert_str(String(RegrasGuia.objetivo(_salao({"cartas": 1})))).is_equal("abrir_pasta")
	assert_str(String(RegrasGuia.objetivo(_salao({"cartas": 1, "pasta_vista_cartas": 1})))).is_equal("desafiar")
	assert_str(String(RegrasGuia.objetivo(_salao({"cartas": 1, "pasta_vista_cartas": 1,
			"oponente_vencido": true})))).is_equal("livre")


func test_de_volta_a_regiao_com_a_carta_ja_vista_manda_encontrar_outra() -> void:
	assert_str(String(RegrasGuia.objetivo(_regiao({"cartas": 1, "pasta_vista_cartas": 1})))).is_equal("encontrar")


func test_marcar_outra_criatura_tem_prioridade_sobre_voltar_ao_no() -> void:
	assert_str(String(RegrasGuia.objetivo(_regiao({"cartas": 1, "marcada": true})))).is_equal("provocar")


func test_textos_dos_oito_objetivos_no_teclado() -> void:
	var e := {"registrados": 1, "total": 2, "oponente": "Novato"}
	assert_str(RegrasGuia.texto(RegrasGuia.IR_SAIDA, TECLADO, e)).is_equal("Vá até a Saída")
	assert_str(RegrasGuia.texto(RegrasGuia.ENCONTRAR, TECLADO, e)).is_equal("Encontre uma criatura")
	assert_str(RegrasGuia.texto(RegrasGuia.MARCAR, TECLADO, e)).is_equal(
			"Mire (botão direito) e segure o botão esquerdo para MARCAR")
	assert_str(RegrasGuia.texto(RegrasGuia.PROVOCAR, TECLADO, e)).is_equal("Jogue a pedra (F) para provocar")
	assert_str(RegrasGuia.texto(RegrasGuia.ACOMPANHAR, TECLADO, e)).is_equal("Mantenha na tela: habilidades 1/2")
	assert_str(RegrasGuia.texto(RegrasGuia.VOLTAR_NO, TECLADO, e)).is_equal("Volte ao Portal azul")
	assert_str(RegrasGuia.texto(RegrasGuia.ABRIR_PASTA, TECLADO, e)).is_equal("Abra o Acervo")
	assert_str(RegrasGuia.texto(RegrasGuia.DESAFIAR, TECLADO, e)).is_equal("Desafie o Novato")


func test_textos_trocam_as_teclas_no_controle() -> void:
	assert_str(RegrasGuia.texto(RegrasGuia.MARCAR, CONTROLE, {})).is_equal("Mire (LT) e segure o RT para MARCAR")
	assert_str(RegrasGuia.texto(RegrasGuia.PROVOCAR, CONTROLE, {})).is_equal("Jogue a pedra (Y) para provocar")
	assert_str(RegrasGuia.dica(RegrasGuia.ENCONTRAR, CONTROLE, {})).contains("L3")
	assert_str(RegrasGuia.dica(RegrasGuia.ENCONTRAR, TECLADO, {})).contains("Shift")
	assert_str(RegrasGuia.tecla(&"interagir", &"desconhecido")).is_equal("E")


func test_todo_objetivo_tem_texto_e_dica() -> void:
	for obj: StringName in [RegrasGuia.IR_SAIDA, RegrasGuia.ENCONTRAR, RegrasGuia.MARCAR, RegrasGuia.PROVOCAR,
			RegrasGuia.ACOMPANHAR, RegrasGuia.VOLTAR_NO, RegrasGuia.ABRIR_PASTA, RegrasGuia.DESAFIAR, RegrasGuia.LIVRE]:
		for disp: StringName in [TECLADO, CONTROLE]:
			assert_str(RegrasGuia.texto(obj, disp, {})).is_not_empty()
			assert_str(RegrasGuia.dica(obj, disp, {})).is_not_empty()
