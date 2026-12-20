extends GdUnitTestSuite
## Luta contra o Novato: dados do NPC, IA que erra, Revanche, tela de Resultado e 1ª vitória
## (ia-de-duelista.md AC 11–13; fluxo-de-cenas.md AC 4–6, 15). Story luta-com-carta/002.

const CENA_RESULTADO := "res://cenas/ui/resultado.tscn"


func _montagem() -> Montagem:
	var m := Montagem.new()
	var s := ScanDados.new()
	s.especie_id = &"fumarel"
	s.agilidade = 60
	m.scan = s
	m.equipamento_id = &"broquel_cinza"
	m.local_id = &"central_da_rede"
	m.poderes = [&"centelha_lance", &"cinza_agulha", &"pulso_carvao"]
	return m


func _novo_jogo() -> Node:
	var jogo: Node = auto_free((load("res://scripts/jogo.gd") as GDScript).new())
	jogo.call(&"novo_jogo", 42)
	return jogo


func test_novato_tem_scan_deck_local_e_erro_em_dados() -> void:
	var npc := Dados.npc(&"novato")
	assert_object(npc.monstro).is_not_null()
	assert_int(npc.deck.size()).is_between(3, 8)
	assert_object(npc.local).is_not_null()
	assert_str(npc.nivel).is_equal("novato")
	assert_float(npc.taxa_erro).is_greater(0.0)
	assert_float(npc.pensar_min).is_less_equal(npc.pensar_max)


func test_ia_le_erro_e_tempo_de_pensar_do_npc() -> void:
	var npc := Dados.npc(&"novato")
	var ia: ControleIA = auto_free(ControleIA.new())
	ia.rng = Sorteio.gerador(1, &"ia_b")
	ia.configurar_npc(npc)
	assert_float(ia.taxa_erro).is_equal(npc.taxa_erro)
	assert_float(ia.pensar_min).is_equal(npc.pensar_min)
	assert_float(ia.pensar_max).is_equal(npc.pensar_max)
	ia.taxa_erro = 0.0
	for i in 20:
		assert_bool(ia.deve_errar()).is_false()
	ia.taxa_erro = 1.0
	for i in 20:
		assert_bool(ia.deve_errar()).is_true()


func test_config_da_pasta_leva_npc_candidatos_e_nenhum_cantico() -> void:
	var npc := Dados.npc(&"novato")
	var cfg := Pasta.montar_config(_montagem(), npc, Sorteio.gerador(3, &"partidas"), Dados.para_pasta())
	assert_object(cfg.npc).is_same(npc)
	assert_int(cfg.locais_candidatos.size()).is_equal(2)
	assert_bool(cfg.locais_candidatos.has(cfg.local)).is_true()
	assert_object(cfg.jogador.cantico).is_null()
	assert_object(cfg.inimigo.cantico).is_null()


func test_revanche_mesma_pasta_mesmo_oponente_local_sorteado_de_novo() -> void:
	var npc := Dados.npc(&"novato")
	var cfg := Pasta.montar_config(_montagem(), npc, Sorteio.gerador(3, &"partidas"), Dados.para_pasta())
	var rng := Sorteio.gerador(5, &"fluxo")
	var vistos: Dictionary = {}
	for i in 50:
		var nova := cfg.revanche(rng)
		assert_object(nova.jogador).is_same(cfg.jogador)
		assert_object(nova.inimigo).is_same(cfg.inimigo)
		assert_object(nova.npc).is_same(npc)
		assert_bool(nova.local_sorteado).is_true()
		assert_bool(cfg.locais_candidatos.has(nova.local)).is_true()
		vistos[nova.local.id] = true
	assert_int(vistos.size()).is_equal(2)


func test_pasta_fica_igual_depois_da_luta() -> void:
	var m := _montagem()
	var antes := m.poderes.duplicate()
	var cfg := Pasta.montar_config(m, Dados.npc(&"novato"), Sorteio.gerador(3, &"partidas"), Dados.para_pasta())
	cfg.jogador.deck.clear()
	cfg.jogador.scan.agilidade = 1
	assert_array(m.poderes).is_equal(antes)
	assert_int(m.scan.agilidade).is_equal(60)


