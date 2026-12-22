extends GdUnitTestSuite
## Vento no capim alto das arenas (Perigo "mato"): só ele balança; o resto do cenário usa o mesmo shader parado.


func test_capim_da_arena_balanca() -> void:
	var p := Perigo.new()
	p.tipo = "mato"
	auto_free(p)
	add_child(p)
	var folhas := p.find_children("*", "MultiMeshInstance3D", true, false)
	assert_int(folhas.size()).is_equal(1)
	var mat := (folhas[0] as MultiMeshInstance3D).material_override as ShaderMaterial
	assert_float(mat.get_shader_parameter("forca_vento") as float).is_greater(0.0)
	assert_float(mat.get_shader_parameter("altura_vento") as float).is_equal_approx(Perigo.ALTURA_FOLHA, 0.001)


func test_folha_mantem_a_altura() -> void:
	var p := Perigo.new()
	p.tipo = "mato"
	auto_free(p)
	add_child(p)
	var mm := p.find_children("*", "MultiMeshInstance3D", true, false)[0] as MultiMeshInstance3D
	assert_float(mm.multimesh.mesh.get_aabb().end.y).is_equal_approx(Perigo.ALTURA_FOLHA, 0.01)


func test_resto_do_cenario_fica_parado() -> void:
	FormasCenario.material_capim(Perigo.ALTURA_FOLHA)
	assert_that(FormasCenario.material(false).get_shader_parameter("forca_vento")).is_null()
