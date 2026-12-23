extends GdUnitTestSuite
## Painel Opções (F2 do plano de finalização): cada opção muda e fica gravada, tudo se opera só com o controle
## (D-pad, esquerda/direita nos deslizantes, A nos botões, B fecha) e os valores gravados voltam ao abrir.

const CAMINHO := "user://teste_preferencias_painel_opcoes.cfg"
const CAMINHO_SOM := "user://teste_som_painel_opcoes.cfg"

var _painel: PainelOpcoes
var _volumes_antes := {}


func before_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = CAMINHO
	Preferencias.recarregar()
	Som.caminho_cfg = CAMINHO_SOM
	for id: StringName in PainelOpcoes.BARRAMENTOS:
		_volumes_antes[id] = Som.volume(PainelOpcoes.BARRAMENTOS[id])
		Som.definir_volume(PainelOpcoes.BARRAMENTOS[id], 1.0, false)
	_painel = (load("res://cenas/ui/opcoes/painel_opcoes.tscn") as PackedScene).instantiate() as PainelOpcoes
	add_child(_painel)


func after_test() -> void:
	_painel.free()
	for id: StringName in PainelOpcoes.BARRAMENTOS:
		Som.definir_volume(PainelOpcoes.BARRAMENTOS[id], _volumes_antes[id], false)
	Som.caminho_cfg = Som.CAMINHO_CFG
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO_SOM))
	Preferencias.caminho = ""
	Preferencias.recarregar()


func _acao(nome: StringName) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = nome
	ev.pressed = true
	return ev


func _layout() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _foco() -> Control:
	return get_viewport().gui_get_focus_owner()


func test_comeca_fechado_e_abrir_poe_o_foco_no_volume_geral() -> void:
	assert_bool(_painel.aberto()).is_false()
	_painel.abrir()
	assert_bool(_painel.aberto()).is_true()
	assert_object(_foco()).is_same(_painel.slider(&"geral"))


func test_b_fecha_so_o_painel_e_avisa() -> void:
	var avisos := [0]
	_painel.fechado.connect(func() -> void: avisos[0] += 1)
	_painel.abrir()
	get_viewport().push_input(_acao(&"ui_cancel"))
	assert_bool(_painel.aberto()).is_false()
	assert_int(avisos[0]).is_equal(1)
	# Fechado, o B não faz nada (e não avisa de novo).
	get_viewport().push_input(_acao(&"ui_cancel"))
	assert_int(avisos[0]).is_equal(1)


func test_botao_voltar_fecha() -> void:
	_painel.abrir()
	_painel.botao_voltar().pressed.emit()
	assert_bool(_painel.aberto()).is_false()


func test_cada_volume_move_o_barramento_e_grava() -> void:
	_painel.abrir()
	var esperado := {&"geral": 0.3, &"musica": 0.45, &"efeitos": 0.6, &"interface": 0.75}
	for id: StringName in esperado:
		_painel.slider(id).value = esperado[id]
		assert_float(Som.volume(PainelOpcoes.BARRAMENTOS[id])).is_equal_approx(esperado[id], 0.02)
	# Gravado em som.cfg: zera na memória, relê do arquivo.
	for id: StringName in esperado:
		Som.definir_volume(PainelOpcoes.BARRAMENTOS[id], 1.0, false)
	Som._carregar_volumes()
	for id: StringName in esperado:
		assert_float(Som.volume(PainelOpcoes.BARRAMENTOS[id])).is_equal_approx(esperado[id], 0.02)


