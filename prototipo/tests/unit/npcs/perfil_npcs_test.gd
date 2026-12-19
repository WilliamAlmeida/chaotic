extends GdUnitTestSuite
## Perfis dos NPCs da escada (ia-de-duelista.md, regras 12–13 e AC 11–12): cada NPC carrega a Formação e o perfil
## de IA; o Novato segue com a IA de antes dos perfis; Duelista e Mestre leem o aviso, e o Mestre contra-ataca.


func _ia(npc: NpcDados) -> ControleIA:
	var ia: ControleIA = auto_free(ControleIA.new())
	ia.configurar_npc(npc)
	return ia


func test_cada_npc_carrega_perfil_e_formacao() -> void:
	var mao := Dados.ajustes(&"mao") as AjustesMao
	for npc in Dados.npcs_em_ordem():
		assert_object(npc.perfil).override_failure_message(npc.id + " sem perfil").is_not_null()
		assert_object(npc.monstro.especie()).override_failure_message(npc.id + " sem espécie").is_not_null()
		assert_object(npc.equipamento).override_failure_message(npc.id + " sem equipamento").is_not_null()
		assert_int(npc.deck.size()).is_between(mao.deck_min, mao.deck_max)
		var custo := 0
		var vistos: Dictionary = {}
		for p in npc.deck:
			custo += p.custo
			assert_bool(vistos.has(p.id)).override_failure_message(npc.id + " repete " + p.id).is_false()
			vistos[p.id] = true
			assert_bool(npc.monstro.especie().poderes_assinatura.has(p)).is_false()
		assert_int(custo).override_failure_message(npc.id + " estoura o orçamento").is_less_equal(mao.orcamento_deck)
		assert_str(npc.fala_apresentacao).is_not_empty()


func test_niveis_e_posicoes_da_escada() -> void:
	var ordem := Dados.npcs_em_ordem()
	assert_array(ordem.map(func(n: NpcDados) -> String: return n.nivel)).contains_exactly(
			["novato", "duelista", "duelista", "duelista", "mestre", "campeao"])
	assert_array(ordem.map(func(n: NpcDados) -> int: return n.posicao_escada)).contains_exactly([1, 2, 3, 4, 5, 6])


func test_dificuldade_cresce_ao_longo_da_escada() -> void:
	# Plano de finalização v1 (F1): cada degrau pensa tão rápido ou mais que o anterior, erra tanto ou menos e usa
	# tantas assinaturas ou mais; só o último degrau encurta o aviso dos golpes.
	var ordem := Dados.npcs_em_ordem()
	for i in range(1, ordem.size()):
		var a := ordem[i - 1]
		var b := ordem[i]
		assert_float(b.pensar_max).override_failure_message(b.id + " pensa mais devagar").is_less_equal(a.pensar_max)
		assert_float(b.pensar_min).override_failure_message(b.id + " pensa mais devagar").is_less_equal(a.pensar_min)
		assert_float(b.taxa_erro).override_failure_message(b.id + " erra mais").is_less_equal(a.taxa_erro)
		assert_int(b.assinaturas_max).override_failure_message(b.id + " usa menos assinaturas") \
				.is_greater_equal(a.assinaturas_max)
	assert_float(ordem[ordem.size() - 1].mult_preparo).is_less(1.0)
	for i in range(1, ordem.size() - 1):
		assert_float(ordem[i].mult_preparo).override_failure_message(ordem[i].id).is_greater_equal(1.0)


func test_estilos_de_ia_sao_diferentes() -> void:
	# Nenhum par de rivais com o mesmo perfil de IA e os mesmos tempos.
	var vistos: Dictionary = {}
	for npc in Dados.npcs_em_ordem():
		var p := npc.perfil
		var chave := "%s|%s|%.2f|%.2f|%.2f|%.2f|%.2f" % [p.le_aviso, p.contra_ataca, p.teto_esquiva, p.peso_condicao,
			p.chance_terreno, npc.mult_esquiva, npc.pensar_min]
		assert_bool(vistos.has(chave)).override_failure_message(npc.id + " repete o estilo de " + str(vistos.get(chave))) \
				.is_false()
		vistos[chave] = npc.id


