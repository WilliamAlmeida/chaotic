extends GdUnitTestSuite
## Transparência do Explorador com duas fontes (câmera perto demais e escondido no capim): vale a maior, e uma
## fonte não apaga a outra (pedido de 2026-12-12; camera-terceira-pessoa.md, regra 7; percepcao-e-furtividade.md,
## regra 3).

const CENA_EXPLORADOR := "res://cenas/mundo/explorador.tscn"
const T_CAMERA := 0.6
const T_ESCONDIDO := 0.35


func test_combinada_e_o_maximo_das_duas_fontes() -> void:
	assert_float(Explorador.transparencia_combinada(0.0, 0.0)).is_equal(0.0)
	assert_float(Explorador.transparencia_combinada(T_CAMERA, 0.0)).is_equal(T_CAMERA)
	assert_float(Explorador.transparencia_combinada(0.0, T_ESCONDIDO)).is_equal(T_ESCONDIDO)
	assert_float(Explorador.transparencia_combinada(T_CAMERA, T_ESCONDIDO)).is_equal(T_CAMERA)
	assert_float(Explorador.transparencia_combinada(0.2, T_ESCONDIDO)).is_equal(T_ESCONDIDO)
	assert_float(Explorador.transparencia_combinada(1.5, 0.0)).is_equal(1.0)


func test_camera_desligando_nao_apaga_o_escondido() -> void:
	var expl: Explorador = auto_free((load(CENA_EXPLORADOR) as PackedScene).instantiate()) as Explorador
	add_child(expl)
	expl.set_process(false)
	var peca := expl.get_node(^"Malha").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	expl.definir_transparencia_escondido(T_ESCONDIDO)
	expl.definir_transparencia_camera(T_CAMERA)
	assert_float(expl.transparencia_atual()).is_equal(T_CAMERA)
	assert_float((peca.material_override as StandardMaterial3D).albedo_color.a).is_equal_approx(1.0 - T_CAMERA, 0.001)
	# A câmera se afasta: o corpo continua no alfa do escondido, não volta ao opaco.
	expl.definir_transparencia_camera(0.0)
	assert_float(expl.transparencia_atual()).is_equal(T_ESCONDIDO)
	assert_float((peca.material_override as StandardMaterial3D).albedo_color.a).is_equal_approx(
			1.0 - T_ESCONDIDO, 0.001)
	# Sai do esconderijo com a câmera longe: volta o material original.
	expl.definir_transparencia_escondido(0.0)
	assert_object(peca.material_override).is_null()
	remove_child(expl)


func test_escondido_no_capim_fica_transparente_com_fade() -> void:
	var expl: Explorador = auto_free((load(CENA_EXPLORADOR) as PackedScene).instantiate()) as Explorador
	add_child(expl)
	expl.zonas_capim = [Vector4(0, 0, 0, 2.0)]
	expl.global_position = Vector3.ZERO
	expl.agachado = true
	assert_bool(expl.escondido()).is_true()
	expl._process(0.016)
	var meio := expl.transparencia_atual()
	assert_float(meio).is_greater(0.0)
	assert_float(meio).is_less(expl.ajustes.transparencia_escondido)
	for i: int in 120:
		expl._process(0.016)
	assert_float(expl.transparencia_atual()).is_equal_approx(expl.ajustes.transparencia_escondido, 0.001)
	expl.agachado = false
	for i: int in 120:
		expl._process(0.016)
	assert_float(expl.transparencia_atual()).is_equal(0.0)
	remove_child(expl)
