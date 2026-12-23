extends GdUnitTestSuite
## Tela "Campeão da Rede" (plano de finalização v1, F1): mostra as estatísticas e os créditos, abre com foco no botão,
## fecha com A ou B (uma vez), os créditos abrem e voltam no mesmo lugar, e o Salão a abre uma única vez depois da vitória sobre o último degrau.

var _raiz: Node
var _interface: CanvasLayer


func before_test() -> void:
	Jogo.novo_jogo(42)
	_raiz = Node.new()
	var cena_atual := Node.new()
	_interface = CanvasLayer.new()
	var pausa := CanvasLayer.new()
	pausa.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	var transicao := CanvasLayer.new()
	transicao.process_mode = Node.PROCESS_MODE_ALWAYS
	for n: Node in [cena_atual, _interface, pausa, transicao]:
		_raiz.add_child(n)
	add_child(_raiz)
	Fluxo.registrar_moldura(cena_atual, _interface, pausa, transicao)
	Fluxo.fades_zero = true


func after_test() -> void:
	Fluxo.limpar_moldura()
	Fluxo.fades_zero = false
	_raiz.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _acao(nome: StringName) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = nome
	ev.pressed = true
	return ev


func _esperar_ocioso() -> void:
	for i in 600:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			break
	await get_tree().process_frame


func _abrir_tela() -> TelaFinal:
	var tela := Fluxo.abrir_camada(load(TelaFinal.CENA) as PackedScene) as TelaFinal
	await get_tree().process_frame
	return tela


func _vencer_todos() -> void:
	var scan := ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	scan.data_scan = 10
	scan.nova = false
	Jogo.registrar_scan(scan)
	Jogo.consumir_cartas_novas()
	for npc in Dados.npcs_em_ordem():
		Jogo.registrar_vitoria(npc)


func test_mostra_estatisticas_e_creditos() -> void:
	_vencer_todos()
	Jogo.estado.tempo_jogo = 5400.0
	var tela: TelaFinal = await _abrir_tela()
	tela.mostrar(RegrasFinal.estatisticas(Jogo.estado, Dados.npcs_em_ordem(), Dados.monstros.size()))
	await get_tree().process_frame
	var linhas := tela.texto_estatisticas()
	assert_int(linhas.size()).is_equal(4)
	assert_str(linhas[0]).contains("Guardiões vencidos").contains("6 de 6")
	assert_str(linhas[1]).contains("1 de %d" % Dados.monstros.size())
	assert_str(linhas[3]).contains("1 h 30 min")
	assert_str(tela.texto_creditos()).contains("Godot").contains("Cinzel")


func test_foco_no_botao_e_b_fecha_uma_vez() -> void:
	var tela: TelaFinal = await _abrir_tela()
	tela.mostrar({})
	await get_tree().process_frame
	assert_object(get_viewport().gui_get_focus_owner()).is_same(tela.botao())
	assert_object(tela.botao().get_node_or_null(^"GlifoFoco")).is_not_null()
	var fechou: Array[int] = []
	tela.fechado.connect(func() -> void: fechou.append(1))
	tela._unhandled_input(_acao(&"ui_cancel"))
	tela.botao().pressed.emit()
	assert_array(fechou).has_size(1)


func test_creditos_trocam_com_os_numeros_e_b_volta_antes_de_fechar() -> void:
	var tela: TelaFinal = await _abrir_tela()
	tela.mostrar({})
	var fechou: Array[int] = []
	tela.fechado.connect(func() -> void: fechou.append(1))
	(tela.get_node("%VerCreditos") as Button).pressed.emit()
	assert_bool(tela.creditos_abertos()).is_true()
	assert_bool((tela.get_node("%Linhas") as Control).visible).is_false()
	tela._unhandled_input(_acao(&"ui_cancel"))
	assert_bool(tela.creditos_abertos()).is_false()
	assert_array(fechou).is_empty()
	tela._unhandled_input(_acao(&"ui_cancel"))
	assert_array(fechou).has_size(1)


func test_textos_com_no_minimo_18_px() -> void:
	var tela: TelaFinal = await _abrir_tela()
	tela.mostrar(RegrasFinal.estatisticas(Jogo.estado, Dados.npcs_em_ordem(), Dados.monstros.size()))
	await get_tree().process_frame
	for l in tela.find_children("*", "Label", true, false):
		var tamanho := (l as Label).get_theme_font_size(&"font_size")
		assert_int(tamanho).override_failure_message((l as Label).text).is_greater_equal(18)


func test_salao_abre_o_final_uma_vez_e_grava_como_visto() -> void:
	_vencer_todos()
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	var salao := Fluxo.cena() as Salao
	var tela := salao.camada_aberta() as TelaFinal
	assert_object(tela).is_not_null()
	assert_bool(Jogo.estado.final_visto).is_false()
	tela.fechar()
	await get_tree().process_frame
	assert_bool(Jogo.estado.final_visto).is_true()
	assert_object(salao.camada_aberta()).is_null()
	# Voltar ao Salão de novo não abre o final outra vez.
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	assert_bool((Fluxo.cena() as Salao).camada_aberta() is TelaFinal).is_false()


func test_sem_o_ultimo_degrau_o_salao_nao_abre_o_final() -> void:
	var scan := ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	scan.nova = false
	Jogo.registrar_scan(scan)
	Jogo.consumir_cartas_novas()
	var ordem := Dados.npcs_em_ordem()
	for i in ordem.size() - 1:
		Jogo.registrar_vitoria(ordem[i])
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	assert_bool((Fluxo.cena() as Salao).camada_aberta() is TelaFinal).is_false()