func test_falas_e_estilo_com_conselho_em_todos() -> void:
	for npc in Dados.npcs_em_ordem():
		for campo: String in ["fala_apresentacao", "fala_vitoria", "fala_derrota", "aparencia"]:
			assert_str(String(npc.get(campo))).override_failure_message(npc.id + " sem " + campo).is_not_empty()
		# "Como luta: ... O que ajuda." (DicaRevanche mostra na derrota.)
		assert_str(npc.estilo).override_failure_message(npc.id).contains(":")
		assert_int(npc.estilo.split(".", false).size()).override_failure_message(npc.id + " sem conselho") \
				.is_greater_equal(2)


func test_especies_dos_novos_rivais_sao_de_outra_faccao_que_o_degrau_anterior() -> void:
	var ordem := Dados.npcs_em_ordem()
	for i in range(1, ordem.size()):
		var fa := ordem[i - 1].monstro.especie().faccao
		var fb := ordem[i].monstro.especie().faccao
		assert_object(fb).override_failure_message(ordem[i].id + " repete a facção do anterior").is_not_same(fa)


func test_o_campeao_e_o_ultimo_e_luta_no_santuario() -> void:
	var ordem := Dados.npcs_em_ordem()
	var campea := ordem[ordem.size() - 1]
	assert_str(campea.id).is_equal("campeao")
	assert_str(campea.nivel).is_equal("campeao")
	assert_object(campea.local).is_null()
	assert_str(String(campea.monstro.estado)).is_equal("auge")
	assert_bool(campea.perfil.contra_ataca).is_true()


func test_estado_da_carta_por_nivel_r9() -> void:
	# AC 11: Novato normal; Duelista normal com traço; Mestre auge.
	var novato := Dados.npc(&"novato").monstro
	var duelista := Dados.npc(&"duelista").monstro
	var mestre := Dados.npc(&"mestre").monstro
	assert_str(String(novato.estado)).is_equal("normal")
	assert_str(String(duelista.estado)).is_equal("normal")
	assert_int(duelista.tracos.size()).is_greater(0)
	assert_str(String(mestre.estado)).is_equal("auge")


func test_locais_da_escada_sao_diferentes_e_existem() -> void:
	# Cenário próprio é exclusivo; sem Cenário (null) o rival luta no Santuário e a vitória não dá carta de Cenário.
	var vistos: Dictionary = {}
	for npc in Dados.npcs_em_ordem():
		if npc.local == null:
			continue
		assert_bool(vistos.has(npc.local.id)).override_failure_message("Local repetido: " + npc.local.id).is_false()
		vistos[npc.local.id] = true
		assert_bool(ResourceLoader.exists(npc.local.cena_arena)).is_true()


func test_com_a_escada_e_o_kit_todo_cenario_fora_dos_segredos_fica_alcancavel() -> void:
	# Cartas de Cenário: o kit dá o Santuário; os segredos do mundo dão Bosque, Jardim e Pátio (MarcoCenario); a
	# escada dá as outras, sem repetir as dos segredos.
	var segredos: Array[String] = ["bosque_sussurrante", "jardim_condutores", "patio_primeiro_eco"]
	var alcancaveis: Dictionary = {"central_da_rede": true}
	for id in segredos:
		alcancaveis[id] = true
	for npc in Dados.npcs_em_ordem():
		if npc.local != null:
			assert_bool(segredos.has(npc.local.id)).override_failure_message(npc.local.id).is_false()
			alcancaveis[npc.local.id] = true
	for id: String in Dados.locais:
		assert_bool(alcancaveis.has(id)).override_failure_message("Cenário sem caminho: " + id).is_true()


