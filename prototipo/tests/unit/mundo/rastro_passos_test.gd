extends GdUnitTestSuite
## RastroPassos (playtest de 2026-12-12): pegadas espaçadas ao longo do caminho, alternando os pés, com folga no
## começo e no fim e limitadas ao alcance.


func _rastro() -> RastroPassos:
	var r := RastroPassos.new()
	r.passo = 0.5
	r.folga_inicio = 1.0
	r.folga_fim = 1.0
	r.alcance = 45.0
	return r


func test_pegadas_espacadas_alternando_os_pes_com_folgas() -> void:
	var r := _rastro()
	var pontos := r._amostrar(PackedVector3Array([Vector3.ZERO, Vector3(0, 0, -10)]))
	# De 1,0 m a 9,0 m, a cada 0,5 m: 17 pegadas.
	assert_int(pontos.size()).is_equal(17)
	assert_float(float(pontos[0]["dist"])).is_equal_approx(1.0, 0.001)
	assert_float(float(pontos[-1]["dist"])).is_equal_approx(9.0, 0.001)
	assert_float(float(pontos[0]["lado"])).is_equal(-float(pontos[1]["lado"]))
	# Os pés ficam dos dois lados da linha do caminho.
	assert_float((pontos[0]["pos"] as Vector3).x * (pontos[1]["pos"] as Vector3).x).is_less(0.0)
	r.free()


func test_caminho_com_curva_segue_os_segmentos() -> void:
	var r := _rastro()
	var pontos := r._amostrar(PackedVector3Array([Vector3.ZERO, Vector3(0, 0, -4), Vector3(4, 0, -4)]))
	var ultimo: Vector3 = pontos[-1]["pos"]
	assert_float(ultimo.x).is_greater(2.0)
	assert_float((pontos[-1]["frente"] as Vector3).x).is_equal_approx(1.0, 0.001)
	r.free()


func test_alcance_limita_o_rastro_longo() -> void:
	var r := _rastro()
	r.alcance = 5.0
	var pontos := r._amostrar(PackedVector3Array([Vector3.ZERO, Vector3(0, 0, -100)]))
	assert_float(float(pontos[-1]["dist"])).is_less_equal(5.0)
	r.free()


class FonteFalsa:
	extends Node
	var alvo: Node3D

	func ponto_objetivo() -> Node3D:
		return alvo


func test_pulso_aparece_nao_se_refaz_ao_andar_e_volta_depois_do_intervalo() -> void:
	var raiz := Node3D.new()
	add_child(raiz)
	var expl := Node3D.new()
	raiz.add_child(expl)
	var destino := Node3D.new()
	raiz.add_child(destino)
	destino.global_position = Vector3(0, 0, -20)
	var fonte := FonteFalsa.new()
	fonte.alvo = destino
	raiz.add_child(fonte)
	var r := RastroPassos.criar(expl, fonte)
	r.intervalo_repeticao = 5.0
	raiz.add_child(r)
	await get_tree().process_frame
	r._process(0.016)
	assert_int(r.pulsos).is_equal(1)
	var primeira := r.pegada(0)
	assert_bool(r.visivel()).is_true()
	# Andar para o lado dentro do pulso não refaz as pegadas.
	expl.global_position = Vector3(3, 0, -2)
	r._process(1.0)
	assert_int(r.pulsos).is_equal(1)
	assert_vector(r.pegada(0)).is_equal(primeira)
	# O pulso acaba (some) e, depois do intervalo, volta saindo de onde o Explorador está.
	r._process(r.duracao_pulso())
	assert_bool(r.visivel()).is_false()
	assert_int(r.pulsos).is_equal(1)
	r._process(r.intervalo_repeticao)
	assert_int(r.pulsos).is_equal(2)
	assert_float(r.pegada(0).x).is_greater(1.0)
	# Trocar o destino dispara um pulso na hora.
	destino.global_position = Vector3(10, 0, -20)
	r._process(0.016)
	assert_int(r.pulsos).is_equal(3)
	raiz.free()
