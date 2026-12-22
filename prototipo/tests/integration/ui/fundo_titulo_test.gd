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


func test_capim_alto_nunca_esmaece() -> void:
	# As criaturas rodeiam a moita do centro: se ela esmaecesse, sumiria e voltaria a cada volta.
	var no: Node = auto_free((load("res://cenas/arenas/bosque_sussurrante.tscn") as PackedScene).instantiate())
	add_child(no)
	var pecas := FundoTitulo.pecas_da_arena(no)
	var moitas := 0
	for n: Node in no.find_children("*", "Node3D", true, false):
		if n is Perigo and (n as Perigo).tipo == "mato":
			moitas += 1
			for g: GeometryInstance3D in pecas:
				assert_bool(n.is_ancestor_of(g)).override_failure_message("%s esmaece" % n.name).is_false()
	assert_int(moitas).is_greater(0)


func test_relampago_fica_de_fora() -> void:
	# A Tempestade acende e apaga o raio; se o fundo mexesse nele, o raio ficaria aceso no meio da arena.
	var tempestade: Node = auto_free(Tempestade.new())
	tempestade.add_child(MeshInstance3D.new())
	assert_int(FundoTitulo.pecas_da_arena(tempestade).size()).is_equal(0)


func test_obstaculo_some_no_maximo_uma_vez_por_passagem() -> void:
	# Uma volta da câmera: cada obstáculo entra na frente da roda uma vez só (antes, até 4: piscava).
	for arena: String in FundoTitulo.ARENAS:
		var no := (load("res://cenas/arenas/%s.tscn" % arena) as PackedScene).instantiate()
		add_child(no)
		var c := FundoTitulo.circulo_da_roda(no.call(&"resumo"))
		var centro: Vector2 = c["centro"]
		var alvos := FundoTitulo.pontos_da_roda(centro, c["raio"])
		for g: GeometryInstance3D in FundoTitulo.pecas_da_arena(no.get_node(^"Obstaculos")):
			var caixa := g.global_transform * g.get_aabb()
			var passos := 720
			var entradas := 0
			var antes := _tampa_no_angulo(centro, alvos, caixa, TAU * (passos - 1) / passos)
			for i: int in passos:
				var agora := _tampa_no_angulo(centro, alvos, caixa, TAU * i / passos)
				if agora and not antes:
					entradas += 1
				antes = agora
			assert_int(entradas).override_failure_message("%s: %s some %d vezes por volta" % [arena, g.get_parent().name, entradas]) \
					.is_less_equal(1)
		no.free()


func _tampa_no_angulo(centro: Vector2, alvos: Array[Vector3], caixa: AABB, a: float) -> bool:
	var camera := Vector3(centro.x + cos(a) * FundoTitulo.RAIO, FundoTitulo.ALTURA, centro.y + sin(a) * FundoTitulo.RAIO)
	return FundoTitulo.tampa_a_vista(camera, alvos, caixa, FundoTitulo.FOLGA_CAIXA)
