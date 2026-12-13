extends GdUnitTestSuite
## Telas de interface operáveis só com o controle (ADR-0006): foco inicial, navegação por D-pad (vizinhos de foco),
## A (ui_accept) e B (ui_cancel) em cada tela. Os eventos vão direto ao handler (_gui_input/_unhandled_input),
## porque em headless o Input.parse_input_event nem sempre entrega; um teste confere o caminho pelo Viewport.

var _telas: Array[Node] = []


func after_test() -> void:
	for t in _telas:
		if is_instance_valid(t):
			t.free()
	_telas.clear()


func _acao(nome: StringName) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = nome
	ev.pressed = true
	return ev


func _abrir(caminho: String) -> Node:
	var no := (load(caminho) as PackedScene).instantiate()
	add_child(no)
	_telas.append(no)
	return no


## Espera o layout (a busca de vizinhos de foco sem caminho fixo usa a geometria dos Controls).
func _layout() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _foco() -> Control:
	return get_viewport().gui_get_focus_owner()


# --- Tela inicial -------------------------------------------------------------------------------------------

func test_tela_inicial_b_fecha_a_confirmacao_de_novo_jogo() -> void:
	var tela := _abrir("res://cenas/ui/tela_inicial.tscn") as TelaInicial
	tela.configurar(true, "Save de teste")
	var pedidos: Array[int] = []
	tela.novo_jogo_pedido.connect(func() -> void: pedidos.append(1))
	(tela.get_node("%NovoJogo") as Button).pressed.emit()
	assert_bool(tela.confirmacao_aberta()).is_true()
	assert_object(_foco()).is_same(tela.get_node("%Voltar"))
	tela._unhandled_input(_acao(&"ui_cancel"))
	assert_bool(tela.confirmacao_aberta()).is_false()
	assert_object(_foco()).is_same(tela.get_node("%Continuar"))
	assert_array(pedidos).is_empty()
	# Sem confirmação aberta, B não faz nada (não há para onde voltar).
	tela._unhandled_input(_acao(&"ui_cancel"))
	assert_bool(tela.confirmacao_aberta()).is_false()
	assert_object(_foco()).is_same(tela.get_node("%Continuar"))


