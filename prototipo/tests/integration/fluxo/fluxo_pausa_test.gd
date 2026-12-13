extends GdUnitTestSuite
## Pausa do Fluxo: congela CenaAtual, solta o mouse, é guardada durante transição, recusada sobre o
## Resultado e aberta pela desconexão do controle (story 003 do epic jogo-e-fluxo).

const SONDA: GDScript = preload("res://tests/integration/fluxo/sonda_pausa.gd")
const SONDA_FOCO: GDScript = preload("res://tests/integration/fluxo/sonda_foco.gd")

var _raiz: Node
var _cena_atual: Node
var _interface: CanvasLayer
var _pausa: CanvasLayer
var _transicao: CanvasLayer


func before_test() -> void:
	_raiz = Node.new()
	_cena_atual = Node.new()
	_cena_atual.process_mode = Node.PROCESS_MODE_PAUSABLE
	_interface = CanvasLayer.new()
	_pausa = CanvasLayer.new()
	_pausa.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	_transicao = CanvasLayer.new()
	_transicao.process_mode = Node.PROCESS_MODE_ALWAYS
	for n: Node in [_cena_atual, _interface, _pausa, _transicao]:
		_raiz.add_child(n)
	add_child(_raiz)
	Fluxo.registrar_moldura(_cena_atual, _interface, _pausa, _transicao)
	Fluxo.fades_zero = true


func after_test() -> void:
	Fluxo.limpar_moldura()
	Fluxo.fades_zero = false
	_raiz.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _esperar_ocioso() -> void:
	for i in 600:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			return


func _config_sim() -> ConfigPartida:
	var p := ConfigPartida.new()
	p.jogador = Dados.gerar_loadout_ia()
	p.inimigo = Dados.gerar_loadout_ia(p.jogador.monstro)
	p.local = Dados.catalogo.locais[0]
	p.simulacao = true
	return p


func _abre_e_congela(ir: Callable) -> void:
	ir.call()
	await _esperar_ocioso()
	var sonda: Node = auto_free(SONDA.new())
	Fluxo.cena().add_child(sonda)
	await get_tree().process_frame
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var mouse_antes := Input.mouse_mode  # em --headless o mouse pode não capturar
	sonda.armar()
	Fluxo.pausar()
	assert_bool(Fluxo.pausa_aberta()).is_true()
	assert_bool(get_tree().paused).is_true()
	assert_int(Input.mouse_mode).is_equal(Input.MOUSE_MODE_VISIBLE)
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.INTERFACE)
	var p: int = sonda.processos
	var f: int = sonda.fisicas
	for i in 12:
		await get_tree().process_frame
	assert_int(sonda.processos).is_equal(p)
	assert_int(sonda.fisicas).is_equal(f)
	assert_bool(sonda.timer_disparou).is_false()
	Fluxo.retomar()
	assert_bool(get_tree().paused).is_false()
	assert_int(Input.mouse_mode).is_equal(mouse_antes)


func test_pausa_em_regiao() -> void:
	await _abre_e_congela(func() -> void: Fluxo.ir_para_regiao(&"regiao_cinza"))


func test_pausa_no_salao() -> void:
	await _abre_e_congela(Fluxo.ir_para_salao)


func test_pausa_na_luta() -> void:
	await _abre_e_congela(func() -> void: Fluxo.iniciar_luta(_config_sim()))


func test_primeiro_botao_do_menu_recebe_foco() -> void:
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	Fluxo.pausar()
	await get_tree().process_frame
	var menu := Fluxo.menu_pausa()
	assert_object(menu).is_not_null()
	assert_object(menu.botao_focado()).is_not_null()
	assert_str(menu.botao_focado().name).is_equal("Continuar")
	Fluxo.retomar()
	assert_object(Fluxo.menu_pausa()).is_null()


func test_retomar_devolve_o_foco_ao_botao_do_menu_de_baixo() -> void:
	# Arrange: um menu aberto no Salão com o foco no segundo botão (auditoria de controle, 2026-12-13: ao fechar a
	# Pausa, o menu de baixo ficava sem foco e o D-pad e o A não faziam nada).
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	var tela: Node = SONDA_FOCO.new()
	_interface.add_child(tela)
	await get_tree().process_frame
	tela.primeiro.grab_focus()
	# Act
	Fluxo.pausar()
	await get_tree().process_frame
	Fluxo.retomar()
	await get_tree().process_frame
	# Assert
	assert_object(get_viewport().gui_get_focus_owner()).is_same(tela.primeiro)


func test_controle_sem_foco_chama_o_foco_inicial_da_tela() -> void:
	# Arrange: uma tela com foco_inicial() e ninguém com foco.
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	var tela: Node = SONDA_FOCO.new()
	_interface.add_child(tela)
	await get_tree().process_frame
	var dono := get_viewport().gui_get_focus_owner()
	if dono != null:
		dono.release_focus()
	# Act: o D-pad para baixo.
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_DPAD_DOWN
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var solta := InputEventJoypadButton.new()
	solta.button_index = JOY_BUTTON_DPAD_DOWN
	solta.pressed = false
	Input.parse_input_event(solta)
	await get_tree().process_frame
	# Assert: o foco foi para onde a tela manda, uma vez só.
	assert_int(tela.chamadas).is_equal(1)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(tela.segundo)


func test_pausa_durante_transicao_fica_guardada() -> void:
	Fluxo.ir_para_salao()
	Fluxo.pausar()
	assert_bool(Fluxo.pausa_aberta()).is_false()
	await _esperar_ocioso()
	await get_tree().process_frame
	assert_bool(Fluxo.pausa_aberta()).is_true()
	Fluxo.retomar()


func test_pausa_nao_abre_sobre_o_resultado() -> void:
	var partida := _config_sim()
	partida.simulacao = false
	Fluxo.iniciar_luta(partida)
	await _esperar_ocioso()
	var batalha: Batalha = Fluxo.cena()
	batalha.terminou.emit(true, {"vencedor": "a", "perdedor": "b", "local": "x", "tempo": 1.0,
			"motivo": "derrota", "energia_restante": 1.0})
	Fluxo.pausar()
	assert_bool(Fluxo.pausa_aberta()).is_false()
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.INTERFACE)


func test_controle_desconectado_abre_a_pausa() -> void:
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	Entrada.controle_desconectado.emit()
	assert_bool(Fluxo.pausa_aberta()).is_true()
	Fluxo.retomar()
