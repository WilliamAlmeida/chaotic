extends GdUnitTestSuite
## Fórmula de dano e empurrão (design/gdd/combate-na-rede.md AC 6, 7, 9, 13, 14, 15; R2).
## Story luta-com-carta/001. Carta de Maré: dano 8, bônus 6, Local +3 -> elemental 9.


func _ctx_mare(f_clima: float = 1.0) -> ContextoDano:
	var c := ContextoDano.new()
	c.ajustes = AjustesCombate.new()
	c.dano_base = 8.0
	c.elemental = 9.0
	c.f_clima = f_clima
	return c


func test_ac6_dezessete_sem_escudo() -> void:
	var r: ResultadoDano = Combate.calcular_dano(_ctx_mare(), null)
	assert_bool(r.critico).is_false()
	assert_float(r.na_energia).is_equal_approx(17.0, 0.0001)


func test_ac7_critico_com_escudo_10() -> void:
	var c := _ctx_mare()
	c.chance_critico = 1.0
	c.escudo = 10.0
	var r: ResultadoDano = Combate.calcular_dano(c, Sorteio.gerador(1, &"combate"))
	assert_bool(r.critico).is_true()
	assert_float(r.dano).is_equal_approx(25.5, 0.0001)
	assert_float(r.absorvido).is_equal_approx(10.0, 0.0001)
	assert_float(r.na_energia).is_equal_approx(15.5, 0.0001)


func test_ac14_f_clima_chuva() -> void:
	var r: ResultadoDano = Combate.calcular_dano(_ctx_mare(1.25), null)
	assert_float(r.na_energia).is_equal_approx(19.25, 0.0001)


func test_ac13_minimo_antes_do_escudo() -> void:
	var c := ContextoDano.new()
	c.ajustes = AjustesCombate.new()
	c.dano_base = 0.4
	c.escudo = 40.0
	var r: ResultadoDano = Combate.calcular_dano(c, null)
	assert_float(r.dano).is_equal_approx(1.0, 0.0001)
	assert_float(r.absorvido).is_equal_approx(1.0, 0.0001)
	assert_float(r.na_energia).is_equal_approx(0.0, 0.0001)


func test_minimo_vale_depois_da_passiva_recebida() -> void:
	var c := _ctx_mare()
	c.passiva_recebido = func(x: float) -> float: return x * 0.0
	var r: ResultadoDano = Combate.calcular_dano(c, null)
	assert_float(r.na_energia).is_equal_approx(1.0, 0.0001)


func test_critico_e_deterministico_com_a_mesma_semente() -> void:
	var c := _ctx_mare()
	c.chance_critico = 0.5
	var g1: RandomNumberGenerator = Sorteio.gerador(42, &"combate")
	var g2: RandomNumberGenerator = Sorteio.gerador(42, &"combate")
	var s1: Array[bool] = []
	var s2: Array[bool] = []
	for i: int in 20:
		s1.append(Combate.calcular_dano(c, g1).critico)
		s2.append(Combate.calcular_dano(c, g2).critico)
	assert_array(s1).is_equal(s2)


func test_ac9_empurrar_6_contra_forca_40() -> void:
	var v: float = Combate.impulso_empurrao(6.0, 40.0, 1.0, AjustesCombate.new())
	assert_float(v).is_equal_approx(16.8, 0.1)


func test_ac15_desempate_por_tempo() -> void:
	var g: RandomNumberGenerator = Sorteio.gerador(1, &"desempate")
	# 1) Fração de Energia.
	assert_bool(Combate.vence_a_por_tempo(0.40, 0.35, 0.0, 99.0, 0.0, 99.0, g)).is_true()
	# 2) Dano no round.
	assert_bool(Combate.vence_a_por_tempo(0.40, 0.40, 30.0, 20.0, 0.0, 99.0, g)).is_true()
	assert_bool(Combate.vence_a_por_tempo(0.40, 0.40, 20.0, 30.0, 99.0, 0.0, g)).is_false()
	# 3) Dano na luta.
	assert_bool(Combate.vence_a_por_tempo(0.40, 0.40, 20.0, 20.0, 50.0, 60.0, g)).is_false()
	# 4) Sorteio com a mesma semente: sempre o mesmo vencedor.
	var x: bool = Combate.vence_a_por_tempo(0.4, 0.4, 1.0, 1.0, 2.0, 2.0, Sorteio.gerador(77, &"desempate"))
	for i: int in 5:
		assert_bool(Combate.vence_a_por_tempo(0.4, 0.4, 1.0, 1.0, 2.0, 2.0, Sorteio.gerador(77, &"desempate"))).is_equal(x)


func test_elemental_so_conta_elementos_do_atacante() -> void:
	var p := PoderDados.new()
	p.bonus_elemento = {"mare": 6, "fogo": 4}
	var local := LocalDados.new()
	local.modificadores = {"mare": 3}
	var els: Array[String] = ["mare"]
	assert_float(Combate.elemental(p, els, local)).is_equal_approx(9.0, 0.0001)
