extends GdUnitTestSuite
## Sala de Treino: a ConfigTreino gera a partida certa; a estação Treino abre a tela e Entrar pede a luta de
## treino; a luta de treino não termina nem registra vitória; R reinicia posições e Energia; o log detalha o dano;
## o bestiário força poderes e o scan dele não entra na coleção.

var _raiz: Node
var _cena_atual: Node
var _interface: CanvasLayer
var _batalha: Batalha


func before_test() -> void:
	Jogo.novo_jogo(42)
	TreinoConfig.ultima = null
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
	if is_instance_valid(_batalha):
		_batalha.free()
	Fluxo.limpar_moldura()
	Fluxo.fades_zero = false
	_raiz.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	TreinoConfig.ultima = null
	Jogo.novo_jogo(0)


func _config() -> ConfigTreino:
	var c := ConfigTreino.new()
	c.monstro_id = &"fumarel"
	c.oponente_id = StringName((Dados.catalogo.monstros[0] as MonstroDados).id)
	for i in 4:
		c.deck_ids.append(StringName((Dados.catalogo.poderes[i] as PoderDados).id))
	c.local_id = StringName((Dados.catalogo.locais[0] as LocalDados).id)
	return c


func _esperar(cond: Callable, max_quadros := 900) -> bool:
	for i in max_quadros:
		if cond.call():
			return true
		await get_tree().physics_frame
	return bool(cond.call())


func _esperar_ocioso() -> void:
	for i in 600:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			break
	await get_tree().process_frame


