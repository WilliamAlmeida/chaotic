extends GdUnitTestSuite
## Salão, Tela da pasta, Pré-luta e painel de carta nova pelo Fluxo (story pasta-e-salao/002):
## registrar_scan -> Salão -> painel -> Pasta lista a carta -> Desafiar -> Pré-luta -> Lutar com ConfigPartida válida.

var _raiz: Node
var _cena_atual: Node
var _interface: CanvasLayer


func before_test() -> void:
	Jogo.novo_jogo(42)
	_raiz = Node.new()
	_cena_atual = Node.new()
	_interface = CanvasLayer.new()
	var pausa := CanvasLayer.new()
	pausa.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	var transicao := CanvasLayer.new()
	transicao.process_mode = Node.PROCESS_MODE_ALWAYS
	for n: Node in [_cena_atual, _interface, pausa, transicao]:
		_raiz.add_child(n)
	add_child(_raiz)
	Fluxo.registrar_moldura(_cena_atual, _interface, pausa, transicao)
	Fluxo.fades_zero = true


func after_test() -> void:
	Fluxo.limpar_moldura()
	Fluxo.fades_zero = false
	_raiz.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _scan() -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = StringName(Dados.catalogo.monstros[0].id)
	s.estado = &"auge"
	s.agilidade = 60
	s.forca = 70
	s.mente = 45
	s.animo = 55
	s.energia = 45
	s.data_scan = 10
	return s


func _esperar_ocioso() -> void:
	for i in 600:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			break
	await get_tree().process_frame


func _ir_ao_salao() -> Salao:
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	return Fluxo.cena() as Salao


func test_scan_painel_pasta_desafiar_lutar() -> void:
	Jogo.registrar_scan(_scan())
	var salao: Salao = await _ir_ao_salao()
	assert_object(salao).is_not_null()

	# Painel de carta nova ao chegar (R12), em contexto Interface.
	var painel := salao.camada_aberta() as PainelCartaNova
	assert_object(painel).is_not_null()
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.INTERFACE)
	assert_str(String(painel.carta_atual().especie_id)).is_equal(String(_scan().especie_id))
	assert_array(Jogo.estado.cartas_novas_pendentes).is_empty()
	assert_bool(Jogo.estado.colecao.scans[0].nova).is_true()
	painel.avancar()
	assert_object(salao.camada_aberta()).is_null()
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)

	# Estação Pasta: lista a carta com o selo NOVA; depois de vista, o selo sai da coleção.
	var tela := salao.interagir(Salao.ESTACAO_PASTA) as TelaPasta
	assert_object(tela).is_not_null()
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.INTERFACE)
	assert_int(tela.estado.opcoes_monstro().size()).is_equal(1)
	assert_bool(tela.selo_nova_visivel()).is_true()
	assert_bool(Jogo.estado.colecao.scans[0].nova).is_false()
	assert_bool((tela.get_node("%Lutar") as Button).visible).is_false()
	await get_tree().process_frame
	assert_object(get_viewport().gui_get_focus_owner()).is_not_null()
	tela.fechar()
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)
	assert_object(Jogo.montagem_atual().scan).is_not_null()

	# Desafiar: Pré-luta com os dois candidatos; Lutar entrega uma ConfigPartida válida.
	var capturadas: Array[ConfigPartida] = []
	salao.iniciar_luta = func(c: ConfigPartida) -> void: capturadas.append(c)
	var pre := salao.interagir(Salao.ESTACAO_DESAFIAR) as PreLuta
	assert_object(pre).is_not_null()
	assert_int(pre.estado.candidatos_local().size()).is_equal(2)
	assert_bool((pre.get_node("%Lutar") as Button).visible).is_true()
	assert_bool(pre.lutar_habilitado()).is_true()
	pre.lutar()
	assert_int(capturadas.size()).is_equal(1)
	var cfg := capturadas[0]
	assert_object(cfg.npc).is_not_null()
	assert_int(cfg.locais_candidatos.size()).is_equal(2)
	assert_bool(cfg.locais_candidatos.has(cfg.local)).is_true()
	assert_str(String(cfg.jogador.scan.especie_id)).is_equal(String(_scan().especie_id))
	assert_bool(Pasta.validar(Jogo.montagem_atual(), Jogo.estado.colecao, Dados.para_pasta()).ok()).is_true()


