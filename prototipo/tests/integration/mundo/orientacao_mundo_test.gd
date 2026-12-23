extends GdUnitTestSuite
## Orientação no Bosque (2026-12-23): a bússola mostra as passagens com "???" até a primeira visita, o marcador azul do
## Portal continua só dos Nós, há trilha para as três passagens e a placa da Clareira aponta para os lados certos.

var _mundo: MundoTeralume
var _contexto_antes: Entrada.Contexto


func before() -> void:
	_contexto_antes = Entrada.contexto
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Jogo.novo_jogo(42)
	_mundo = (load("res://cenas/mundo/teralume.tscn") as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	await get_tree().physics_frame


func after() -> void:
	_mundo.free()
	Entrada.definir_contexto(_contexto_antes)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _legendas() -> Dictionary:
	var r := {}
	for a: Dictionary in _mundo._alvos_bussola():
		r[a["id"]] = a["legenda"]
	return r


func test_passagens_na_bussola_ganham_nome_depois_da_visita() -> void:
	assert_array(Jogo.estado.regioes_visitadas).contains([&"bosque"])
	var l := _legendas()
	for id: StringName in [&"norte_cinzas", &"sul_mares", &"leste_dunas", &"rocha"]:
		assert_str(l[id]).override_failure_message("%s" % id).is_equal("???")
	assert_str(l[&"central"]).is_empty()
	assert_bool(Jogo.visitar_regiao(&"dunas")).is_true()
	assert_bool(Jogo.visitar_regiao(&"dunas")).is_false()
	assert_str(_legendas()[&"leste_dunas"]).is_equal(Dados.regiao(&"dunas").nome)


func test_a_bussola_desenha_a_passagem_no_lado_dela() -> void:
	var alvo := {}
	for a: Dictionary in _mundo._alvos_bussola():
		alvo[a["id"]] = a
	assert_str(String(alvo[&"leste_dunas"]["tipo"])).is_equal("passagem")
	assert_str(String(alvo[&"central"]["tipo"])).is_equal("no")
	var olho := _mundo.camera.camera
	var antes := olho.global_transform
	olho.look_at_from_position(Vector3(0, 3, 0), Vector3(50, 3, 0))
	var achou := false
	for it: Dictionary in _mundo.hud_exploracao.itens_bussola():
		if it["tipo"] == &"passagem" and absf(float(it["x"])) < 3.0:
			achou = true
			assert_float(float(it["distancia"])).is_equal_approx(80.0, 1.0)
	olho.global_transform = antes
	assert_bool(achou).is_true()


func test_ha_trilha_da_clareira_ate_cada_passagem() -> void:
	for p: Vector2 in [MapaTeralume.PASSAGEM_CINZAS, MapaTeralume.PASSAGEM_MARES, MapaTeralume.PASSAGEM_DUNAS]:
		assert_float(TrilhasTeralume.distancia_trilha(p.x * 0.5, p.y * 0.5)).is_less(0.01)


func test_a_placa_da_clareira_aponta_para_as_passagens() -> void:
	var placa := _mundo.get_node(^"Cenario/PlacaRumos") as Node3D
	assert_vector(Vector2(placa.position.x, placa.position.z)).is_equal_approx(MapaTeralume.PLACA_RUMOS, Vector2(0.01, 0.01))
	assert_float(placa.global_position.y).is_equal_approx(_mundo.altura_chao(placa.position.x, placa.position.z), 0.01)
	var lados := {"SetaCinza": Vector3.FORWARD, "SetaDunas": Vector3.RIGHT, "SetaMares": Vector3.BACK, "SetaRocha": Vector3.LEFT}
	for nome: String in lados:
		var seta := placa.get_node(NodePath(nome)) as Node3D
		assert_float(seta.global_basis.x.normalized().dot(lados[nome])).override_failure_message(nome).is_greater(0.99)
	# Fora das trilhas: não fecha o caminho.
	assert_bool(TrilhasTeralume.na_trilha(placa.position.x, placa.position.z, 0.5)).is_false()