func _batalha_treino(c: ConfigTreino) -> Batalha:
	var aj := (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
	aj.intro_local = 0.05
	aj.intro_iniciativa = 0.05
	aj.intro_equipamentos = 0.05
	_batalha = (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	_batalha.config = c.montar_partida(7)
	_batalha.ajustes = aj
	_batalha.caminho_log_treino = ""
	add_child(_batalha)
	return _batalha


func test_config_treino_gera_a_partida_certa() -> void:
	var c := _config()
	c.trocar_assinaturas = true
	c.assinatura_ids = [StringName((Dados.catalogo.poderes[5] as PoderDados).id), &""]
	c.comportamento = ConfigTreino.Comportamento.ESQUIVA
	c.energia_infinita = true
	var aj := Dados.ajustes(&"fluxo") as AjustesFluxo
	assert_str(c.validar(aj)).is_empty()
	var p := c.montar_partida(11)
	assert_bool(p.modo_treino).is_true()
	assert_int(p.semente).is_equal(11)
	assert_str(p.jogador.monstro.id).is_equal("fumarel")
	assert_str(p.inimigo.monstro.id).is_equal(String(c.oponente_id))
	assert_int(p.jogador.deck.size()).is_equal(4)
	assert_int(p.jogador.assinaturas.size()).is_equal(1)
	assert_str(p.jogador.assinaturas[0].id).is_equal(String(c.assinatura_ids[0]))
	assert_str(p.local.id).is_equal(String(c.local_id))
	assert_object(p.npc).is_null()
	assert_int(p.treino.comportamento).is_equal(ConfigTreino.Comportamento.ESQUIVA)
	assert_bool(p.treino.energia_infinita).is_true()
	# IA (Novato) leva o NPC; deck fora de 3..8 não valida.
	c.comportamento = ConfigTreino.Comportamento.IA
	assert_str(c.montar_partida(1).npc.id).is_equal("novato")
	c.deck_ids.resize(2)
	assert_str(c.validar(aj)).is_not_empty()


func test_estacao_treino_abre_a_tela_e_entrar_pede_a_luta() -> void:
	# A estação só abre depois do primeiro scan (playtest de 2026-12-19).
	Jogo.registrar_scan(ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel")))
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	var pedidas: Array[ConfigPartida] = []
	salao.iniciar_luta = func(cfg: ConfigPartida) -> void: pedidas.append(cfg)
	# A treinadora conversa e, na última fala, a tela abre.
	var conversa := salao.interagir(Salao.ESTACAO_TREINO) as ConversaRival
	for i in conversa.total() * 2:
		conversa.avancar()
	var tela := salao.camada_aberta() as TreinoConfig
	assert_object(tela).is_not_null()
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.INTERFACE)
	assert_str(tela.motivo()).is_empty()
	assert_bool(tela.entrar()).is_true()
	assert_int(pedidas.size()).is_equal(1)
	assert_bool(pedidas[0].modo_treino).is_true()
	assert_object(TreinoConfig.ultima).is_not_null()
	# A tela nova mostra o confronto com os modelos e as fichas do deck escolhido.
	assert_str((tela.get_node("%PainelVoce") as PainelCombatenteTreino).monstro.id).is_equal(String(tela.config.monstro_id))
	assert_int(tela.fichas().size()).is_equal(Dados.catalogo.poderes.size())


func test_luta_de_treino_nao_termina_nem_registra_vitoria() -> void:
	var b := _batalha_treino(_config())
	var terminou: Array = []
	var fins: Array = []
	b.terminou.connect(func(v: bool, _d: Dictionary) -> void: terminou.append(v))
	b.round_terminou.connect(func(_n: int, v: int, _m: StringName) -> void: fins.append(v))
	assert_bool(await _esperar(func() -> bool: return b.em_andamento)).is_true()
	var vencidos := Jogo.estado.npcs_vencidos.size()
	var scans := Jogo.estado.colecao.scans.size()
	for i in 2:
		b.inimigo.receber_dano(1.0e6)
		assert_bool(await _esperar(func() -> bool: return fins.size() > i)).is_true()
		# O round reinicia sozinho, com Energia cheia; a luta nunca termina.
		assert_bool(await _esperar(func() -> bool: return b.em_andamento)).is_true()
		assert_float(b.inimigo.energia).is_equal(b.inimigo.energia_max)
	assert_array(terminou).is_empty()
	# Mesmo um resultado de treino entregue ao Fluxo não registra vitória sobre o NPC.
	var r := ResultadoLuta.new()
	r.vitoria_jogador = true
	r.config = b.config
	r.config.npc = Dados.npc(&"novato")
	Fluxo.registrar_desfecho(r)
	assert_int(Jogo.estado.npcs_vencidos.size()).is_equal(vencidos)
	assert_int(Jogo.estado.colecao.scans.size()).is_equal(scans)


func test_r_reinicia_posicoes_e_energia_e_o_log_detalha_o_dano() -> void:
	var b := _batalha_treino(_config())
	assert_bool(await _esperar(func() -> bool: return b.em_andamento)).is_true()
	# Ponto de partida do lado A (gravado pela Batalha no spawn).
	var inicio: Vector3 = b._inicio_a.origin
	b.jogador.global_position = inicio + Vector3(3.0, 0.0, 2.0)
	var golpe := PoderDados.basico(9.0)
	Combate.aplicar_ataque(golpe, b.jogador, b.inimigo, b.config.local)
	assert_float(b.inimigo.energia).is_less(b.inimigo.energia_max)
	var linhas := "\n".join(b.treino.log_combate.linhas)
	assert_str(linhas).contains("acertou")
	assert_str(linhas).contains("base 9,0")
	assert_str(linhas).contains("− escudo")
	assert_str(b.treino.painel.texto()).contains("acertou")
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_R
	tecla.pressed = true
	b.treino._unhandled_input(tecla)
	assert_float(b.inimigo.energia).is_equal(b.inimigo.energia_max)
	assert_float(b.jogador.global_position.distance_to(inicio)).is_less(0.01)
	assert_str("\n".join(b.treino.log_combate.linhas)).contains("reiniciado")
	# L liga e desliga o painel.
	tecla.physical_keycode = KEY_L
	var antes := b.treino.painel.visible
	b.treino._unhandled_input(tecla)
	assert_bool(b.treino.painel.visible).is_equal(not antes)


func test_energia_infinita_nao_deixa_zerar() -> void:
	var c := _config()
	c.energia_infinita = true
	var b := _batalha_treino(c)
	var fins: Array = []
	b.round_terminou.connect(func(_n: int, v: int, _m: StringName) -> void: fins.append(v))
	assert_bool(await _esperar(func() -> bool: return b.em_andamento)).is_true()
	b.inimigo.receber_dano(1.0e6)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_bool(b.inimigo.vivo()).is_true()
	assert_array(fins).is_empty()


func test_bestiario_forca_poder_e_scan_nao_registra() -> void:
	Fluxo.ir_para_treino_mundo(&"fumarel")
	await _esperar_ocioso()
	var sala := Fluxo.cena() as SalaBestiario
	assert_object(sala).is_not_null()
	assert_bool(Fluxo.em_treino).is_true()
	assert_str(sala.criatura.especie.id).is_equal("fumarel")
	assert_int(sala.lista_criaturas().size()).is_equal(1)
	assert_bool(sala.forcar_poder(0)).is_true()
	assert_bool(sala.criatura.executor.ocupado()).is_true()
	assert_str("\n".join(sala.log_combate.linhas)).contains("anunciou")
	var scans := Jogo.estado.colecao.scans.size()
	var poderes := Jogo.estado.colecao.poderes_registrados.size()
	var s := ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	sala.scan.carta_concluida.emit(s)
	assert_int(Jogo.estado.colecao.scans.size()).is_equal(scans)
	assert_int(Jogo.estado.colecao.poderes_registrados.size()).is_equal(poderes)
	assert_str("\n".join(sala.log_combate.linhas)).contains("NÃO registrada")