func test_jogo_novo_acervo_desafiar_e_treino_ficam_travados_e_avisam() -> void:
	# Playtest de 2026-12-19: antes do primeiro scan só a Saída funciona.
	var salao: Salao = await _ir_ao_salao()
	assert_object(salao.camada_aberta()).is_null()
	for estacao: StringName in [Salao.ESTACAO_PASTA, Salao.ESTACAO_DESAFIAR, Salao.ESTACAO_TREINO]:
		assert_object(salao.interagir(estacao)).is_null()
		assert_str(salao.mensagem_visivel()).is_equal(Salao.AVISO_TRAVADA)
		assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)
	assert_bool((salao.estacao(Salao.ESTACAO_SAIDA) as EstacaoSalao).travada).is_false()
	assert_bool(salao.estacao(Salao.ESTACAO_PASTA).travada).is_true()
	assert_bool(salao.estacao(Salao.ESTACAO_TREINO).travada).is_true()
	# Os portões que levam a elas também ficam apagados; o do Portal, não.
	for nome: String in ["Acervo", "Desafiar", "Treino"]:
		assert_bool((salao.get_node("Portoes/" + nome) as EstacaoSalao).travada).is_true()
	assert_bool((salao.get_node(^"Portoes/Portal") as EstacaoSalao).travada).is_false()
	assert_bool((salao.get_node(Salao.HOLOGRAMA) as Node3D).visible).is_false()


func test_depois_do_primeiro_scan_as_estacoes_destravam() -> void:
	Jogo.registrar_scan(_scan())
	var salao: Salao = await _ir_ao_salao()
	salao.fechar_camada()
	assert_bool((salao.estacao(Salao.ESTACAO_PASTA) as EstacaoSalao).travada).is_false()
	assert_bool((salao.estacao(Salao.ESTACAO_TREINO) as EstacaoSalao).travada).is_false()
	assert_bool((salao.get_node(Salao.HOLOGRAMA) as Node3D).visible).is_true()
	assert_object(salao.interagir(Salao.ESTACAO_PASTA)).is_instanceof(TelaPasta)


func test_pre_luta_bloqueada_mostra_o_motivo() -> void:
	Jogo.registrar_scan(_scan())
	var salao: Salao = await _ir_ao_salao()
	salao.fechar_camada()
	var capturadas: Array[ConfigPartida] = []
	salao.iniciar_luta = func(c: ConfigPartida) -> void: capturadas.append(c)
	var pre := salao.desafiar()
	# Pronta: sem aviso (o Lutar já diz; pedido de 2026-12-20) e a faixa do oponente só com o Cenário dele no sorteio
	# (o do jogador já está no cartão Cenário).
	assert_bool(pre.aviso().visible).is_false()
	var faixa := pre.get_node("%Oponente") as FaixaOponente
	assert_bool(faixa.visible).is_true()
	assert_str(faixa.candidatos_texto()).contains(pre.estado.local_npc().nome)
	if pre.estado.local_jogador() != pre.estado.local_npc():
		assert_str(faixa.candidatos_texto()).not_contains(pre.estado.local_jogador().nome)
	pre.estado.limpar()
	pre.atualizar()
	assert_bool(pre.lutar_habilitado()).is_false()
	assert_bool((pre.get_node("%Lutar") as Button).disabled).is_true()
	# Só o deck curto: o cartão Deck mostra em vermelho e o aviso não repete.
	assert_bool(pre.aviso().visible).is_false()
	assert_str((pre.get_node("%CartaoDeck") as CartaoArte).alerta).contains("Mínimo")
	pre.lutar()
	assert_int(capturadas.size()).is_equal(0)


