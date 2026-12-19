extends GdUnitTestSuite
## Carta da mão na luta (CartaMao + LeituraCarta): o dano mostrado soma o bônus de elemento só quando o monstro
## tem o elemento, o chip da condição acende e apaga junto com CondicaoDados.avaliar, os estados da carta batem
## com a mão (pronta, bloqueada, recarregando) e a carta que volta a cada espaço é a que a mão compra de fato.

const DANO_BASE := 6.0
const BONUS := 4
const MOD_LOCAL := 3
const MARGEM := 10
const FORCA_ALTA := 70.0
const FORCA_BAIXA := 50.0
const RECARGA_CURTA := 1.0
const RECARGA_LONGA := 3.0
const PASSO := 1.0 / 60.0


func _poder(nome: String, elemento: String = "brasa") -> PoderDados:
	var p := PoderDados.new()
	p.nome = nome
	p.dano_base = DANO_BASE
	if elemento != "":
		p.bonus_elemento[elemento] = BONUS
	return p


func _lutador(forca: float, elementos: Array[String] = []) -> Lutador:
	var l: Lutador = auto_free(Lutador.new())
	l.atributos = {"agilidade": 50.0, "forca": forca, "mente": 50.0, "animo": 50.0}
	l.elementos = elementos
	return l


func _desafio_forca() -> CondicaoDados:
	var c := CondicaoDados.new()
	c.tipo = "desafio"
	c.atributo = "forca"
	c.margem = MARGEM
	c.efeito = "empurrar"
	return c


func _carta(p: PoderDados, dono: Lutador, alvo: Lutador) -> CartaMao:
	var carta: CartaMao = auto_free((load("res://cenas/ui/cartas/carta_mao.tscn") as PackedScene).instantiate())
	carta.dono = dono
	carta.alvo = alvo
	carta.atualizar(p, LeituraCarta.Estado.PRONTA)
	return carta


func test_dano_soma_o_bonus_so_com_o_elemento() -> void:
	var p := _poder("Brasa")
	var alvo := _lutador(FORCA_BAIXA)
	assert_int(_carta(p, _lutador(FORCA_BAIXA, ["brasa"]), alvo).dano_mostrado()).is_equal(int(DANO_BASE) + BONUS)
	assert_int(_carta(p, _lutador(FORCA_BAIXA, ["mare"]), alvo).dano_mostrado()).is_equal(int(DANO_BASE))
	assert_int(_carta(p, _lutador(FORCA_BAIXA), alvo).dano_mostrado()).is_equal(int(DANO_BASE))


func test_dano_soma_o_modificador_do_local_do_elemento() -> void:
	var p := _poder("Brasa")
	var loc := LocalDados.new()
	loc.modificadores["brasa"] = MOD_LOCAL
	var dono := _lutador(FORCA_BAIXA, ["brasa"])
	dono.local = loc
	assert_int(_carta(p, dono, _lutador(FORCA_BAIXA)).dano_mostrado()).is_equal(int(DANO_BASE) + BONUS + MOD_LOCAL)
	# Sem o elemento, o Local também não soma.
	var sem := _lutador(FORCA_BAIXA)
	sem.local = loc
	assert_int(LeituraCarta.dano_total(p, sem.elementos, loc)).is_equal(int(DANO_BASE))


func test_chip_da_condicao_acende_conforme_avaliar() -> void:
	var p := _poder("Arremesso")
	p.condicao = _desafio_forca()
	var dono := _lutador(FORCA_ALTA)
	var alvo := _lutador(FORCA_BAIXA)
	var carta := _carta(p, dono, alvo)
	var chip: Dictionary = carta.chips_mostrados()[0]
	assert_str(String(chip["tipo"])).is_equal(String(LeituraCarta.CHIP_CONDICAO))
	assert_bool(p.condicao.avaliar(dono, alvo)).is_true()
	assert_bool(chip["aceso"]).is_true()
	# O alvo fica forte: a condição deixa de valer e o chip apaga.
	alvo.atributos["forca"] = FORCA_ALTA
	chip = carta.chips_mostrados()[0]
	assert_bool(p.condicao.avaliar(dono, alvo)).is_false()
	assert_bool(chip["aceso"]).is_false()


func test_chip_da_condicao_segue_teste_e_falha() -> void:
	var dono := _lutador(FORCA_ALTA)
	var alvo := _lutador(FORCA_BAIXA)
	for tipo in ["teste", "falha"]:
		var c := CondicaoDados.new()
		c.tipo = tipo
		c.atributo = "forca"
		c.efeito = "dano_extra"
		c.efeito_valor = 3.0
		for valor in [40, 60, 80]:
			c.valor = valor
			var p := _poder("Teste")
			p.condicao = c
			var chip: Dictionary = LeituraCarta.chips(p, dono, alvo, false)[0]
			assert_bool(chip["aceso"]).is_equal(c.avaliar(dono, alvo))
			assert_str(str(chip["texto"])).is_equal("+3 dano")


