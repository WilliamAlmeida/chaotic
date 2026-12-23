extends GdUnitTestSuite
## Preparação como confronto (2026-12-22): as criaturas ficam em pé num lugar livre de cada arena. (O foco da barra da
## Formação é testado em salao_pasta_pre_luta_test.gd.) Nas etapas, a arena continua atrás, sem a criatura.

const ARENAS: Array[String] = ["bosque_sussurrante", "caldeira_rubra", "central_da_rede", "dunas_vidro",
	"jardim_condutores", "patio_primeiro_eco", "pedreira_viva", "terraco_mares"]


func test_criatura_fica_fora_de_obstaculos_e_perigos_em_toda_arena() -> void:
	for nome in ARENAS:
		var arena := (load("res://cenas/arenas/%s.tscn" % nome) as PackedScene).instantiate() as Arena
		add_child(arena)
		var resumo := arena.resumo()
		var lugar := LadoConfronto.lugar_livre(resumo)
		for chave: String in ["obstaculos", "perigos"]:
			for o: Dictionary in resumo[chave]:
				var folga := (lugar["ponto"] as Vector2).distance_to(o["posicao"]) - float(o["raio"])
				assert_float(folga).override_failure_message("%s: folga %.2f" % [nome, folga]).is_greater(0.6)
		arena.free()


func test_treino_mantem_a_arena_atras_das_etapas_e_volta_ao_confronto_no_resumo() -> void:
	var tela := (load("res://cenas/ui/treino_config.tscn") as PackedScene).instantiate() as TreinoConfig
	add_child(tela)
	await get_tree().process_frame
	tela.abrir(null)
	var fundo := tela.get_node("%FundoResumo") as FundoConfronto
	assert_bool(fundo.em_etapa()).is_false()
	for par: Array in TreinoConfig.ETAPAS:
		tela.abrir_etapa(par[0])
		assert_bool(fundo.is_visible_in_tree()).override_failure_message(String(par[0])).is_true()
		assert_bool(fundo.em_etapa()).override_failure_message(String(par[0])).is_true()
	tela.abrir_etapa(&"")
	assert_bool(fundo.em_etapa()).is_false()
	tela.free()


func test_criatura_trocada_com_so_a_arena_a_vista_continua_escondida() -> void:
	var lado: LadoConfronto = auto_free(LadoConfronto.new())
	lado.so_arena = true
	add_child(lado)
	lado.definir(Dados.local(&"central_da_rede"), Dados.monstro(&"fumarel"))
	for i in 600:
		if lado.montado():
			break
		await get_tree().process_frame
	assert_bool(lado.montado()).is_true()
	var modelo := lado.find_children("*", "ModeloMonstro", true, false)[0] as Node3D
	assert_bool(modelo.visible).is_false()
	lado.so_arena = false
	assert_bool(modelo.visible).is_true()
