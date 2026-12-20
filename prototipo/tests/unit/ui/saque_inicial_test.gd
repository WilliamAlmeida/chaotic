extends GdUnitTestSuite
## Saque da mão na abertura da luta (SaqueInicial, H7): só roda para o jogador com janela; a carta sai do deck
## escondida, voa num arco acima da reta, pousa no lugar e no fim fica exatamente onde estava (offsets, escala e giro).

const ORIGEM := Vector2(90.0, 980.0)
const DESTINO := Vector2(960.0, 900.0)


func _saque() -> SaqueInicial:
	return auto_free(SaqueInicial.new())


func test_ligado_so_para_o_jogador_com_janela() -> void:
	assert_bool(SaqueInicial.ligado(true, false)).is_true()
	assert_bool(SaqueInicial.ligado(true, true)).is_false()
	assert_bool(SaqueInicial.ligado(false, false)).is_false()


func test_criar_em_headless_nao_cria_nada() -> void:
	# Arrange: os testes rodam em headless, como as lutas simuladas.
	var pai: Node = auto_free(Node.new())
	var cartas: Array[CartaMao] = []
	# Act
	var s := SaqueInicial.criar(pai, cartas, null, Vector2.ZERO, null, true)
	# Assert
	assert_object(s).is_null()
	assert_int(pai.get_child_count()).is_equal(0)


func test_carta_sai_escondida_do_deck_e_pousa_no_lugar() -> void:
	var s := _saque()
	var antes := s.pose(-0.01, ORIGEM, DESTINO)
	var saida := s.pose(0.0, ORIGEM, DESTINO)
	var fim := s.pose(s.duracao_voo + s.duracao_assentar + 0.001, ORIGEM, DESTINO)
	assert_float(antes["alfa"]).is_equal(0.0)
	assert_vector(saida["centro"]).is_equal(ORIGEM)
	assert_vector(fim["centro"]).is_equal(DESTINO)
	assert_vector(fim["escala"]).is_equal(Vector2.ONE)
	assert_float(fim["giro"]).is_equal(0.0)
	assert_int(fim["fase"]).is_equal(3)


func test_voo_passa_acima_da_reta_e_gira_de_volta() -> void:
	var s := _saque()
	var meio := s.pose(s.duracao_voo * 0.5, ORIGEM, DESTINO)
	var centro: Vector2 = meio["centro"]
	# Ponto da reta na mesma altura x.
	var k := (centro.x - ORIGEM.x) / (DESTINO.x - ORIGEM.x)
	var y_reta := lerpf(ORIGEM.y, DESTINO.y, k)
	assert_float(centro.y).is_less(y_reta - 40.0)
	assert_float(absf(meio["giro"])).is_less(absf(s.giro_inicial))


func test_pouso_amassa_e_volta() -> void:
	var s := _saque()
	var pouso := s.pose(s.duracao_voo + s.duracao_assentar * 0.5, ORIGEM, DESTINO)
	var escala: Vector2 = pouso["escala"]
	assert_int(pouso["fase"]).is_equal(2)
	assert_float(escala.y).is_less(escala.x)


func test_saque_inteiro_cabe_antes_do_controle() -> void:
	# A mão é preenchida no começo da iniciativa; o controle só volta depois dela e dos equipamentos revelados.
	var s := _saque()
	var cartas: Array[CartaMao] = [null, null, null]
	s.cartas = cartas
	var aj := AjustesCombate.new()
	assert_float(s.duracao_total()).is_less(1.0)
	assert_float(s.duracao_total()).is_less(aj.intro_iniciativa)


func test_terminar_devolve_offsets_escala_e_giro() -> void:
	# Arrange: carta num pai solto, com offsets conhecidos, e a mão já preenchida.
	var raiz: Control = auto_free(Control.new())
	raiz.size = Vector2(1920, 1080)
	var carta: CartaMao = (load("res://cenas/ui/cartas/carta_mao.tscn") as PackedScene).instantiate()
	raiz.add_child(carta)
	carta.size = CartaMao.BASE
	carta.position = Vector2(700, 800)
	var deck := Control.new()
	raiz.add_child(deck)
	deck.position = Vector2(40, 890)
	deck.size = Vector2(260, 150)
	var offsets := Vector4(carta.offset_left, carta.offset_top, carta.offset_right, carta.offset_bottom)
	var mao: MaoCartas = auto_free(MaoCartas.new())
	var deck_poderes: Array[PoderDados] = [PoderDados.new(), PoderDados.new(), PoderDados.new(), PoderDados.new()]
	mao.iniciar(deck_poderes, 0.0)
	var s := SaqueInicial.new()
	s.cartas.assign([carta])
	s.deck = deck
	s.centro_no_deck = Vector2(49, -66)
	s.mao = mao
	raiz.add_child(s)
	# Act: meio do voo, depois o fim.
	s._process(0.0)
	s.ir_para(s.duracao_voo * 0.5)
	var no_voo := carta.position
	s.ir_para(s.duracao_total() + 0.01)
	# Assert
	assert_vector(no_voo).is_not_equal(Vector2(700, 800))
	assert_vector(Vector4(carta.offset_left, carta.offset_top, carta.offset_right, carta.offset_bottom)).is_equal(offsets)
	assert_vector(carta.scale).is_equal(Vector2.ONE)
	assert_float(carta.rotation).is_equal(0.0)
	assert_float(carta.modulate.a).is_equal(1.0)
