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
	var modelo := auto_free(Dados.monstro(&"craguil").cena.instantiate()) as ModeloGlb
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


## Ondulação da fumaça (shaders/onda_fumaca.gdshaderinc): só liga em GLB com o canal UV2 "Onda" (o Fumarel); nas
## outras criaturas forca_onda fica no padrão 0 no toon e no contorno, e o contorno compartilhado não é alterado.
func test_modelo_sem_uv2_nao_ondula() -> void:
	var modelo := auto_free(Dados.monstro(&"craguil").cena.instantiate()) as ModeloGlb
	add_child(modelo)
	for no in modelo.find_children("*", "MeshInstance3D", true, false):
		assert_bool(ModeloGlb.tem_onda(no as MeshInstance3D)).is_false()
		var material := (no as MeshInstance3D).material_override as ShaderMaterial
		assert_float(float(material.get_shader_parameter(&"forca_onda") if material.get_shader_parameter(&"forca_onda") != null else 0.0)).is_equal(0.0)


func test_fumarel_ondula_a_fumaca_no_toon_e_no_contorno() -> void:
	var modelo := auto_free(Dados.monstro(&"fumarel").cena.instantiate()) as ModeloGlb
	add_child(modelo)
	var ligadas := 0
	for no in modelo.find_children("*", "MeshInstance3D", true, false):
		if not ModeloGlb.tem_onda(no as MeshInstance3D):
			continue
		var material := (no as MeshInstance3D).material_override as ShaderMaterial
		assert_float(float(material.get_shader_parameter(&"forca_onda"))).is_greater(0.0)
		var contorno := material.next_pass as ShaderMaterial
		assert_float(float(contorno.get_shader_parameter(&"forca_onda"))).is_greater(0.0)
		ligadas += 1
	assert_int(ligadas).is_greater(0)
	# O contorno em cache (compartilhado com cenário e outras criaturas) continua parado.
	var compartilhado := Efeitos.material_contorno(2.0) as ShaderMaterial
	var valor: Variant = compartilhado.get_shader_parameter(&"forca_onda")
	assert_float(0.0 if valor == null else float(valor)).is_equal(0.0)
