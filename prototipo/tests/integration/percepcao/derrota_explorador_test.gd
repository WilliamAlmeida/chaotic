extends GdUnitTestSuite
## Derrota do explorador no mundo (movimento-do-explorador.md, regra 10 e AC 8; scan-por-observacao.md, regra 9 e
## AC 15 / R12) e a ligação da Percepção na Região (ruído entregue às criaturas, chamado de alerta, agachar).
## Região cinza sem o Fluxo: a derrota reposiciona o Explorador no spawn do último Portal com o Fôlego cheio.

const PASSO := 1.0 / 60.0

var _regiao: Regiao


func before_test() -> void:
	Jogo.novo_jogo(7)
	_regiao = (load("res://cenas/regiao_cinza.tscn") as PackedScene).instantiate() as Regiao
	add_child(_regiao)


func after_test() -> void:
	if is_instance_valid(_regiao):
		_regiao.free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _criatura(especie: StringName) -> Criatura:
	for c: Criatura in _regiao.lista_criaturas():
		if c.especie != null and c.especie.id == String(especie):
			return c
	return null


func test_toda_criatura_da_regiao_tem_percepcao_ligada_ao_explorador() -> void:
	for c: Criatura in _regiao.lista_criaturas():
		assert_object(c.percepcao).is_not_null()
		assert_object(c.percepcao.alvo).is_same(_regiao.explorador)


func test_golpe_que_zera_o_folego_derrota_e_volta_ao_portal_com_folego_cheio() -> void:
	# Arrange (AC 8 do movimento)
	var derrotas: Array = [0]
	_regiao.explorador_derrotado.connect(func() -> void: derrotas[0] += 1)
	var c := _criatura(&"fumarel")
	var inicio := _regiao.ponto_spawn(Jogo.estado.ultimo_no).global_position
	_regiao.explorador.global_position = c.global_position + Vector3(0, 0, -1)
	_regiao.explorador.folego.dano_continuo(90.0)
	c.percepcao.medidor.definir(100.0, _regiao.explorador.global_position)
	# Act
	var aceito := c.golpear(15.0)
	# Assert
	assert_bool(aceito).is_true()
	assert_int(derrotas[0]).is_equal(1)
	assert_float(_regiao.explorador.global_position.distance_to(inicio)).is_less(0.5)
	assert_float(_regiao.explorador.folego.valor).is_equal(100.0)
	for o: Criatura in _regiao.lista_criaturas():
		assert_float(o.percepcao.medidor.medidor).is_equal(0.0)


func test_scan_que_conclui_no_quadro_da_derrota_fica_com_o_jogador() -> void:
	# Arrange (R12; scan AC 15): a última habilidade foi registrada neste quadro (conclusão pendente).
	var scan := _regiao.scan
	var c := _criatura(&"fumarel")
	var cartas: Array = []
	scan.carta_concluida.connect(func(s: ScanDados) -> void: cartas.append(s))
	var antes := Jogo.estado.colecao.scans.size()
	scan._marcar(c)
	scan._registrados.assign(c.especie.poderes_assinatura)
	scan._pendente = true
	# Act: a derrota chega antes do fim do quadro.
	_regiao.explorador.folego.dano_continuo(100.0)
	# Assert: a carta saiu e foi para a coleção; o progresso zerou depois.
	assert_int(cartas.size()).is_equal(1)
	assert_int(Jogo.estado.colecao.scans.size()).is_equal(antes + 1)
	assert_bool((Jogo.estado.colecao.scans[antes] as ScanDados).nova).is_true()
	assert_object(scan.marcada).is_null()
	assert_int(scan.n_registrados()).is_equal(0)


func test_derrota_com_scan_incompleto_perde_o_progresso() -> void:
	var scan := _regiao.scan
	var c := _criatura(&"fumarel")
	var cartas: Array = []
	scan.carta_concluida.connect(func(s: ScanDados) -> void: cartas.append(s))
	scan._marcar(c)
	scan._registrados.append(c.especie.poderes_assinatura[0])
	_regiao.explorador.folego.dano_continuo(100.0)
	assert_array(cartas).is_empty()
	assert_object(scan.marcada).is_null()
	assert_int(scan.n_registrados()).is_equal(0)


func test_passo_do_explorador_chega_a_criatura_perto() -> void:
	# Arrange: um passo de corrida (16 m) a 2 m da criatura, de costas para ela.
	var c := _criatura(&"craguil")
	var ponto := c.global_position + Vector3(0, 0, 2)
	_regiao.explorador.global_position = c.global_position + Vector3(0, 0, 60)
	# Act
	_regiao.explorador.ruido.emit(ponto, 16.0)
	c.percepcao.tick(0.1)
	# Assert: 12 × (1 − 2 / 16) = 10,5
	assert_float(c.percepcao.medidor.medidor).is_equal_approx(10.5, 0.01)


func test_agachar_alterna_e_anda_agachado() -> void:
	var e := _regiao.explorador
	e.alternar_agachar()
	assert_bool(e.agachado).is_true()
	e.direcao = Vector2(0, -1)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_int(e.ritmo).is_equal(RegrasMovimento.Ritmo.AGACHADO)
	e.alternar_agachar()
	assert_bool(e.agachado).is_false()


func test_passos_publicam_ruido_pelo_ritmo() -> void:
	# Arrange: correndo, o raio publicado é 16 m (movimento AC 11)
	var e := _regiao.explorador
	var raios: Array = []
	e.ruido.connect(func(_p: Vector3, r: float) -> void: raios.append(r))
	e.direcao = Vector2(0, -1)
	e.correr = true
	# Act
	for i in 70:
		await get_tree().physics_frame
		e.direcao = Vector2(0, -1)
		e.correr = true
	# Assert
	assert_bool(raios.has(16.0)).is_true()
	assert_int(raios.count(16.0)).is_between(2, 5)
