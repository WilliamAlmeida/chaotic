extends GdUnitTestSuite
## Tempo e clima (design/gdd/tempo-e-clima.md, Acceptance Criteria 1–8, 14): ordem e duração dos períodos, relógio
## parado fora da exploração, descanso, não repetição do clima, peso único, sem clima elegível, duração inválida,
## índice de momento e sorteio determinístico pela semente do mundo (ADR-0005).

var _relogio: RelogioMundo
var _estado: EstadoJogo
var _contexto_antes: Entrada.Contexto


func before_test() -> void:
	_contexto_antes = Entrada.contexto
	_estado = EstadoJogo.new()
	_estado.semente_mundo = 42
	_relogio = auto_free(RelogioMundo.new())
	_relogio.ajustes = AjustesTempo.new()
	_relogio.exigir_exploracao = false
	_relogio.iniciar(_estado)


func after_test() -> void:
	Entrada.definir_contexto(_contexto_antes)


func _regiao(pesos: Dictionary) -> BiomaDados:
	var b := BiomaDados.new()
	b.pesos_clima = {&"amanhecer": pesos, &"dia": pesos, &"entardecer": pesos, &"noite": pesos}
	return b


func test_jogo_novo_comeca_de_dia_com_clima_em_cada_regiao() -> void:
	assert_str(String(_relogio.periodo())).is_equal("dia")
	assert_float(_relogio.tempo_decorrido()).is_equal(0.0)
	for id: StringName in MapaTeralume.IDS:
		assert_bool(RegrasTempo.CLIMAS.has(_relogio.clima(id))).is_true()


func test_periodos_viram_na_ordem_com_as_duracoes_padrao() -> void:
	_estado.periodo = &"amanhecer"
	_estado.tempo_no_periodo = 0.0
	var mudancas: Array[StringName] = []
	_relogio.periodo_mudou.connect(func(p: StringName) -> void: mudancas.append(p))
	_relogio.avancar(179.9)
	assert_str(String(_relogio.periodo())).is_equal("amanhecer")
	_relogio.avancar(0.1)
	assert_str(String(_relogio.periodo())).is_equal("dia")
	_relogio.avancar(540.0)
	assert_str(String(_relogio.periodo())).is_equal("entardecer")
	_relogio.avancar(180.0)
	assert_str(String(_relogio.periodo())).is_equal("noite")
	_relogio.avancar(540.0)
	assert_str(String(_relogio.periodo())).is_equal("amanhecer")
	assert_array(mudancas).is_equal([&"dia", &"entardecer", &"noite", &"amanhecer"])
	assert_float(AjustesTempo.new().duracao_ciclo()).is_equal(1440.0)


func test_relogio_parado_fora_do_mundo_e_fora_da_exploracao() -> void:
	_relogio.exigir_exploracao = true
	_relogio.retomar()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	_relogio._process(60.0)
	assert_float(_relogio.tempo_decorrido()).is_equal(0.0)
	_relogio.pausar()
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	_relogio._process(60.0)
	assert_float(_relogio.tempo_decorrido()).is_equal(0.0)
	_relogio.retomar()
	_relogio._process(60.0)
	assert_float(_relogio.tempo_decorrido()).is_equal(60.0)


func test_descansar_a_noite_vai_ao_inicio_do_amanhecer_e_sorteia_de_novo() -> void:
	_estado.periodo = &"noite"
	_estado.tempo_no_periodo = 400.0
	var viradas_antes := _estado.viradas
	var climas: Array[StringName] = []
	_relogio.clima_mudou.connect(func(_r: StringName, c: StringName) -> void: climas.append(c))
	_relogio.descansar()
	assert_str(String(_relogio.periodo())).is_equal("amanhecer")
	assert_float(_relogio.tempo_decorrido()).is_equal(0.0)
	assert_int(_estado.viradas).is_equal(viradas_antes + 1)
	assert_int(climas.size()).is_equal(MapaTeralume.IDS.size())


