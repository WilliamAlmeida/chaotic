extends GdUnitTestSuite
## Cenas do Salão: prólogo, despertar do Núcleo e luzes da escada. Cada uma toca uma vez, e pular deixa o Salão igual a
## quem assistiu.

var _salao: Salao


func before_test() -> void:
	OuvinteCenas.forcar = true
	Jogo.novo_jogo(7)


func after_test() -> void:
	OuvinteCenas.forcar = false
	if is_instance_valid(_salao):
		_salao.free()


func _abrir(ctx := {}) -> void:
	_salao = (load("res://cenas/salao.tscn") as PackedScene).instantiate() as Salao
	add_child(_salao)
	_salao.configurar(ctx)
	await get_tree().process_frame
	await get_tree().process_frame


func _com_carta() -> void:
	var carta := ScanDados.new()
	carta.especie_id = StringName(Dados.monstros.keys()[0])
	Jogo.estado.colecao.scans.append(carta)


func _travado(nome: String) -> bool:
	return (_salao.get_node("Portoes/" + nome) as EstacaoSalao).travada


func test_prologo_toca_com_o_nucleo_dormindo() -> void:
	Jogo.marcar_cena_vista(AberturaQuarto.ID)
	await _abrir()
	assert_str(String(_salao.cenas.diretor.cena.id)).is_equal("prologo")
	assert_bool(_salao.explorador.protegido).is_true()
	assert_bool(_salao.nucleo().acordado).is_false()
	_salao.cenas.diretor.pular()
	assert_array(Jogo.estado.cenas_vistas).contains([&"prologo"])
	assert_bool(_salao.explorador.protegido).is_false()
	assert_bool(_salao.camera.camera.current).is_true()
	assert_bool(_salao.cenas.com_chegada()).is_false()


func test_jogo_novo_abre_no_quarto_e_segue_para_o_prologo() -> void:
	await _abrir()
	var a := _salao.cenas.abertura
	assert_bool(_salao.cenas.na_abertura()).is_true()
	assert_bool(a.quarto.get_world_3d() != _salao.get_world_3d()).is_true()
	assert_bool(get_viewport().disable_3d).is_true()
	a.diretor.pular()
	assert_array(Jogo.estado.cenas_vistas).contains_exactly([&"abertura"])
	assert_bool(get_viewport().disable_3d).is_false()
	assert_str(String(_salao.cenas.diretor.cena.id)).is_equal("prologo")
	assert_bool(_salao.explorador.protegido).is_true()
	assert_bool(_salao.cenas.na_abertura()).is_false()


func test_sair_no_meio_da_abertura_devolve_o_3d_e_ela_volta_na_proxima() -> void:
	await _abrir()
	_salao.free()
	assert_bool(get_viewport().disable_3d).is_false()
	assert_array(Jogo.estado.cenas_vistas).is_empty()
	await _abrir()
	assert_object(_salao.cenas.abertura).is_not_null()


func test_palavras_da_pagina_somem_e_sobra_a_ultima() -> void:
	var quarto := auto_free((load(AberturaQuarto.CENA) as PackedScene).instantiate()) as Quarto
	add_child(quarto)
	var total := quarto.legiveis()
	assert_int(total).is_greater(20)
	quarto.ao_evento(Quarto.EVENTO_SUMIR)
	quarto._process(Quarto.TEMPO_SUMIR * 0.5)
	assert_int(quarto.legiveis()).is_between(2, total - 2)
	quarto._process(Quarto.TEMPO_SUMIR)
	assert_int(quarto.legiveis()).is_equal(1)
	assert_str(quarto.palavras[-1].text).is_equal("lendo.")


func test_primeira_carta_acorda_o_nucleo_e_abre_os_portoes() -> void:
	Jogo.marcar_cena_vista(&"prologo")
	_com_carta()
	await _abrir()
	assert_str(String(_salao.cenas.diretor.cena.id)).is_equal("despertar")
	assert_bool(_salao.nucleo().acordado).is_false()
	assert_bool(_travado("Desafiar")).is_true()
	_salao.cenas.diretor.pular()
	assert_bool(_salao.nucleo().acordado).is_true()
	for nome in ["Desafiar", "Treino", "Acervo"]:
		assert_bool(_travado(nome)).override_failure_message(nome).is_false()


