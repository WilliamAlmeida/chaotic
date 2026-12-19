extends GdUnitTestSuite
## Pausa (playtest de 2026-12-12): botão "Guia de controles", Opções (ombro da câmera, tremor e flash; o painel em si
## é testado em tests/integration/opcoes) e o foco do menu.

const CAMINHO := "user://teste_preferencias_pausa.cfg"

var _menu: MenuPausa


func before_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = CAMINHO
	Preferencias.recarregar()
	_menu = (load("res://cenas/ui/menu_pausa.tscn") as PackedScene).instantiate() as MenuPausa
	add_child(_menu)
	_menu.abrir(&"regiao")


func after_test() -> void:
	_menu.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = ""
	Preferencias.recarregar()


func test_guia_abre_com_os_controles_da_cena_e_volta_ao_menu() -> void:
	var guia := _menu.abrir_guia()
	await get_tree().process_frame
	assert_object(_menu.guia_aberto()).is_same(guia)
	assert_str(String(guia.cena)).is_equal("regiao")
	assert_bool(_menu.menu_visivel()).is_false()
	guia.fechar()
	await get_tree().process_frame
	assert_object(_menu.guia_aberto()).is_null()
	assert_bool(_menu.menu_visivel()).is_true()


func test_ombro_da_mira_alterna_e_fica_gravado() -> void:
	var opcoes := _menu.abrir_opcoes()
	assert_str(opcoes.texto_lado_mira()).contains("direito")
	opcoes.alternar_lado_mira()
	assert_str(opcoes.texto_lado_mira()).contains("esquerdo")
	Preferencias.recarregar()
	assert_float(Preferencias.lado_mira()).is_equal(Preferencias.LADO_ESQUERDO)
	opcoes.alternar_lado_mira()
	assert_float(Preferencias.lado_mira()).is_equal(Preferencias.LADO_DIREITO)


func test_tremor_e_flash_alterna_normal_reduzido_desligado_e_fica_gravado() -> void:
	var opcoes := _menu.abrir_opcoes()
	assert_str(opcoes.texto_efeitos_tela()).is_equal("Normal")
	opcoes.alternar_efeitos_tela()
	assert_str(opcoes.texto_efeitos_tela()).is_equal("Reduzido")
	Preferencias.recarregar()
	assert_float(Preferencias.intensidade_efeitos()).is_equal(0.5)
	opcoes.alternar_efeitos_tela()
	assert_str(opcoes.texto_efeitos_tela()).is_equal("Desligado")
	assert_float(Preferencias.intensidade_efeitos()).is_equal(0.0)
	opcoes.alternar_efeitos_tela()
	assert_str(opcoes.texto_efeitos_tela()).is_equal("Normal")
	assert_float(Preferencias.intensidade_efeitos()).is_equal(1.0)


func test_tremor_desligado_nao_desloca_a_lente() -> void:
	# A Batalha multiplica o tremor e o soco de FOV pela preferência; com 0 nada acontece.
	Preferencias.definir_intensidade_efeitos(0.0)
	var b: Batalha = auto_free(Batalha.new())
	b.ajustes = AjustesCombate.new()
	b.juice = AjustesJuice.new()
	b.tremer(0.3)
	b.socar_fov(5.0)
	assert_float(b._tremor).is_equal(0.0)
	assert_float(b._soco_fov).is_equal(0.0)
	Preferencias.definir_intensidade_efeitos(1.0)


func test_camera_vai_para_o_outro_ombro() -> void:
	var camera := (load("res://cenas/camera_orbita.tscn") as PackedScene).instantiate() as CameraOrbita
	var alvo := Node3D.new()
	add_child(alvo)
	add_child(camera)
	camera.iniciar_exploracao(alvo, 0.0)
	assert_float(camera.camera.position.x).is_greater(0.0)
	Preferencias.definir_lado_mira(Preferencias.LADO_ESQUERDO)
	camera.iniciar_exploracao(alvo, 0.0)
	assert_float(camera.camera.position.x).is_less(0.0)
	camera.free()
	alvo.free()


func _b() -> InputEventAction:
	var e := InputEventAction.new()
	e.action = &"ui_cancel"
	e.pressed = true
	return e


func test_b_com_o_guia_aberto_fecha_so_o_guia_e_depois_retoma() -> void:
	var retomou := [0]
	_menu.continuar_pedido.connect(func() -> void: retomou[0] += 1)
	_menu.abrir_guia()
	await get_tree().process_frame
	get_viewport().push_input(_b())
	await get_tree().process_frame
	assert_object(_menu.guia_aberto()).is_null()
	assert_int(retomou[0]).is_equal(0)
	get_viewport().push_input(_b())
	await get_tree().process_frame
	assert_int(retomou[0]).is_equal(1)


func test_opcoes_abrem_por_cima_do_menu_e_b_fecha_so_elas() -> void:
	var retomou := [0]
	_menu.continuar_pedido.connect(func() -> void: retomou[0] += 1)
	var opcoes := _menu.abrir_opcoes()
	await get_tree().process_frame
	assert_bool(opcoes.aberto()).is_true()
	assert_bool(_menu.menu_visivel()).is_false()
	get_viewport().push_input(_b())
	await get_tree().process_frame
	assert_bool(opcoes.aberto()).is_false()
	assert_bool(_menu.menu_visivel()).is_true()
	assert_int(retomou[0]).is_equal(0)
	# O foco volta ao botão Opções; com o menu à vista de novo, B retoma o jogo.
	assert_object(_menu.botao_focado()).is_same(_menu.get_node(^"%Opcoes"))
	get_viewport().push_input(_b())
	await get_tree().process_frame
	assert_int(retomou[0]).is_equal(1)


func test_foco_inicial_com_as_opcoes_abertas_vai_para_elas() -> void:
	var opcoes := _menu.abrir_opcoes()
	_menu.botao_focado().release_focus()
	_menu.foco_inicial()
	assert_object(_menu.botao_focado()).is_same(opcoes.slider(&"geral"))


func test_glifo_de_confirmar_segue_o_botao_em_foco() -> void:
	await get_tree().process_frame
	assert_object(_menu.item_em_foco()).is_same(_menu.botao_focado())


func test_subtitulo_mostra_o_local_da_pausa() -> void:
	assert_str((_menu.get_node(^"%Local") as Label).text).is_equal("Região")
	_menu.abrir(&"luta", true)
	assert_str((_menu.get_node(^"%Local") as Label).text).is_equal("Sala de Treino")
