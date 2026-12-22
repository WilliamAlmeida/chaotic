extends GdUnitTestSuite
## Dissolver do cenário (FormasCenario.material_dissolvido): cópia do material que se desfaz, sem mexer no original.


func test_copia_dissolve_com_o_contorno_e_poupa_o_original() -> void:
	var original := FormasCenario.material(true)
	var copia := FormasCenario.material_dissolvido(original)
	assert_object(copia).is_not_null()
	FormasCenario.dissolver(copia, 0.5)
	assert_float(copia.get_shader_parameter("dissolver") as float).is_equal_approx(0.5, 0.001)
	assert_float((copia.next_pass as ShaderMaterial).get_shader_parameter("dissolver") as float).is_equal_approx(0.5, 0.001)
	assert_object(copia.shader).is_not_same(original.shader)
	assert_object(original.next_pass).is_not_same(copia.next_pass)
	assert_that(original.get_shader_parameter("dissolver")).is_null()


func test_nevoa_dissolve() -> void:
	assert_object(FormasCenario.material_dissolvido(FormasCenario.material_nevoa(Color.WHITE))).is_not_null()


func test_material_sem_variante_devolve_nulo() -> void:
	assert_object(FormasCenario.material_dissolvido(null)).is_null()
	assert_object(FormasCenario.material_dissolvido(StandardMaterial3D.new())).is_null()


func test_poca_monta_as_particulas_de_cada_tipo() -> void:
	for caso: Array in [["lava", ["Bolhas", "Fagulhas", "Fumaca"]], ["agua", ["Ondulacoes", "Respingos"]]]:
		var pai: Node3D = auto_free(Node3D.new())
		ParticulasPoca.montar(pai, caso[0], 2.0)
		var nomes: Array = pai.get_children().map(func(n: Node) -> String: return n.name)
		assert_array(nomes).contains_exactly(caso[1])


func test_agua_so_respinga_quando_alguem_pisa() -> void:
	var pai: Node3D = auto_free(Node3D.new())
	add_child(pai)
	ParticulasPoca.montar(pai, "agua", 2.0)
	var respingos := pai.get_node(^"Respingos") as ParticulasPoca.Respingos
	var gotas := func() -> int: return respingos.find_children("*", "CPUParticles3D", true, false).size()
	assert_int(gotas.call()).is_equal(0)
	var corpo: CharacterBody3D = auto_free(CharacterBody3D.new())
	add_child(corpo)
	var corpos: Array[Node3D] = [corpo]
	# Encostou na beira, mas o centro ainda está fora: seco.
	corpo.position.x = 1.9
	respingos.atualizar(corpos)
	assert_int(gotas.call()).is_equal(0)
	corpo.position.x = 0.0
	respingos.atualizar(corpos)
	var ao_entrar: int = gotas.call()
	assert_int(ao_entrar).is_greater(0)
	# Parado não respinga de novo; andou uma passada, respinga.
	respingos.atualizar(corpos)
	assert_int(gotas.call()).is_equal(ao_entrar)
	corpo.position.x = ParticulasPoca.Respingos.PASSADA + 0.05
	respingos.atualizar(corpos)
	assert_int(gotas.call()).is_greater(ao_entrar)
