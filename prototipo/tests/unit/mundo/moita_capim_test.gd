extends GdUnitTestSuite
## Capim alto (MoitaCapim): lâmina que afina na ponta com poucos vértices, mesma quantidade de lâminas, shader
## próprio sem sombras e a zona de esconderijo da Percepção.


func test_lamina_tem_poucos_vertices_e_afina_na_ponta() -> void:
	var malha := MoitaCapim.malha_lamina()
	var arrays := malha.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	assert_int(v.size()).is_equal(7)
	assert_int((arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size()).is_equal(15)
	# Largura na base maior que perto da ponta; a ponta é um vértice só, na altura 1.
	assert_float(absf(v[1].x - v[0].x)).is_greater(absf(v[5].x - v[4].x))
	assert_float(v[6].x).is_equal(0.0)
	assert_float(v[6].y).is_equal(1.0)


func test_moita_mantem_quantidade_zona_e_shader() -> void:
	var moita: MoitaCapim = auto_free(MoitaCapim.new())
	moita.name = "CapimTeste"
	moita.quantidade = 55
	moita.raio = 2.0
	moita.position = Vector3(3, 1, -4)
	add_child(moita)
	assert_int(moita.multimesh.instance_count).is_equal(55)
	assert_bool(moita.is_in_group(MoitaCapim.GRUPO)).is_true()
	assert_vector(moita.zona()).is_equal(Vector4(3, 1, -4, 2.0))
	assert_object((moita.material_override as ShaderMaterial).shader).is_same(MoitaCapim.SHADER)
	assert_int(moita.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	remove_child(moita)


func test_cor_da_lamina_varia_perto_da_cor_da_moita() -> void:
	var base := Color(0.3, 0.5, 0.24)
	var escura := MoitaCapim.cor_lamina(base, 0.0, 0.5, 0.25)
	var clara := MoitaCapim.cor_lamina(base, 1.0, 0.5, 0.75)
	assert_float(escura.v).is_less(base.v)
	assert_float(clara.v).is_greater(base.v)
	assert_float(escura.a).is_equal(0.25)
	assert_float(absf(clara.h - base.h)).is_less(0.01)
