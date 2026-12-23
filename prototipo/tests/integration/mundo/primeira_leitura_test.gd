extends GdUnitTestSuite
## A primeira criatura lida para, olha para o Leitor e segue mansa. A segunda, não.

var _mundo: MundoTeralume


func after_test() -> void:
	_mundo.free()
	Jogo.novo_jogo(0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _abrir() -> void:
	_mundo = (load("res://cenas/mundo/teralume.tscn") as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	_mundo.configurar({})
	await get_tree().physics_frame


func _ler(nome: String) -> Criatura:
	var c := _mundo.criaturas.get_node(nome) as Criatura
	var s := ScanDados.new()
	s.especie_id = StringName(c.especie.resource_path.get_file().get_basename())
	_mundo.scan.ultima_escaneada = c
	_mundo.scan.carta_concluida.emit(s)
	return c


func test_a_primeira_lida_para_olha_e_fica_mansa() -> void:
	Jogo.novo_jogo(42)
	await _abrir()
	var c := _ler("Bosque_Craguil")
	assert_bool(c.reconhecendo).is_true()
	assert_bool(c.mansa).is_true()
	assert_array(Jogo.estado.cenas_vistas).contains([PrimeiraLeitura.VISTA])
	# Enquanto olha, o cérebro não a leva embora.
	var antes := c.cerebro.tempo_total
	c.cerebro.tick(0.1)
	assert_float(c.cerebro.tempo_total).is_equal(antes)
	await get_tree().process_frame
	var outra := _ler("Bosque_Velamar")
	assert_bool(outra.mansa).is_false()


func test_quem_ja_tem_carta_nao_ve_de_novo() -> void:
	Jogo.novo_jogo(42)
	var s := ScanDados.new()
	s.especie_id = &"craguil"
	Jogo.estado.colecao.scans.append(s)
	await _abrir()
	assert_bool(_ler("Bosque_Craguil").mansa).is_false()


func test_clareira_tem_as_nove_colunas() -> void:
	Jogo.novo_jogo(42)
	await _abrir()
	assert_int(_mundo.get_node(^"Cenario/Enfeites/Marcos").find_children("ColunaClareira*", "MeshInstance3D", false, false).size()) \
		.is_equal(9)
