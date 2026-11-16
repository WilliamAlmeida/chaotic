extends GdUnitTestSuite
## Mão e monte reiniciam a cada round (e no round refeito) com o gerador &"mao_x"
## (combate-na-rede.md R1 e AC 2, TR-mao-002). Story luta-com-carta/001.


func _deck() -> Array[PoderDados]:
	var d: Array[PoderDados] = []
	for i: int in 6:
		var p := PoderDados.new()
		p.nome = "carta_%d" % i
		p.custo = 1 + i % 3
		d.append(p)
	return d


func _mao(semente: int) -> MaoCartas:
	var m: MaoCartas = auto_free(MaoCartas.new())
	m.rng = Sorteio.gerador(semente, &"mao_a")
	m.ajustes = AjustesCombate.new()
	return m


func _nomes(m: MaoCartas) -> Array[String]:
	var r: Array[String] = []
	for s: PoderDados in m.slots:
		r.append(s.nome if s else "-")
	for c: PoderDados in m.compra:
		r.append(c.nome)
	return r


func test_mesma_semente_mesma_mao() -> void:
	var a := _mao(5)
	var b := _mao(5)
	a.iniciar(_deck(), 0.0)
	var deck_b := _deck()
	b.iniciar(deck_b, 0.0)
	assert_array(_nomes(a)).is_equal(_nomes(b))


func test_reiniciar_junta_tudo_e_repoe_a_mao() -> void:
	var m := _mao(9)
	m.iniciar(_deck(), 0.0)
	m.usar(0, 1.0)
	m.usar(1, 1.0)
	assert_int(m.descarte.size()).is_equal(2)
	m.reiniciar(0.0)
	assert_int(m.descarte.size()).is_equal(0)
	for i: int in MaoCartas.TAMANHO:
		assert_bool(m.pode_usar(i)).is_true()
	assert_int(m.compra.size() + MaoCartas.TAMANHO).is_equal(6)


func test_reiniciar_com_atraso_deixa_a_mao_recarregando() -> void:
	var m := _mao(3)
	m.iniciar(_deck(), 0.0)
	m.reiniciar(2.5)
	for i: int in MaoCartas.TAMANHO:
		assert_bool(m.pode_usar(i)).is_false()
	assert_int(m.compra.size()).is_equal(6)


func test_recarga_da_carta_usa_os_ajustes() -> void:
	var m := _mao(1)
	var d: Array[PoderDados] = _deck()
	m.iniciar(d, 0.0)
	var custo: int = m.slots[0].custo
	m.usar(0, 0.5)
	assert_float(m.recarga_total[0]).is_equal_approx((2.8 + custo * 1.1) * 0.5, 0.0001)
