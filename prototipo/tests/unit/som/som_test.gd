extends GdUnitTestSuite
## Som (ADR-0011): tabela, ids dos poderes, vozes, intervalo mínimo, música e desvio de tom por poder.

const ARQUETIPOS := ["projetil", "area", "investida", "salto"]


func before_test() -> void:
	# Sem gravar no user:// do jogador.
	Som.caminho_cfg = "user://som_teste.cfg"
	Som.ativo = true
	Som._ultimo_toque.clear()
	Som.silenciar_efeitos()


func after_test() -> void:
	Som.parar_musica(0.0)
	Som.abafar_musica(false)
	Som.silenciar_efeitos()
	Som._ultimo_toque.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://som_teste.cfg"))


func test_todo_id_da_tabela_aponta_para_arquivo_que_carrega() -> void:
	var aj := load("res://dados/ajustes/som.tres") as AjustesSom
	assert_object(aj).is_not_null()
	assert_int(aj.entradas.size()).is_greater(80)
	for e in aj.entradas:
		assert_bool(e.arquivos.is_empty()).is_false()
		assert_bool(e.barramento in [&"Musica", &"Efeitos", &"Interface", &"Ambiente"]).is_true()
		for caminho in e.arquivos:
			assert_object(load(caminho) as AudioStream).is_not_null()


func test_todo_poder_do_catalogo_resolve_lancamento_e_impacto() -> void:
	var combos := {}
	for p in Dados.catalogo.poderes:
		var lanc := Som.id_lancamento(p)
		assert_bool(Som.tem(lanc)).override_failure_message("sem som de lançamento: %s" % lanc).is_true()
		if p.arquetipo != "basico":
			var imp := Som.id_impacto(p)
			assert_bool(Som.tem(imp)).override_failure_message("sem som de impacto: %s" % imp).is_true()
		combos[p.arquetipo + "|" + p.elemento_principal()] = true
	assert_int(combos.size()).is_greater(4)


func test_toda_combinacao_arquetipo_elemento_existe() -> void:
	for a in ARQUETIPOS:
		for el in ["brasa", "mare", "pedra", "tempestade", "neutro"]:
			assert_bool(Som.tem(StringName("lancar_%s_%s" % [a, el]))).is_true()
			assert_bool(Som.tem(StringName("impacto_%s_%s" % [a, el]))).is_true()


func test_id_desconhecido_nao_quebra() -> void:
	assert_bool(Som.tocar(&"id_que_nao_existe")).is_false()
	assert_bool(Som.tocar(&"id_que_nao_existe", Vector3.ZERO)).is_false()
	assert_object(Som.iniciar_laco(&"id_que_nao_existe")).is_null()
	var antes := Som.musica_atual()
	Som.trocar_musica(&"musica_que_nao_existe")
	assert_str(String(Som.musica_atual())).is_equal(String(antes))


func test_limite_de_vozes() -> void:
	var tocou := 0
	for i in 60:
		if Som.tocar(&"luta_round_inicio"):
			tocou += 1
	assert_int(tocou).is_equal(Som.ajustes.vozes_2d)
	assert_int(Som.vozes_ocupadas()).is_less_equal(Som.limite_vozes())
	for i in 60:
		Som.tocar(&"luta_round_inicio", Vector3(i, 0, 0))
	assert_int(Som.vozes_ocupadas()).is_less_equal(Som.limite_vozes())


func test_intervalo_minimo_entre_toques() -> void:
	assert_bool(Som.tocar(&"ui_clique")).is_true()
	assert_bool(Som.tocar(&"ui_clique")).is_false()


func test_desvio_de_tom_por_poder_e_fixo_e_limitado() -> void:
	var vistos := {}
	for p in Dados.catalogo.poderes:
		var d := Som.desvio_tom_poder(p.id, 1.5)
		assert_float(d).is_equal(Som.desvio_tom_poder(p.id, 1.5))
		assert_float(absf(d)).is_less_equal(1.5)
		vistos[snappedf(d, 0.001)] = true
	# Poderes diferentes quase sempre têm desvios diferentes.
	assert_int(vistos.size()).is_greater(Dados.catalogo.poderes.size() / 2)
	# Valores travados: o desvio não depende da execução nem do motor.
	assert_float(Som.desvio_tom_poder("a", 1.5)).is_equal_approx(-1.029, 0.0001)
	assert_float(Som.desvio_tom_poder("", 1.5)).is_equal_approx(-1.4895, 0.0001)