func test_primeira_vitoria_da_o_local_e_a_segunda_nao_muda_a_colecao() -> void:
	var jogo := _novo_jogo()
	var npc := Dados.npc(&"novato")
	var cfg := ConfigPartida.new()
	cfg.npc = npc
	var r1 := ResultadoLuta.de_detalhes(true, {}, cfg)
	Fluxo.registrar_desfecho(r1, jogo)
	assert_bool(r1.primeira_vitoria).is_true()
	assert_object(r1.local_ganho).is_same(npc.local)
	var estado: EstadoJogo = jogo.get(&"estado")
	assert_bool(estado.colecao.locais.has(StringName(npc.local.id))).is_true()
	var locais := estado.colecao.locais.size()
	var r2 := ResultadoLuta.de_detalhes(true, {}, cfg)
	Fluxo.registrar_desfecho(r2, jogo)
	assert_bool(r2.primeira_vitoria).is_false()
	assert_object(r2.local_ganho).is_null()
	assert_int(estado.colecao.locais.size()).is_equal(locais)


func test_derrota_nao_mexe_na_colecao() -> void:
	var jogo := _novo_jogo()
	var estado: EstadoJogo = jogo.get(&"estado")
	var locais := estado.colecao.locais.duplicate()
	var cfg := ConfigPartida.new()
	cfg.npc = Dados.npc(&"novato")
	var r := ResultadoLuta.de_detalhes(false, {}, cfg)
	Fluxo.registrar_desfecho(r, jogo)
	assert_bool(r.primeira_vitoria).is_false()
	assert_array(estado.colecao.locais).is_equal(locais)
	assert_int(estado.npcs_vencidos.size()).is_equal(0)


func test_tela_de_resultado_mostra_local_ganho_e_foca_revanche() -> void:
	var npc := Dados.npc(&"novato")
	var tela := (load(CENA_RESULTADO) as PackedScene).instantiate() as TelaResultado
	add_child(tela)
	auto_free(tela)
	var r := ResultadoLuta.new()
	r.vitoria_jogador = true
	r.rounds = "2-1"
	r.local_ganho = npc.local
	tela.mostrar(r)
	await get_tree().process_frame
	assert_str((tela.get_node(^"%Titulo") as Label).text).is_equal("VITÓRIA!")
	# 1ª etapa: só o resultado, com o foco em "Ver recompensas".
	assert_bool(tela.recompensa_aparece()).is_false()
	assert_bool((tela.get_node(^"%Continuar") as Button).has_focus()).is_true()
	tela.ver_recompensas()
	var recompensa := tela.get_node(^"%Recompensa") as Label
	assert_bool(recompensa.is_visible_in_tree()).is_true()
	assert_bool(tela.recompensa_aparece()).is_true()
	assert_str(recompensa.text).contains(npc.local.nome)
	var revanche := tela.get_node(^"%Revanche") as Button
	assert_bool(revanche.has_focus()).is_true()
	var pedidos := [0, 0]
	tela.revanche_pedida.connect(func() -> void: pedidos[0] += 1)
	tela.voltar_pedido.connect(func() -> void: pedidos[1] += 1)
	revanche.pressed.emit()
	(tela.get_node(^"%Voltar") as Button).pressed.emit()
	assert_array(pedidos).is_equal([1, 1])


func test_derrota_sem_carta_nova_na_tela() -> void:
	var tela := (load(CENA_RESULTADO) as PackedScene).instantiate() as TelaResultado
	add_child(tela)
	auto_free(tela)
	var r := ResultadoLuta.new()
	r.vitoria_jogador = false
	tela.mostrar(r)
	assert_str((tela.get_node(^"%Titulo") as Label).text).is_equal("DERROTA")
	# A área da recompensa guarda o lugar (layout estável), mas não aparece.
	assert_bool(tela.recompensa_aparece()).is_false()



