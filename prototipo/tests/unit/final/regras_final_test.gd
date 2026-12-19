extends GdUnitTestSuite
## RegrasFinal (plano de finalização v1, F1): o final aparece uma vez, depois da vitória sobre o último degrau, e as
## estatísticas saem do estado (rivais, espécies sem repetir, cartas do Acervo e tempo de jogo).

const TOTAL_ESPECIES := 15

var _ordem: Array[NpcDados] = []


func before_test() -> void:
	_ordem = Dados.npcs_em_ordem()


func _ids(n: int) -> Array[StringName]:
	var lista: Array[StringName] = []
	for i in n:
		lista.append(StringName(_ordem[i].id))
	return lista


func _scan(especie: StringName, forca: int) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = especie
	s.forca = forca
	return s


func test_final_so_depois_do_ultimo_degrau() -> void:
	for n in _ordem.size():
		assert_bool(RegrasFinal.deve_mostrar(_ordem, _ids(n), false)).override_failure_message("com %d" % n).is_false()
	assert_bool(RegrasFinal.deve_mostrar(_ordem, _ids(_ordem.size()), false)).is_true()


func test_final_visto_nao_aparece_de_novo() -> void:
	assert_bool(RegrasFinal.deve_mostrar(_ordem, _ids(_ordem.size()), true)).is_false()


func test_escada_vazia_e_estado_nulo_nao_mostram() -> void:
	assert_bool(RegrasFinal.deve_mostrar([] as Array[NpcDados], [] as Array[StringName], false)).is_false()
	assert_bool(RegrasFinal.deve_mostrar_estado(null, _ordem)).is_false()


func test_deve_mostrar_estado_le_vencidos_e_final_visto() -> void:
	var e := EstadoJogo.new()
	e.npcs_vencidos = _ids(_ordem.size())
	assert_bool(RegrasFinal.deve_mostrar_estado(e, _ordem)).is_true()
	e.final_visto = true
	assert_bool(RegrasFinal.deve_mostrar_estado(e, _ordem)).is_false()


func test_especies_contam_uma_vez_por_especie() -> void:
	var c := Colecao.new()
	c.scans.append(_scan(&"fumarel", 50))
	c.scans.append(_scan(&"fumarel", 70))
	c.scans.append(_scan(&"sirocal", 40))
	assert_int(RegrasFinal.especies_escaneadas(c)).is_equal(2)
	assert_int(RegrasFinal.especies_escaneadas(null)).is_equal(0)


func test_estatisticas_do_estado() -> void:
	var e := EstadoJogo.new()
	e.npcs_vencidos = _ids(_ordem.size())
	e.npcs_vencidos.append(&"fora_da_escada")
	e.colecao.scans.append(_scan(&"fumarel", 50))
	e.colecao.scans.append(_scan(&"fumarel", 70))
	e.colecao.scans.append(_scan(&"craguil", 40))
	e.colecao.poderes_registrados.assign([&"a", &"b", &"c", &"d"])
	e.colecao.equipamentos.assign([&"x", &"y"])
	e.colecao.locais.assign([&"central_da_rede"])
	e.tempo_jogo = 3725.0
	var s := RegrasFinal.estatisticas(e, _ordem, TOTAL_ESPECIES)
	assert_int(s[RegrasFinal.RIVAIS]).is_equal(_ordem.size())
	assert_int(s[RegrasFinal.RIVAIS_TOTAL]).is_equal(_ordem.size())
	assert_int(s[RegrasFinal.ESPECIES]).is_equal(2)
	assert_int(s[RegrasFinal.ESPECIES_TOTAL]).is_equal(TOTAL_ESPECIES)
	assert_int(s[RegrasFinal.CARTAS]).is_equal(3 + 4 + 2 + 1)
	assert_float(s[RegrasFinal.TEMPO]).is_equal(3725.0)
	var linhas := RegrasFinal.linhas(s)
	assert_int(linhas.size()).is_equal(4)
	assert_str(linhas[0][1]).is_equal("%d de %d" % [_ordem.size(), _ordem.size()])
	assert_str(linhas[1][1]).is_equal("2 de 15")
	assert_str(linhas[1][2]).is_equal("faltam 13 para completar")
	assert_str(linhas[2][1]).is_equal("10")
	assert_str(linhas[2][2]).is_equal("3 criaturas · 4 habilidades · 2 equipamentos · 1 Cenário")
	assert_str(linhas[3][1]).is_equal("1 h 02 min")


func test_tempo_invalido_vira_zero() -> void:
	var e := EstadoJogo.new()
	e.tempo_jogo = NAN
	assert_float(RegrasFinal.estatisticas(e, _ordem, TOTAL_ESPECIES)[RegrasFinal.TEMPO]).is_equal(0.0)
	e.tempo_jogo = -5.0
	assert_float(RegrasFinal.estatisticas(e, _ordem, TOTAL_ESPECIES)[RegrasFinal.TEMPO]).is_equal(0.0)


func test_formatar_tempo() -> void:
	assert_str(RegrasFinal.formatar_tempo(0.0)).is_equal("menos de 1 min")
	assert_str(RegrasFinal.formatar_tempo(59.9)).is_equal("menos de 1 min")
	assert_str(RegrasFinal.formatar_tempo(60.0)).is_equal("1 min")
	assert_str(RegrasFinal.formatar_tempo(3599.0)).is_equal("59 min")
	assert_str(RegrasFinal.formatar_tempo(3600.0)).is_equal("1 h 00 min")
	assert_str(RegrasFinal.formatar_tempo(36000.0 + 540.0)).is_equal("10 h 09 min")


func test_todas_as_especies_e_uma_que_falta() -> void:
	assert_str(RegrasFinal.linhas({RegrasFinal.ESPECIES: 15, RegrasFinal.ESPECIES_TOTAL: 15})[1][2]) \
			.is_equal("todas registradas!")
	assert_str(RegrasFinal.linhas({RegrasFinal.ESPECIES: 14, RegrasFinal.ESPECIES_TOTAL: 15})[1][2]) \
			.is_equal("falta 1 para completar")


func test_jogo_conta_o_tempo_e_marca_o_final() -> void:
	var jogo: Node = auto_free((load("res://scripts/jogo.gd") as GDScript).new())
	jogo.novo_jogo(3)
	var estado: EstadoJogo = jogo.get(&"estado")
	assert_float(estado.tempo_jogo).is_equal(0.0)
	jogo.contar_tempo(1.5)
	jogo.contar_tempo(-3.0)
	jogo.contar_tempo(INF)
	jogo.contar_tempo(0.5)
	assert_float(estado.tempo_jogo).is_equal(2.0)
	assert_bool(estado.final_visto).is_false()
	jogo.marcar_final_visto()
	assert_bool(estado.final_visto).is_true()
	# Jogo novo zera os dois.
	jogo.novo_jogo(4)
	estado = jogo.get(&"estado")
	assert_float(estado.tempo_jogo).is_equal(0.0)
	assert_bool(estado.final_visto).is_false()
