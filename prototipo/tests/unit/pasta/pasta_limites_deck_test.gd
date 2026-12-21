extends GdUnitTestSuite
## Limites do deck na Tela da pasta (pedido de 2026-12-20): mover_poder não deixa passar do máximo de cartas nem do
## orçamento (bloqueio_entrada diz por quê); tirar do deck sempre pode; uma Formação salva acima do limite
## (rebalanceamento) aparece em limites_estourados() e a Preparação não troca o deck sozinha.


func _cat() -> CatalogoPasta:
	return Dados.para_pasta()


func _scan() -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = StringName(Dados.catalogo.monstros[0].id)
	s.estado = &"normal"
	s.agilidade = 50
	s.forca = 50
	s.mente = 50
	s.animo = 50
	s.energia = 40
	s.data_scan = 1
	return s


## Estado com todos os poderes registrados e o deck vazio.
func _estado(modo := EstadoTelaPasta.Modo.ESTACAO) -> EstadoTelaPasta:
	var col := Colecao.new()
	Pasta.aplicar_kit_inicial(col, _cat())
	col.scans.append(_scan())
	for id in Dados.poderes:
		if not col.poderes_registrados.has(StringName(id)):
			col.poderes_registrados.append(StringName(id))
	var npc: NpcDados = Dados.npcs_em_ordem()[0] if modo == EstadoTelaPasta.Modo.PRE_LUTA else null
	var est := EstadoTelaPasta.new(col, _cat(), null, modo, npc)
	est.limpar()
	return est


## Poderes que podem ir no deck da espécie escolhida, do mais barato ao mais caro.
func _livres(est: EstadoTelaPasta, caros := false) -> Array[PoderDados]:
	var lista: Array[PoderDados] = []
	for p in est.poderes_disponiveis():
		if not est.inata(p) and not est.exclusiva_de_outra(p):
			lista.append(p)
	if caros:
		lista.reverse()
	return lista


func test_deck_cheio_nao_aceita_mais_uma_carta() -> void:
	# Arrange: o deck no máximo, só com as mais baratas (dentro do orçamento).
	var est := _estado()
	var livres := _livres(est)
	for p in livres:
		if est.montagem.poderes.size() >= est.deck_max():
			break
		est.alternar_poder(StringName(p.id))
	assert_int(est.montagem.poderes.size()).is_equal(est.deck_max())
	var fora: PoderDados = livres[est.deck_max()]
	# Act
	var bloqueio := est.bloqueio_entrada(StringName(fora.id))
	var moveu := est.mover_poder(StringName(fora.id))
	# Assert
	assert_int(bloqueio).is_equal(EstadoTelaPasta.Bloqueio.DECK_CHEIO)
	assert_bool(moveu).is_false()
	assert_int(est.montagem.poderes.size()).is_equal(est.deck_max())


func test_carta_que_passa_do_orcamento_nao_entra() -> void:
	# Arrange: as mais caras pela tela até a próxima não caber.
	var est := _estado()
	var barrada: PoderDados = null
	for p in _livres(est, true):
		if not est.mover_poder(StringName(p.id)):
			barrada = p
			break
	# Act
	var bloqueio: int = est.bloqueio_entrada(StringName(barrada.id)) if barrada != null else EstadoTelaPasta.Bloqueio.NENHUM
	# Assert: barrada pelo orçamento, e o custo nunca passou dele.
	assert_object(barrada).is_not_null()
	assert_int(bloqueio).is_equal(EstadoTelaPasta.Bloqueio.ORCAMENTO)
	assert_int(est.custo() + barrada.custo).is_greater(est.orcamento())
	assert_int(est.custo()).is_less_equal(est.orcamento())


func test_pela_tela_o_deck_nunca_passa_dos_limites() -> void:
	# Arrange
	var est := _estado()
	# Act: tenta pôr todas, das mais baratas e depois das mais caras.
	for p in _livres(est) + _livres(est, true):
		if not est.no_deck(StringName(p.id)):
			est.mover_poder(StringName(p.id))
	# Assert
	assert_int(est.montagem.poderes.size()).is_less_equal(est.deck_max())
	assert_int(est.custo()).is_less_equal(est.orcamento())
	assert_bool(est.acima_do_limite()).is_false()