func test_trocar_musica_varias_vezes_nao_deixa_tocador_orfao() -> void:
	Som.trocar_musica(&"musica_salao", 0.0)
	Som.trocar_musica(&"musica_luta", 0.0)
	Som.trocar_musica(&"musica_mundo", 0.0)
	assert_int(Som.musica_tocando()).is_equal(1)
	assert_str(String(Som.musica_atual())).is_equal("musica_mundo")
	# Com transição: no máximo dois, e trocas seguidas não acumulam tocadores.
	Som.trocar_musica(&"musica_salao", 1.0)
	Som.trocar_musica(&"musica_luta", 1.0)
	assert_int(Som.musica_tocando()).is_less_equal(2)
	Som.trocar_musica(&"musica_salao", 1.0)
	Som.trocar_musica(&"musica_mundo", 1.0)
	assert_int(Som.musica_tocando()).is_less_equal(2)
	Som.parar_musica(0.0)
	assert_int(Som.musica_tocando()).is_equal(0)


func test_mesma_musica_nao_reinicia() -> void:
	Som.trocar_musica(&"musica_salao", 0.0)
	Som.trocar_musica(&"musica_salao", 0.0)
	assert_int(Som.musica_tocando()).is_equal(1)


func test_laco_inicia_e_para() -> void:
	var p := Som.iniciar_laco(&"scan_marcando")
	assert_object(p).is_not_null()
	assert_bool(Som.laco_tocando(&"scan_marcando")).is_true()
	assert_object(Som.iniciar_laco(&"scan_marcando")).is_same(p)
	Som.parar_laco(&"scan_marcando", 0.0)
	assert_bool(Som.laco_tocando(&"scan_marcando")).is_false()


func test_volume_dos_barramentos_e_arquivo() -> void:
	var antes := Som.volume(Som.BUS_EFEITOS)
	Som.definir_volume(Som.BUS_EFEITOS, 0.4)
	assert_float(Som.volume(Som.BUS_EFEITOS)).is_equal_approx(0.4, 0.01)
	Som.definir_volume(Som.BUS_EFEITOS, 0.0, false)
	assert_float(Som.volume(Som.BUS_EFEITOS)).is_equal(0.0)
	Som._carregar_volumes()
	assert_float(Som.volume(Som.BUS_EFEITOS)).is_equal_approx(0.4, 0.01)
	Som.definir_volume(Som.BUS_EFEITOS, antes, false)


func test_abafar_musica() -> void:
	Som.abafar_musica(true)
	assert_bool(Som.musica_abafada()).is_true()
	Som.abafar_musica(false)
	assert_bool(Som.musica_abafada()).is_false()


func test_som_de_botao_por_nome_e_texto() -> void:
	var b := auto_free(Button.new()) as Button
	b.name = "Lutar"
	assert_str(String(Som.id_botao(b))).is_equal("ui_lutar")
	b.name = "Sair"
	assert_str(String(Som.id_botao(b))).is_equal("ui_voltar")
	b.name = "X"
	b.text = "Voltar ao Salão"
	assert_str(String(Som.id_botao(b))).is_equal("ui_voltar")
	b.text = "Continuar"
	assert_str(String(Som.id_botao(b))).is_equal("ui_clique")


