extends GdUnitTestSuite
## Pasta: kit inicial, validar e sugerir (pasta.md AC 1-5, 7, 10, 11; dados-de-cartas AC 3).

const M := ResultadoValidacao.Motivo

var _cat: CatalogoPasta


func before_test() -> void:
	_cat = Dados.para_pasta()


func _scan(especie: StringName = &"fumarel") -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = especie
	s.agilidade = 50
	s.data_scan = 1000
	return s


## Coleção com um scan e todos os poderes do catálogo registrados.
func _colecao_cheia(scan: ScanDados) -> Colecao:
	var c := Colecao.new()
	c.scans.append(scan)
	for id in _cat.poderes:
		c.poderes_registrados.append(StringName(id))
	return c


func _montagem(scan: ScanDados, ids: Array[StringName]) -> Montagem:
	var m := Montagem.new()
	m.scan = scan.duplicate_deep() if scan != null else null
	m.poderes = ids
	return m


## Poderes da Rede ordenados por custo (os mais baratos), para montar decks de teste.
func _rede() -> Array[StringName]:
	var lista: Array[PoderDados] = []
	for p in _cat.poderes.values():
		if p.origem == &"rede":
			lista.append(p)
	lista.sort_custom(func(a: PoderDados, b: PoderDados) -> bool: return a.id < b.id if a.custo == b.custo else a.custo < b.custo)
	var ids: Array[StringName] = []
	for p in lista:
		ids.append(StringName(p.id))
	return ids


func test_kit_inicial_tem_3_poderes_2_equipamentos_central_e_nenhum_monstro() -> void:
	var c := Colecao.new()
	Pasta.aplicar_kit_inicial(c, _cat)
	assert_int(c.poderes_registrados.size()).is_equal(3)
	assert_int(c.equipamentos.size()).is_equal(2)
	assert_array(c.scans).is_empty()
	assert_array(c.locais).contains([&"central_da_rede"])
	for id in c.poderes_registrados:
		assert_str(String(_cat.poderes[String(id)].origem)).is_equal("rede")


func test_deck_valido_devolve_ok() -> void:
	var s := _scan()
	var m := _montagem(s, _rede().slice(0, 4))
	var r := Pasta.validar(m, _colecao_cheia(s), _cat)
	assert_bool(r.ok()).is_true()
	assert_bool(r.pode_lutar()).is_true()


func test_deck_de_2_cartas_e_curto() -> void:
	var s := _scan()
	var r := Pasta.validar(_montagem(s, _rede().slice(0, 2)), _colecao_cheia(s), _cat)
	assert_bool(r.tem(M.DECK_CURTO)).is_true()
	assert_bool(r.pode_lutar()).is_false()
	assert_bool(r.pode_abrir_pre_luta()).is_true()


func test_deck_de_9_cartas_e_longo() -> void:
	var s := _scan()
	var ids := _rede().slice(0, 9)
	assert_int(ids.size()).is_equal(9)
	var r := Pasta.validar(_montagem(s, ids), _colecao_cheia(s), _cat)
	assert_bool(r.tem(M.DECK_LONGO)).is_true()


func test_deck_de_21_pontos_estoura_orcamento() -> void:
	var s := _scan()
	var ids: Array[StringName] = []
	var custo := 0
	var todos: Array[PoderDados] = []
	for p in _cat.poderes.values():
		if p.origem == &"rede":
			todos.append(p)
	todos.sort_custom(func(a: PoderDados, b: PoderDados) -> bool: return a.custo > b.custo)
	for p in todos:
		if ids.size() < _cat.ajustes.deck_max and custo <= _cat.ajustes.orcamento_deck:
			ids.append(StringName(p.id))
			custo += p.custo
	assert_int(custo).is_greater(_cat.ajustes.orcamento_deck)
	var r := Pasta.validar(_montagem(s, ids), _colecao_cheia(s), _cat)
	assert_bool(r.tem(M.ORCAMENTO)).is_true()


func test_assinatura_da_propria_especie_e_recusada() -> void:
	var s := _scan(&"fumarel")
	var ids := _rede().slice(0, 3)
	ids.append(&"garra_cinzenta")
	var r := Pasta.validar(_montagem(s, ids), _colecao_cheia(s), _cat)
	assert_bool(r.tem(M.ASSINATURA_PROPRIA)).is_true()