func test_vitoria_acende_a_luz_do_rival_uma_vez() -> void:
	for id: StringName in [&"prologo", &"despertar", &"luz_novato"]:
		Jogo.marcar_cena_vista(id)
	_com_carta()
	Jogo.estado.npcs_vencidos.assign([&"novato", &"duelista"])
	await _abrir({"rival": &"duelista"})
	assert_str(String(_salao.cenas.diretor.cena.id)).is_equal("luz_duelista")
	assert_int(_salao.nucleo().quantas()).is_equal(2)
	_salao.cenas.diretor.pular()
	assert_array(_salao.nucleo().acesas).is_equal([true, true, false, false, false, false])
	_salao.free()
	await _abrir()
	assert_object(_salao.cenas.diretor).is_null()
	assert_int(_salao.nucleo().quantas()).is_equal(2)


## Para onde a figura do Guardião `id` olha, em relação à outra: 1 = de frente para ela, -1 = de costas.
func _olhar(id: StringName, outra: StringName) -> float:
	var a := _salao.bases_rivais.base(Dados.npc(id))
	var b := _salao.bases_rivais.base(Dados.npc(outra))
	return (-a.figura.global_basis.z).normalized().dot((b.global_position - a.global_position).normalized())


func test_luz_da_andarilha_deixa_as_duas_de_costas_ate_a_campea_ser_vencida() -> void:
	for id: StringName in [&"prologo", &"despertar", &"luz_novato", &"luz_duelista"]:
		Jogo.marcar_cena_vista(id)
	_com_carta()
	Jogo.estado.npcs_vencidos.assign([&"novato", &"duelista", &"andarilha"])
	await _abrir({"rival": &"andarilha"})
	assert_float(_olhar(&"duelista", &"andarilha")).is_greater(-0.9)
	_salao.cenas.diretor.pular()
	await get_tree().create_timer(1.1).timeout
	assert_float(_olhar(&"duelista", &"andarilha")).is_less(-0.99)
	assert_float(_olhar(&"andarilha", &"duelista")).is_less(-0.99)
	_salao.free()
	# Na volta ao Salão elas continuam assim.
	await _abrir()
	assert_float(_olhar(&"andarilha", &"duelista")).is_less(-0.99)
	_salao.free()
	for npc in Dados.npcs_em_ordem():
		if not Jogo.estado.npcs_vencidos.has(StringName(npc.id)):
			Jogo.estado.npcs_vencidos.append(StringName(npc.id))
	await _abrir()
	assert_float(_olhar(&"andarilha", &"duelista")).is_greater(-0.9)


## Salão com os `n` primeiros da escada vencidos e as cenas deles vistas.
func _ate(n: int, ctx := {}) -> void:
	for id: StringName in [&"prologo", &"despertar"]:
		Jogo.marcar_cena_vista(id)
	_com_carta()
	for i in n:
		var id := StringName(Dados.npcs_em_ordem()[i].id)
		Jogo.estado.npcs_vencidos.append(id)
		Jogo.marcar_cena_vista(RegrasCena.luz(id))
	await _abrir(ctx)


func test_vigia_recusa_a_luta_ate_a_criatura_lembrar() -> void:
	Jogo.conhecer_rival(Dados.npc(&"vigia"))
	await _ate(3)
	assert_object(_salao.desafiar(Dados.npc(&"vigia"))).is_null()
	var conversa := _salao.camada_aberta() as ConversaRival
	assert_int(conversa.total()).is_equal(Salao.FALAS_RECUSA.size())
	conversa.encerrar(false)
	await get_tree().process_frame
	# Depois de lida, nada mais segura a luta (a campanha completa abre a Pré-luta de verdade).
	Jogo.marcar_cena_vista(RegrasRecaida.VISTA)
	assert_bool(RegrasRecaida.pendente_estado(Jogo.estado)).is_false()


