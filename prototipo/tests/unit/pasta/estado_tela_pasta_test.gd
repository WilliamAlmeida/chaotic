extends GdUnitTestSuite
## Estado da Tela da pasta e da Pré-luta (story pasta-e-salao/002): opções só da coleção, ordem das cartas,
## troca de colunas, Lutar bloqueado com motivo, dois candidatos a Local e ConfigPartida do Lutar.


func _cat() -> CatalogoPasta:
	return Dados.para_pasta()


func _especie(i: int) -> StringName:
	return StringName(Dados.catalogo.monstros[i].id)


func _scan(especie: StringName, valor: int, data := 1) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = especie
	s.estado = &"normal"
	s.agilidade = valor
	s.forca = valor
	s.mente = valor
	s.animo = valor
	s.energia = 40
	s.data_scan = data
	return s


func _colecao(scans: Array[ScanDados]) -> Colecao:
	var c := Colecao.new()
	Pasta.aplicar_kit_inicial(c, _cat())
	for s in scans:
		c.scans.append(s)
	return c


func _novato() -> NpcDados:
	return Dados.npcs_em_ordem()[0]


func test_sem_monstro_pede_scan_e_nao_e_incompleta() -> void:
	var est := EstadoTelaPasta.new(_colecao([]), _cat(), null, EstadoTelaPasta.Modo.PRE_LUTA, _novato())
	assert_bool(est.sem_monstro()).is_true()
	assert_bool(est.validacao().tem(ResultadoValidacao.Motivo.SEM_MONSTRO)).is_true()
	assert_bool(est.validacao().tem(ResultadoValidacao.Motivo.INCOMPLETA)).is_false()
	assert_bool(est.pode_lutar()).is_false()
	assert_str(est.dica()).contains("Escaneie uma criatura")
	assert_bool(EstadoTelaPasta.pode_desafiar(est.colecao)).is_false()


func test_primeira_abertura_escolhe_monstro_e_sugere_deck_valido() -> void:
	var col := _colecao([_scan(_especie(0), 50)])
	var est := EstadoTelaPasta.new(col, _cat(), null, EstadoTelaPasta.Modo.PRE_LUTA, _novato())
	assert_object(est.montagem.scan).is_not_null()
	assert_object(est.carta_monstro()).is_same(col.scans[0])
	assert_int(est.montagem.poderes.size()).is_greater_equal(est.deck_min())
	assert_bool(est.validacao().ok()).is_true()
	assert_bool(est.pode_lutar()).is_true()
	assert_bool(EstadoTelaPasta.pode_desafiar(col)).is_true()


func test_estacao_pasta_nunca_tem_lutar() -> void:
	var est := EstadoTelaPasta.new(_colecao([_scan(_especie(0), 50)]), _cat())
	assert_bool(est.validacao().ok()).is_true()
	assert_bool(est.pode_lutar()).is_false()


func test_deck_curto_bloqueia_lutar_com_o_motivo() -> void:
	var est := EstadoTelaPasta.new(_colecao([_scan(_especie(0), 50)]), _cat(), null,
		EstadoTelaPasta.Modo.PRE_LUTA, _novato())
	est.limpar()
	assert_bool(est.pode_lutar()).is_false()
	assert_str(est.dica()).contains(ResultadoValidacao.texto(ResultadoValidacao.Motivo.DECK_CURTO))
	assert_object(est.montar_config(Sorteio.gerador(1, &"teste"))).is_null()


func test_orcamento_estourado_aparece_na_dica() -> void:
	var col := _colecao([_scan(_especie(0), 50)])
	for id in Dados.poderes:
		if not col.poderes_registrados.has(StringName(id)):
			col.poderes_registrados.append(StringName(id))
	var est := EstadoTelaPasta.new(col, _cat(), null, EstadoTelaPasta.Modo.PRE_LUTA, _novato())
	est.limpar()
	for p in est.poderes_disponiveis():
		est.alternar_poder(StringName(p.id))
	assert_int(est.custo()).is_greater(est.orcamento())
	assert_str(est.dica()).contains("orçamento estourado")
	assert_bool(est.pode_lutar()).is_false()


func test_monstros_da_mais_forte_para_a_mais_fraca() -> void:
	var col := _colecao([_scan(_especie(0), 30, 1), _scan(_especie(1), 70, 2), _scan(_especie(0), 50, 3)])
	var est := EstadoTelaPasta.new(col, _cat())
	var forcas: Array[int] = []
	for s in est.opcoes_monstro():
		forcas.append(EstadoTelaPasta.forca_total(s))
	assert_array(forcas).is_equal([280, 200, 120])
	assert_int(est.indice_monstro()).is_equal(0)
	est.trocar(&"monstro", 1)
	assert_int(est.montagem.scan.agilidade).is_equal(50)
	est.trocar(&"monstro", -2)
	assert_int(est.montagem.scan.agilidade).is_equal(30)


func test_equipamento_e_local_circulam_so_na_colecao() -> void:
	var col := _colecao([_scan(_especie(0), 50)])
	var est := EstadoTelaPasta.new(col, _cat())
	var inicial := est.montagem.equipamento_id
	assert_bool(col.equipamentos.has(inicial)).is_true()
	for i in col.equipamentos.size():
		est.trocar(&"equipamento", 1)
		assert_bool(col.equipamentos.has(est.montagem.equipamento_id)).is_true()
	assert_str(String(est.montagem.equipamento_id)).is_equal(String(inicial))
	est.trocar(&"local", 1)
	assert_bool(col.locais.has(est.montagem.local_id)).is_true()


func test_poderes_disponiveis_so_os_registrados() -> void:
	var col := _colecao([_scan(_especie(0), 50)])
	var est := EstadoTelaPasta.new(col, _cat())
	assert_int(est.poderes_disponiveis().size()).is_equal(col.poderes_registrados.size())
	for p in est.poderes_disponiveis():
		assert_bool(col.poderes_registrados.has(StringName(p.id))).is_true()


func test_dois_candidatos_a_local_jogador_e_oponente() -> void:
	var npc := _novato()
	var est := EstadoTelaPasta.new(_colecao([_scan(_especie(0), 50)]), _cat(), null,
		EstadoTelaPasta.Modo.PRE_LUTA, npc)
	var c := est.candidatos_local()
	assert_int(c.size()).is_equal(2)
	assert_object(c[0]).is_same(_cat().central)
	var esperado: LocalDados = npc.local if npc.local != null else _cat().central
	assert_object(c[1]).is_same(esperado)


func test_lutar_monta_config_com_npc_e_local_sorteado_entre_os_dois() -> void:
	var est := EstadoTelaPasta.new(_colecao([_scan(_especie(0), 50)]), _cat(), null,
		EstadoTelaPasta.Modo.PRE_LUTA, _novato())
	var cfg := est.montar_config(Sorteio.gerador(3, &"teste"))
	assert_object(cfg).is_not_null()
	assert_object(cfg.npc).is_same(_novato())
	assert_int(cfg.locais_candidatos.size()).is_equal(2)
	assert_bool(cfg.locais_candidatos.has(cfg.local)).is_true()
	assert_object(cfg.jogador.cantico).is_null()


func test_editar_nao_muda_a_montagem_original() -> void:
	var original := Montagem.new()
	var est := EstadoTelaPasta.new(_colecao([_scan(_especie(0), 50)]), _cat(), original)
	est.limpar()
	est.trocar(&"equipamento", 1)
	assert_object(original.scan).is_null()
	assert_int(original.poderes.size()).is_equal(0)
