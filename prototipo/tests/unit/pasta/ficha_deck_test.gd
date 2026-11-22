extends GdUnitTestSuite
## Textos da ficha de poder e do resumo do time da Tela da pasta: efeito em linha curta, dano com o bônus de
## elemento e as sinergias entre o time e o deck.

const DANO_BASE := 6.0
const BONUS := 4
const BONUS_SEGUNDO := 3
const VALOR_CONDICAO := 55
const DANO_EXTRA := 3.0


func _poder(elemento: String = "brasa") -> PoderDados:
	var p := PoderDados.new()
	p.nome = "Poder de teste"
	p.dano_base = DANO_BASE
	if elemento != "":
		p.bonus_elemento[elemento] = BONUS
	return p


func _condicao(tipo: String, efeito: String = "dano_extra") -> CondicaoDados:
	var c := CondicaoDados.new()
	c.tipo = tipo
	c.atributo = "agilidade"
	c.valor = VALOR_CONDICAO
	c.efeito = efeito
	c.efeito_valor = DANO_EXTRA
	return c


func _scan(especie: StringName) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = especie
	s.estado = &"normal"
	s.energia = 40
	s.data_scan = 1
	return s


func test_dano_total_soma_so_o_bonus_aceso() -> void:
	var p := _poder("brasa")
	assert_int(FichaDeck.dano_total(p, ["brasa"])).is_equal(int(DANO_BASE) + BONUS)
	assert_int(FichaDeck.dano_total(p, ["mare"])).is_equal(int(DANO_BASE))
	assert_int(FichaDeck.dano_total(p, [])).is_equal(int(DANO_BASE))


func test_efeito_curto_sem_efeito() -> void:
	assert_str(FichaDeck.texto_efeito_curto(_poder(), false)).is_equal("Sem efeito extra")
	assert_str(FichaDeck.texto_efeito(_poder(), false)).is_equal("Sem efeito extra.")


func test_efeito_curto_resume_a_condicao() -> void:
	var p := _poder()
	p.condicao = _condicao("falha")
	assert_str(FichaDeck.texto_efeito_curto(p, false)).is_equal("Agi do alvo < %d: +%d dano" % [VALOR_CONDICAO, int(DANO_EXTRA)])
	p.condicao = _condicao("teste")
	assert_str(FichaDeck.texto_efeito_curto(p, false)).is_equal("Agi %d ou mais: +%d dano" % [VALOR_CONDICAO, int(DANO_EXTRA)])
	p.condicao = _condicao("desafio")
	assert_str(FichaDeck.texto_efeito_curto(p, false)).is_equal("Agi acima do alvo: +%d dano" % int(DANO_EXTRA))
	# O texto completo continua sendo o da condição.
	assert_str(FichaDeck.texto_efeito(p, false)).is_equal(p.condicao.descrever())


func test_efeito_curto_esconde_condicao_de_cantico_no_mvp() -> void:
	var p := _poder()
	p.condicao = _condicao("teste", "roubar_carga")
	assert_str(FichaDeck.texto_efeito_curto(p, false)).is_equal("Sem efeito extra")
	assert_str(FichaDeck.texto_efeito_curto(p, true)).is_not_equal("Sem efeito extra")


func test_efeito_curto_corta_os_secundarios_no_limite() -> void:
	var p := _poder()
	p.condicao = _condicao("falha")
	p.empurrao = 4.0
	p.teleguiado = 60.0
	var inteiro := FichaDeck.texto_efeito_curto(p, false)
	assert_str(inteiro).contains("Empurra")
	assert_str(inteiro).contains("Persegue")
	var limite := inteiro.length() - 1
	var curto := FichaDeck.texto_efeito_curto(p, false, limite)
	assert_int(curto.length()).is_less_equal(limite)
	assert_str(curto).contains("Agi do alvo")
	assert_str(curto).not_contains("Persegue")
	# O texto completo não perde nada.
	assert_str(FichaDeck.texto_efeito(p, false)).contains("Persegue o alvo.")
	assert_str(FichaDeck.texto_efeito(p, false)).contains("Empurra o alvo.")