func test_deck_em_grade_move_o_poder_e_mantem_o_foco() -> void:
	Jogo.registrar_scan(_scan())
	var salao: Salao = await _ir_ao_salao()
	salao.fechar_camada()
	var tela := salao.interagir(Salao.ESTACAO_PASTA) as TelaPasta
	var est := tela.estado
	# A grade do deck desenha todos os espaços: uma ficha por poder e o resto vazio.
	assert_int(tela.fichas_deck().size()).is_equal(est.montagem.poderes.size())
	assert_int((tela.get_node("%BlocoDeck") as Control).get_child_count()).is_equal(est.deck_max())
	assert_int(tela.fichas_deck().size() + tela.fichas_disponiveis().size()).is_equal(est.poderes_disponiveis().size())
	# Mover tira o poder do deck, a ficha vai para "Disponíveis" com o foco, e o detalhe a acompanha.
	var id := StringName(tela.fichas_deck()[0].poder.id)
	tela.mover(id)
	assert_bool(est.no_deck(id)).is_false()
	await get_tree().process_frame
	var foco := get_viewport().gui_get_focus_owner() as FichaDeck
	assert_object(foco).is_not_null()
	assert_str(foco.poder.id).is_equal(String(id))
	assert_bool(foco.no_deck).is_false()
	assert_bool(tela.fichas_disponiveis().has(foco)).is_true()
	assert_str(String(tela.detalhe().assunto)).is_equal("poder")
	assert_str(tela.detalhe().titulo()).is_equal(foco.poder.nome)
	# E volta para o deck do mesmo jeito.
	tela.mover(id)
	assert_bool(est.no_deck(id)).is_true()
	assert_int((tela.get_node("%BlocoDeck") as Control).get_child_count()).is_equal(est.deck_max())


func test_filtro_de_tipo_so_mostra_o_tipo_escolhido() -> void:
	Jogo.registrar_scan(_scan())
	var salao: Salao = await _ir_ao_salao()
	salao.fechar_camada()
	var tela := salao.interagir(Salao.ESTACAO_PASTA) as TelaPasta
	tela.estado.limpar()
	tela.atualizar()
	var todos := tela.fichas_disponiveis().size()
	assert_int(todos).is_equal(tela.estado.poderes_livres().size())
	var tipo: String = tela.fichas_disponiveis()[0].poder.arquetipo
	tela.filtro().escolher(tipo)
	var filtradas := tela.fichas_disponiveis()
	assert_int(filtradas.size()).is_greater(0)
	for ficha in filtradas:
		assert_str(ficha.poder.arquetipo).is_equal(tipo)
	var esperadas := 0
	for p: PoderDados in tela.estado.poderes_livres():
		if p.arquetipo == tipo:
			esperadas += 1
	assert_int(filtradas.size()).is_equal(esperadas)
	tela.filtro().escolher("")
	assert_int(tela.fichas_disponiveis().size()).is_equal(todos)


func test_detalhe_segue_o_foco_e_resume_o_time_sem_carta_em_foco() -> void:
	Jogo.registrar_scan(_scan())
	var salao: Salao = await _ir_ao_salao()
	salao.fechar_camada()
	var pre := salao.desafiar()
	await get_tree().process_frame
	# Pronta: abre no hub com o foco no Lutar.
	assert_str(String(pre.etapa)).is_equal("")
	assert_object(get_viewport().gui_get_focus_owner()).is_same(pre.get_node("%Lutar"))
	# Cada etapa mostra no detalhe a carta em foco; o botão Formação, o resumo do time.
	pre.abrir_etapa(&"criatura")
	pre.cartoes_opcao()[0].grab_focus()
	assert_str(String(pre.detalhe().assunto)).is_equal("monstro")
	pre.abrir_etapa(&"equipamento")
	pre.cartoes_opcao()[0].grab_focus()
	assert_str(String(pre.detalhe().assunto)).is_equal("equipamento")
	pre.abrir_etapa(&"local")
	pre.cartoes_opcao()[0].grab_focus()
	assert_str(String(pre.detalhe().assunto)).is_equal("local")
	(pre.get_node("%Pronto") as Control).grab_focus()
	assert_str(String(pre.detalhe().assunto)).is_equal("resumo")


func test_detalhe_nao_corta_texto_com_o_lutar_bloqueado() -> void:
	Jogo.registrar_scan(_scan())
	var ids: Array[StringName] = []
	for id in Dados.poderes:
		ids.append(StringName(id))
	Jogo.registrar_poderes(ids)
	var salao: Salao = await _ir_ao_salao()
	salao.fechar_camada()
	var pre := salao.desafiar()
	pre.estado.limpar()
	var vistos := 0
	for etapa: StringName in [&"criatura", &"equipamento", &"local", &"deck"]:
		pre.abrir_etapa(etapa)
		var itens: Array[Control] = [pre.get_node("%Pronto")]
		itens.append_array(pre.cartoes_opcao())
		if etapa == &"deck":
			itens.append_array(pre.fichas_disponiveis())
		for item in itens:
			item.grab_focus()
			await get_tree().process_frame
			await get_tree().process_frame
			vistos += 1
			assert_bool(pre.detalhe().corpo_cabe()).override_failure_message(
				"O detalhe corta o texto de: " + pre.detalhe().titulo()).is_true()
			assert_int(pre.detalhe().tamanho_corpo()).is_greater_equal(
				PainelDetalhe.TAMANHOS[PainelDetalhe.TAMANHOS.size() - 1])
			# O detalhe tem a altura do conteúdo: nunca passa por cima do botão de baixo nem sai da tela.
			assert_float(pre.detalhe().get_global_rect().end.y).override_failure_message(
				"O detalhe passou do botão: " + pre.detalhe().titulo()).is_less_equal(
				(pre.get_node("%Pronto") as Control).get_global_rect().position.y)
	assert_int(vistos).is_greater(10)


