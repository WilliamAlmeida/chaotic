extends GdUnitTestSuite
## Tela de configuração da Sala de Treino (cena treino_config.tscn): confronto com os dois painéis e as grades de
## miniaturas, deck em fichas com filtro e limite, opções da luta (assinaturas, Local, oponente, interruptores),
## aba "Criatura no mundo", rodapé e navegação por foco.

const CENA := "res://cenas/ui/treino_config.tscn"

var _tela: TreinoConfig


func before_test() -> void:
	TreinoConfig.ultima = null
	TreinoConfig.ultima_aba = TreinoConfig.ABA_LUTA
	_tela = (load(CENA) as PackedScene).instantiate() as TreinoConfig
	add_child(_tela)
	await get_tree().process_frame
	await get_tree().process_frame


func after_test() -> void:
	_tela.free()
	TreinoConfig.ultima = null
	TreinoConfig.ultima_aba = TreinoConfig.ABA_LUTA


func _aceitar() -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = &"ui_accept"
	ev.pressed = true
	return ev


func _aj() -> AjustesFluxo:
	return Dados.ajustes(&"fluxo") as AjustesFluxo


func _painel(nome: String) -> PainelCombatenteTreino:
	return _tela.get_node("%" + nome) as PainelCombatenteTreino


func test_confronto_mostra_os_dois_monstros_e_uma_miniatura_por_especie() -> void:
	var voce := _painel("PainelVoce")
	var oponente := _painel("PainelOponente")
	var total: int = Dados.catalogo.monstros.size()
	assert_str(voce.monstro.id).is_equal(String(_tela.config.monstro_id))
	assert_str(oponente.monstro.id).is_equal(String(_tela.config.oponente_id))
	assert_int(voce.miniaturas().size()).is_equal(total)
	assert_int(oponente.miniaturas().size()).is_equal(total)
	# A escolhida fica marcada, e só ela.
	var marcadas := 0
	for mini in voce.miniaturas():
		if mini.selecionada:
			marcadas += 1
			assert_str(mini.monstro.id).is_equal(String(_tela.config.monstro_id))
	assert_int(marcadas).is_equal(1)
	# As assinaturas mostradas são as da espécie.
	var esperadas: Array[PoderDados] = _tela.config.assinaturas_efetivas()
	if not esperadas.is_empty():
		assert_str(voce.nomes_assinaturas()[0]).is_equal(esperadas[0].nome)


func test_escolher_miniatura_troca_o_monstro_e_o_foco_mostra_o_nome() -> void:
	var voce := _painel("PainelVoce")
	var oponente := _painel("PainelOponente")
	var alvo: MiniaturaMonstroTreino = null
	for mini in voce.miniaturas():
		if not mini.selecionada:
			alvo = mini
			break
	alvo.grab_focus()
	assert_str(voce.nome_realcado()).is_equal(alvo.monstro.nome)
	alvo._gui_input(_aceitar())
	assert_str(String(_tela.config.monstro_id)).is_equal(alvo.monstro.id)
	assert_bool(alvo.selecionada).is_true()
	assert_str(voce.monstro.id).is_equal(alvo.monstro.id)
	# O painel do oponente troca o oponente, não o seu monstro.
	var outro: MiniaturaMonstroTreino = oponente.miniaturas()[oponente.miniaturas().size() - 1]
	outro._gui_input(_aceitar())
	assert_str(String(_tela.config.oponente_id)).is_equal(outro.monstro.id)
	assert_str(String(_tela.config.monstro_id)).is_equal(alvo.monstro.id)