func test_derrota_mostra_dica_de_revanche_no_lugar_da_recompensa() -> void:
	# Melhorias P5 (2026-12-13): na derrota, a área reservada da recompensa traz uma dica para a revanche.
	# Arrange
	var tela := (load(CENA_RESULTADO) as PackedScene).instantiate() as TelaResultado
	add_child(tela)
	auto_free(tela)
	var r := ResultadoLuta.new()
	r.vitoria_jogador = false
	r.motivo = "ring_out"
	r.config = ConfigPartida.new()
	r.config.npc = Dados.npcs_em_ordem()[0]
	# Act
	tela.mostrar(r)
	# Assert
	assert_str(tela.dica_revanche()).contains("bordas")
	assert_bool(tela.recompensa_aparece()).is_false()


func test_vitoria_sem_recompensa_nao_reserva_espaco() -> void:
	# Sem carta nem adversário novo, nada fica guardando lugar: o painel tem só a altura do conteúdo, sem vão vazio
	# embaixo (playtest 2026-12-19).
	# Arrange
	var tela := (load(CENA_RESULTADO) as PackedScene).instantiate() as TelaResultado
	add_child(tela)
	auto_free(tela)
	var r := ResultadoLuta.new()
	r.vitoria_jogador = true
	r.rounds = "2-0"
	# Act
	tela.mostrar(r)
	await get_tree().create_timer(TelaResultado.DURACAO_ENTRADA + 0.2).timeout
	# Assert
	var painel := tela.get_node(^"%Painel") as Control
	assert_bool((tela.get_node(^"%Recompensas") as Control).visible).is_false()
	assert_bool((tela.get_node(^"%Continuar") as Control).visible).is_false()
	assert_float(painel.size.y).is_equal_approx(painel.get_combined_minimum_size().y, 1.0)


func test_vitoria_com_recompensa_tem_duas_etapas_no_controle() -> void:
	# Com recompensa: o A da 1ª etapa abre as recompensas (não a Revanche) e o mesmo toque repetido logo depois
	# não vira Revanche (playtest 2026-12-19).
	# Arrange
	var npc := Dados.npc(&"novato")
	var tela := (load(CENA_RESULTADO) as PackedScene).instantiate() as TelaResultado
	add_child(tela)
	auto_free(tela)
	var r := ResultadoLuta.new()
	r.vitoria_jogador = true
	r.rounds = "2-1"
	r.local_ganho = npc.local
	tela.mostrar(r)
	var pedidos: Array[String] = []
	tela.revanche_pedida.connect(func() -> void: pedidos.append("revanche"))
	await get_tree().create_timer(TelaResultado.CARENCIA_ENTRADA + 0.1).timeout
	var a := InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	a.pressed = true
	# Act + Assert
	tela._input(a)
	assert_bool(tela.na_etapa_recompensas()).is_true()
	tela._input(a)
	assert_array(pedidos).is_empty()
	await get_tree().create_timer(TelaResultado.CARENCIA_ETAPA + 0.1).timeout
	tela._input(a)
	assert_array(pedidos).is_equal(["revanche"])


func test_simulacao_melhor_de_3_sem_cantico() -> void:
	var saida: Array = []
	var args: PackedStringArray = ["--headless", "--fixed-fps", "60", "--path",
		ProjectSettings.globalize_path("res://"), "--", "--simular=3", "--semente=7"]
	OS.execute(OS.get_executable_path(), args, saida, true)
	var linhas: Array[String] = []
	for bloco: Variant in saida:
		for linha: String in String(bloco).split("\n"):
			if linha.begins_with("Partida:"):
				linhas.append(linha.strip_edges())
	assert_int(linhas.size()).is_equal(3)
	for linha in linhas:
		# A saída do subprocesso chega sem o UTF-8 decodificado: compara só o fim ASCII de "cânticos 0)".
		assert_bool(linha.ends_with("cos 0)")).is_true()
		assert_bool(linha.contains("rounds 2-") or linha.contains("-2,")).is_true()
