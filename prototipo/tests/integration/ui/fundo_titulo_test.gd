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
