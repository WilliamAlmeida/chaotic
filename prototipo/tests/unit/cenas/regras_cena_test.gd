extends GdUnitTestSuite
## RegrasCena e os dados das cenas de câmera (design/conteudo/historia-e-cenas.md).


func _plano(duracao := 3.0) -> PlanoDados:
	var p := PlanoDados.new()
	p.duracao = duracao
	p.distancia = Vector2(4, 2)
	p.altura = Vector2(1.5, 1.5)
	p.olhar = Vector2(1.5, 1.5)
	return p


func _cena() -> CenaDados:
	var c := CenaDados.new()
	c.id = &"teste"
	c.planos = [_plano()] as Array[PlanoDados]
	return c


func test_toca_uma_vez_por_save_e_nunca_sem_tela() -> void:
	var nenhuma: Array[StringName] = []
	assert_bool(RegrasCena.deve_tocar(_cena(), nenhuma, false)).is_true()
	assert_bool(RegrasCena.deve_tocar(_cena(), [&"teste"] as Array[StringName], false)).is_false()
	assert_bool(RegrasCena.deve_tocar(_cena(), nenhuma, true)).is_false()
	assert_bool(RegrasCena.deve_tocar(null, nenhuma, false)).is_false()


func test_plano_espera_a_voz_acabar() -> void:
	assert_float(RegrasCena.duracao(_plano(3.0), 0.0)).is_equal(3.0)
	assert_float(RegrasCena.duracao(_plano(3.0), 5.0)).is_equal_approx(5.0 + RegrasCena.RESPIRO, 0.001)


func test_de_frente_a_lente_fica_na_frente_do_alvo_e_olha_para_ele() -> void:
	# rumo 0 = alvo olhando para -Z: a lente vai para -Z e aponta para +Z.
	var x := RegrasCena.enquadrar(_plano(), 0.0, Vector3.ZERO, 0.0, Vector3.ZERO, 0.0)
	assert_vector(x.origin).is_equal_approx(Vector3(0, 1.5, -4), Vector3.ONE * 0.001)
	assert_vector(-x.basis.z).is_equal_approx(Vector3(0, 0, 1), Vector3.ONE * 0.001)
	var fim := RegrasCena.enquadrar(_plano(), 1.0, Vector3.ZERO, 0.0, Vector3.ZERO, 0.0)
	assert_vector(fim.origin).is_equal_approx(Vector3(0, 1.5, -2), Vector3.ONE * 0.001)


func test_fusao_so_no_fim_e_so_com_devolver() -> void:
	var p := _plano()
	assert_float(RegrasCena.fusao(p, 1.0)).is_equal(0.0)
	p.devolver = 0.4
	assert_float(RegrasCena.fusao(p, 0.5)).is_equal(0.0)
	assert_float(RegrasCena.fusao(p, 1.0)).is_equal(1.0)


func test_voz_cai_no_portugues_quando_falta_o_idioma() -> void:
	assert_str(RegrasCena.caminho_voz(&"lume_bosque_1", "xx")).is_equal("res://audio/vozes/pt/lume_bosque_1.ogg")
	assert_str(RegrasCena.caminho_voz(&"nao_existe", "pt_BR")).is_empty()
	assert_str(RegrasCena.caminho_voz(&"", "pt_BR")).is_empty()


func test_toda_cena_do_jogo_tem_id_igual_ao_arquivo_som_e_vozes() -> void:
	var n := 0
	for arquivo in DirAccess.get_files_at(CenaDados.PASTA):
		if arquivo.get_extension() != "tres":
			continue
		n += 1
		var c := load(CenaDados.PASTA + arquivo) as CenaDados
		assert_str(String(c.id)).is_equal(arquivo.get_basename())
		assert_bool(c.planos.is_empty()).is_false()
		if c.som != &"":
			assert_bool(Som.tem(c.som)).is_true()
		var falas: Array[FalaCenaDados] = []
		for p in c.planos:
			falas.append(p.fala)
		falas.append(c.fala_depois)
		for f in falas:
			if f != null and f.voz != &"":
				assert_str(RegrasCena.caminho_voz(f.voz, "pt")).override_failure_message("sem voz: %s" % f.voz).is_not_empty()
	assert_int(n).is_equal(36)


func test_toda_regiao_tem_cena_de_chegada_que_materializa_o_leitor() -> void:
	for id: StringName in RegrasViagem.REGIOES:
		var c := CenaDados.do_id(StringName("chegada_%s" % id))
		assert_object(c).override_failure_message(String(id)).is_not_null()
		assert_bool(c.planos.any(func(p: PlanoDados) -> bool: return p.evento == &"materializar")) \
			.override_failure_message(String(id)).is_true()


func test_encontro_tem_um_plano_por_fala_com_o_mesmo_texto() -> void:
	for npc in Dados.npcs_em_ordem():
		var c := CenaDados.do_id(StringName("encontro_%s" % npc.id))
		assert_object(c).override_failure_message(npc.id).is_not_null()
		# O Novato fica no Salão: as falas dele só existem na cena.
		if npc.acampamento == null:
			continue
		assert_int(c.planos.size()).is_equal(npc.acampamento.falas.size())
		for i in c.planos.size():
			assert_str(c.planos[i].fala.texto).is_equal(npc.acampamento.falas[i])


func test_toda_vitoria_da_escada_tem_cena_que_acende_a_luz() -> void:
	assert_int(Dados.npcs_em_ordem().size()).is_equal(NucleoRede.LUZES)
	for npc in Dados.npcs_em_ordem():
		var c := CenaDados.do_id(RegrasCena.luz(npc.id))
		assert_object(c).override_failure_message(npc.id).is_not_null()
		assert_str(String(c.planos[0].evento)).is_equal("acender")