func test_abrir_mostra_o_que_esta_gravado() -> void:
	Som.definir_volume_geral(0.5, false)
	Preferencias.definir_sensibilidade_mouse(1.5)
	Preferencias.definir_sensibilidade_analogico(0.8)
	Preferencias.definir_inverter_y(true)
	Preferencias.definir_lado_mira(Preferencias.LADO_ESQUERDO)
	Preferencias.definir_intensidade_efeitos(0.5)
	_painel.abrir()
	assert_float(_painel.slider(&"geral").value).is_equal_approx(0.5, 0.02)
	assert_str(_painel.linha(&"geral").texto_valor()).is_equal("50%")
	assert_float(_painel.slider(&"sens_mouse").value).is_equal_approx(1.5, 0.001)
	assert_str(_painel.linha(&"sens_mouse").texto_valor()).is_equal("150%")
	assert_float(_painel.slider(&"sens_analogico").value).is_equal_approx(0.8, 0.001)
	assert_str(_painel.texto_inverter_y()).is_equal("Invertido")
	assert_str(_painel.texto_lado_mira()).is_equal("Ombro esquerdo")
	assert_str(_painel.texto_efeitos_tela()).is_equal("Reduzido")


func test_sensibilidades_gravam_em_preferencias() -> void:
	_painel.abrir()
	_painel.slider(&"sens_mouse").value = 1.7
	_painel.slider(&"sens_analogico").value = 0.6
	Preferencias.recarregar()
	assert_float(Preferencias.sensibilidade_mouse()).is_equal_approx(1.7, 0.001)
	assert_float(Preferencias.sensibilidade_analogico()).is_equal_approx(0.6, 0.001)


func test_sensibilidade_vai_de_50_a_200_por_cento() -> void:
	var s := _painel.slider(&"sens_mouse")
	assert_float(s.min_value).is_equal(Preferencias.SENSIBILIDADE_MIN)
	assert_float(s.max_value).is_equal(Preferencias.SENSIBILIDADE_MAX)


func test_inverter_y_alterna_e_grava() -> void:
	_painel.abrir()
	assert_str(_painel.texto_inverter_y()).is_equal("Normal")
	_painel.botao_inverter_y().pressed.emit()
	assert_str(_painel.texto_inverter_y()).is_equal("Invertido")
	Preferencias.recarregar()
	assert_bool(Preferencias.inverter_y()).is_true()
	_painel.botao_inverter_y().pressed.emit()
	assert_bool(Preferencias.inverter_y()).is_false()


func test_ombro_da_mira_alterna_e_grava() -> void:
	_painel.abrir()
	assert_str(_painel.texto_lado_mira()).contains("direito")
	_painel.botao_lado_mira().pressed.emit()
	assert_str(_painel.texto_lado_mira()).contains("esquerdo")
	Preferencias.recarregar()
	assert_float(Preferencias.lado_mira()).is_equal(Preferencias.LADO_ESQUERDO)


func test_tela_cheia_alterna_e_grava_sem_mexer_na_janela_de_teste() -> void:
	_painel.abrir()
	assert_str(_painel.texto_tela_cheia()).is_equal("Janela")
	_painel.botao_tela_cheia().pressed.emit()
	assert_str(_painel.texto_tela_cheia()).is_equal("Tela cheia")
	Preferencias.recarregar()
	assert_bool(Preferencias.tela_cheia()).is_true()
	_painel.botao_tela_cheia().pressed.emit()
	assert_bool(Preferencias.tela_cheia()).is_false()


func test_tremor_e_flash_alterna_normal_reduzido_desligado() -> void:
	_painel.abrir()
	assert_str(_painel.texto_efeitos_tela()).is_equal("Normal")
	_painel.botao_efeitos_tela().pressed.emit()
	assert_str(_painel.texto_efeitos_tela()).is_equal("Reduzido")
	Preferencias.recarregar()
	assert_float(Preferencias.intensidade_efeitos()).is_equal(0.5)
	_painel.botao_efeitos_tela().pressed.emit()
	assert_str(_painel.texto_efeitos_tela()).is_equal("Desligado")
	_painel.botao_efeitos_tela().pressed.emit()
	assert_str(_painel.texto_efeitos_tela()).is_equal("Normal")
	assert_float(Preferencias.intensidade_efeitos()).is_equal(1.0)


