extends GdUnitTestSuite
## Tela Rivais (TelaRivais; production/planos/tela-rivais.md): a escada com um degrau por rival na situação dele, o
## painel do escolhido, a navegação, o mouse e a entrada pela Pausa.

var _nos: Array[Node] = []


func after_test() -> void:
	for n in _nos:
		if is_instance_valid(n):
			n.free()
	_nos.clear()


func _abrir(vencidos: Array[StringName] = [&"novato", &"duelista"],
		conhecidos: Array[StringName] = [&"andarilha", &"vigia"]) -> TelaRivais:
	var tela := (load("res://cenas/ui/rivais/tela_rivais.tscn") as PackedScene).instantiate() as TelaRivais
	add_child(tela)
	_nos.append(tela)
	tela.size = Vector2(1920, 1080)
	tela.abrir(vencidos, conhecidos)
	await get_tree().process_frame
	await get_tree().process_frame
	return tela


func _pausa(tipo: StringName, treino := false) -> MenuPausa:
	var m := (load("res://cenas/ui/menu_pausa.tscn") as PackedScene).instantiate() as MenuPausa
	add_child(m)
	_nos.append(m)
	m.abrir(tipo, treino)
	return m


func _acao(nome: StringName) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = nome
	e.pressed = true
	return e


func _indice(id: StringName) -> int:
	return Dados.npcs_em_ordem().find(Dados.npc(id))


func test_abre_no_proximo_desafio() -> void:
	var tela := await _abrir()
	assert_object(tela.rival()).is_same(Dados.npc(&"andarilha"))


func test_um_degrau_por_rival_cada_um_mais_alto_na_situacao_dele() -> void:
	var tela := await _abrir()
	var bases := tela.palco().bases()
	var ordem := Dados.npcs_em_ordem()
	assert_int(bases.size()).is_equal(ordem.size())
	for i in bases.size():
		assert_object(bases[i].npc).is_same(ordem[i])
		if i > 0:
			assert_float(bases[i].global_position.y).is_greater(bases[i - 1].global_position.y)
	assert_int(bases[_indice(&"novato")].estado).is_equal(MiniaturaRival.Estado.VENCIDO)
	assert_int(bases[_indice(&"andarilha")].estado).is_equal(MiniaturaRival.Estado.DISPONIVEL)
	assert_bool(bases[_indice(&"vigia")].desconhecido).is_false()
	assert_bool(bases[_indice(&"mestre")].desconhecido).is_true()


func test_todos_os_rivais_aparecem_ao_lado_do_painel() -> void:
	var tela := await _abrir()
	var livre := Rect2(0, 0, (tela.get_node(^"Painel") as Control).get_rect().position.x, 1080)
	for escolhido: int in [0, 5]:
		tela.escolher(escolhido)
		await get_tree().create_timer(0.8).timeout
		for i in 6:
			assert_bool(livre.encloses(tela.palco().retangulo(i))).override_failure_message(
					"rival %d fora: %s" % [i, tela.palco().retangulo(i)]).is_true()


func test_painel_mostra_fala_requisito_ou_pista() -> void:
	var tela := await _abrir()
	assert_str(tela.painel().texto_fala()).contains(Dados.npc(&"andarilha").fala_apresentacao)
	# Bloqueado cita o rival imediatamente anterior.
	tela.escolher(_indice(&"vigia"))
	assert_int(tela.painel().situacao).is_equal(EscadaNpcs.Situacao.BLOQUEADO)
	assert_str(tela.painel().texto_fala()).contains("Vença a Andarilha das Dunas")
	# Desconhecido: a criatura e o estilo em segredo, e onde procurar.
	tela.escolher(_indice(&"mestre"))
	assert_int(tela.painel().situacao).is_equal(EscadaNpcs.Situacao.DESCONHECIDO)
	assert_str(tela.painel().texto_fala()).contains("Procure na Costa das Marés")
	assert_str((tela.get_node(^"%Criatura") as Label).text).is_equal(PainelRival.SEGREDO)
	assert_str((tela.get_node(^"%Estilo") as Label).text).is_equal(PainelRival.SEGREDO)


