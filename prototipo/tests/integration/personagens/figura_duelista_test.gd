extends GdUnitTestSuite
## Figura 3D dos rivais (plano de finalização v1, G1): monta o esqueleto, anima a espera, toca o gesto de escolhido e
## apaga em holograma ou silhueta.

var _figuras: Array[Node] = []


func after_test() -> void:
	for f in _figuras:
		if is_instance_valid(f):
			f.free()
	_figuras.clear()


func _figura(id: StringName) -> FiguraDuelista:
	var f := FiguraDuelista.do_npc(Dados.npc(id))
	add_child(f)
	_figuras.append(f)
	return f


func test_cada_rival_monta_esqueleto_e_malhas() -> void:
	for npc in Dados.npcs_em_ordem():
		var f := _figura(StringName(npc.id))
		assert_int(f.esqueleto.get_bone_count()).is_equal(ConstrutorDuelista.NOMES_OSSOS.size())
		var corpo := f.get_node(^"Esqueleto/Corpo") as MeshInstance3D
		assert_object(corpo.mesh).is_not_null()
		assert_object(corpo.skin).is_not_null()


func test_espera_mexe_os_ossos_com_o_tempo() -> void:
	var f := _figura(&"novato")
	f.definir_animar(false)
	f.posar(0.3)
	var antes := f.esqueleto.get_bone_pose_rotation(ConstrutorDuelista.Osso.TRONCO)
	f.posar(1.1)
	var depois := f.esqueleto.get_bone_pose_rotation(ConstrutorDuelista.Osso.TRONCO)
	assert_bool(antes.is_equal_approx(depois)).is_false()


func test_gesto_escolhido_muda_a_pose_e_termina() -> void:
	var f := _figura(&"campeao")
	f.definir_animar(false)
	f.posar(2.0)
	var braco := ConstrutorDuelista.Osso.BRACO_DIR
	var parado := f.esqueleto.get_bone_pose_rotation(braco)
	f.posar(2.0, 0.5)
	assert_bool(f.esqueleto.get_bone_pose_rotation(braco).is_equal_approx(parado)).is_false()
	f.definir_animar(true)
	f.gesto_escolhido()
	assert_bool(f.em_gesto()).is_true()
	f._process(f.duracao_gesto + 0.1)
	assert_bool(f.em_gesto()).is_false()


func test_cajado_fica_em_pe() -> void:
	var f := _figura(&"vigia")
	f.definir_animar(false)
	f.posar(3.0, 0.4)
	var objeto := f.esqueleto.get_bone_global_pose(ConstrutorDuelista.Osso.OBJETO)
	# O eixo do cajado aponta para cima (pouca inclinação), qualquer que seja a pose do braço.
	assert_float(objeto.basis.y.normalized().dot(Vector3.UP)).is_greater(0.97)


func test_holograma_e_silhueta_trocam_o_material() -> void:
	var f := _figura(&"mestre")
	var corpo := f.get_node(^"Esqueleto/Corpo") as MeshInstance3D
	assert_object(corpo.material_override).is_null()
	f.definir_aparencia(FiguraDuelista.Aparencia.HOLOGRAMA)
	assert_object(corpo.material_override).is_not_null()
	f.definir_aparencia(FiguraDuelista.Aparencia.SILHUETA)
	assert_object(corpo.material_override).is_not_null()
	f.definir_aparencia(FiguraDuelista.Aparencia.NORMAL)
	assert_object(corpo.material_override).is_null()


func test_retratos_dos_rivais_existem() -> void:
	for npc in Dados.npcs_em_ordem():
		for enq: String in ["rosto", "corpo"]:
			assert_bool(ResourceLoader.exists(RetratoDuelista.caminho(npc.id, enq))) \
				.override_failure_message("falta " + RetratoDuelista.caminho(npc.id, enq)).is_true()
		assert_object(RetratoDuelista.textura(npc)).is_not_null()