func test_d_pad_percorre_cada_aba_de_cima_a_baixo_e_da_a_volta() -> void:
	_painel.abrir()
	var voltar := _painel.botao_voltar()
	var abas: Array[Array] = [
		[_painel.slider(&"geral"), _painel.slider(&"musica"), _painel.slider(&"efeitos"), _painel.slider(&"interface"), voltar],
		[_painel.slider(&"sens_analogico"), _painel.slider(&"sens_mouse"), _painel.botao_inverter_y(),
				_painel.botao_lado_mira(), voltar],
		[_painel.botao_tela_cheia(), _painel.botao_efeitos_tela(), voltar],
	]
	for i in abas.size():
		_painel.abrir_pagina(i)
		await _layout()
		var ordem := abas[i]
		assert_object(_foco()).is_same(ordem[0])
		for j in ordem.size():
			var proximo: Control = ordem[(j + 1) % ordem.size()]
			assert_object((ordem[j] as Control).find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(proximo)
			assert_object(proximo.find_valid_focus_neighbor(SIDE_TOP)).is_same(ordem[j])


func test_lb_e_rb_trocam_de_aba_e_dao_a_volta() -> void:
	_painel.abrir()
	assert_int(_painel.pagina()).is_equal(0)
	get_viewport().push_input(_acao(&"interface_montagem_prox"))
	assert_int(_painel.pagina()).is_equal(1)
	assert_object(_foco()).is_same(_painel.slider(&"sens_analogico"))
	get_viewport().push_input(_acao(&"interface_montagem_ant"))
	get_viewport().push_input(_acao(&"interface_montagem_ant"))
	assert_int(_painel.pagina()).is_equal(2)
	assert_object(_foco()).is_same(_painel.botao_tela_cheia())
	# Reabrir começa sempre no Som.
	_painel.fechar()
	_painel.abrir()
	assert_int(_painel.pagina()).is_equal(0)


func test_direita_e_esquerda_no_deslizante_mudam_o_valor_pelo_controle() -> void:
	_painel.abrir()
	_painel.slider(&"musica").grab_focus()
	var antes := _painel.slider(&"musica").value
	get_viewport().push_input(_acao(&"ui_left"))
	assert_float(_painel.slider(&"musica").value).is_less(antes)
	get_viewport().push_input(_acao(&"ui_right"))
	assert_float(_painel.slider(&"musica").value).is_equal_approx(antes, 0.001)


func test_so_botoes_que_fazem_algo_com_o_a_recebem_foco() -> void:
	# Deslizantes usam esquerda/direita; os botões agem com o A; rótulos e valores não entram no foco.
	for rotulo: Node in _painel.find_children("*", "Label", true, false):
		assert_int((rotulo as Label).focus_mode).is_equal(Control.FOCUS_NONE)


func test_botoes_mostram_a_tag_do_a_so_com_foco_e_o_voltar_sem_a_do_b() -> void:
	_painel.abrir()
	_painel.abrir_pagina(1)
	await _layout()
	var voltar := _painel.botao_voltar()
	assert_object(voltar.get_node_or_null(^"Glifo")).is_null()
	var inv := _painel.botao_inverter_y()
	var tag := inv.get_node(^"GlifoFoco") as Control
	assert_bool(tag.visible).is_false()
	inv.grab_focus()
	await _layout()
	assert_bool(tag.visible).is_true()


func test_texto_do_botao_cabe_sem_cortar() -> void:
	_painel.abrir()
	for botao: Button in [_painel.botao_inverter_y(), _painel.botao_lado_mira(), _painel.botao_tela_cheia(),
			_painel.botao_efeitos_tela()]:
		_painel.abrir_pagina(1 if botao in [_painel.botao_inverter_y(), _painel.botao_lado_mira()] else 2)
		await _layout()
		var fonte := botao.get_theme_font(&"font")
		var larg := fonte.get_string_size(botao.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				botao.get_theme_font_size(&"font_size")).x
		assert_float(larg).is_less(botao.size.x)
		assert_int(botao.get_theme_font_size(&"font_size")).is_greater_equal(18)