func test_moldura_verde_so_no_vencido() -> void:
	var tela := await _abrir()
	var moldura := tela.get_node(^"%Painel") as PanelContainer
	for par: Array in [[&"novato", &"PainelVerde"], [&"andarilha", &"PainelOuro"], [&"duelista", &"PainelVerde"],
			[&"vigia", &"PainelOuro"], [&"mestre", &"PainelOuro"]]:
		tela.escolher(_indice(par[0]))
		assert_str(String(moldura.theme_type_variation)).override_failure_message(String(par[0])).is_equal(String(par[1]))


func test_coroa_so_na_cabeca_do_ultimo_e_abaixo_do_icone() -> void:
	var tela := await _abrir()
	var bases := tela.palco().bases()
	for i in bases.size():
		var coroa := bases[i].figura.esqueleto.get_node_or_null(^"Coroa") as BoneAttachment3D
		if i < bases.size() - 1:
			assert_object(coroa).is_null()
			continue
		var figura := bases[i].figura
		var cabeca := figura.esqueleto.global_transform * figura.esqueleto.get_bone_global_pose(ConstrutorDuelista.Osso.CABECA)
		assert_bool(coroa.global_position.is_equal_approx(cabeca.origin)).is_true()
		assert_float((bases[i].get_node(^"Selo") as Node3D).global_position.y).is_greater(cabeca.origin.y + 0.75)


func test_direcional_anda_pela_escada_e_da_a_volta() -> void:
	var tela := await _abrir([] as Array[StringName], [] as Array[StringName])
	var ordem := Dados.npcs_em_ordem()
	for i in range(1, ordem.size()):
		tela._unhandled_input(_acao(&"ui_right"))
		assert_object(tela.rival()).is_same(ordem[i])
	tela._unhandled_input(_acao(&"ui_right"))
	assert_object(tela.rival()).is_same(ordem[0])
	tela._unhandled_input(_acao(&"ui_left"))
	assert_object(tela.rival()).is_same(ordem[ordem.size() - 1])


func test_mouse_em_cima_do_rival_escolhe() -> void:
	var tela := await _abrir()
	for i: int in [4, 1]:
		tela.apontar(tela.palco().retangulo(i).get_center())
		assert_object(tela.rival()).is_same(Dados.npcs_em_ordem()[i])
		await get_tree().create_timer(0.6).timeout
	tela.apontar(Vector2(30, 1050))
	assert_object(tela.rival()).is_same(Dados.npcs_em_ordem()[1])


func test_layout_estavel_e_letras_de_ao_menos_18_px() -> void:
	var tela := await _abrir()
	var painel := tela.get_node(^"Painel") as Control
	var antes := painel.get_global_rect()
	for i in 6:
		tela.escolher(i)
		await get_tree().process_frame
		await get_tree().process_frame
		assert_bool(painel.get_global_rect().is_equal_approx(antes)).override_failure_message("painel mudou em %d" % i).is_true()
		for l in tela.find_children("*", "Label", true, false):
			assert_int((l as Label).get_theme_font_size(&"font_size")).is_greater_equal(18)


func test_pausa_abre_os_rivais_e_b_fecha_so_eles() -> void:
	var m := _pausa(&"salao")
	var retomou: Array[int] = []
	m.continuar_pedido.connect(func() -> void: retomou.append(1))
	(m.get_node(^"%Rivais") as Button).pressed.emit()
	assert_object(m.rivais_aberta()).is_not_null()
	assert_bool(m.menu_visivel()).is_false()
	m.rivais_aberta()._unhandled_input(_acao(&"ui_cancel"))
	await get_tree().process_frame
	assert_object(m.rivais_aberta()).is_null()
	assert_bool(m.menu_visivel()).is_true()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(m.get_node(^"%Rivais"))
	assert_array(retomou).is_empty()


func test_botao_rivais_nao_aparece_na_luta_nem_no_treino() -> void:
	assert_bool((_pausa(&"regiao").get_node(^"%Rivais") as Button).visible).is_true()
	assert_bool((_pausa(&"luta").get_node(^"%Rivais") as Button).visible).is_false()
	assert_bool((_pausa(&"regiao", true).get_node(^"%Rivais") as Button).visible).is_false()