func test_condicao_do_cantico_some_com_o_cantico_desligado() -> void:
	var p := _poder("Roubo")
	var c := CondicaoDados.new()
	c.efeito = "roubar_carga"
	p.condicao = c
	var chips := LeituraCarta.chips(p, _lutador(FORCA_ALTA), _lutador(FORCA_BAIXA), false)
	assert_str(String(chips[0]["tipo"])).is_not_equal(String(LeituraCarta.CHIP_CONDICAO))


func test_chips_de_efeito_do_golpe() -> void:
	var p := _poder("Perseguidor")
	p.teleguiado = 90.0
	p.empurrao = 4.0
	p.atordoamento = 0.8
	var textos: Array[String] = []
	for chip in LeituraCarta.chips(p, null, null, false):
		textos.append(str(chip["texto"]))
	assert_array(textos).contains_exactly(["Persegue", "Empurra", "Atordoa"])
	# Sem efeito nenhum: um chip neutro com o arquétipo.
	var simples := _poder("Simples")
	assert_str(String(LeituraCarta.chips(simples, null, null, false)[0]["tipo"])).is_equal(String(LeituraCarta.CHIP_TIPO))


func test_estados_batem_com_a_mao() -> void:
	var mao: MaoCartas = auto_free(MaoCartas.new())
	mao.slots = [_poder("A"), null, _poder("C")]
	mao.recarga = [0.0, RECARGA_LONGA, 0.0]
	mao.recarga_total = [1.0, RECARGA_LONGA, 1.0]
	assert_int(LeituraCarta.estado_espaco(mao, 0, false)).is_equal(LeituraCarta.Estado.PRONTA)
	assert_int(LeituraCarta.estado_espaco(mao, 0, true)).is_equal(LeituraCarta.Estado.BLOQUEADA)
	assert_int(LeituraCarta.estado_espaco(mao, 1, false)).is_equal(LeituraCarta.Estado.RECARREGANDO)
	assert_int(LeituraCarta.estado_espaco(mao, 1, true)).is_equal(LeituraCarta.Estado.RECARREGANDO)
	assert_float(LeituraCarta.restante(mao, 1)).is_equal(RECARGA_LONGA)
	assert_float(LeituraCarta.restante(mao, 0)).is_equal(0.0)
	var carta := _carta(mao.slots[0], null, null)
	carta.atualizar(null, LeituraCarta.estado_espaco(mao, 1, false), LeituraCarta.restante(mao, 1), mao.progresso_recarga(1))
	assert_int(carta.estado).is_equal(LeituraCarta.Estado.RECARREGANDO)
	assert_float(carta.restante).is_equal(RECARGA_LONGA)


func test_carta_que_volta_e_a_que_a_mao_compra() -> void:
	var mao: MaoCartas = auto_free(MaoCartas.new())
	var a := _poder("A")
	var b := _poder("B")
	var c := _poder("C")
	var x := _poder("X")
	mao.compra = [a, b, c]
	mao.slots = [null, x, null]
	mao.recarga = [RECARGA_LONGA, 0.0, RECARGA_CURTA]
	mao.recarga_total = [RECARGA_LONGA, 1.0, RECARGA_CURTA]
	var voltam := LeituraCarta.cartas_que_voltam(mao)
	# O espaço 2 termina antes e compra o topo (C); o espaço 0 compra o seguinte (B).
	assert_object(voltam[2]).is_same(c)
	assert_object(voltam[0]).is_same(b)
	assert_object(voltam[1]).is_null()
	# Quadro a quadro, como na luta.
	for i in int((RECARGA_LONGA + 0.1) / PASSO):
		mao.processar(PASSO)
	assert_object(mao.slots[2]).is_same(c)
	assert_object(mao.slots[0]).is_same(b)


func test_carta_que_volta_e_desconhecida_com_o_monte_vazio() -> void:
	var mao: MaoCartas = auto_free(MaoCartas.new())
	mao.compra = []
	mao.descarte = [_poder("D"), _poder("E")]
	mao.slots = [null, _poder("X"), _poder("Y")]
	mao.recarga = [RECARGA_CURTA, 0.0, 0.0]
	assert_object(LeituraCarta.cartas_que_voltam(mao)[0]).is_null()


func test_nome_longo_quebra_em_duas_linhas_sem_reduzir_a_fonte() -> void:
	var f := Tema.fonte("texto_negrito")
	var largura := CartaMao.BASE.x - 16.0
	var linhas := CartaMao.linhas_do_nome("Investida da Fornalha", f, largura)
	assert_int(linhas.size()).is_equal(2)
	for l: String in linhas:
		assert_float(f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, CartaMao.FONTE_NOME).x).is_less_equal(largura)
	assert_int(CartaMao.FONTE_NOME).is_greater_equal(18)


func test_nome_curto_fica_numa_linha() -> void:
	var linhas := CartaMao.linhas_do_nome("Brasa", Tema.fonte("texto_negrito"), CartaMao.BASE.x - 16.0)
	assert_int(linhas.size()).is_equal(1)
