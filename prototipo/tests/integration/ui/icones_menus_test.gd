extends GdUnitTestSuite
## Ícones nos menus (plano G2): todo botão de menu tem ícone (id da biblioteca), o mesmo ícone vale a mesma função em
## toda tela, as linhas e seções das Opções têm ícone, e a tag do controle continua colada ao texto com o ícone
## presente, sem nada cortado.

const CAMINHO := "user://teste_preferencias_icones.cfg"

var _telas: Array[Node] = []
var _anterior: StringName


func before_test() -> void:
	_anterior = Entrada.dispositivo
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = CAMINHO
	Preferencias.recarregar()


func after_test() -> void:
	for t in _telas:
		if is_instance_valid(t):
			t.free()
	_telas.clear()
	Entrada.dispositivo = _anterior
	Entrada.dispositivo_mudou.emit(_anterior)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = ""
	Preferencias.recarregar()


func _abrir(caminho: String) -> Node:
	var no := (load(caminho) as PackedScene).instantiate()
	add_child(no)
	_telas.append(no)
	return no


func _quadros(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


func _disp(d: StringName) -> void:
	Entrada.dispositivo = d
	Entrada.dispositivo_mudou.emit(d)


func test_tela_inicial_e_uma_linha_so_de_texto() -> void:
	# Menu em linha (2026-12-23): sem ícones, com a tag do Enter/A só no item em foco. A confirmação também não tem ícone.
	var tela := _abrir("res://cenas/ui/tela_inicial.tscn") as TelaInicial
	tela.configurar(true, "Save de teste")
	await _quadros()
	for nome: String in ["%Continuar", "%NovoJogo", "%Opcoes", "%Sair", "%Confirmar", "%Voltar"]:
		assert_object(tela.get_node(nome).get_node_or_null(^"Icone")).override_failure_message(nome).is_null()
	for nome: String in ["%Continuar", "%NovoJogo", "%Opcoes", "%Sair"]:
		assert_bool((tela.get_node(nome + "/GlifoFoco") as Control).visible).override_failure_message(nome) \
				.is_equal(nome == "%Continuar")


func test_tela_inicial_itens_nao_se_encostam_com_qualquer_foco() -> void:
	var tela := _abrir("res://cenas/ui/tela_inicial.tscn") as TelaInicial
	tela.size = Vector2(1920, 1080)
	tela.configurar(true, "Save de teste")
	var itens := (tela.get_node("%Botoes") as LinhaMenu).itens()
	assert_int(itens.size()).is_equal(4)
	for foco in itens:
		foco.grab_focus()
		await get_tree().create_timer(0.3).timeout
		for i in itens.size():
			assert_float(itens[i].size.x).is_equal_approx(itens[i].custom_minimum_size.x, 1.0)
			if i > 0:
				assert_float(itens[i].position.x - itens[i - 1].get_rect().end.x).is_equal_approx(80.0, 1.5)
		var info := tela.get_node("%InfoSave") as Label
		var continuar := tela.get_node("%Continuar") as ItemInicio
		assert_float(info.get_global_rect().get_center().x) \
				.is_equal_approx(continuar.global_position.x + continuar.meio_do_texto(), 1.5)


func test_pausa_e_uma_lista_sem_icones() -> void:
	# Menu em lista (2026-12-22): só texto, com a tag do Enter/A no item em foco.
	var menu := _abrir("res://cenas/ui/menu_pausa.tscn") as MenuPausa
	menu.abrir(&"salao", false)
	await _quadros()
	for b: Node in menu.get_node("%Botoes").find_children("*", "Button", true, false):
		assert_object(b.get_node_or_null(^"Icone")).override_failure_message(String(b.name)).is_null()


func test_opcoes_e_uma_lista_sem_icones() -> void:
	# Abas e linhas só de texto (2026-12-22), como a Pausa.
	var painel := _abrir("res://cenas/ui/opcoes/painel_opcoes.tscn") as PainelOpcoes
	painel.abrir()
	await _quadros()
	assert_array(painel.find_children("*", "Icone", true, false)).is_empty()


func test_bestiario_tem_icones_no_cabecalho_e_nas_regioes_e_o_voltar_nao() -> void:
	var tela := _abrir("res://cenas/ui/bestiario/bestiario.tscn") as TelaBestiario
	tela.usar_mouse = false
	tela.abrir(Colecao.new(), [] as Array[StringName])
	await _quadros(5)
	assert_object(tela.get_node("%Voltar").get_node_or_null(^"Icone")).is_null()
	assert_str(tela.get_node("%IconeAncia").id).is_equal("ancia")
	assert_bool((tela.get_node("%IconeAncia") as Icone).desativado).is_true()
	for id: StringName in RegrasViagem.REGIOES:
		assert_bool(DesenhosIcone.existe(ProgressoRegioes.ICONES_REGIAO[id])).is_true()
	# Sem scan nenhum a faixa de regiões segue com os textos de sempre.
	assert_int(tela.regioes().textos().size()).is_equal(5)


func test_guia_de_controles_tem_so_teclas_e_textos() -> void:
	var pausa := _abrir("res://cenas/ui/menu_pausa.tscn") as MenuPausa
	pausa.abrir(&"salao")
	var guia := pausa.abrir_guia()
	await _quadros(4)
	assert_array(guia.find_children("*", "Icone", true, false)).is_empty()
	assert_int(guia.acoes_mostradas().size()).is_equal(guia.teclas_mostradas().size())


func test_tela_inicial_tag_fica_antes_do_texto_no_teclado_e_no_controle() -> void:
	var tela := _abrir("res://cenas/ui/tela_inicial.tscn") as TelaInicial
	tela.configurar(true, "Save de teste")
	for d in [Entrada.TECLADO_MOUSE, Entrada.CONTROLE, Entrada.TECLADO_MOUSE]:
		_disp(d)
		for item in (tela.get_node("%Botoes") as LinhaMenu).itens():
			item.grab_focus()
			await get_tree().create_timer(0.3).timeout
			var tag := item.get_node(^"GlifoFoco") as GlifoBotao
			assert_float(tag.position.x).override_failure_message(String(item.name)).is_greater_equal(-0.5)
			assert_float(tag.position.x + tag.size.x).override_failure_message(String(item.name)) \
					.is_less(item.size.x - item.custom_minimum_size.x + tag.size.x + ItemInicio.GAP_TAG)
			assert_bool(tag.visible).is_true()

func test_largura_dos_paineis_nao_muda_entre_teclado_e_controle() -> void:
	# "Enter" e "Esc" são tags largas: com o ícone ao lado, o painel já tem folga para elas (layout estável).
	var pausa := _abrir("res://cenas/ui/menu_pausa.tscn") as MenuPausa
	pausa.mostrar_salvar(true)
	pausa.abrir(&"luta", true)
	var larguras := {}
	for d in [Entrada.CONTROLE, Entrada.TECLADO_MOUSE]:
		_disp(d)
		await _quadros(4)
		larguras[d] = (pausa.get_node("%Continuar") as Control).size.x
	assert_float(larguras[Entrada.TECLADO_MOUSE]).is_equal(larguras[Entrada.CONTROLE])
