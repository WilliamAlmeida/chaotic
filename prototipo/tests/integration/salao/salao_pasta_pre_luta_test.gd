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


func test_desafiar_sem_monstro_nao_abre_e_avisa() -> void:
	var salao: Salao = await _ir_ao_salao()
	assert_object(salao.camada_aberta()).is_null()
	assert_object(salao.interagir(Salao.ESTACAO_DESAFIAR)).is_null()
	assert_str(salao.mensagem_visivel()).is_equal("Escaneie uma criatura primeiro")
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)
	# A estação Pasta abre mesmo sem carta de monstro e pede o scan.
	var tela := salao.interagir(Salao.ESTACAO_PASTA) as TelaPasta
	assert_str(tela.dica_texto()).contains("Escaneie uma criatura")
	assert_bool(tela.estado.validacao().tem(ResultadoValidacao.Motivo.INCOMPLETA)).is_false()


func test_pre_luta_bloqueada_mostra_o_motivo() -> void:
	Jogo.registrar_scan(_scan())
	var salao: Salao = await _ir_ao_salao()
	salao.fechar_camada()
	var capturadas: Array[ConfigPartida] = []
	salao.iniciar_luta = func(c: ConfigPartida) -> void: capturadas.append(c)
	var pre := salao.desafiar()
	pre.estado.limpar()
	pre.atualizar()
	assert_bool(pre.lutar_habilitado()).is_false()
	assert_bool((pre.get_node("%Lutar") as Button).disabled).is_true()
	assert_str(pre.dica_texto()).contains(ResultadoValidacao.texto(ResultadoValidacao.Motivo.DECK_CURTO))
	pre.lutar()
	assert_int(capturadas.size()).is_equal(0)


func test_sair_leva_a_regiao_pelo_ultimo_no() -> void:
	var salao: Salao = await _ir_ao_salao()
	Jogo.registrar_no(&"Inicio")
	salao.interagir(Salao.ESTACAO_SAIDA)
	await _esperar_ocioso()
	assert_str(String(Fluxo.tipo_atual)).is_equal(String(Fluxo.REGIAO))
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)