func test_fichas_do_deck_marcam_filtram_e_respeitam_o_limite() -> void:
	var aj := _aj()
	assert_int(_tela.fichas().size()).is_equal(Dados.catalogo.poderes.size())
	# Limpar zera; o contador fica vermelho de aviso e o Entrar apaga.
	(_tela.get_node("%Limpar") as Button).pressed.emit()
	assert_int(_tela.config.deck_ids.size()).is_equal(0)
	assert_str(_tela.texto_contador()).is_equal("0 de %d habilidades" % aj.deck_treino_max)
	assert_bool((_tela.get_node("%Entrar") as Button).disabled).is_true()
	assert_str(_tela.texto_rodape()).is_equal(_tela.motivo())
	# Ativar fichas põe no deck até o máximo; a seguinte é recusada com aviso.
	var fichas := _tela.fichas()
	for i in aj.deck_treino_max:
		fichas[i]._gui_input(_aceitar())
		assert_bool(fichas[i].no_deck).is_true()
	assert_int(_tela.config.deck_ids.size()).is_equal(aj.deck_treino_max)
	assert_bool((_tela.get_node("%Entrar") as Button).disabled).is_false()
	var extra: FichaPoderTreino = fichas[aj.deck_treino_max]
	assert_bool(extra.bloqueada).is_true()
	assert_bool(_tela.alternar_poder(StringName(extra.poder.id))).is_false()
	assert_int(_tela.config.deck_ids.size()).is_equal(aj.deck_treino_max)
	assert_str(_tela.texto_rodape()).contains("Tire um")
	# Ativar de novo tira do deck.
	fichas[0]._gui_input(_aceitar())
	assert_bool(fichas[0].no_deck).is_false()
	assert_bool(extra.bloqueada).is_false()
	# O filtro esconde os outros tipos sem mexer no deck.
	_tela.filtrar("salto")
	var visiveis := 0
	for f in fichas:
		assert_bool(f.visible).is_equal(f.poder.arquetipo == "salto")
		if f.visible:
			visiveis += 1
	assert_int(visiveis).is_greater(0)
	assert_int(_tela.config.deck_ids.size()).is_equal(aj.deck_treino_max - 1)
	# Sugerido volta a um deck válido.
	(_tela.get_node("%Sugerido") as Button).pressed.emit()
	assert_str(_tela.motivo()).is_empty()


func test_foco_na_ficha_mostra_o_efeito_completo_no_detalhe() -> void:
	var detalhe := _tela.get_node("%Detalhe") as DetalhePoderTreino
	assert_object(detalhe.poder).is_null()
	var f: FichaPoderTreino = _tela.fichas()[0]
	f.grab_focus()
	assert_object(detalhe.poder).is_same(f.poder)
	assert_str(detalhe.nome()).is_equal(f.poder.nome)
	assert_str(detalhe.texto_efeito()).contains(EstiloTreino.texto_efeito(f.poder))