func test_tabela_de_niveis_do_gdd_no_duelista_e_no_mestre() -> void:
	var duelista := Dados.npc(&"duelista")
	var mestre := Dados.npc(&"mestre")
	# Regra 13: pensar 0,6–1,3 (Duelista) e 0,4–0,9 (Mestre); esquiva × 1,0 e × 1,3 com teto 70%.
	assert_float(duelista.pensar_min).is_equal(0.6)
	assert_float(duelista.pensar_max).is_equal(1.3)
	assert_float(mestre.pensar_min).is_equal(0.4)
	assert_float(mestre.pensar_max).is_equal(0.9)
	assert_float(duelista.mult_esquiva).is_equal(1.0)
	assert_float(mestre.mult_esquiva).is_equal(1.3)
	assert_float(duelista.perfil.teto_esquiva).is_equal(0.7)
	assert_float(mestre.perfil.teto_esquiva).is_equal(0.7)
	# Lê o aviso: Duelista sim; Mestre sim e contra-ataca.
	assert_bool(duelista.perfil.le_aviso).is_true()
	assert_bool(duelista.perfil.contra_ataca).is_false()
	assert_bool(mestre.perfil.le_aviso).is_true()
	assert_bool(mestre.perfil.contra_ataca).is_true()
	# Terreno: 50% e 90%. Assinaturas: 1 e 2, com +2 na nota.
	assert_float(duelista.perfil.chance_terreno).is_equal(0.5)
	assert_float(mestre.perfil.chance_terreno).is_equal(0.9)
	assert_int(duelista.assinaturas_max).is_equal(1)
	assert_int(mestre.assinaturas_max).is_equal(2)
	assert_float(duelista.perfil.peso_assinatura).is_equal(2.0)
	assert_float(mestre.perfil.peso_assinatura).is_equal(2.0)
	assert_float(mestre.taxa_erro).is_equal(0.0)


func test_perfil_do_novato_e_a_ia_de_antes() -> void:
	# O Novato não pode mudar: o perfil dele tem os valores padrão (os da IA sem perfil).
	var p := Dados.npc(&"novato").perfil
	var padrao := PerfilIA.new()
	for prop in p.get_property_list():
		if prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			assert_that(p.get(prop["name"])).override_failure_message("perfil_novato." + prop["name"]) \
				.is_equal(padrao.get(prop["name"]))


func test_configurar_npc_aplica_o_perfil() -> void:
	var mestre := Dados.npc(&"mestre")
	var ia := _ia(mestre)
	assert_object(ia.perfil).is_same(mestre.perfil)
	assert_float(ia.pensar_min).is_equal(mestre.pensar_min)
	assert_float(ia.mult_esquiva).is_equal(mestre.mult_esquiva)


func test_npc_sem_perfil_usa_o_padrao() -> void:
	var npc: NpcDados = Dados.npc(&"novato").duplicate()
	npc.perfil = null
	var ia := _ia(npc)
	assert_object(ia.perfil).is_not_null()
	assert_bool(ia.perfil.le_aviso).is_false()
	assert_float(ia.perfil.peso_condicao).is_equal(3.0)
	assert_float(ia.perfil.chance_terreno).is_equal(0.0)


func test_empurra_reconhece_investida_e_empurrao() -> void:
	assert_bool(ControleIA.empurra(Dados.poder(&"seixo_retorno"))).is_true()
	assert_bool(ControleIA.empurra(Dados.poder(&"ariete_espuma"))).is_true()
	assert_bool(ControleIA.empurra(Dados.poder(&"erupcao_contida"))).is_true()
	assert_bool(ControleIA.empurra(Dados.poder(&"lanca_vidro"))).is_false()


func test_cantico_da_formacao_so_nos_novos() -> void:
	# Regra 12: o Cântico entra na Formação; no MVP (A4) ele não vai para a luta.
	assert_object(Dados.npc(&"duelista").cantico).is_not_null()
	assert_object(Dados.npc(&"mestre").cantico).is_not_null()
	var cfg := Pasta.montar_config(_montagem(), Dados.npc(&"mestre"), Sorteio.gerador(1, &"partidas"), Dados.para_pasta())
	assert_object(cfg.inimigo.cantico).is_null()


func _montagem() -> Montagem:
	var m := Montagem.new()
	m.scan = ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	m.poderes = [&"centelha_lance", &"cinza_agulha", &"pulso_carvao"]
	m.equipamento_id = &"broquel_cinza"
	m.local_id = &"central_da_rede"
	return m
