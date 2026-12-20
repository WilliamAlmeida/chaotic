extends GdUnitTestSuite
## Começo da luta (H7): antes de a mão ser preenchida (Lutador.iniciar_round), os três espaços estão vazios, sem
## recarga e sem monte. A carta não pode mostrar o relógio de recarga ("0,0") nem o nome provisório: fica VAZIA.
## Carta pronta também não mostra relógio.

const RECARGA_INICIAL := 2.5


func _poder(nome: String) -> PoderDados:
	var p := PoderDados.new()
	p.nome = nome
	p.dano_base = 6.0
	return p


func _deck() -> Array[PoderDados]:
	var d: Array[PoderDados] = []
	for n in ["A", "B", "C", "D", "E"]:
		d.append(_poder(n))
	return d


func test_mao_ainda_nao_preenchida_fica_vazia_sem_relogio() -> void:
	# Arrange: a mão como o Lutador a cria, antes do primeiro iniciar_round.
	var mao: MaoCartas = auto_free(MaoCartas.new())
	# Act / Assert
	for i in MaoCartas.TAMANHO:
		assert_int(LeituraCarta.estado_espaco(mao, i, false)).is_equal(LeituraCarta.Estado.VAZIA)
	assert_bool(LeituraCarta.mao_iniciada(mao)).is_false()


func test_mao_iniciada_com_atraso_recarrega_com_os_segundos() -> void:
	# Arrange: quem perde a iniciativa começa com a mão recarregando.
	var mao: MaoCartas = auto_free(MaoCartas.new())
	mao.iniciar(_deck(), RECARGA_INICIAL)
	# Act / Assert
	assert_bool(LeituraCarta.mao_iniciada(mao)).is_true()
	assert_int(LeituraCarta.estado_espaco(mao, 0, false)).is_equal(LeituraCarta.Estado.RECARREGANDO)
	assert_float(LeituraCarta.restante(mao, 0)).is_equal(RECARGA_INICIAL)


func test_carta_vazia_e_carta_pronta_nao_mostram_relogio() -> void:
	# Arrange
	var carta: CartaMao = auto_free((load("res://cenas/ui/cartas/carta_mao.tscn") as PackedScene).instantiate())
	var mao: MaoCartas = auto_free(MaoCartas.new())
	# Act: como o Hud lê a mão antes de ela ser preenchida.
	carta.atualizar(null, LeituraCarta.estado_espaco(mao, 0, false), LeituraCarta.restante(mao, 0), mao.progresso_recarga(0))
	# Assert
	assert_bool(carta.mostra_relogio()).is_false()
	carta.atualizar(_poder("A"), LeituraCarta.Estado.PRONTA)
	assert_bool(carta.mostra_relogio()).is_false()
	carta.atualizar(_poder("A"), LeituraCarta.Estado.RECARREGANDO, RECARGA_INICIAL, 0.2)
	assert_bool(carta.mostra_relogio()).is_true()


func test_recarga_ja_zerada_nao_mostra_zero_virgula_zero() -> void:
	# Arrange
	var carta: CartaMao = auto_free((load("res://cenas/ui/cartas/carta_mao.tscn") as PackedScene).instantiate())
	# Act: espaço que acabou a recarga e compra no próximo tick.
	carta.atualizar(_poder("A"), LeituraCarta.Estado.RECARREGANDO, 0.0, 1.0)
	# Assert
	assert_bool(carta.mostra_relogio()).is_false()