func test_nao_repeticao_tira_o_clima_dos_2_ultimos_periodos() -> void:
	var pesos := {&"limpo": 40, &"chuva": 30, &"nevoa": 30}
	var historico: Array = [&"chuva", &"chuva"]
	var rng := Sorteio.gerador(7, &"teste_clima")
	var contagem := {}
	for i in 10000:
		var c := RegrasTempo.sortear_clima(pesos, historico, rng)
		contagem[c] = int(contagem.get(c, 0)) + 1
	assert_int(int(contagem.get(&"chuva", 0))).is_equal(0)
	assert_float(float(contagem.get(&"limpo", 0)) / 10000.0).is_between(0.54, 0.60)
	# Previsão do Nó com a mesma regra: limpo 40/70 e névoa 30/70.
	var ch := RegrasTempo.chances(pesos, historico)
	assert_float(float(ch[&"limpo"])).is_equal_approx(40.0 / 70.0, 0.0001)
	assert_bool(ch.has(&"chuva")).is_false()


func test_clima_unico_com_peso_sai_sempre_e_sem_peso_e_limpo() -> void:
	_relogio.regioes = {&"brumas": _regiao({&"nevoa": 100}), &"vazia": _regiao({})}
	_estado.climas.clear()
	_estado.historico_climas.clear()
	for i in 5:
		_relogio.descansar()
		assert_str(String(_relogio.clima(&"brumas"))).is_equal("nevoa")
		assert_str(String(_relogio.clima(&"vazia"))).is_equal("limpo")


func test_duracao_zero_vira_60_s() -> void:
	var aj := AjustesTempo.new()
	aj.duracao_dia = 0.0
	assert_float(aj.duracao(&"dia")).is_equal(60.0)
	_relogio.ajustes = aj
	_estado.periodo = &"dia"
	_estado.tempo_no_periodo = 0.0
	_relogio.avancar(60.0)
	assert_str(String(_relogio.periodo())).is_equal("entardecer")


func test_indice_de_momento_2_1_0() -> void:
	var m := MonstroDados.new()
	m.periodos_favoritos = [&"noite"] as Array[StringName]
	m.climas_favoritos = [&"chuva"] as Array[StringName]
	assert_int(RegrasTempo.indice_momento(&"noite", &"chuva", m)).is_equal(2)
	assert_int(RegrasTempo.indice_momento(&"dia", &"chuva", m)).is_equal(1)
	assert_int(RegrasTempo.indice_momento(&"dia", &"limpo", m)).is_equal(0)
	assert_str(String(RegrasCriatura.estado_mundo(false, 2))).is_equal("auge")
	assert_str(String(RegrasCriatura.estado_mundo(false, 1))).is_equal("normal")


func test_mesma_semente_mesmos_climas() -> void:
	var outro_estado := EstadoJogo.new()
	outro_estado.semente_mundo = 42
	var outro: RelogioMundo = auto_free(RelogioMundo.new())
	outro.ajustes = AjustesTempo.new()
	outro.iniciar(outro_estado)
	var diferente_estado := EstadoJogo.new()
	diferente_estado.semente_mundo = 43
	var diferente: RelogioMundo = auto_free(RelogioMundo.new())
	diferente.ajustes = AjustesTempo.new()
	diferente.iniciar(diferente_estado)
	var a: Array = []
	var b: Array = []
	var c: Array = []
	for i in 20:
		for id: StringName in MapaTeralume.IDS:
			a.append(_relogio.clima(id))
			b.append(outro.clima(id))
			c.append(diferente.clima(id))
		_relogio.descansar()
		outro.descansar()
		diferente.descansar()
	assert_array(a).is_equal(b)
	assert_bool(a == c).is_false()


func test_toda_especie_tem_periodo_e_clima_favoritos_validos() -> void:
	for m: MonstroDados in Dados.catalogo.monstros:
		assert_bool(m.periodos_favoritos.is_empty()).override_failure_message("%s sem período favorito" % m.nome).is_false()
		assert_bool(m.climas_favoritos.is_empty()).override_failure_message("%s sem clima favorito" % m.nome).is_false()
		for p: StringName in m.periodos_favoritos:
			assert_bool(RegrasTempo.PERIODOS.has(p)).override_failure_message("%s: período %s" % [m.nome, p]).is_true()
		for k: StringName in m.climas_favoritos:
			assert_bool(RegrasTempo.CLIMAS.has(k)).override_failure_message("%s: clima %s" % [m.nome, k]).is_true()
