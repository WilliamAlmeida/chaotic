extends GdUnitTestSuite
## ControleJogador só age no contexto REDE e ignora o golpe no quadro da troca (story 002, AC 10 e AC 8).

var _lutador: Lutador
var _controle: ControleJogador
var _golpes: int


func before_test() -> void:
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	# Lutador de verdade (cena montada): com Lutador.new() o _ready acessa config nula e polui a suite.
	_lutador = auto_free((load("res://cenas/lutador.tscn") as PackedScene).instantiate())
	_lutador.config = Dados.gerar_loadout_ia()
	_lutador.local = Dados.catalogo.locais[0]
	_lutador.controles_ativos = true
	_controle = ControleJogador.new()
	_lutador.add_child(_controle)
	add_child(_lutador)
	_golpes = 0


func after_test() -> void:
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func test_fora_da_rede_o_controle_fica_inerte() -> void:
	assert_bool(_controle.aceita_entrada()).is_false()
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	assert_bool(_controle.aceita_entrada()).is_false()


func test_no_quadro_da_troca_para_rede_o_golpe_e_ignorado() -> void:
	Entrada.definir_contexto(Entrada.Contexto.REDE)
	assert_bool(_controle.aceita_entrada()).is_false()
	await get_tree().process_frame
	assert_bool(_controle.aceita_entrada()).is_true()


func test_clique_com_mouse_solto_nao_golpeia() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var clique := InputEventMouseButton.new()
	clique.button_index = MOUSE_BUTTON_LEFT
	clique.pressed = true
	assert_bool(_controle.golpe_permitido(clique)).is_false()
	assert_bool(_controle.golpe_permitido(InputEventKey.new())).is_true()