func test_cena_do_salao_segue_a_historia() -> void:
	var nada: Array[StringName] = []
	var novato: Array[StringName] = [&"novato"]
	assert_str(String(RegrasCena.cena_do_salao(nada, false, nada))).is_equal("prologo")
	var vistas: Array[StringName] = [&"prologo"]
	assert_str(String(RegrasCena.cena_do_salao(vistas, false, nada))).is_empty()
	assert_str(String(RegrasCena.cena_do_salao(vistas, true, nada))).is_equal("despertar")
	# Save de antes das cenas: sem prólogo visto, nada de despertar.
	assert_str(String(RegrasCena.cena_do_salao(nada, true, nada))).is_empty()
	vistas.append(&"despertar")
	assert_str(String(RegrasCena.cena_do_salao(vistas, true, novato))).is_equal("luz_novato")
	vistas.append(&"luz_novato")
	assert_str(String(RegrasCena.cena_do_salao(vistas, true, novato))).is_empty()


func test_conversa_antes_da_luta_so_do_novato_e_da_campea_e_so_ate_vencer() -> void:
	var nada: Array[StringName] = []
	assert_str(String(RegrasCena.antes_da_luta(Dados.npc(&"novato"), nada))).is_equal("encontro_novato")
	assert_str(String(RegrasCena.antes_da_luta(Dados.npc(&"campeao"), nada))).is_equal("ultima_luta")
	for id: StringName in [&"duelista", &"andarilha", &"vigia", &"mestre"]:
		assert_str(String(RegrasCena.antes_da_luta(Dados.npc(id), nada))).is_empty()
	var todos: Array[StringName] = [&"novato", &"campeao"]
	assert_str(String(RegrasCena.antes_da_luta(Dados.npc(&"campeao"), todos))).is_empty()
	assert_str(String(RegrasCena.antes_da_luta(null, nada))).is_empty()
	# Depois do final, a revanche tem outra fala; a do Novato não.
	var fim: Array[StringName] = [&"quarto_final"]
	assert_str(String(RegrasCena.antes_da_luta(Dados.npc(&"campeao"), todos, fim))).is_equal("revanche")
	assert_str(String(RegrasCena.antes_da_luta(Dados.npc(&"novato"), todos, fim))).is_empty()


func test_final_emenda_da_sexta_luz_ao_quarto() -> void:
	var nada: Array[StringName] = []
	var ordem: Array[String] = []
	var id: StringName = &"luz_campeao"
	while id != &"":
		ordem.append(String(id))
		assert_object(CenaDados.do_id(id)).override_failure_message(String(id)).is_not_null()
		id = RegrasCena.seguinte(id, nada)
	assert_array(ordem).is_equal(["luz_campeao", "aetheris", "sinal", "guardioes", "quarto_final"])
	assert_str(String(RegrasCena.seguinte(&"luz_vigia", nada))).is_equal("virada")
	assert_str(String(RegrasCena.seguinte(&"luz_novato", nada))).is_empty()


func test_quem_ja_tinha_vencido_a_campea_ve_o_final_do_ponto_em_que_parou() -> void:
	var vistas: Array[StringName] = [&"prologo", &"despertar", &"luz_campeao"]
	var campea: Array[StringName] = [&"campeao"]
	assert_str(String(RegrasCena.cena_do_salao(vistas, true, campea))).is_equal("aetheris")
	vistas.append_array([&"aetheris", &"sinal"])
	assert_str(String(RegrasCena.cena_do_salao(vistas, true, campea))).is_equal("guardioes")
	vistas.append_array([&"guardioes", &"quarto_final"])
	assert_str(String(RegrasCena.cena_do_salao(vistas, true, campea))).is_empty()
	assert_bool(RegrasCena.acabou(vistas)).is_true()


func test_clareira_tem_nove_colunas_fora_das_trilhas_e_quatro_em_pe() -> void:
	assert_int(MarcosTeralume.COLUNAS).is_equal(9)
	assert_int(MarcosTeralume.COLUNAS_EM_PE.size()).is_equal(4)
	for i in MarcosTeralume.COLUNAS:
		var c := MarcosTeralume.coluna(i)
		assert_float(TrilhasTeralume.distancia_trilha(c.x, c.y)).is_greater(2.5)
		if MarcosTeralume.COLUNAS_EM_PE.has(i):
			for v in TrilhasTeralume.VISTAS:
				assert_float(absf(rad_to_deg(angle_difference(c.angle(), deg_to_rad(v))))) \
					.override_failure_message("coluna %d tapa um marco" % i).is_greater(12.0)


func test_migracao_4_para_5_da_as_luzes_ja_ganhas_como_vistas() -> void:
	var d := Salvamento.migrar_4_para_5({"estado": {"npcs_vencidos": ["novato"], "cenas_vistas": ["chegada_bosque"]}})
	assert_array(d["estado"]["cenas_vistas"]).contains_exactly(["chegada_bosque", "luz_novato"])


func test_migracao_3_para_4_marca_so_o_que_o_jogador_ja_viveu() -> void:
	var novo := Salvamento.migrar_3_para_4({"estado": {"npcs_conhecidos": [], "colecao": {"scans": []}}})
	assert_array(novo["estado"]["cenas_vistas"]).is_empty()
	var antigo := Salvamento.migrar_3_para_4({"estado": {"npcs_conhecidos": ["vigia"], "colecao": {"scans": []}}})
	assert_array(antigo["estado"]["cenas_vistas"]).contains_exactly(["encontro_vigia", "chegada_bosque"])