func test_carta_repetida_e_poder_nao_registrado_sao_motivos() -> void:
	var s := _scan()
	var rede := _rede()
	var c := _colecao_cheia(s)
	var r := Pasta.validar(_montagem(s, [rede[0], rede[0], rede[1]]), c, _cat)
	assert_bool(r.tem(M.CARTA_REPETIDA)).is_true()
	c.poderes_registrados.erase(rede[2])
	r = Pasta.validar(_montagem(s, [rede[0], rede[1], rede[2]]), c, _cat)
	assert_bool(r.tem(M.PODER_NAO_REGISTRADO)).is_true()


func test_montagem_cuja_carta_foi_descartada_e_incompleta_e_nao_sem_monstro() -> void:
	var s := _scan()
	var outra := _scan(&"cindravil")
	var c := _colecao_cheia(outra)
	var r := Pasta.validar(_montagem(s, _rede().slice(0, 3)), c, _cat)
	assert_bool(r.tem(M.INCOMPLETA)).is_true()
	assert_bool(r.tem(M.SEM_MONSTRO)).is_false()
	assert_str(r.textos()[0]).is_equal("A Formação perdeu a criatura: escolha outra")
	assert_bool(r.pode_abrir_pre_luta()).is_true()
	assert_bool(r.pode_lutar()).is_false()


func test_sem_nenhuma_carta_de_monstro_nao_abre_pre_luta() -> void:
	var c := Colecao.new()
	Pasta.aplicar_kit_inicial(c, _cat)
	var r := Pasta.validar(Montagem.new(), c, _cat)
	assert_bool(r.tem(M.SEM_MONSTRO)).is_true()
	assert_bool(r.tem(M.INCOMPLETA)).is_false()
	assert_bool(r.pode_abrir_pre_luta()).is_false()
	assert_str(r.textos()[0]).is_equal("Escaneie uma criatura primeiro")


func test_duas_cartas_da_mesma_especie_so_uma_pode_ser_escolhida() -> void:
	var a := _scan(&"fumarel")
	var b := _scan(&"fumarel")
	b.data_scan = 2000
	var escolhidas: Array[ScanDados] = [a]
	assert_bool(Pasta.pode_escolher(escolhidas, b)).is_false()
	assert_bool(Pasta.pode_escolher(escolhidas, _scan(&"cindravil"))).is_true()


func test_sugerir_so_com_poderes_da_rede_devolve_os_3() -> void:
	var c := Colecao.new()
	Pasta.aplicar_kit_inicial(c, _cat)
	var fumarel: MonstroDados = _cat.monstros["fumarel"]
	var deck := Pasta.sugerir(c, &"fumarel", fumarel.elementos, _cat)
	assert_int(deck.size()).is_equal(3)
	for p in deck:
		assert_bool(c.poderes_registrados.has(StringName(p.id))).is_true()


func test_sugerir_com_tudo_respeita_limites_sem_copia_e_sem_assinatura() -> void:
	var s := _scan()
	var c := _colecao_cheia(s)
	var fumarel: MonstroDados = _cat.monstros["fumarel"]
	var deck := Pasta.sugerir(c, &"fumarel", fumarel.elementos, _cat)
	var custo := 0
	var vistos: Dictionary = {}
	for p in deck:
		custo += p.custo
		assert_bool(vistos.has(p.id)).is_false()
		vistos[p.id] = true
		assert_str(String(p.origem)).is_not_equal("fumarel")
	assert_int(deck.size()).is_between(_cat.ajustes.deck_min, _cat.ajustes.deck_max)
	assert_int(custo).is_less_equal(_cat.ajustes.orcamento_deck)
	# O deck sugerido passa na validação.
	var ids: Array[StringName] = []
	for p in deck:
		ids.append(StringName(p.id))
	assert_bool(Pasta.validar(_montagem(s, ids), c, _cat).ok()).is_true()


func test_dados_deck_sugerido_delega_e_valida() -> void:
	var fumarel: MonstroDados = _cat.monstros["fumarel"]
	var deck := Dados.deck_sugerido(fumarel)
	assert_int(deck.size()).is_between(_cat.ajustes.deck_min, _cat.ajustes.deck_max)
