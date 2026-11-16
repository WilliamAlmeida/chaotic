extends GdUnitTestSuite
## Determinismo do Sorteio (ADR-0005; combate-na-rede AC 5 e 15).

const HASH_ESPERADO: int = 514431904 # "42:combate".hash(), fixado na 1a execucao (4.7.2)


func _sequencia(rng: RandomNumberGenerator, n: int) -> Array[int]:
	var r: Array[int] = []
	for i: int in n:
		r.append(rng.randi())
	return r


func test_mesma_semente_e_dominio_dao_mesma_sequencia() -> void:
	var a: Array[int] = _sequencia(Sorteio.gerador(42, &"combate"), 20)
	var b: Array[int] = _sequencia(Sorteio.gerador(42, &"combate"), 20)
	assert_array(a).is_equal(b)


func test_dominios_diferentes_dao_sequencias_diferentes() -> void:
	var a: Array[int] = _sequencia(Sorteio.gerador(42, &"combate"), 20)
	var b: Array[int] = _sequencia(Sorteio.gerador(42, &"mao_a"), 20)
	assert_array(a).is_not_equal(b)


func test_sementes_diferentes_dao_sequencias_diferentes() -> void:
	var a: Array[int] = _sequencia(Sorteio.gerador(1, &"arena"), 20)
	var b: Array[int] = _sequencia(Sorteio.gerador(2, &"arena"), 20)
	assert_array(a).is_not_equal(b)


func test_embaralhar_e_deterministico_e_preserva_elementos() -> void:
	var a: Array = range(10)
	var b: Array = range(10)
	Sorteio.embaralhar(a, Sorteio.gerador(7, &"mao_a"))
	Sorteio.embaralhar(b, Sorteio.gerador(7, &"mao_a"))
	assert_array(a).is_equal(b)
	var ordenada: Array = a.duplicate()
	ordenada.sort()
	assert_array(ordenada).is_equal(range(10))


func test_escolher_e_deterministico() -> void:
	var lista: Array = ["a", "b", "c", "d", "e"]
	var x: Variant = Sorteio.escolher(lista, Sorteio.gerador(9, &"regiao:1"))
	var y: Variant = Sorteio.escolher(lista, Sorteio.gerador(9, &"regiao:1"))
	assert_that(x).is_equal(y)
	assert_that(Sorteio.escolher([], Sorteio.gerador(9, &"x"))).is_null()


func test_chance_e_deterministica_e_respeita_extremos() -> void:
	var r1: Array[bool] = []
	var r2: Array[bool] = []
	var g1: RandomNumberGenerator = Sorteio.gerador(5, &"clima")
	var g2: RandomNumberGenerator = Sorteio.gerador(5, &"clima")
	for i: int in 30:
		r1.append(Sorteio.chance(0.5, g1))
		r2.append(Sorteio.chance(0.5, g2))
	assert_array(r1).is_equal(r2)
	assert_bool(Sorteio.chance(0.0, g1)).is_false()
	assert_bool(Sorteio.chance(1.0, g1)).is_true()


func test_string_hash_estavel_entre_execucoes() -> void:
	# Valor fixado: se mudar entre execucoes ou versoes, este teste falha.
	assert_int(("42:combate").hash()).is_equal(HASH_ESPERADO)
	assert_int(Sorteio.gerador(42, &"combate").seed).is_equal(HASH_ESPERADO)