func test_bonus_na_ficha_sem_aperto_mostra_todos() -> void:
	var p := _poder("brasa")
	p.bonus_elemento["mare"] = BONUS_SEGUNDO
	var itens := FichaDeck.bonus_na_ficha(p, ["brasa"], 0)
	assert_int(itens.size()).is_equal(2)
	assert_bool(itens[0]["aceso"]).is_true()
	assert_bool(itens[1]["aceso"]).is_false()
	assert_int(itens[1]["valor"]).is_equal(BONUS_SEGUNDO)


func test_bonus_na_ficha_apertada_mostra_so_o_que_o_time_acende() -> void:
	var p := _poder("brasa")
	p.bonus_elemento["mare"] = BONUS_SEGUNDO
	var itens := FichaDeck.bonus_na_ficha(p, ["mare"], 1)
	assert_int(itens.size()).is_equal(1)
	assert_array(itens[0]["elementos"]).is_equal(["mare"])
	assert_int(itens[0]["valor"]).is_equal(BONUS_SEGUNDO)
	assert_bool(itens[0]["aceso"]).is_true()
	# Nenhum aceso: fica só o primeiro, apagado (o detalhe mostra os dois).
	var apagados := FichaDeck.bonus_na_ficha(p, ["pedra"], 1)
	assert_int(apagados.size()).is_equal(1)
	assert_array(apagados[0]["elementos"]).is_equal(["brasa"])
	assert_bool(apagados[0]["aceso"]).is_false()


func test_bonus_na_ficha_com_dois_acesos_soma_num_item() -> void:
	var p := _poder("brasa")
	p.bonus_elemento["mare"] = BONUS_SEGUNDO
	var itens := FichaDeck.bonus_na_ficha(p, ["brasa", "mare"], 2)
	assert_int(itens.size()).is_equal(1)
	assert_array(itens[0]["elementos"]).is_equal(["brasa", "mare"])
	assert_int(itens[0]["valor"]).is_equal(BONUS + BONUS_SEGUNDO)
	assert_bool(itens[0]["aceso"]).is_true()


func test_resumo_conta_bonus_acesos_e_apagados() -> void:
	var cat := Dados.para_pasta()
	var especie: MonstroDados = Dados.catalogo.monstros[0]
	var col := Colecao.new()
	Pasta.aplicar_kit_inicial(col, cat)
	col.scans.append(_scan(StringName(especie.id)))
	for id in Dados.poderes:
		if not col.poderes_registrados.has(StringName(id)):
			col.poderes_registrados.append(StringName(id))
	var est := EstadoTelaPasta.new(col, cat)
	est.limpar()
	for p: PoderDados in est.poderes_disponiveis():
		est.alternar_poder(StringName(p.id))
	var elementos := est.elementos_time()
	var acesos_esperados := 0
	var apagados_esperados := 0
	for p: PoderDados in est.poderes_no_deck():
		if p.bonus_elemento.is_empty():
			continue
		var aceso := false
		for el: String in p.bonus_elemento:
			if elementos.has(el):
				aceso = true
				acesos_esperados += 1
		if not aceso:
			apagados_esperados += 1
	var acesos := 0
	var soma := ResumoTime.bonus_acesos(est)
	for el: String in soma:
		assert_bool(elementos.has(el)).is_true()
		acesos += int(soma[el]["poderes"])
	assert_int(acesos).is_equal(acesos_esperados)
	assert_int(ResumoTime.poderes_apagados(est).size()).is_equal(apagados_esperados)
	assert_int(ResumoTime.linhas(est).size()).is_greater(2)


func test_resumo_sem_monstro_pede_o_scan() -> void:
	var cat := Dados.para_pasta()
	var col := Colecao.new()
	Pasta.aplicar_kit_inicial(col, cat)
	var linhas := ResumoTime.linhas(EstadoTelaPasta.new(col, cat))
	assert_int(linhas.size()).is_equal(1)
	assert_str(linhas[0]).contains("Escaneie uma criatura")