func test_sem_disponiveis_mostra_o_bloco_de_como_conseguir_poderes() -> void:
	Jogo.registrar_scan(_scan())
	var salao: Salao = await _ir_ao_salao()
	salao.fechar_camada()
	var tela := salao.interagir(Salao.ESTACAO_PASTA) as TelaPasta
	var bloco := tela.get_node("%ColecaoVazia") as ColecaoVazia
	# Kit inicial: os três poderes já estão no deck.
	assert_int(tela.fichas_disponiveis().size()).is_equal(0)
	assert_bool(bloco.visible).is_true()
	assert_str(bloco.texto()).contains("Escaneie criaturas")
	# Com um poder fora do deck o bloco some; filtrando por um tipo sem poderes ele volta, falando do filtro.
	tela.mover(StringName(tela.fichas_deck()[0].poder.id))
	assert_bool(bloco.visible).is_false()
	var tipo_livre: String = tela.fichas_disponiveis()[0].poder.arquetipo
	for arquetipo: String in ["projetil", "area", "investida", "salto"]:
		if arquetipo != tipo_livre:
			tela.filtro().escolher(arquetipo)
			break
	assert_bool(bloco.visible).is_true()
	assert_str(bloco.texto()).contains("filtro")


func test_foco_anda_pelo_hub_e_pelo_deck_sem_saltos() -> void:
	Jogo.registrar_scan(_scan())
	var salao: Salao = await _ir_ao_salao()
	salao.fechar_camada()
	var pre := salao.desafiar()
	await get_tree().process_frame
	var criatura: Control = pre.cartao(&"criatura")
	var equipamento: Control = pre.cartao(&"equipamento")
	var local: Control = pre.cartao(&"local")
	var deck_cartao: Control = pre.cartao(&"deck")
	var voltar := pre.get_node("%Voltar") as Control
	var lutar := pre.get_node("%Lutar") as Control
	# Hub: os cartões em duas colunas, as ações embaixo; nas bordas o foco não sai.
	assert_object(criatura.find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(equipamento)
	assert_object(criatura.find_valid_focus_neighbor(SIDE_RIGHT)).is_same(local)
	assert_object(local.find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(deck_cartao)
	assert_object(criatura.find_valid_focus_neighbor(SIDE_LEFT)).is_same(criatura)
	assert_object(equipamento.find_valid_focus_neighbor(SIDE_RIGHT)).is_same(voltar)
	assert_object(voltar.find_valid_focus_neighbor(SIDE_RIGHT)).is_same(lutar)
	assert_object(lutar.find_valid_focus_neighbor(SIDE_RIGHT)).is_same(deck_cartao)
	# A no cartão abre a etapa; B volta ao hub com o foco no cartão de onde veio.
	(deck_cartao as Button).pressed.emit()
	assert_str(String(pre.etapa)).is_equal("deck")
	var sugerir := pre.get_node("%Sugerir") as Control
	pre.mover(StringName(pre.fichas_deck()[2].poder.id))
	var deck := pre.fichas_deck()
	var livres := pre.fichas_disponiveis()
	var chip := pre.filtro().botao_ativo()
	assert_int(deck.size()).is_equal(2)
	assert_int(livres.size()).is_equal(1)
	assert_object(deck[0].find_valid_focus_neighbor(SIDE_RIGHT)).is_same(deck[1])
	assert_object(deck[1].find_valid_focus_neighbor(SIDE_RIGHT)).is_same(sugerir)
	assert_object(deck[1].find_valid_focus_neighbor(SIDE_LEFT)).is_same(deck[0])
	assert_object(deck[0].find_valid_focus_neighbor(SIDE_LEFT)).is_same(deck[0])
	# Os espaços vazios não têm foco (playtest de 2026-12-19): a última ficha do deck desce para os disponíveis.
	var ultima := deck[deck.size() - 1]
	# O filtro fica na linha do custo, acima do deck (playtest de 2026-12-19): chips -> deck -> disponíveis.
	assert_object(chip.find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(deck[0])
	assert_object(deck[0].find_valid_focus_neighbor(SIDE_TOP)).is_same(chip)
	assert_object(ultima.find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(livres[0])
	assert_object(livres[0].find_valid_focus_neighbor(SIDE_TOP)).is_same(ultima)
	assert_object(sugerir.find_valid_focus_neighbor(SIDE_LEFT)).is_same(livres[0])
	pre._unhandled_input(_acao(&"ui_cancel"))
	assert_str(String(pre.etapa)).is_equal("")
	assert_object(get_viewport().gui_get_focus_owner()).is_same(deck_cartao)


func _acao(nome: StringName) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = nome
	ev.pressed = true
	return ev


func test_telas_sem_texto_de_desenvolvedor() -> void:
	Jogo.registrar_scan(_scan())
	var salao: Salao = await _ir_ao_salao()
	salao.fechar_camada()
	var pre := salao.desafiar()
	await get_tree().process_frame
	pre.abrir_etapa(&"criatura")
	pre.cartoes_opcao()[0].grab_focus()
	var codigo := RegEx.create_from_string("\\([RA][0-9]+\\)")
	var id_interno := RegEx.create_from_string("[a-z]+_[a-z_]+")
	var textos := _textos(pre)
	assert_int(textos.size()).is_greater(10)
	for texto in textos:
		assert_object(codigo.search(texto)).override_failure_message("Código de regra na tela: " + texto).is_null()
		assert_object(id_interno.search(texto)).override_failure_message("Id interno na tela: " + texto).is_null()


## Textos de todos os Label e RichTextLabel visíveis sob `raiz`.
func _textos(raiz: Node) -> PackedStringArray:
	var lista := PackedStringArray()
	for no in raiz.find_children("*", "Control", true, false):
		var controle := no as Control
		if not controle.is_visible_in_tree():
			continue
		if controle is Label and (controle as Label).text != "":
			lista.append((controle as Label).text)
		elif controle is RichTextLabel:
			lista.append((controle as RichTextLabel).get_parsed_text())
	return lista


func test_sair_leva_a_regiao_pelo_ultimo_no() -> void:
	var salao: Salao = await _ir_ao_salao()
	Jogo.registrar_no(&"Inicio")
	salao.interagir(Salao.ESTACAO_SAIDA)
	await _esperar_ocioso()
	assert_str(String(Fluxo.tipo_atual)).is_equal(String(Fluxo.REGIAO))
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)


func test_fechar_a_pre_luta_aberta_pela_escada_volta_para_a_escada() -> void:
	# Arrange: com carta de monstro, a Pré-luta aberta por uma escolha na escada.
	Jogo.registrar_scan(_scan())
	var salao: Salao = await _ir_ao_salao()
	# O painel de carta nova abre ao chegar: fecha.
	salao.fechar_camada()
	await get_tree().process_frame
	var escada := salao.abrir_escada()
	assert_object(escada).is_not_null()
	escada.escolhido.emit(Dados.npcs_em_ordem()[0])
	await get_tree().process_frame
	var pre := _interface.get_child(_interface.get_child_count() - 1) as PreLuta
	assert_object(pre).is_not_null()
	# Act: B (fechar) na Pré-luta.
	pre.fechar_pedido.emit(Jogo.montagem_atual())
	await get_tree().process_frame
	# Assert: a escada está aberta de novo (auditoria de controle de 2026-12-13: voltava ao Salão).
	var topo := _interface.get_child(_interface.get_child_count() - 1)
	assert_object(topo).is_instanceof(EscadaRede)


func test_fechar_a_pre_luta_do_desafiar_direto_volta_ao_salao() -> void:
	Jogo.registrar_scan(_scan())
	var salao: Salao = await _ir_ao_salao()
	salao.fechar_camada()
	await get_tree().process_frame
	var pre := salao.desafiar()
	assert_object(pre).is_not_null()
	pre.fechar_pedido.emit(Jogo.montagem_atual())
	await get_tree().process_frame
	for filho: Node in _interface.get_children():
		assert_bool(filho is PreLuta or filho is EscadaRede).override_failure_message(filho.name).is_false()