func test_opcoes_da_luta_mudam_a_config() -> void:
	# Interruptores de verdade: alternar muda a config e o estado visível.
	var energia := _tela.get_node("%EnergiaInfinita") as InterruptorTreino
	assert_bool(energia.ligado).is_false()
	energia._gui_input(_aceitar())
	assert_bool(energia.ligado).is_true()
	assert_bool(_tela.config.energia_infinita).is_true()
	(_tela.get_node("%RecargasInstantaneas") as InterruptorTreino).alternar()
	(_tela.get_node("%CameraLenta") as InterruptorTreino).alternar()
	assert_bool(_tela.config.recargas_instantaneas).is_true()
	assert_bool(_tela.config.camera_lenta).is_true()
	# Oponente faz: um botão por opção, um ligado por vez.
	var botoes: Array[Node] = _tela.get_node("%Comportamentos").get_children()
	assert_int(botoes.size()).is_equal(ConfigTreino.NOMES_COMPORTAMENTO.size())
	(botoes[2] as Button).pressed.emit()
	assert_int(_tela.config.comportamento).is_equal(ConfigTreino.Comportamento.IA)
	assert_bool((botoes[2] as Button).button_pressed).is_true()
	assert_bool((botoes[0] as Button).button_pressed).is_false()
	# Local: uma miniatura por Local; escolher troca a config e o nome mostrado.
	var locais := _tela.miniaturas_local()
	assert_int(locais.size()).is_equal(Dados.catalogo.locais.size())
	var outro: MiniaturaLocalTreino = locais[1] if locais[0].selecionado else locais[0]
	outro._gui_input(_aceitar())
	assert_str(String(_tela.config.local_id)).is_equal(outro.local.id)
	assert_bool(outro.selecionado).is_true()
	assert_str((_tela.get_node("%NomeLocal") as Label).text).is_equal(outro.local.nome)
	# Assinaturas: os seletores só ligam com a troca; trocar sem escolher bloqueia o Entrar.
	var opcao_e := _tela.get_node("%OpcaoE") as OptionButton
	assert_bool(opcao_e.disabled).is_true()
	(_tela.get_node("%Trocar") as InterruptorTreino).alternar()
	assert_bool(_tela.config.trocar_assinaturas).is_true()
	assert_bool(opcao_e.disabled).is_false()
	assert_str(_tela.motivo()).is_not_empty()
	opcao_e.select(3)
	opcao_e.item_selected.emit(3)
	assert_str(_tela.motivo()).is_empty()
	var trocada: PoderDados = Dados.poder(_tela.config.assinatura_ids[0])
	assert_str(_painel("PainelVoce").nomes_assinaturas()[0]).is_equal(trocada.nome)
	assert_str(opcao_e.get_item_text(3)).is_equal(trocada.nome)


func test_aba_criatura_no_mundo_so_tem_especies_com_assinatura_e_pede_o_bestiario() -> void:
	var pedidos: Array[StringName] = []
	_tela.bestiario_pedido.connect(func(id: StringName) -> void: pedidos.append(id))
	(_tela.get_node("%AbaMundo") as Button).pressed.emit()
	assert_str(String(_tela.aba)).is_equal(String(TreinoConfig.ABA_MUNDO))
	assert_bool((_tela.get_node("%PaginaMundo") as Control).visible).is_true()
	assert_bool((_tela.get_node("%PaginaLuta") as Control).visible).is_false()
	var criatura := _painel("PainelCriatura")
	var esperadas := 0
	for m: MonstroDados in Dados.catalogo.monstros:
		if not m.poderes_assinatura.is_empty():
			esperadas += 1
	assert_int(esperadas).is_greater(0)
	assert_int(criatura.miniaturas().size()).is_equal(esperadas)
	for mini in criatura.miniaturas():
		assert_bool(mini.monstro.poderes_assinatura.is_empty()).is_false()
	# Escolher uma criatura mostra os poderes que 1 e 2 forçam.
	var escolhida: MiniaturaMonstroTreino = criatura.miniaturas()[0]
	escolhida._gui_input(_aceitar())
	assert_str(String(_tela.config.especie_mundo_id)).is_equal(escolhida.monstro.id)
	var poder1 := _tela.get_node("%PoderMundo1") as DetalhePoderTreino
	assert_object(poder1.poder).is_same(escolhida.monstro.poderes_assinatura[0])
	# Entrar, nesta aba, pede o bestiário (e não a luta).
	var lutas: Array = []
	_tela.entrar_pedido.connect(func(c: ConfigTreino) -> void: lutas.append(c))
	(_tela.get_node("%Entrar") as Button).pressed.emit()
	assert_array(pedidos).contains_exactly([StringName(escolhida.monstro.id)])
	assert_array(lutas).is_empty()
	assert_str(String(TreinoConfig.ultima.especie_mundo_id)).is_equal(escolhida.monstro.id)
	# Reabrir com as últimas escolhas (volta da Pausa) cai na mesma aba.
	_tela.mostrar_aba(TreinoConfig.ABA_LUTA)
	_tela.abrir(TreinoConfig.ultima)
	assert_str(String(_tela.aba)).is_equal(String(TreinoConfig.ABA_MUNDO))
	assert_bool((_tela.get_node("%PaginaMundo") as Control).visible).is_true()


