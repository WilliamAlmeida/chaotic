extends GdUnitTestSuite
## Passagem na borda (fluxo-de-cenas.md regra 9; plano de regiões, E1): leva à região vizinha e, na chegada, o
## Explorador aparece para dentro da região, longe da área da passagem.

const CENA := "res://cenas/regiao_cinza.tscn"
var _regiao: Regiao
var _contexto_antes: Entrada.Contexto


func before_test() -> void:
	_contexto_antes = Entrada.contexto
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	_regiao = (load(CENA) as PackedScene).instantiate() as Regiao
	add_child(_regiao)


func after_test() -> void:
	_regiao.free()
	Entrada.definir_contexto(_contexto_antes)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _passagem(espera: float) -> Passagem:
	var p := Passagem.new()
	p.id_passagem = &"norte"
	p.destino = &"cinzas"
	p.chegada_no_destino = &"sul"
	p.nome_destino = "as Cinzas"
	p.espera_inicial = espera
	p.position = Vector3(10, 0, -20)
	_regiao.add_child(p)
	return p


func test_chegar_pela_passagem_poe_o_explorador_para_dentro() -> void:
	# Arrange
	var p := _passagem(0.0)
	# Act
	_regiao.posicionar_explorador(&"norte")
	# Assert: 7 m para dentro (+Z local), fora da área de entrada (3 m de fundo).
	var e := _regiao.explorador.global_position
	assert_float(Vector2(e.x, e.z).distance_to(Vector2(10, -13))).is_less(0.01)
	assert_float(e.z - p.global_position.z).is_greater(p.tamanho.z)


func test_atravessar_pede_a_regiao_vizinha_com_a_chegada_certa() -> void:
	var p := _passagem(0.0)
	var pedidos: Array = []
	p.atravessou.connect(func(d: StringName, c: StringName) -> void: pedidos.append([d, c]))
	p.atravessar()
	assert_array(pedidos).contains_exactly([[&"cinzas", &"sul"]])


func test_quem_acabou_de_chegar_nao_volta_na_hora() -> void:
	var p := _passagem(0.3)
	assert_bool(p.armada()).is_false()
	await await_millis(450)
	assert_bool(p.armada()).is_true()


func test_id_desconhecido_cai_no_spawn_padrao() -> void:
	_passagem(0.0)
	assert_object(_regiao.passagem_por_id(&"leste")).is_null()
	_regiao.posicionar_explorador(&"leste")
	var m := _regiao.ponto_spawn(&"leste")
	assert_float(_regiao.explorador.global_position.distance_to(m.global_position)).is_less(0.01)
