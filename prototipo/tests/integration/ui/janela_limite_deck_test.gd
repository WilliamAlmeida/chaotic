extends GdUnitTestSuite
## Janela de ajuste da Formação (pedido de 2026-12-20): com o deck salvo acima do limite, o Acervo e a Preparação
## abrem a janela; o botão leva à etapa Deck; até ajustar, não dá para sair (Formação, B, Voltar) nem lutar. Deck
## abaixo do mínimo no Acervo: a mesma janela abre só ao tentar sair, com o "Sugerir deck" ao lado.

const SituacoesAviso := preload("res://ferramentas/situacoes_aviso.gd")

var _telas: Array[Node] = []


func after_test() -> void:
	for t in _telas:
		if is_instance_valid(t):
			t.free()
	_telas.clear()


func _abrir(cena: String, situacao: String) -> TelaPasta:
	var tela := (load(cena) as PackedScene).instantiate() as TelaPasta
	add_child(tela)
	_telas.append(tela)
	tela.abrir(SituacoesAviso.montar(situacao))
	return tela


func _cancelar() -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = &"ui_cancel"
	ev.pressed = true
	return ev


func test_acervo_acima_do_limite_abre_a_janela_e_leva_ao_deck() -> void:
	# Arrange
	var tela := _abrir("res://cenas/ui/tela_pasta.tscn", "acervo-orcamento")
	var fechou := [false]
	tela.fechar_pedido.connect(func(_m: Montagem) -> void: fechou[0] = true)
	# Assert: a janela abriu dizendo o custo.
	assert_bool(tela.janela_limite().aberta()).is_true()
	assert_str(tela.janela_limite().texto()).contains("Custo %d" % tela.estado.custo())
	# Act: Ajustar o deck.
	tela.janela_limite().botao().pressed.emit()
	# Assert: etapa Deck, sem janela.
	assert_bool(tela.janela_limite().aberta()).is_false()
	assert_str(String(tela.etapa)).is_equal("deck")
	# Act: Formação e B não saem do Deck.
	(tela.get_node("%Pronto") as Button).pressed.emit()
	tela._unhandled_input(_cancelar())
	# Assert
	assert_str(String(tela.etapa)).is_equal("deck")
	assert_bool(tela.balao().visible).is_true()
	tela.fechar()
	assert_bool(fechou[0]).is_false()
	# Act: Sugerir põe o deck no limite; agora sai.
	tela.estado.sugerir()
	tela.atualizar()
	tela._unhandled_input(_cancelar())
	tela.fechar()
	# Assert
	assert_str(String(tela.etapa)).is_equal("")
	assert_bool(fechou[0]).is_true()


func test_preparacao_acima_do_limite_abre_a_janela_e_bloqueia_o_lutar() -> void:
	# Arrange / Act
	var tela := _abrir("res://cenas/ui/pre_luta.tscn", "preparacao-combo-maximo")
	# Assert
	assert_bool(tela.janela_limite().aberta()).is_true()
	assert_bool(tela.lutar_habilitado()).is_false()
	# B na janela vale o "Ajustar o deck".
	tela._unhandled_input(_cancelar())
	assert_str(String(tela.etapa)).is_equal("deck")


func test_deck_curto_nao_abre_a_janela_ao_entrar_e_esconde_o_aviso() -> void:
	var tela := _abrir("res://cenas/ui/tela_pasta.tscn", "acervo-deck-curto")
	assert_bool(tela.janela_limite().aberta()).is_false()
	# O cartão Deck já mostra o mínimo em vermelho: o aviso do hub seria repetido.
	assert_bool(tela.aviso().visible).is_false()


func test_acervo_com_deck_valido_mostra_a_dica() -> void:
	var tela := _abrir("res://cenas/ui/tela_pasta.tscn", "acervo-dica")
	assert_bool(tela.aviso().visible).is_true()


func test_acervo_deck_curto_ao_sair_abre_a_janela_e_leva_ao_deck() -> void:
	# Arrange
	var tela := _abrir("res://cenas/ui/tela_pasta.tscn", "acervo-deck-curto")
	var fechou := [false]
	tela.fechar_pedido.connect(func(_m: Montagem) -> void: fechou[0] = true)
	# Act: B no hub.
	tela._unhandled_input(_cancelar())
	# Assert: não saiu; janela do deck incompleto com o Sugerir.
	assert_bool(fechou[0]).is_false()
	assert_bool(tela.janela_limite().aberta()).is_true()
	assert_str(tela.janela_limite().titulo()).is_equal(JanelaLimite.TITULO_INCOMPLETO)
	assert_str(tela.janela_limite().texto()).contains("no mínimo %d" % tela.estado.deck_min())
	assert_bool(tela.janela_limite().botao_sugerir().visible).is_true()
	# Act: B na janela vale o "Ajustar o deck".
	tela._unhandled_input(_cancelar())
	# Assert: etapa Deck; daqui volta ao hub (o mínimo não prende a etapa), mas ainda não sai.
	assert_bool(tela.janela_limite().aberta()).is_false()
	assert_str(String(tela.etapa)).is_equal("deck")
	tela._unhandled_input(_cancelar())
	assert_str(String(tela.etapa)).is_equal("")
	(tela.get_node("%Voltar") as Button).pressed.emit()
	assert_bool(fechou[0]).is_false()
	assert_bool(tela.janela_limite().aberta()).is_true()


func test_acervo_deck_curto_sugerir_na_janela_completa_e_deixa_sair() -> void:
	# Arrange
	var tela := _abrir("res://cenas/ui/tela_pasta.tscn", "acervo-deck-curto")
	var fechou := [false]
	tela.fechar_pedido.connect(func(_m: Montagem) -> void: fechou[0] = true)
	tela.fechar()
	# Act
	tela.janela_limite().botao_sugerir().pressed.emit()
	# Assert: deck completo, hub, janela fechada; agora sai.
	assert_bool(tela.janela_limite().aberta()).is_false()
	assert_str(String(tela.etapa)).is_equal("")
	assert_int(tela.estado.montagem.poderes.size()).is_greater_equal(tela.estado.deck_min())
	tela.fechar()
	assert_bool(fechou[0]).is_true()


func test_janela_do_limite_nao_mostra_o_sugerir() -> void:
	var tela := _abrir("res://cenas/ui/tela_pasta.tscn", "acervo-orcamento")
	assert_str(tela.janela_limite().titulo()).is_equal(JanelaLimite.TITULO_LIMITE)
	assert_bool(tela.janela_limite().botao_sugerir().visible).is_false()


func test_preparacao_deck_curto_sai_sem_janela() -> void:
	var tela := _abrir("res://cenas/ui/pre_luta.tscn", "preparacao-deck-curto")
	tela.fechar()
	assert_bool(tela.janela_limite().aberta()).is_false()
