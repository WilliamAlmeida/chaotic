extends GdUnitTestSuite
## Log da Sala de Treino (LogCombate): formato das linhas e detalhamento do dano base + elemento + crítico +
## condição − escudo = total, conferido contra Combate.calcular_dano.


func _ctx(base: float, elemental: float, condicao: float, escudo: float) -> ContextoDano:
	var ctx := ContextoDano.new()
	ctx.ajustes = AjustesCombate.new()
	ctx.dano_base = base
	ctx.elemental = elemental
	ctx.dano_extra_condicao = condicao
	ctx.escudo = escudo
	return ctx


func test_detalhar_dano_com_critico_e_escudo() -> void:
	var res := ResultadoDano.new()
	res.critico = true
	# (10 + 4 + 3) × 1,5 = 25,5; o escudo absorve 5.
	res.dano = 25.5
	var texto := LogCombate.detalhar_dano(_ctx(10.0, 4.0, 3.0, 5.0), res, 20.5, 1.5)
	assert_str(texto).is_equal("base 10,0 + elemento 4,0 + crítico 8,5 + condição 3,0 − escudo 5,0 = 20,5")


func test_detalhar_dano_confere_com_calcular_dano() -> void:
	var ctx := _ctx(12.0, 6.0, 0.0, 4.0)
	var res := Combate.calcular_dano(ctx, null)
	var texto := LogCombate.detalhar_dano(ctx, res, res.na_energia, ctx.ajustes.mult_critico)
	assert_bool(res.critico).is_false()
	assert_str(texto).is_equal("base 12,0 + elemento 6,0 + crítico 0,0 + condição 0,0 − escudo 4,0 = %s"
		% LogCombate.numero(res.na_energia))


func test_detalhar_dano_mostra_ajuste_do_minimo() -> void:
	var ctx := _ctx(0.0, 0.0, 0.0, 0.0)
	var res := Combate.calcular_dano(ctx, null)
	var texto := LogCombate.detalhar_dano(ctx, res, res.na_energia, ctx.ajustes.mult_critico)
	if ctx.ajustes.dano_minimo > 0.0:
		assert_str(texto).contains("+ passiva/mínimo")
	assert_str(texto).ends_with("= %s" % LogCombate.numero(res.na_energia))


func test_registrar_formata_tempo_quem_e_o_que() -> void:
	var log_combate := LogCombate.new()
	var recebidas: Array[String] = []
	log_combate.linha_adicionada.connect(func(l: String) -> void: recebidas.append(l))
	var linha := log_combate.registrar(12.34, "Você (Fumarel)", "usou a carta Brasa")
	assert_str(linha).is_equal("[  12.3 s] Você (Fumarel) — usou a carta Brasa")
	assert_int(log_combate.linhas.size()).is_equal(1)
	assert_array(recebidas).contains_exactly([linha])
	assert_str(log_combate.caminho_real).is_empty()
