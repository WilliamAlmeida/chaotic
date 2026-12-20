extends GdUnitTestSuite
## ModeloGlb liga a textura pintada no shader toon só quando o material do GLB traz textura de cor (Pirocanto feito
## no Blender); os modelos de cor de vértice pura ficam como estavam (usar_textura desligado).


func _malha_com(material: Material) -> MeshInstance3D:
	var malha := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.material = material
	malha.mesh = caixa
	return auto_free(malha)


func test_textura_do_glb_acha_a_textura_de_cor_do_material() -> void:
	var material := StandardMaterial3D.new()
	var textura := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGB8))
	material.albedo_texture = textura
	assert_object(ModeloGlb.textura_do_glb(_malha_com(material))).is_same(textura)


func test_sem_textura_devolve_nulo() -> void:
	assert_object(ModeloGlb.textura_do_glb(_malha_com(StandardMaterial3D.new()))).is_null()
	assert_object(ModeloGlb.textura_do_glb(_malha_com(null))).is_null()


func test_modelo_de_cor_de_vertice_fica_sem_textura() -> void:
	var modelo := auto_free(Dados.monstro(&"fumarel").cena.instantiate()) as ModeloGlb
	add_child(modelo)
	for no in modelo.find_children("*", "MeshInstance3D", true, false):
		var material := (no as MeshInstance3D).material_override as ShaderMaterial
		assert_bool(material.get_shader_parameter(&"usar_textura") == true).is_false()


func test_pirocanto_do_blender_liga_a_textura_pintada() -> void:
	var modelo := auto_free(Dados.monstro(&"pirocanto").cena.instantiate()) as ModeloGlb
	add_child(modelo)
	var ligadas := 0
	for no in modelo.find_children("*", "MeshInstance3D", true, false):
		var material := (no as MeshInstance3D).material_override as ShaderMaterial
		if material.get_shader_parameter(&"usar_textura") == true:
			assert_object(material.get_shader_parameter(&"textura_base")).is_not_null()
			ligadas += 1
	assert_int(ligadas).is_greater(0)
