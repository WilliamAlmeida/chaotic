extends GdUnitTestSuite
## A anciã escaneada continua no lugar, mansa (historia-completa.md): não percebe o explorador, não reage à pedra e não
## dá outra carta. A que ainda não foi lida segue territorial.

## As anciãs vivem nas cenas próprias das regiões delas (plano de regiões); a da Costa serve de exemplo.
const CENA := "res://cenas/mundo/mares.tscn"
const NOME: StringName = &"Mares_Abissarca_Ancia"

var _mundo: MundoTeralume


func after_test() -> void:
	_mundo.free()


func after() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _abrir(escaneada: bool) -> Criatura:
	Jogo.novo_jogo(42)
	if escaneada:
		Jogo.estado.ancias_escaneadas.append(NOME)
	_mundo = (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	await get_tree().physics_frame
	return _mundo.criaturas.get_node_or_null(NodePath(NOME)) as Criatura


func _pedra(c: Criatura) -> StringName:
	return c.receber_estimulo(Estimulo.criar(Estimulo.IMPACTO_DIRETO, c.global_position, 1.0, 3.0))


## O explorador bem na frente dela, por 5 s de sentidos.
func _encarar(c: Criatura) -> void:
	_mundo.explorador.global_position = c.global_position - c.global_basis.z * 3.0
	c.percepcao.linha_visao = func(_de: Vector3, _ate: Vector3) -> bool: return true
	for i in 50:
		c.percepcao.ouvir(_mundo.explorador.global_position, 20.0)
		c.percepcao.tick(0.1)


func test_ancia_ja_lida_continua_no_lugar_e_mansa() -> void:
	var c := await _abrir(true)
	assert_object(c).is_not_null()
	assert_bool(c.mansa).is_true()
	_encarar(c)
	assert_str(String(c.estado_percepcao())).is_equal(String(RegrasPercepcao.CALMA))
	assert_str(String(_pedra(c))).is_equal(String(RegrasProvocacao.NENHUMA))


func test_ancia_nao_lida_percebe_o_explorador() -> void:
	var c := await _abrir(false)
	assert_bool(c.mansa).is_false()
	_encarar(c)
	assert_str(String(c.estado_percepcao())).is_not_equal(String(RegrasPercepcao.CALMA))


func test_ler_a_ancia_amansa_na_hora_e_grava() -> void:
	var c := await _abrir(false)
	_encarar(c)
	_mundo.scan.ultima_escaneada = c
	var s := ScanDados.new()
	s.especie_id = &"abissarca"
	_mundo._ao_concluir_scan(s)
	assert_bool(c.mansa).is_true()
	assert_str(String(c.estado_percepcao())).is_equal(String(RegrasPercepcao.CALMA))
	assert_array(Jogo.estado.ancias_escaneadas).contains_exactly([NOME])
