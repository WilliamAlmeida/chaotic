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
			"escada_completa": true})))).is_equal("livre")


func test_salao_aponta_o_proximo_rival_ate_o_ultimo() -> void:
	# Plano de finalização v1 (F1): com rivais vencidos mas a escada incompleta, o objetivo continua sendo desafiar.
	var e := _salao({"cartas": 3, "pasta_vista_cartas": 3, "vencidos": 4, "oponente": "Mestre das Marés"})
	assert_str(String(RegrasGuia.objetivo(e))).is_equal("desafiar")
	assert_str(RegrasGuia.molde_texto(RegrasGuia.DESAFIAR, e)).is_equal("Desafie o Mestre das Marés")
	e["oponente"] = "Andarilha das Dunas"
	e["oponente_artigo"] = "a"
	assert_str(RegrasGuia.molde_texto(RegrasGuia.DESAFIAR, e)).is_equal("Desafie a Andarilha das Dunas")
	# Depois do 1º rival, a dica lembra que criaturas novas reforçam o deck; no 1º, só o caminho.
	assert_str(RegrasGuia.molde_dica(RegrasGuia.DESAFIAR, e)).contains("Região")
	assert_str(RegrasGuia.molde_dica(RegrasGuia.DESAFIAR, {"vencidos": 0})).contains("setas de luz")
	assert_str(RegrasGuia.molde_dica(RegrasGuia.DESAFIAR, e)).contains("{expl_interagir}")


func test_carta_nova_tem_prioridade_mesmo_no_jogo_livre() -> void:
	assert_str(String(RegrasGuia.objetivo(_salao({"cartas": 4, "pasta_vista_cartas": 3,
			"escada_completa": true})))).is_equal("abrir_pasta")


func test_jogo_livre_mostra_o_progresso_das_especies() -> void:
	var e := {"especies": 9, "especies_total": 15}
	assert_str(RegrasGuia.molde_texto(RegrasGuia.LIVRE, e)).is_equal("Jogo livre: espécies 9/15")
	assert_str(RegrasGuia.molde_dica(RegrasGuia.LIVRE, e)).contains("Arena")


func test_de_volta_a_regiao_com_a_carta_ja_vista_manda_encontrar_outra() -> void:
	assert_str(String(RegrasGuia.objetivo(_regiao({"cartas": 1, "pasta_vista_cartas": 1})))).is_equal("encontrar")


func test_marcar_outra_criatura_tem_prioridade_sobre_voltar_ao_no() -> void:
	assert_str(String(RegrasGuia.objetivo(_regiao({"cartas": 1, "marcada": true})))).is_equal("provocar")


func test_textos_dos_oito_objetivos_no_teclado() -> void:
	var e := {"registrados": 1, "total": 2, "oponente": "Novato"}
	assert_str(RegrasGuia.texto(RegrasGuia.IR_SAIDA, TECLADO, e)).is_equal("Vá até o Portal")
	assert_str(RegrasGuia.texto(RegrasGuia.ENCONTRAR, TECLADO, e)).is_equal("Encontre uma criatura")
	assert_str(RegrasGuia.texto(RegrasGuia.MARCAR, TECLADO, e)).is_equal(
			"Mire com botão direito e segure botão esquerdo para MARCAR")
	assert_str(RegrasGuia.texto(RegrasGuia.PROVOCAR, TECLADO, e)).is_equal("Jogue a pedra com F para provocar")
	assert_str(RegrasGuia.texto(RegrasGuia.ACOMPANHAR, TECLADO, e)).is_equal("Mantenha na tela: habilidades 1/2")
	assert_str(RegrasGuia.texto(RegrasGuia.VOLTAR_NO, TECLADO, e)).is_equal("Volte ao Portal azul")
	assert_str(RegrasGuia.texto(RegrasGuia.ABRIR_PASTA, TECLADO, e)).is_equal("Abra o Acervo")
	assert_str(RegrasGuia.texto(RegrasGuia.DESAFIAR, TECLADO, e)).is_equal("Desafie o Novato")


func test_textos_trocam_as_teclas_no_controle() -> void:
	assert_str(RegrasGuia.texto(RegrasGuia.MARCAR, CONTROLE, {})).is_equal("Mire com LT e segure RT para MARCAR")
	assert_str(RegrasGuia.texto(RegrasGuia.PROVOCAR, CONTROLE, {})).is_equal("Jogue a pedra com Y para provocar")
	assert_str(RegrasGuia.dica(RegrasGuia.ENCONTRAR, CONTROLE, {})).contains("L3")
	assert_str(RegrasGuia.dica(RegrasGuia.ENCONTRAR, TECLADO, {})).contains("Shift")
	assert_str(RegrasGuia.tecla(&"interagir", &"desconhecido")).is_equal("E")