func test_entrar_emite_a_config_e_cancelar_fecha() -> void:
	var configs: Array[ConfigTreino] = []
	var fechou: Array[bool] = []
	_tela.entrar_pedido.connect(func(c: ConfigTreino) -> void: configs.append(c))
	_tela.fechar_pedido.connect(func() -> void: fechou.append(true))
	(_tela.get_node("%Entrar") as Button).pressed.emit()
	assert_int(configs.size()).is_equal(1)
	assert_str(String(configs[0].monstro_id)).is_equal(String(_tela.config.monstro_id))
	assert_object(TreinoConfig.ultima).is_not_null()
	var cancelar := InputEventAction.new()
	cancelar.action = &"ui_cancel"
	cancelar.pressed = true
	_tela._unhandled_input(cancelar)
	(_tela.get_node("%Fechar") as Button).pressed.emit()
	assert_int(fechou.size()).is_equal(2)


func test_reabrir_mostra_as_ultimas_escolhas() -> void:
	var c := _tela.padrao()
	c.oponente_id = StringName((Dados.catalogo.monstros[3] as MonstroDados).id)
	c.camera_lenta = true
	c.comportamento = ConfigTreino.Comportamento.ESQUIVA
	_tela.abrir(c)
	assert_str(_painel("PainelOponente").monstro.id).is_equal(String(c.oponente_id))
	assert_bool((_tela.get_node("%CameraLenta") as InterruptorTreino).ligado).is_true()
	var botoes: Array[Node] = _tela.get_node("%Comportamentos").get_children()
	assert_bool((botoes[1] as Button).button_pressed).is_true()
	# A tela edita uma cópia: mexer nela não altera a config recebida.
	_tela.alternar_poder(_tela.config.deck_ids[0])
	assert_int(c.deck_ids.size()).is_equal(_tela.config.deck_ids.size() + 1)


