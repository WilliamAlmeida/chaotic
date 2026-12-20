extends GdUnitTestSuite
## O rastro da esquiva (Fantasma) copia a silhueta do monstro, não uma cápsula (playtest 2026-12-19).

const CENA_FANTASMA := "res://cenas/efeitos/fantasma.tscn"


func _fantasma() -> Fantasma:
	var f := (load(CENA_FANTASMA) as PackedScene).instantiate() as Fantasma
	add_child(f)
	auto_free(f)
	return f


func _malhas(no: Node) -> Array[Node]:
	return no.find_children("*", "MeshInstance3D", true, false)


func test_fantasma_copia_as_malhas_do_modelo_com_esqueleto() -> void:
	# Arrange: um monstro importado (GLB, malha com esqueleto).
	var modelo := (load("res://cenas/monstros/abissarca.tscn") as PackedScene).instantiate() as Node3D
	add_child(modelo)
	auto_free(modelo)
	await get_tree().process_frame
	var f := _fantasma()
	# Act
	var copiou := f.copiar(modelo, Color.CYAN, 0.3)
	# Assert: uma cópia por malha visível, e a cápsula sumiu.
	var visiveis := _malhas(modelo).filter(func(m: Node) -> bool:
		return (m as MeshInstance3D).mesh != null and (m as MeshInstance3D).is_visible_in_tree())
	assert_bool(copiou).is_true()
	assert_object(f.mesh).is_null()
	assert_int(_malhas(f).size()).is_equal(visiveis.size())
	assert_bool(f.get_child(0) is MeshInstance3D and (f.get_child(0) as MeshInstance3D).mesh is not CapsuleMesh).is_true()


func test_fantasma_copia_modelo_de_primitivas_no_mesmo_lugar() -> void:
	# Arrange
	var modelo := Node3D.new()
	add_child(modelo)
	auto_free(modelo)
	var corpo := MeshInstance3D.new()
	corpo.mesh = BoxMesh.new()
	corpo.position = Vector3(0, 1, 0)
	modelo.add_child(corpo)
	var f := _fantasma()
	# Act
	f.copiar(modelo, Color.CYAN, 0.3)
	# Assert
	var copia := f.get_child(0) as MeshInstance3D
	assert_object(copia.mesh).is_same(corpo.mesh)
	assert_vector(copia.global_position).is_equal_approx(corpo.global_position, Vector3.ONE * 0.001)


func test_fantasma_sem_malha_cai_na_capsula() -> void:
	# Arrange
	var vazio := Node3D.new()
	add_child(vazio)
	auto_free(vazio)
	var f := _fantasma()
	# Act
	var copiou := f.copiar(vazio, Color.CYAN, 0.3)
	f.iniciar(Color.CYAN, 1.8, 0.3)
	# Assert
	assert_bool(copiou).is_false()
	assert_object(f.mesh).is_instanceof(CapsuleMesh)
