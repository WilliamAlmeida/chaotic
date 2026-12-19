extends GdUnitTestSuite
## Construtor dos rivais (plano de finalização v1, G1): cada rival da escada tem um visual, o visual gera uma figura
## válida (malha com esqueleto, peças sem contorno à parte) e as seis figuras são diferentes entre si. As poses de
## espera e de gesto de todos os rivais mexem os braços.


func _visuais() -> Array[VisualDuelista]:
	var lista: Array[VisualDuelista] = []
	for npc in Dados.npcs_em_ordem():
		lista.append(VisualDuelista.do_npc(npc))
	return lista


func test_cada_rival_da_escada_tem_visual() -> void:
	var ordem := Dados.npcs_em_ordem()
	assert_int(ordem.size()).is_equal(6)
	for npc in ordem:
		assert_object(VisualDuelista.do_npc(npc)).override_failure_message("sem visual: " + npc.id).is_not_null()


func test_cada_visual_gera_malha_com_esqueleto() -> void:
	var ossos := ConstrutorDuelista.ossos(null).size()
	for npc in Dados.npcs_em_ordem():
		var v := VisualDuelista.do_npc(npc)
		var malhas := ConstrutorDuelista.construir(v, VisualDuelista.cor_do_npc(npc, v))
		var corpo: ArrayMesh = malhas["corpo"]
		var detalhes: ArrayMesh = malhas["detalhes"]
		assert_int(corpo.get_surface_count()).is_equal(1)
		assert_int(detalhes.get_surface_count()).is_equal(1)
		var arr := corpo.surface_get_arrays(0)
		var n := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		assert_int(n).override_failure_message("%s: %d vértices" % [npc.id, n]).is_greater(1500)
		assert_int((arr[Mesh.ARRAY_COLOR] as PackedColorArray).size()).is_equal(n)
		# Cada vértice preso a um osso que existe.
		var o: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		assert_int(o.size()).is_equal(n * 4)
		for k in range(0, o.size(), 4):
			assert_bool(o[k] >= 0 and o[k] < ossos).is_true()
		# A figura fica em pé: os pés tocam o chão e a cabeça passa de 1,6 m (antes da escala da cena).
		var caixa := corpo.get_aabb()
		assert_float(caixa.position.y).is_between(-0.1, 0.02)
		assert_float(caixa.end.y).is_greater(1.9)


func test_seis_visuais_geram_figuras_diferentes() -> void:
	var assinaturas := {}
	for npc in Dados.npcs_em_ordem():
		var v := VisualDuelista.do_npc(npc)
		var arr := (ConstrutorDuelista.construir(v, VisualDuelista.cor_do_npc(npc, v))["corpo"] as ArrayMesh) \
			.surface_get_arrays(0)
		var cores: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var soma := Color(0, 0, 0, 0)
		for c in cores:
			soma += c
		var chave := "%d|%.1f|%.1f|%.1f" % [cores.size(), soma.r, soma.g, soma.b]
		assert_bool(assinaturas.has(chave)).override_failure_message("%s igual a %s" % [npc.id,
			assinaturas.get(chave, "")]).is_false()
		assinaturas[chave] = npc.id
	assert_int(assinaturas.size()).is_equal(6)


func test_silhuetas_de_longe_sao_diferentes() -> void:
	# Cada rival muda algo que se vê de longe: cabelo, cobertura, manto ou objeto.
	var combinacoes := {}
	for v in _visuais():
		combinacoes["%s|%s|%s|%s" % [v.cabelo, v.cobertura, v.manto, v.objeto]] = true
	assert_int(combinacoes.size()).is_equal(6)


func test_poses_de_espera_e_gesto_mexem_os_bracos() -> void:
	var o := ConstrutorDuelista.Osso
	for v in _visuais():
		var p := PosesDuelista.espera(v.espera, 1.0, 0.0)
		assert_bool(p.has(o.BRACO_DIR) and p.has(o.BRACO_ESQ)).is_true()
		var g := PosesDuelista.gesto(v.gesto, 0.5)
		assert_bool(g.is_empty()).override_failure_message("gesto vazio: " + v.gesto).is_false()


func test_espera_respira_com_o_tempo() -> void:
	var o := ConstrutorDuelista.Osso
	var a := PosesDuelista.espera("maos_atras", 0.0, 0.0)
	var b := PosesDuelista.espera("maos_atras", 0.7, 0.0)
	assert_bool((a[o.TRONCO] as Vector3).is_equal_approx(b[o.TRONCO])).is_false()
