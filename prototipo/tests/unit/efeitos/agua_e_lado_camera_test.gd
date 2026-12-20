extends GdUnitTestSuite
## Frente H3: peças de água (PecasAgua, ImpactosMare) e a conta do lado da câmera (LadoCamera).

const P := preload("res://scripts/efeitos/pecas_efeito.gd")


func _contar_particulas(no: Node) -> int:
	var n := 0
	if no is CPUParticles3D:
		n += (no as CPUParticles3D).amount
	for c in no.get_children():
		n += _contar_particulas(c)
	return n


func _poderes_de_agua() -> Array[PoderDados]:
	var lista: Array[PoderDados] = []
	for p in Dados.catalogo.poderes:
		var pd := p as PoderDados
		if ImpactosMare.tem(VisualPoder.de(pd).impacto):
			lista.append(pd)
	return lista


func test_todo_poder_de_mare_tem_impacto_de_agua_proprio() -> void:
	# Arrange
	var sem_agua: Array[String] = []
	var impactos: Dictionary = {}
	# Act
	for p in Dados.catalogo.poderes:
		var v := VisualPoder.de(p as PoderDados)
		if v.elemento != &"mare":
			continue
		if not ImpactosMare.tem(v.impacto):
			sem_agua.append((p as PoderDados).id)
		if not (p as PoderDados).exclusiva:
			impactos[v.impacto] = true
	# Assert: todos de água; entre os que não são cartas exclusivas, nenhum repete o impacto de outro (12 poderes de
	# Maré para 11 impactos de água: as exclusivas podem repetir).
	assert_array(sem_agua).is_empty()
	assert_int(impactos.size()).is_equal(_contar_mare_sem_exclusivas())


func _contar_mare_sem_exclusivas() -> int:
	var n := 0
	for p in Dados.catalogo.poderes:
		if VisualPoder.de(p as PoderDados).elemento == &"mare" and not (p as PoderDados).exclusiva:
			n += 1
	return n


func test_impacto_de_agua_fica_no_orcamento_e_se_libera() -> void:
	# Arrange
	var raiz := auto_free(Node3D.new()) as Node3D
	add_child(raiz)
	var acima: Array[String] = []
	# Act
	for p in _poderes_de_agua():
		var v := VisualPoder.de(p)
		var r := _raiz(raiz)
		var gasto := ImpactosMare.peca(r, v.impacto, p.raio(), Color("#2f7fe0"), Color("#bfe6ff"), Vector3.FORWARD, v)
		var total := _contar_particulas(r)
		if gasto < 0 or total > VisualPoder.MAX_PARTICULAS or gasto < total:
			acima.append("%s: gasto %d, partículas %d" % [p.id, gasto, total])
	# Assert
	assert_array(acima).is_empty()
	var escala := Engine.time_scale
	Engine.time_scale = 4.0
	await get_tree().create_timer(4.0).timeout
	Engine.time_scale = escala
	await get_tree().process_frame
	assert_int(raiz.get_child_count()).is_equal(0)


func _raiz(pai: Node3D) -> Node3D:
	return P.raiz(pai, Vector3.ZERO, 3.0, "Teste")


func test_nome_que_nao_e_de_agua_devolve_menos_um() -> void:
	var raiz := auto_free(Node3D.new()) as Node3D
	add_child(raiz)
	var v := VisualPoder.padrao("projetil", "brasa")
	assert_bool(ImpactosMare.tem(&"estouro")).is_false()
	assert_int(ImpactosMare.peca(raiz, &"estouro", 2.0, Color.RED, Color.WHITE, Vector3.FORWARD, v)).is_equal(-1)


func test_poca_desenha_antes_do_aviso_e_abaixo_dele() -> void:
	# Arrange
	var raiz := auto_free(Node3D.new()) as Node3D
	add_child(raiz)
	# Act
	PecasAgua.poca(raiz, Vector3.ZERO, 2.0, PecasAgua.paleta(Color("#2f7fe0"), Color.WHITE), 1.0)
	# Assert
	var poca := raiz.get_child(0) as Node3D
	var malha := poca.get_child(0) as MeshInstance3D
	assert_int((malha.material_override as ShaderMaterial).render_priority).is_equal(P.PRIORIDADE_MARCA)
	# O aviso circular fica a 0,05 m (EfeitoPoder.aviso_area).
	assert_float(poca.global_position.y).is_less(0.05)


func test_paleta_da_agua_nao_e_branca() -> void:
	# A água tem de ter cor (o branco fica só na espuma): fundo e borda saturados mesmo com cor clara de detalhe.
	var cores := PecasAgua.paleta(Color("#2f7fe0"), Color("#e8fbff"))
	assert_float((cores["fundo"] as Color).s).is_greater(0.5)
	assert_float((cores["raso"] as Color).s).is_greater_equal(0.45)


func test_lado_camera_sem_camera_nao_mexe_no_ponto() -> void:
	var no := auto_free(Node3D.new()) as Node3D
	var p := Vector3(1, 1, 1)
	assert_vector(LadoCamera.acerto_visivel(no, p)).is_equal(p)
	assert_bool(LadoCamera.atras_de_quem_ataca(no, p, Vector3.FORWARD)).is_false()


func test_lado_camera_puxa_o_acerto_para_a_camera() -> void:
	# Arrange: câmera atrás de quem ataca, que avança para -Z.
	var vp := auto_free(SubViewport.new()) as SubViewport
	vp.own_world_3d = true
	add_child(vp)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.global_position = Vector3(0, 4, 10)
	cam.make_current()
	var alvo := Node3D.new()
	vp.add_child(alvo)
	# Act
	var p := LadoCamera.acerto_visivel(alvo, Vector3.ZERO)
	# Assert
	assert_float(p.z).is_equal_approx(LadoCamera.AVANCO_ACERTO, 0.001)
	assert_float(p.y).is_equal(0.0)
	assert_bool(LadoCamera.atras_de_quem_ataca(alvo, Vector3.ZERO, Vector3.FORWARD)).is_true()
	assert_bool(LadoCamera.atras_de_quem_ataca(alvo, Vector3.ZERO, Vector3.BACK)).is_false()