func test_luz_do_vigia_segue_na_luneta_mesmo_pulada_e_mostra_os_fios() -> void:
	for id: StringName in [&"luz_novato", &"luz_duelista", &"luz_andarilha"]:
		Jogo.marcar_cena_vista(id)
	await _ate(3)
	_salao.free()
	Jogo.estado.npcs_vencidos.append(&"vigia")
	await _abrir({"rival": &"vigia"})
	assert_str(String(_salao.cenas.diretor.cena.id)).is_equal("luz_vigia")
	_salao.cenas.diretor.pular()
	var luneta := _salao.cenas.luneta
	assert_str(String(luneta.diretor.cena.id)).is_equal("virada")
	assert_bool(luneta.palco.fios().visible).is_true()
	assert_bool(_salao.cenas.com_chegada()).is_true()
	assert_bool(_salao.explorador.protegido).is_true()
	luneta.diretor.pular()
	assert_bool(_salao.cenas.com_chegada()).is_false()
	assert_bool(_salao.explorador.protegido).is_false()
	assert_bool(get_viewport().disable_3d).is_false()
	assert_array(Jogo.estado.cenas_vistas).contains([&"luz_vigia", &"virada"])


func test_luz_do_mestre_mostra_a_costa_e_some_com_as_letras() -> void:
	for id: StringName in [&"luz_novato", &"luz_duelista", &"luz_andarilha", &"luz_vigia"]:
		Jogo.marcar_cena_vista(id)
	Jogo.estado.npcs_vencidos.append(&"mestre")
	await _ate(4, {"rival": &"mestre"})
	assert_str(String(_salao.cenas.diretor.cena.id)).is_equal("luz_mestre")
	assert_str(Jogo.nome_da_regiao(&"mares")).is_equal("Costa das Marés")
	for i in 3:
		_salao.cenas.diretor.avancar()
	var ilha := _salao.get_node(^"IlhaNaRede") as IlhaNaRede
	assert_str(ilha.placa.text).is_equal("Costa das Marés")
	await get_tree().create_timer(IlhaNaRede.TEMPO_LETRA * RegrasEsquecimento.LETRAS + 0.3).timeout
	assert_str(ilha.placa.text).is_equal("Costa das Mar__")
	_salao.cenas.diretor.pular()
	await get_tree().process_frame
	assert_object(_salao.get_node_or_null(^"IlhaNaRede")).is_null()
	assert_str(Jogo.nome_da_regiao(&"mares")).is_equal("Costa das Mar__")
	assert_bool(_salao.nucleo().tremendo()).is_true()


## Salão com a Campeã acabada de vencer.
func _vencer_campea() -> void:
	for i in 5:
		Jogo.marcar_cena_vista(RegrasCena.luz(Dados.npcs_em_ordem()[i].id))
	await _ate(0)
	_salao.free()
	for npc in Dados.npcs_em_ordem():
		Jogo.estado.npcs_vencidos.append(StringName(npc.id))
	await _abrir({"rival": &"campeao"})