func test_tela_inicial_d_pad_anda_entre_os_botoes() -> void:
	var tela := _abrir("res://cenas/ui/tela_inicial.tscn") as TelaInicial
	tela.configurar(true)
	await _layout()
	var continuar: Control = tela.get_node("%Continuar")
	assert_object(_foco()).is_same(continuar)
	assert_object(continuar.find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(tela.get_node("%NovoJogo"))


# --- Menu da pausa ------------------------------------------------------------------------------------------

func test_menu_pausa_b_retoma_o_jogo() -> void:
	var menu := _abrir("res://cenas/ui/menu_pausa.tscn") as MenuPausa
	menu.abrir(&"regiao")
	assert_object(_foco()).is_same(menu.get_node("%Continuar"))
	var pedidos: Array[int] = []
	menu.continuar_pedido.connect(func() -> void: pedidos.append(1))
	menu._unhandled_input(_acao(&"ui_cancel"))
	assert_array(pedidos).has_size(1)
	await _layout()
	# Para baixo, o Continuar leva ao Guia de controles e ele a Voltar ao Salão; à direita ficam os volumes
	# (esquerda/direita mexem no slider).
	var abaixo: Control = (menu.get_node("%Continuar") as Control).find_valid_focus_neighbor(SIDE_BOTTOM)
	assert_object(abaixo).is_same(menu.get_node("%Guia"))
	assert_object(abaixo.find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(menu.get_node("%VoltarSalao"))
	assert_object(abaixo.find_valid_focus_neighbor(SIDE_RIGHT)).is_same(menu.slider_volume(Som.BUS_MUSICA))


func test_menu_pausa_b_pelo_viewport_e_janela_por_cima_trata_antes() -> void:
	var menu := _abrir("res://cenas/ui/menu_pausa.tscn") as MenuPausa
	menu.abrir(&"regiao")
	var pedidos: Array[int] = []
	menu.continuar_pedido.connect(func() -> void: pedidos.append(1))
	get_viewport().push_input(_acao(&"ui_cancel"))
	assert_array(pedidos).has_size(1)
	# Uma janela filha do menu (ex.: o guia de controles) que trata o ui_cancel e o marca como tratado: B fecha só
	# ela, o menu não retoma.
	var guia := Control.new()
	var script := GDScript.new()
	script.source_code = "extends Control\nvar fechou := false\nfunc _unhandled_input(e: InputEvent) -> void:\n" \
		+ "\tif e.is_action_pressed(&\"ui_cancel\"):\n\t\tget_viewport().set_input_as_handled()\n\t\tfechou = true\n"
	script.reload()
	guia.set_script(script)
	menu.add_child(guia)
	get_viewport().push_input(_acao(&"ui_cancel"))
	assert_bool(guia.get(&"fechou")).is_true()
	assert_array(pedidos).has_size(1)


# --- Carta visual -------------------------------------------------------------------------------------------

func test_carta_interativa_recebe_foco_e_a_vale_o_clique() -> void:
	var carta := _abrir("res://cenas/ui/carta.tscn") as CartaVisual
	carta.definir("ataque", Dados.catalogo.poderes[0])
	assert_int(carta.focus_mode).is_equal(Control.FOCUS_NONE)
	carta.interativa = true
	assert_int(carta.focus_mode).is_equal(Control.FOCUS_ALL)
	var cliques: Array[int] = []
	carta.clicada.connect(func(_c: CartaVisual) -> void: cliques.append(1))
	carta.grab_focus()
	assert_object(_foco()).is_same(carta)
	carta._gui_input(_acao(&"ui_accept"))
	assert_array(cliques).has_size(1)
	carta.interativa = false
	assert_int(carta.focus_mode).is_equal(Control.FOCUS_NONE)
	assert_bool(carta.has_focus()).is_false()


# --- Tela da pasta: espaços vazios e tira de miniaturas ------------------------------------------------------

func _scan(i: int, valor: int) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = StringName(Dados.catalogo.monstros[i].id)
	s.estado = &"normal"
	s.agilidade = valor
	s.forca = valor
	s.mente = valor
	s.animo = valor
	s.energia = 40
	s.data_scan = i + 1
	return s


func _abrir_pasta(scans: Array[ScanDados]) -> TelaPasta:
	var col := Colecao.new()
	Pasta.aplicar_kit_inicial(col, Dados.para_pasta())
	for s in scans:
		col.scans.append(s)
	var tela := _abrir("res://cenas/ui/tela_pasta.tscn") as TelaPasta
	tela.abrir(EstadoTelaPasta.new(col, Dados.para_pasta()))
	return tela


func test_pasta_espaco_vazio_tem_foco_vizinhos_e_a_leva_a_colecao() -> void:
	var tela := _abrir_pasta([_scan(0, 50)])
	tela.estado.limpar()
	tela.abrir_etapa(&"deck")
	await _layout()
	var vazios := tela.espacos_vazios()
	assert_bool(vazios.is_empty()).is_false()
	var vazio := vazios[0]
	assert_int(vazio.focus_mode).is_equal(Control.FOCUS_ALL)
	# Dentro da grade, os espaços seguem a ordem de duas colunas e a última linha desce para o filtro.
	if vazios.size() > 1:
		assert_object(vazio.find_valid_focus_neighbor(SIDE_RIGHT)).is_same(vazios[1])
	var ultimo := vazios[vazios.size() - 1]
	assert_bool(tela.filtro().botoes().has(ultimo.find_valid_focus_neighbor(SIDE_BOTTOM))).is_true()
	vazio.grab_focus()
	vazio._gui_input(_acao(&"ui_accept"))
	assert_object(_foco()).is_same(tela.fichas_disponiveis()[0])
	# B volta da etapa ao hub; no hub, B fecha a Pasta.
	var fechou: Array[int] = []
	tela.fechar_pedido.connect(func(_m: Montagem) -> void: fechou.append(1))
	tela._unhandled_input(_acao(&"ui_cancel"))
	assert_str(String(tela.etapa)).is_equal("")
	assert_array(fechou).is_empty()
	tela._unhandled_input(_acao(&"ui_cancel"))
	assert_array(fechou).has_size(1)


func test_pasta_hub_abre_as_etapas_e_lb_rb_trocam() -> void:
	var tela := _abrir_pasta([_scan(0, 50), _scan(1, 55)])
	assert_str(String(tela.etapa)).is_equal("")
	assert_object(_foco()).is_same(tela.cartao(&"criatura"))
	tela.cartao(&"local").pressed.emit()
	assert_str(String(tela.etapa)).is_equal("local")
	# Escolher um Cenário pela grade troca o da Formação.
	var opcoes := tela.cartoes_opcao()
	assert_int(opcoes.size()).is_equal(tela.estado.colecao.locais.size())
	tela._unhandled_input(_acao(&"interface_montagem_prox"))
	assert_str(String(tela.etapa)).is_equal("deck")
	tela._unhandled_input(_acao(&"interface_montagem_prox"))
	assert_str(String(tela.etapa)).is_equal("")
	tela._unhandled_input(_acao(&"interface_montagem_ant"))
	assert_str(String(tela.etapa)).is_equal("deck")
	# Na grade de criaturas, A escolhe a carta.
	tela.abrir_etapa(&"criatura")
	var cartas := tela.cartoes_opcao()
	assert_int(cartas.size()).is_equal(2)
	var outra := 1 - tela.estado.indice_monstro()
	cartas[outra].pressed.emit()
	assert_int(tela.estado.indice_monstro()).is_equal(outra)


func test_pasta_grade_de_criaturas_rola_com_o_foco() -> void:
	# Playtest 2026-12-13: com muitas cartas, setas e controle desciam o foco para fora da vista sem rolar.
	var scans: Array[ScanDados] = []
	for i in 9:
		scans.append(_scan(i % Dados.catalogo.monstros.size(), 40 + i))
	var tela := _abrir_pasta(scans)
	tela.abrir_etapa(&"criatura")
	await _layout()
	var cartas := tela.cartoes_opcao()
	assert_int(cartas.size()).is_equal(9)
	# Para baixo, o foco anda de linha em linha (duas colunas).
	assert_object(cartas[0].find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(cartas[2])
	var rolagem := tela.get_node("Palco/Corpo/PaginaOpcoes/RolagemOpcoes") as ScrollContainer
	assert_bool(rolagem.follow_focus).is_true()
	cartas[8].grab_focus()
	await _layout()
	assert_int(rolagem.scroll_vertical).is_greater(0)


func _botao_joy(botao: JoyButton) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = botao
	ev.pressed = true
	return ev


func test_resultado_a_aperta_o_botao_em_foco_e_b_volta_ao_salao() -> void:
	# Arrange
	var tela := _abrir("res://cenas/ui/resultado.tscn") as TelaResultado
	var pedidos: Array[String] = []
	tela.revanche_pedida.connect(func() -> void: pedidos.append("revanche"))
	tela.voltar_pedido.connect(func() -> void: pedidos.append("voltar"))
	# Act + Assert: logo ao abrir (o A do fim da luta), nada.
	tela._input(_botao_joy(JOY_BUTTON_A))
	assert_array(pedidos).is_empty()
	await get_tree().create_timer(TelaResultado.CARENCIA_ENTRADA + 0.1).timeout
	# Foco na Revanche (o começo): A = Revanche; B = Voltar.
	tela._input(_botao_joy(JOY_BUTTON_A))
	tela._input(_botao_joy(JOY_BUTTON_B))
	# Foco no Voltar: A = Voltar.
	(tela.get_node(^"%Voltar") as Button).grab_focus()
	tela._input(_botao_joy(JOY_BUTTON_A))
	assert_array(pedidos).is_equal(["revanche", "voltar", "voltar"])


# --- Escolha do Nó, Escada da Rede, painel de carta nova -----------------------------------------------------

func test_escolha_no_d_pad_da_a_volta_e_b_cancela() -> void:
	var escolha := _abrir("res://cenas/ui/escolha_no.tscn") as EscolhaNo
	escolha.mostrar("Nó", "Bosque", RegrasTempo.DIA, RegrasTempo.LIMPO, RegrasTempo.proximo_periodo(RegrasTempo.DIA), {})
	var primeiro := _foco()
	assert_object(primeiro).is_not_null()
	var ultimo := primeiro.find_valid_focus_neighbor(SIDE_TOP)
	assert_str((ultimo as Button).text).is_equal("Cancelar")
	assert_object(ultimo.find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(primeiro)
	var acoes: Array[StringName] = []
	escolha.escolhido.connect(func(a: StringName) -> void: acoes.append(a))
	escolha._unhandled_input(_acao(&"ui_cancel"))
	assert_array(acoes).contains_exactly([EscolhaNo.CANCELAR])


func test_escada_rede_foco_inicial_d_pad_e_b_fecha() -> void:
	var escada := _abrir("res://cenas/ui/escada_rede.tscn") as EscadaRede
	var ordem := Dados.npcs_em_ordem()
	escada.mostrar(ordem, [] as Array[StringName], ordem[0])
	await get_tree().process_frame
	assert_object(_foco()).is_same(escada.botao(ordem[0]))
	if ordem.size() > 1:
		assert_object(escada.botao(ordem[0]).find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(escada.botao(ordem[1]))
	var fechou: Array[int] = []
	escada.fechar_pedido.connect(func() -> void: fechou.append(1))
	escada._unhandled_input(_acao(&"ui_cancel"))
	assert_array(fechou).has_size(1)


func test_painel_carta_nova_a_avanca_e_b_fecha() -> void:
	var painel := _abrir("res://cenas/ui/painel_carta_nova.tscn") as PainelCartaNova
	painel.mostrar([_scan(0, 50), _scan(1, 50)] as Array[ScanDados])
	assert_object(_foco()).is_same(painel.get_node("%Fechar"))
	var fechou: Array[int] = []
	painel.fechado.connect(func() -> void: fechou.append(1))
	painel._unhandled_input(_acao(&"ui_cancel"))
	assert_array(fechou).has_size(1)


# --- Configuração do treino: as abas pelo D-pad ---------------------------------------------------------------

func test_treino_config_abas_alcancaveis_pelo_d_pad() -> void:
	var tela := _abrir("res://cenas/ui/treino_config.tscn") as TreinoConfig
	tela.abrir(null)
	await _layout()
	tela.foco_inicial()
	var abas: Array[Control] = [tela.get_node("%AbaLuta"), tela.get_node("%AbaMundo")]
	var atual := _foco()
	var chegou := false
	for i in 40:
		atual = atual.find_valid_focus_neighbor(SIDE_TOP)
		if atual == null:
			break
		if abas.has(atual):
			chegou = true
			break
	assert_bool(chegou).is_true()
	assert_object(abas[0].find_valid_focus_neighbor(SIDE_RIGHT)).is_same(abas[1])


func test_treino_config_lb_e_rb_passam_pelas_etapas_e_pela_aba_do_mundo() -> void:
	# Arrange: no resumo da luta.
	var tela := _abrir("res://cenas/ui/treino_config.tscn") as TreinoConfig
	tela.abrir(null)
	await _layout()
	# Act + Assert: LB do resumo vai para a aba do mundo; RB de lá volta ao resumo; LB de lá, à última etapa.
	tela._unhandled_input(_acao(&"interface_montagem_ant"))
	assert_str(String(tela.aba)).is_equal(String(TreinoConfig.ABA_MUNDO))
	tela._unhandled_input(_acao(&"interface_montagem_prox"))
	assert_str(String(tela.aba)).is_equal(String(TreinoConfig.ABA_LUTA))
	assert_str(String(tela.etapa)).is_equal("")
	tela._unhandled_input(_acao(&"interface_montagem_prox"))
	assert_str(String(tela.etapa)).is_not_equal("")
	tela.passar_pagina(1)
	tela.passar_pagina(1)
	tela.passar_pagina(1)
	tela.passar_pagina(1)
	assert_str(String(tela.aba)).is_equal(String(TreinoConfig.ABA_MUNDO))


func test_pasta_pronto_nao_prende_o_foco_no_equipamento_e_no_cenario() -> void:
	# Auditoria de 2026-12-13: nas etapas Equipamento e Cenário, os quatro vizinhos do Pronto eram ele mesmo.
	var tela := _abrir_pasta([_scan(0, 50)])
	await _layout()
	for etapa: StringName in [&"equipamento", &"local"]:
		tela.abrir_etapa(etapa)
		await _layout()
		var pronto := tela.get_node(^"%Pronto") as Control
		var opcoes := tela.cartoes_opcao()
		assert_bool(opcoes.is_empty()).override_failure_message(String(etapa)).is_false()
		assert_object(pronto.find_valid_focus_neighbor(SIDE_LEFT)).override_failure_message(String(etapa)) \
				.is_same(opcoes[opcoes.size() - 1])
		assert_object(pronto.find_valid_focus_neighbor(SIDE_TOP)).override_failure_message(String(etapa)) \
				.is_same(opcoes[opcoes.size() - 1])


func test_pasta_criatura_equipamento_e_cenario_tem_o_mesmo_layout() -> void:
	# Layout estável (playtest de 2026-12-13): a grade pulava de x=657 para x=50 e o Formação mudava de lugar.
	var tela := _abrir_pasta([_scan(0, 50)])
	await _layout()
	var posicoes: Array[Vector2] = []
	for etapa: StringName in [&"criatura", &"equipamento", &"local"]:
		tela.abrir_etapa(etapa)
		await _layout()
		posicoes.append(Vector2((tela.get_node(^"%GradeOpcoes") as Control).global_position.x,
				(tela.get_node(^"%Pronto") as Control).global_position.x))
	assert_vector(posicoes[1]).is_equal_approx(posicoes[0], Vector2(1, 1))
	assert_vector(posicoes[2]).is_equal_approx(posicoes[0], Vector2(1, 1))
