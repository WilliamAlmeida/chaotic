extends GdUnitTestSuite
## Aura do auge (aura_auge.gd): coluna larga que envolve a criatura (raio 0,8× o tamanho, ~6 m), anel no chão do
## tamanho dela, faíscas e, de longe (além de 40 m), só o feixe alto e fino. A dica do HUD sai uma vez por sessão.

const TAMANHO := 2.0


func _montada(tamanho: float) -> AuraAuge:
	var a := AuraAuge.criar(1.0, tamanho)
	add_child(a)
	return a


func test_coluna_envolve_a_criatura_e_e_mais_baixa_que_o_feixe_antigo() -> void:
	var a := _montada(TAMANHO)
	var cil := (a.get_node(^"Coluna") as MeshInstance3D).mesh as CylinderMesh
	assert_float(cil.bottom_radius).is_equal_approx(0.8 * TAMANHO, 0.001)
	# Mais larga que a metade do tamanho: a criatura fica por dentro.
	assert_float(cil.top_radius).is_greater(TAMANHO * 0.5)
	assert_float(cil.height).is_equal_approx(6.0, 0.001)
	a.free()


func test_anel_do_tamanho_da_criatura_e_faiscas_subindo() -> void:
	var a := _montada(TAMANHO)
	assert_float(a.raio_anel() * 2.0).is_between(TAMANHO * 0.9, TAMANHO * 1.5)
	var f := a.get_node(^"Faiscas") as CPUParticles3D
	assert_vector(f.direction).is_equal(Vector3.UP)
	assert_float(f.initial_velocity_min).is_greater(0.0)
	a.free()


func test_perto_e_longe_se_revezam_pela_distancia() -> void:
	var a := _montada(TAMANHO)
	for nome: String in ["Coluna", "Anel", "Faiscas"]:
		var g := a.get_node(NodePath(nome)) as GeometryInstance3D
		assert_float(g.visibility_range_begin).is_equal(0.0)
		assert_float(g.visibility_range_end).is_equal(a.alcance_perto + a.margem_troca)
		assert_int(g.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var feixe := a.get_node(^"Feixe") as MeshInstance3D
	assert_float(feixe.visibility_range_begin).is_equal(40.0)
	assert_float((feixe.mesh as QuadMesh).size.y).is_greater(20.0)
	a.free()


func test_mede_o_modelo_do_pai_quando_sem_tamanho() -> void:
	var pai := Node3D.new()
	var corpo := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(1.5, 1.2, 2.5)
	corpo.mesh = caixa
	corpo.position.y = 0.6
	pai.add_child(corpo)
	add_child(pai)
	var a := AuraAuge.criar(1.0)
	pai.add_child(a)
	assert_float(a.tamanho).is_equal_approx(2.5, 0.01)
	assert_float(a.altura_criatura).is_equal_approx(1.2, 0.01)
	pai.free()


func test_dica_do_auge_zera_e_comeca_nao_dada() -> void:
	HudExploracao.zerar_dica_auge()
	assert_bool(HudExploracao.dica_auge_dada()).is_false()
	assert_str(HudExploracao.DICA_AUGE).contains("auge")
