extends GdUnitTestSuite
## Cartas exclusivas de espécie (poderes-assinatura.md, regra 11a): entram no deck só da própria espécie e são ganhas
## num scan repetido de quem já tem as assinaturas.

const M := ResultadoValidacao.Motivo
const EXCLUSIVA := &"pedra_de_carapaca"

var _cat: CatalogoPasta


func before_test() -> void:
	_cat = Dados.para_pasta()


func _scan(especie: StringName) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = especie
	s.agilidade = 50
	s.data_scan = 1000
	return s


## Coleção com o scan e todos os poderes do catálogo registrados.
func _colecao(scan: ScanDados) -> Colecao:
	var c := Colecao.new()
	c.scans.append(scan)
	for id in _cat.poderes:
		c.poderes_registrados.append(StringName(id))
	return c


## Deck válido de três cartas da Rede, mais `extra`.
func _deck(extra: StringName) -> Array[StringName]:
	var ids: Array[StringName] = []
	for p in _cat.poderes.values():
		if p.origem == &"rede" and p.custo <= 2 and ids.size() < 3:
			ids.append(StringName(p.id))
	ids.append(extra)
	return ids


func _validar(especie: StringName, ids: Array[StringName]) -> ResultadoValidacao:
	var scan := _scan(especie)
	var m := Montagem.new()
	m.scan = scan.duplicate_deep()
	m.poderes = ids
	return Pasta.validar(m, _colecao(scan), _cat)


func test_exclusiva_no_deck_da_propria_especie_e_valida() -> void:
	# Arrange / Act
	var r := _validar(&"dunamonte", _deck(EXCLUSIVA))
	# Assert
	assert_array(r.motivos).not_contains([M.EXCLUSIVA_DE_OUTRA, M.ASSINATURA_PROPRIA])


func test_exclusiva_no_deck_de_outra_especie_e_recusada() -> void:
	var r := _validar(&"fumarel", _deck(EXCLUSIVA))
	assert_array(r.motivos).contains([M.EXCLUSIVA_DE_OUTRA])


func test_sugerir_so_usa_a_exclusiva_na_propria_especie() -> void:
	var dona := Pasta.sugerir(_colecao(_scan(&"dunamonte")), &"dunamonte", ["pedra"] as Array[String], _cat)
	var outra := Pasta.sugerir(_colecao(_scan(&"talhuno")), &"talhuno", ["pedra"] as Array[String], _cat)
	for p in outra:
		# O Talhuno também tem exclusivas: no deck dele só podem entrar as dele, nunca as do Dunamonte.
		var alheia: bool = p.exclusiva and p.origem != &"talhuno"
		assert_bool(alheia).override_failure_message("%s no deck do talhuno" % p.id).is_false()
	assert_bool(Pasta.cabe_no_deck(Dados.poder(EXCLUSIVA), &"dunamonte")).is_true()
	assert_bool(Pasta.cabe_no_deck(Dados.poder(EXCLUSIVA), &"talhuno")).is_false()
	assert_int(dona.size()).is_greater(0)


func test_primeiro_scan_nao_rende_exclusiva() -> void:
	# Arrange: nenhuma assinatura do Dunamonte registrada ainda
	var registrados: Array[StringName] = []
	# Act
	var ganho := RegrasScan.exclusiva_a_ganhar(Dados.monstro(&"dunamonte"), registrados)
	# Assert
	assert_str(String(ganho)).is_empty()


func test_scan_repetido_rende_uma_exclusiva_por_vez_ate_acabar() -> void:
	var especie := Dados.monstro(&"dunamonte")
	var registrados: Array[StringName] = []
	for p in especie.poderes_assinatura:
		registrados.append(StringName(p.id))
	var primeira := RegrasScan.exclusiva_a_ganhar(especie, registrados)
	assert_str(String(primeira)).is_equal(String(especie.cartas_exclusivas[0].id))
	registrados.append(primeira)
	var segunda := RegrasScan.exclusiva_a_ganhar(especie, registrados)
	assert_str(String(segunda)).is_equal(String(especie.cartas_exclusivas[1].id))
	registrados.append(segunda)
	assert_str(String(RegrasScan.exclusiva_a_ganhar(especie, registrados))).is_empty()