func test_final_inteiro_pulando_cada_parte() -> void:
	await _vencer_campea()
	var c := _salao.cenas
	assert_str(String(c.diretor.cena.id)).is_equal("luz_campeao")
	c.diretor.pular()
	assert_str(String(c.diretor.cena.id)).is_equal("aetheris")
	assert_bool(_salao.nucleo().completo).is_false()
	c.diretor.pular()
	assert_bool(_salao.nucleo().completo).is_true()
	assert_bool(c.luneta is CenaSinal).is_true()
	c.luneta.diretor.pular()
	assert_str(String(c.diretor.cena.id)).is_equal("guardioes")
	assert_bool(_salao.bases_rivais.base(Dados.npc(&"novato")).figura.visible).is_false()
	c.diretor.pular()
	assert_bool(_salao.bases_rivais.base(Dados.npc(&"novato")).figura.visible).is_true()
	assert_bool(_salao.explorador.visible).is_true()
	# Nada fica gravado antes do fim: quem sai no meio vê o final de novo.
	assert_array(Jogo.estado.cenas_vistas).not_contains([&"aetheris"])
	c.fim.diretor.pular()
	assert_bool(c.com_chegada()).is_true()
	c.fim.creditos.encerrar()
	assert_bool(c.com_chegada()).is_false()
	assert_array(Jogo.estado.cenas_vistas).contains([&"luz_campeao", &"aetheris", &"sinal", &"guardioes", &"quarto_final"])
	assert_bool(_salao.explorador.protegido).is_false()
	assert_bool(get_viewport().disable_3d).is_false()
	assert_bool(_salao.camera.camera.current).is_true()
	assert_str(Jogo.nome_da_regiao(&"mares")).is_equal("Costa das Marés")
	_salao.free()
	await _abrir()
	assert_object(_salao.cenas.diretor).is_null()
	assert_bool(_salao.nucleo().completo).is_true()


func test_o_sinal_espera_o_jogador_cobrir_a_lente_tres_vezes() -> void:
	await _vencer_campea()
	_salao.cenas.diretor.pular()
	_salao.cenas.diretor.pular()
	var cena := _salao.cenas.luneta as CenaSinal
	cena.diretor.avancar()
	cena.diretor.avancar()
	var plano := cena.diretor.plano_atual()
	assert_bool(cena.diretor.cena.planos[plano].esperar).is_true()
	# O tempo passa e nada acontece sem ele.
	cena.diretor._process(60.0)
	assert_int(cena.diretor.plano_atual()).is_equal(plano)
	for i in RespostaSinal.VEZES:
		assert_int(cena.diretor.plano_atual()).is_equal(plano)
		cena.diretor.faixa.avancar_pedido.emit()
		await get_tree().create_timer(0.55).timeout
	assert_int(cena.diretor.plano_atual()).is_equal(plano + 1)
	assert_bool(cena.ilha().acesa).is_false()
	cena.diretor.avancar()
	assert_bool(cena.ilha().acesa).is_true()


func test_quarto_do_final_tem_a_pagina_inteira_e_uma_linha_nova() -> void:
	var quarto := auto_free((load(AberturaQuarto.CENA) as PackedScene).instantiate()) as Quarto
	quarto.de_volta = true
	add_child(quarto)
	assert_int(quarto.legiveis()).is_equal(quarto.palavras.size())
	assert_int(quarto.linha_nova.size()).is_equal(Quarto.LINHA_NOVA.split(" ").size())
	assert_float(quarto.linha_nova[0].modulate.a).is_equal(0.0)
	quarto.ao_evento(Quarto.EVENTO_LINHA)
	quarto._process(Quarto.TEMPO_LINHA * 1.5)
	assert_float(quarto.linha_nova[-1].modulate.a).is_equal(1.0)
	# A mão chega perto e não encosta: o jogo não diz o que vem depois.
	quarto.ao_evento(Quarto.EVENTO_APROXIMAR)
	quarto._process(30.0)
	assert_float(quarto._toque).is_equal(Quarto.QUASE)


func test_save_de_antes_das_cenas_tem_o_nucleo_acordado_sem_cena() -> void:
	_com_carta()
	await _abrir()
	assert_object(_salao.cenas.diretor).is_null()
	assert_bool(_salao.nucleo().acordado).is_true()
	assert_bool(_travado("Desafiar")).is_false()


func test_sala_de_treino_nao_espera_cena() -> void:
	await _abrir({"abrir_treino": true})
	assert_object(_salao.cenas.diretor).is_null()


func test_guia_e_carta_nova_esperam_a_cena() -> void:
	Jogo.marcar_cena_vista(&"prologo")
	_com_carta()
	await _abrir()
	_salao._ao_chegar(Fluxo.SALAO)
	var antes := _salao.camada_aberta()
	assert_object(antes).is_null()
	assert_bool(_salao.cenas.chegada_terminada.is_connected(_salao._ao_chegar)).is_true()
