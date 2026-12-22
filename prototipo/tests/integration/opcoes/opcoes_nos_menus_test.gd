extends GdUnitTestSuite
## O painel Opções é o mesmo na tela inicial e na Pausa: abre por um botão "Opções", B fecha só ele e o foco volta ao
## botão. A Pausa não perdeu nada do que a coluna "Ajustes" tinha (som, mira, tremor e flash).

const CAMINHO := "user://teste_preferencias_opcoes_menus.cfg"

var _telas: Array[Node] = []


func before_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = CAMINHO
	Preferencias.recarregar()


func after_test() -> void:
	for t in _telas:
		if is_instance_valid(t):
			t.free()
	_telas.clear()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = ""
	Preferencias.recarregar()


func _abrir(caminho: String) -> Node:
	var no := (load(caminho) as PackedScene).instantiate()
	add_child(no)
	_telas.append(no)
	return no


func _b() -> InputEventAction:
	var e := InputEventAction.new()
	e.action = &"ui_cancel"
	e.pressed = true
	return e


func _foco() -> Control:
	return get_viewport().gui_get_focus_owner()


func test_tela_inicial_tem_o_botao_opcoes_que_abre_o_painel() -> void:
	var tela := _abrir("res://cenas/ui/tela_inicial.tscn") as TelaInicial
	tela.configurar(true, "Save de teste")
	var botao: Button = tela.get_node("%Opcoes")
	assert_str(botao.text).is_equal("Opções")
	botao.pressed.emit()
	assert_bool(tela.painel_opcoes().aberto()).is_true()
	assert_object(_foco()).is_same(tela.painel_opcoes().slider(&"geral"))
	# O menu sai de baixo (não sobra título nem botão atrás do painel).
	assert_bool((tela.get_node("%Moldura") as Control).is_visible_in_tree()).is_false()


func test_tela_inicial_b_fecha_as_opcoes_e_devolve_o_foco_ao_botao() -> void:
	var tela := _abrir("res://cenas/ui/tela_inicial.tscn") as TelaInicial
	tela.configurar(false)
	tela.abrir_opcoes()
	get_viewport().push_input(_b())
	assert_bool(tela.painel_opcoes().aberto()).is_false()
	assert_bool((tela.get_node("%Moldura") as Control).is_visible_in_tree()).is_true()
	assert_object(_foco()).is_same(tela.get_node("%Opcoes"))


func test_tela_inicial_foco_perdido_volta_ao_painel_aberto() -> void:
	var tela := _abrir("res://cenas/ui/tela_inicial.tscn") as TelaInicial
	tela.configurar(true)
	tela.abrir_opcoes()
	_foco().release_focus()
	tela.foco_inicial()
	assert_object(_foco()).is_same(tela.painel_opcoes().slider(&"geral"))


func test_tela_inicial_com_opcoes_nao_pede_confirmacao_nem_emite_pedidos() -> void:
	var tela := _abrir("res://cenas/ui/tela_inicial.tscn") as TelaInicial
	tela.configurar(true)
	var pedidos: Array[int] = []
	tela.novo_jogo_pedido.connect(func() -> void: pedidos.append(1))
	tela.continuar_pedido.connect(func() -> void: pedidos.append(2))
	tela.sair_pedido.connect(func() -> void: pedidos.append(3))
	tela.abrir_opcoes()
	assert_array(pedidos).is_empty()
	assert_bool(tela.confirmacao_aberta()).is_false()


func test_pausa_tem_o_botao_opcoes_e_so_a_tag_do_a_no_item_em_foco() -> void:
	var menu := _abrir("res://cenas/ui/menu_pausa.tscn") as MenuPausa
	menu.abrir(&"salao")
	await get_tree().process_frame
	assert_str((menu.get_node("%Opcoes") as Button).text).is_equal("Opções")
	# Menu em lista (2026-12-22): sem a tag fixa do Esc/B; só a do Enter/A, no item com o foco.
	assert_object((menu.get_node("%Continuar") as Button).get_node_or_null(^"Glifo")).is_null()
	assert_bool((menu.get_node("%Continuar/GlifoFoco") as Control).visible).is_true()
	assert_bool((menu.get_node("%Opcoes/GlifoFoco") as Control).visible).is_false()
	(menu.get_node("%Opcoes") as Button).grab_focus()
	assert_bool((menu.get_node("%Continuar/GlifoFoco") as Control).visible).is_false()
	assert_bool((menu.get_node("%Opcoes/GlifoFoco") as Control).visible).is_true()
	# Sem a barra de dicas "Confirmar / Voltar ao jogo" da versão antiga.
	assert_object(menu.get_node_or_null(^"Barra")).is_null()


func test_pausa_mantem_tudo_o_que_a_coluna_ajustes_tinha() -> void:
	var menu := _abrir("res://cenas/ui/menu_pausa.tscn") as MenuPausa
	menu.abrir(&"regiao")
	var opcoes := menu.abrir_opcoes()
	for id: StringName in [&"musica", &"efeitos", &"interface"]:
		assert_object(opcoes.slider(id)).is_not_null()
	assert_str(opcoes.texto_lado_mira()).is_not_empty()
	assert_str(opcoes.texto_efeitos_tela()).is_not_empty()


func test_botao_novo_na_pausa_ganha_a_tag_do_a_sem_mexer_no_codigo() -> void:
	# Contrato de extensão (o Bestiário entra assim): um ItemMenu filho de Botoes na cena já recebe a tag do A.
	var menu := _abrir("res://cenas/ui/menu_pausa.tscn") as MenuPausa
	for b: Button in [menu.get_node("%Opcoes"), menu.get_node("%Guia"), menu.get_node("%Sair"),
			menu.get_node("%VoltarSalao")]:
		assert_object(b.get_node_or_null(^"GlifoFoco")).is_not_null()
