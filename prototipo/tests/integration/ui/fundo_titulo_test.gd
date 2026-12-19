extends GdUnitTestSuite
## Fundo da tela inicial (FundoTitulo): em toda arena sorteável, as criaturas rodeiam um círculo que fica fora da
## poça/lava do centro e longe de obstáculos e outros perigos (playtest 2026-12-19: andavam em cima da lava).


func _resumo(arena: String) -> Dictionary:
	var no := (load("res://cenas/arenas/%s.tscn" % arena) as PackedScene).instantiate()
	add_child(no)
	var r: Dictionary = no.call(&"resumo")
	no.free()
	return r


func test_caminho_livre_em_todas_as_arenas() -> void:
	for arena: String in FundoTitulo.ARENAS:
		var resumo := _resumo(arena)
		var c := FundoTitulo.circulo_da_roda(resumo)
		var centro: Vector2 = c["centro"]
		var raio: float = c["raio"]
		for chave: String in ["obstaculos", "perigos"]:
			for o: Dictionary in resumo[chave]:
				var d := centro.distance_to(o["posicao"])
				if d < 0.01:
					# O próprio perigo rodeado: o caminho fica fora da borda dele.
					assert_float(raio).override_failure_message("%s: dentro do perigo do centro" % arena) \
							.is_greater_equal(float(o["raio"]) + FundoTitulo.CORPO)
					continue
				assert_float(absf(d - raio)).override_failure_message("%s: caminho encosta em %s" % [arena, o]) \
						.is_greater_equal(float(o["raio"]) + FundoTitulo.CORPO)


func test_rodeia_a_poca_perto_do_centro() -> void:
	var resumo := {"obstaculos": [], "perigos": [{"tipo": "lava", "posicao": Vector2(-2, 3), "raio": 2.0}]}
	var c := FundoTitulo.circulo_da_roda(resumo)
	assert_vector(c["centro"] as Vector2).is_equal(Vector2(-2, 3))
	assert_float(c["raio"]).is_equal_approx(2.0 + FundoTitulo.FOLGA, 0.001)


func test_sem_poca_rodeia_o_centro_da_arena() -> void:
	var c := FundoTitulo.circulo_da_roda({"obstaculos": [], "perigos": []})
	assert_vector(c["centro"] as Vector2).is_equal(Vector2.ZERO)
	assert_float(c["raio"]).is_equal_approx(FundoTitulo.RAIO_LIVRE, 0.001)


func test_caixa_no_meio_do_caminho_tampa_a_vista() -> void:
	var alvos: Array[Vector3] = [Vector3(0, 1, 0)]
	var caixa := AABB(Vector3(4, 0, -1), Vector3(2, 3, 2))
	assert_bool(FundoTitulo.tampa_a_vista(Vector3(10, 3, 0), alvos, caixa, 0.3)).is_true()


func test_caixa_ao_lado_do_caminho_nao_tampa() -> void:
	var alvos: Array[Vector3] = [Vector3(0, 1, 0)]
	var caixa := AABB(Vector3(4, 0, 6), Vector3(2, 3, 2))
	assert_bool(FundoTitulo.tampa_a_vista(Vector3(10, 3, 0), alvos, caixa, 0.3)).is_false()


func test_caixa_atras_do_alvo_nao_tampa() -> void:
	var alvos: Array[Vector3] = [Vector3(0, 1, 0)]
	var caixa := AABB(Vector3(-6, 0, -1), Vector3(2, 3, 2))
	assert_bool(FundoTitulo.tampa_a_vista(Vector3(10, 3, 0), alvos, caixa, 0.3)).is_false()


func test_caixa_que_envolve_a_camera_esmaece() -> void:
	var alvos: Array[Vector3] = [Vector3(0, 1, 0)]
	var caixa := AABB(Vector3(9, 0, -1), Vector3(3, 5, 2))
	assert_bool(FundoTitulo.tampa_a_vista(Vector3(10, 3, 0), alvos, caixa, 0.3)).is_true()


func test_alvo_dentro_da_caixa_nao_conta() -> void:
	# O chão (ou a própria criatura) contém o alvo: não pode sumir.
	var alvos: Array[Vector3] = [Vector3(0, 1, 0)]
	var caixa := AABB(Vector3(-5, 0, -5), Vector3(10, 2, 10))
	assert_bool(FundoTitulo.tampa_a_vista(Vector3(10, 3, 0), alvos, caixa, 0.3)).is_false()


func test_toda_arena_tem_pecas_para_esmaecer() -> void:
	for arena: String in FundoTitulo.ARENAS:
		var no := (load("res://cenas/arenas/%s.tscn" % arena) as PackedScene).instantiate()
		add_child(no)
		var pecas := FundoTitulo.pecas_da_arena(no)
		no.free()
		assert_int(pecas.size()).override_failure_message("%s: nenhuma peça coletada" % arena).is_greater(0)