func test_ids_novos_do_mundo_existem_e_carregam() -> void:
	var ids := ["amb_chuva", "amb_vento_areia", "amb_calor", "amb_nevoa", "amb_dia", "amb_noite", "amb_mar", "amb_lava",
			"periodo_amanhecer", "periodo_dia", "periodo_entardecer", "periodo_noite", "clima_muda", "descanso_no",
			"criatura_auge", "musica_mundo_noite"]
	for id in ids:
		var e := Som.entrada(StringName(id))
		assert_object(e).override_failure_message("sem entrada: %s" % id).is_not_null()
		assert_object(load(e.arquivos[0]) as AudioStream).is_not_null()
	for id in ["amb_chuva", "amb_noite", "amb_mar"]:
		var e := Som.entrada(StringName(id))
		assert_bool(e.laco).is_true()
		assert_str(String(e.barramento)).is_equal("Ambiente")


func test_barramento_ambiente_e_filho_de_efeitos() -> void:
	var i := AudioServer.get_bus_index(Som.BUS_AMBIENTE)
	assert_int(i).is_greater(-1)
	assert_str(String(AudioServer.get_bus_send(i))).is_equal("Efeitos")


func test_ambiente_liga_troca_e_desliga_sem_orfao() -> void:
	Som.definir_ambiente([&"amb_chuva", &"amb_noite"], 0.0)
	assert_int(Som.ambiente_ativo().size()).is_equal(2)
	Som.definir_ambiente([&"amb_dia"], 0.0)
	assert_array(Som.ambiente_ativo()).is_equal([&"amb_dia"])
	var tocando := 0
	for id in [&"amb_chuva", &"amb_noite", &"amb_dia"]:
		var p: AudioStreamPlayer = Som._amb_pl.get(id)
		if p != null and p.playing:
			tocando += 1
	assert_int(tocando).is_equal(1)
	Som.definir_ambiente([], 0.0)
	assert_int(Som.ambiente_ativo().size()).is_equal(0)


func test_camadas_de_ambiente_por_clima_periodo_e_regiao() -> void:
	var sm := auto_free(SomMundo.new()) as SomMundo
	assert_array(sm.camadas_ambiente(&"bosque", &"limpo", &"dia")).is_equal([&"amb_dia"])
	assert_array(sm.camadas_ambiente(&"bosque", &"limpo", &"noite")).is_equal([&"amb_noite"])
	assert_array(sm.camadas_ambiente(&"dunas", &"vento", &"dia")).is_equal([&"amb_vento_areia"])
	assert_array(sm.camadas_ambiente(&"mares", &"chuva", &"noite")).is_equal([&"amb_chuva", &"amb_noite", &"amb_mar"])
	assert_array(sm.camadas_ambiente(&"cinzas", &"calor", &"dia")).is_equal([&"amb_calor", &"amb_lava"])
	assert_array(sm.camadas_ambiente(&"rocha", &"nevoa", &"dia")).is_equal([&"amb_nevoa"])


func test_laco_3d_do_portal_nasce_sem_tocar() -> void:
	var v := Som.novo_laco_3d(&"portal_no")
	assert_object(v).is_not_null()
	auto_free(v)
	assert_bool(v.playing).is_false()
	assert_object(Som.novo_laco_3d(&"id_que_nao_existe")).is_null()


func test_sinais_de_deck_ligam_ui_deck() -> void:
	var emissor: Node = auto_free(Node.new())
	emissor.add_user_signal("carta_entrou", [{"name": "poder", "type": TYPE_OBJECT}])
	emissor.add_user_signal("carta_saiu", [{"name": "poder", "type": TYPE_OBJECT}])
	Som._ao_no_adicionado(emissor)
	assert_bool(emissor.is_connected("carta_entrou", Som._ao_carta_entrou)).is_true()
	assert_bool(emissor.is_connected("carta_saiu", Som._ao_carta_saiu)).is_true()
	assert_bool(Som.tem(&"ui_deck_entra") and Som.tem(&"ui_deck_sai")).is_true()


func test_superficie_pelo_nome() -> void:
	assert_str(SomMundo.superficie_do_nome("ChaoAreia")).is_equal("areia")
	assert_str(SomMundo.superficie_do_nome("Lago01")).is_equal("agua")
	assert_str(SomMundo.superficie_do_nome("PisoPedra")).is_equal("pedra")
	assert_str(SomMundo.superficie_do_nome("Chao")).is_equal("grama")