func test_tirar_do_deck_sempre_pode_mesmo_acima_do_limite() -> void:
	# Arrange: save antigo com cartas demais (alternar_poder não confere regra).
	var est := _estado()
	for p in _livres(est).slice(0, est.deck_max() + 1):
		est.alternar_poder(StringName(p.id))
	var primeira := est.montagem.poderes[0]
	# Act
	var bloqueio := est.bloqueio_entrada(primeira)
	var moveu := est.mover_poder(primeira)
	# Assert
	assert_int(bloqueio).is_equal(EstadoTelaPasta.Bloqueio.NENHUM)
	assert_bool(moveu).is_true()
	assert_bool(est.no_deck(primeira)).is_false()


func test_save_acima_do_limite_lista_os_dois_limites() -> void:
	# Arrange: as mais caras, uma a mais que o máximo (passa do máximo e do orçamento).
	var est := _estado()
	for p in _livres(est, true).slice(0, est.deck_max() + 1):
		est.alternar_poder(StringName(p.id))
	# Act
	var limites := est.limites_estourados()
	# Assert
	assert_bool(est.acima_do_limite()).is_true()
	assert_array(limites).contains([ResultadoValidacao.Motivo.DECK_LONGO, ResultadoValidacao.Motivo.ORCAMENTO])


func test_deck_curto_nao_conta_como_limite_estourado() -> void:
	# Arrange
	var est := _estado()
	est.mover_poder(StringName(_livres(est)[0].id))
	# Act / Assert: o mínimo é aviso, não limite (não dá para impedir).
	assert_bool(est.validacao().tem(ResultadoValidacao.Motivo.DECK_CURTO)).is_true()
	assert_bool(est.acima_do_limite()).is_false()


func test_deck_curto_prende_a_saida_so_no_acervo_e_so_se_da_para_completar() -> void:
	# Arrange
	var acervo := _estado()
	acervo.mover_poder(StringName(_livres(acervo)[0].id))
	var pre := _estado(EstadoTelaPasta.Modo.PRE_LUTA)
	pre.limpar()
	pre.mover_poder(StringName(_livres(pre)[0].id))
	var sem_cartas := _estado()
	sem_cartas.colecao.poderes_registrados.clear()
	# Act / Assert
	assert_bool(acervo.deck_curto()).is_true()
	assert_bool(acervo.sugerir_completa_o_deck()).is_true()
	assert_bool(acervo.deck_curto_prende_a_saida()).is_true()
	assert_bool(pre.deck_curto()).is_true()
	assert_bool(pre.deck_curto_prende_a_saida()).is_false()
	# Sem habilidades na coleção não dá para completar: não prende (o jogador ficaria sem saída).
	assert_bool(sem_cartas.sugerir_completa_o_deck()).is_false()
	assert_bool(sem_cartas.deck_curto_prende_a_saida()).is_false()
	# Completo, solta.
	acervo.sugerir()
	assert_bool(acervo.deck_curto_prende_a_saida()).is_false()


func test_preparacao_nao_troca_sozinha_o_deck_acima_do_limite() -> void:
	# Arrange: Montagem salva com cartas demais.
	var base := _estado()
	var ids: Array[StringName] = []
	for p in _livres(base).slice(0, base.deck_max() + 1):
		ids.append(StringName(p.id))
	var montagem := Montagem.new()
	montagem.scan = base.colecao.scans[0]
	montagem.poderes.assign(ids)
	# Act
	var est := EstadoTelaPasta.new(base.colecao, _cat(), montagem, EstadoTelaPasta.Modo.PRE_LUTA,
		Dados.npcs_em_ordem()[0])
	# Assert: o deck continua o do save (o jogador ajusta pela janela) e o Lutar fica bloqueado.
	assert_bool(est.sugerido_automaticamente).is_false()
	assert_array(est.montagem.poderes).is_equal(ids)
	assert_bool(est.acima_do_limite()).is_true()
	assert_bool(est.pode_lutar()).is_false()
