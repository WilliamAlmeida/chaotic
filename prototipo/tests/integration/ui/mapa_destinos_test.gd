extends GdUnitTestSuite
## Tela "Para onde?" com as ilhas em volta do portal (MapaDestinos; production/planos/tela-para-onde.md): dados da
## região no painel, direcional, mouse e a roda com muitas regiões.

const CENA := "res://cenas/ui/mapa_destinos.tscn"

var _mapa: MapaDestinos
var _viagens: Array[StringName] = []


func before_test() -> void:
	Jogo.novo_jogo(11)
	_viagens.clear()
	_mapa = (load(CENA) as PackedScene).instantiate() as MapaDestinos
	add_child(_mapa)
	_mapa.size = Vector2(1920, 1080)
	_mapa.escolhido.connect(func(id: StringName) -> void: _viagens.append(id))
	var cartas: Array[ScanDados] = []
	for par: Array in [[&"cindravil", &"cinzas"], [&"fumarel", &"cinzas"]]:
		var s := ScanDados.new()
		s.especie_id = par[0]
		s.tracos = [&"dia", par[1]] as Array[StringName]
		cartas.append(s)
	_mapa.mostrar([&"cinzas", &"dunas"] as Array[StringName], &"cinzas", Jogo.relogio, cartas)
	await _assentar()


func after_test() -> void:
	_mapa.free()
	Jogo.novo_jogo(0)


## Espera a câmera abrir e as ilhas chegarem ao lugar.
func _assentar() -> void:
	await get_tree().create_timer(1.1).timeout


func _roda() -> RodaIlhas:
	return _mapa.get_node(^"%Roda") as RodaIlhas


## Ponto da tela no meio da ilha `i`: um pouco acima da placa dela.
func _ponto_ilha(i: int) -> Vector2:
	return _roda().ponto_placa(i) - Vector2(0, 45)


func _indice(id: StringName) -> int:
	return MapaDestinos.ORDEM.find(id)


func test_toda_regiao_de_viagem_tem_ilha_e_lugar_na_roda() -> void:
	assert_int(MapaDestinos.ORDEM.size()).is_equal(RegrasViagem.REGIOES.size())
	for id: StringName in RegrasViagem.REGIOES:
		assert_bool(MapaDestinos.ORDEM.has(id)).is_true()
		assert_object(Dados.regiao(id).ilha).override_failure_message("%s sem ilha" % id).is_not_null()


func test_painel_mostra_especies_da_liberada_e_como_liberar_a_travada() -> void:
	assert_str(_mapa.painel().texto()).is_equal("2 de 5 espécies")
	assert_bool(_mapa.botao_viajar().disabled).is_false()
	_mapa.destaque = _indice(&"mares")
	assert_str(_mapa.painel().texto()).contains("Fica ao Sul do Bosque").contains(PainelDestino.TEXTO_TRAVADA)
	assert_bool(_mapa.botao_viajar().disabled).is_true()


func test_direcional_alcanca_todas_as_ilhas() -> void:
	var vistas := {}
	var fila: Array[int] = [0]
	while not fila.is_empty():
		var i: int = fila.pop_back()
		if vistas.has(i):
			continue
		vistas[i] = true
		for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var v := _roda().vizinha(i, dir)
			if v >= 0:
				fila.append(v)
	assert_int(vistas.size()).is_equal(MapaDestinos.ORDEM.size())


func test_passar_o_mouse_escolhe_a_ilha_e_clicar_viaja() -> void:
	var dunas := _indice(&"dunas")
	_mapa.apontar(_ponto_ilha(dunas))
	assert_str(String(_mapa.regiao_destacada())).is_equal("dunas")
	assert_int(_mapa.mouse_default_cursor_shape).is_equal(Control.CURSOR_POINTING_HAND)
	assert_array(_viagens).is_empty()
	await _assentar()
	_mapa.clicar(_ponto_ilha(dunas))
	assert_array(_viagens).is_equal([&"dunas"])


func test_mouse_na_placa_vale_como_na_ilha() -> void:
	var bosque := _indice(&"bosque")
	_mapa.apontar(_roda().ponto_placa(bosque) + Vector2(0, 12))
	assert_int(_mapa.destaque).is_equal(bosque)


func test_clicar_na_travada_escolhe_mas_nao_viaja() -> void:
	_mapa.clicar(_ponto_ilha(_indice(&"mares")))
	assert_str(String(_mapa.regiao_destacada())).is_equal("mares")
	assert_array(_viagens).is_empty()


func test_mouse_fora_das_ilhas_nao_muda_nada() -> void:
	_mapa.apontar(Vector2(40, 1040))
	assert_str(String(_mapa.regiao_destacada())).is_equal("cinzas")
	assert_int(_mapa.mouse_default_cursor_shape).is_equal(Control.CURSOR_ARROW)
	_mapa.clicar(Vector2(40, 1040))
	assert_array(_viagens).is_empty()


func test_roda_com_dez_regioes_gira_e_traz_a_escolhida_para_a_frente() -> void:
	# Arrange: dez ilhas, repetindo as que existem.
	var cenas: Array[PackedScene] = []
	var cores: Array[Color] = []
	var livres: Array[bool] = []
	for i in 10:
		cenas.append(Dados.regiao(MapaDestinos.ORDEM[i % 5]).ilha)
		cores.append(Color.WHITE)
		livres.append(i % 2 == 0)
	_roda().montar(cenas, cores, livres)
	assert_bool(_roda().girando()).is_true()
	# Act
	_roda().escolher(7)
	await _assentar()
	# Assert: a placa da escolhida é a mais baixa da tela (a mais perto da câmera).
	for i in 10:
		if i != 7:
			assert_float(_roda().ponto_placa(i).y).is_less(_roda().ponto_placa(7).y)


func test_salao_atras_so_volta_a_ser_desenhado_ao_fechar() -> void:
	assert_bool(get_viewport().disable_3d).is_true()
	remove_child(_mapa)
	assert_bool(get_viewport().disable_3d).is_false()
	add_child(_mapa)