func test_todo_objetivo_tem_texto_e_dica() -> void:
	for obj: StringName in [RegrasGuia.IR_SAIDA, RegrasGuia.ENCONTRAR, RegrasGuia.MARCAR, RegrasGuia.PROVOCAR,
			RegrasGuia.ACOMPANHAR, RegrasGuia.VOLTAR_NO, RegrasGuia.ABRIR_PASTA, RegrasGuia.DESAFIAR, RegrasGuia.LIVRE,
			RegrasGuia.PROCURAR]:
		for disp: StringName in [TECLADO, CONTROLE]:
			assert_str(RegrasGuia.texto(obj, disp, {})).is_not_empty()
			assert_str(RegrasGuia.dica(obj, disp, {})).is_not_empty()


func test_moldes_trazem_a_tag_do_botao_e_nao_o_nome_da_tecla() -> void:
	# Auditoria de interface de 2026-12-19: a tecla aparece como a tag (GlifoBotao) no meio da frase.
	var e := {"registrados": 1, "total": 2, "oponente": "Novato"}
	assert_str(RegrasGuia.molde_texto(RegrasGuia.MARCAR, e)).is_equal(
			"Mire com {expl_mirar} e segure {expl_escanear} para MARCAR")
	assert_str(RegrasGuia.molde_dica(RegrasGuia.ENCONTRAR, e)).contains("{expl_correr}")
	assert_str(RegrasGuia.molde_dica(RegrasGuia.ENCONTRAR, e)).not_contains("Shift")


func test_proximo_rival_desconhecido_manda_procurar_na_regiao() -> void:
	# H1: o próximo da escada ainda não foi encontrado na região dele.
	var e := _salao({"cartas": 3, "pasta_vista_cartas": 3, "vencidos": 1, "oponente": "Duelista da Pedreira",
		"oponente_artigo": "a", "oponente_onde": "na Colmeia de Rocha"})
	assert_str(String(RegrasGuia.objetivo(e))).is_equal("procurar")
	assert_str(RegrasGuia.molde_texto(RegrasGuia.PROCURAR, e)).is_equal(
		"Procure a Duelista da Pedreira na Colmeia de Rocha")
	assert_str(RegrasGuia.molde_dica(RegrasGuia.PROCURAR, e)).contains("converse com ela")
	# Conhecido (sem "onde"): volta a desafiar.
	e["oponente_onde"] = ""
	assert_str(String(RegrasGuia.objetivo(e))).is_equal("desafiar")


func test_na_regiao_o_objetivo_diz_para_que_lado_procurar_o_rival() -> void:
	var e := _regiao({"cartas": 2, "pasta_vista_cartas": 2, "oponente": "Andarilha das Dunas", "oponente_artigo": "a",
		"oponente_onde": "no Mar de Dunas", "oponente_regiao": &"dunas", "regiao_atual": &"bosque"})
	assert_str(String(RegrasGuia.objetivo(e))).is_equal("procurar")
	assert_str(RegrasGuia.molde_texto(RegrasGuia.PROCURAR, e)).is_equal(
			"Procure a Andarilha das Dunas no Mar de Dunas, a Leste")
	# Noutra região, o caminho passa pelo Bosque; na dela, é por ali mesmo.
	e["regiao_atual"] = &"cinzas"
	assert_str(RegrasGuia.molde_texto(RegrasGuia.PROCURAR, e)).ends_with("no Mar de Dunas, pelo Bosque")
	assert_str(RegrasGuia.molde_dica(RegrasGuia.PROCURAR, e)).is_equal("O Bosque fica ao Sul daqui. De lá, siga a Leste.")
	e["regiao_atual"] = &"dunas"
	assert_str(RegrasGuia.molde_texto(RegrasGuia.PROCURAR, e)).is_equal("Procure a Andarilha das Dunas por aqui")
	# Uma criatura por perto continua na frente; sem carta nenhuma, o começo do jogo não muda.
	assert_str(String(RegrasGuia.objetivo(e.merged({"criatura_perto": true}, true)))).is_equal("marcar")
	assert_str(String(RegrasGuia.objetivo(e.merged({"cartas": 0, "pasta_vista_cartas": 0}, true)))).is_equal("encontrar")


func test_no_salao_a_dica_de_procurar_diz_onde_fica_a_regiao() -> void:
	var e := _salao({"oponente_artigo": "o", "oponente_onde": "na Costa das Marés", "oponente_regiao": &"mares"})
	assert_str(RegrasGuia.molde_dica(RegrasGuia.PROCURAR, e)).contains("ao Sul do Bosque")