func test_resumo_abre_as_etapas_e_b_volta_ao_cartao() -> void:
	# Config padrão válida: o resumo abre com o foco no Entrar.
	_tela.foco_inicial()
	assert_str(String(_tela.etapa)).is_equal("")
	assert_object(_tela.get_viewport().gui_get_focus_owner()).is_same(_tela.get_node("%Entrar"))
	assert_bool((_tela.get_node("%PaginaResumo") as Control).visible).is_true()
	# Faixa em cima, cartões embaixo, rodapé por último.
	var voce := _tela.cartao(&"voce")
	assert_object(voce.find_valid_focus_neighbor(SIDE_RIGHT)).is_same(_tela.cartao(&"oponente"))
	assert_object(voce.find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(_tela.cartao(&"arena"))
	assert_object(_tela.cartao(&"regras").find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(_tela.get_node("%Entrar"))
	# O cartão Você abre os Lutadores, com o foco na criatura escolhida.
	voce.pressed.emit()
	assert_str(String(_tela.etapa)).is_equal("lutadores")
	assert_bool((_tela.get_node("%Confronto") as Control).visible).is_true()
	assert_bool((_tela.get_node("%PainelDeck") as Control).visible).is_false()
	assert_object(_tela.get_viewport().gui_get_focus_owner()).is_same(_painel("PainelVoce").miniatura_escolhida())
	# LB/RB andam pelas etapas; B volta ao resumo com o foco no cartão de onde veio.
	var proximo := InputEventAction.new()
	proximo.action = &"interface_montagem_prox"
	proximo.pressed = true
	_tela._unhandled_input(proximo)
	assert_str(String(_tela.etapa)).is_equal("deck")
	assert_bool((_tela.get_node("%PainelDeck") as Control).visible).is_true()
	var cancelar := InputEventAction.new()
	cancelar.action = &"ui_cancel"
	cancelar.pressed = true
	_tela._unhandled_input(cancelar)
	assert_str(String(_tela.etapa)).is_equal("")
	assert_object(_tela.get_viewport().gui_get_focus_owner()).is_same(_tela.cartao(&"deck"))
	# Na etapa Cenário, as miniaturas viram fotos grandes.
	_tela.cartao(&"arena").pressed.emit()
	assert_str(String(_tela.etapa)).is_equal("cenario")
	assert_float(_tela.miniaturas_local()[0].custom_minimum_size.x).is_equal(TreinoConfig.MINIATURA_GRANDE.x)


func test_oponente_faz_em_lista_vertical_com_a_ia_dificil_no_resumo() -> void:
	# Arrange: etapa Regras aberta, com o layout calculado.
	_tela.abrir_etapa(&"regras")
	await get_tree().process_frame
	await get_tree().process_frame
	var botoes: Array[Node] = _tela.get_node("%Comportamentos").get_children()
	# Assert: uma opção embaixo da outra, com o texto numa linha só, e o D-pad desce de uma para a outra.
	for i in range(1, botoes.size()):
		var acima := botoes[i - 1] as Button
		var abaixo := botoes[i] as Button
		assert_float(abaixo.global_position.y).is_greater(acima.global_position.y)
		assert_float(abaixo.global_position.x).is_equal(acima.global_position.x)
		assert_object(acima.find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(abaixo)
		assert_str(abaixo.text).is_equal(ConfigTreino.NOMES_COMPORTAMENTO[i])
	# Act: escolhe a IA difícil.
	(botoes[ConfigTreino.Comportamento.IA_DIFICIL] as Button).pressed.emit()
	# Assert: a config e o cartão do resumo mostram a escolha, com o nome inteiro.
	assert_int(_tela.config.comportamento).is_equal(ConfigTreino.Comportamento.IA_DIFICIL)
	assert_str(_tela.cartao(&"comportamento").nome).is_equal("IA da Campeã")
	(botoes[ConfigTreino.Comportamento.IA] as Button).pressed.emit()
	assert_str(_tela.cartao(&"comportamento").nome).is_equal("IA do Novato")


func test_resumo_usa_os_retratos_e_regras_sem_vao() -> void:
	# Arrange + Act: resumo com a config padrão.
	var voce := _tela.cartao(&"voce")
	var oponente := _tela.cartao(&"oponente")
	# Assert: retrato pintado cobrindo a arte (sem a imagem do modelo com brilho), o "trocadas" saiu do cartão das
	# habilidades inatas e o texto das Regras começa no topo.
	assert_object(voce.arte).is_same(ArteHud.retrato(String(_tela.config.monstro_id)))
	assert_int(voce.modo).is_equal(CartaoArte.Modo.COBRIR)
	assert_object(oponente.arte).is_same(ArteHud.retrato(String(_tela.config.oponente_id)))
	assert_object(_tela.cartao(&"comportamento").arte).is_same(oponente.arte)
	(_tela.get_node("%Trocar") as InterruptorTreino).alternar()
	assert_str(_tela.cartao(&"inatas").canto).is_empty()
	assert_bool(_tela.cartao(&"regras").texto_no_topo).is_true()


func test_fechar_e_entrar_tem_a_mesma_altura_e_ficam_no_centro() -> void:
	# Arrange
	await get_tree().process_frame
	var fechar := _tela.get_node("%Fechar") as Button
	var entrar := _tela.get_node("%Entrar") as Button
	# Act
	var centro_par := (fechar.global_position.x + entrar.global_position.x + entrar.size.x) * 0.5
	# Assert: mesma altura e largura, lado a lado (Fechar à esquerda) e centrados na tela.
	assert_float(fechar.size.y).is_equal(entrar.size.y)
	assert_float(fechar.size.x).is_equal(entrar.size.x)
	assert_float(fechar.global_position.x).is_less(entrar.global_position.x)
	assert_float(centro_par).is_equal_approx(_tela.size.x * 0.5, 2.0)
