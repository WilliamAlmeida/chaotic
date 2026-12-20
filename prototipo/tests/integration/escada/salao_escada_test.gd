extends GdUnitTestSuite
## Escolha do adversário no Salão (ia-de-duelista.md, regra 12): com um só destravado, o Desafiar vai direto à
## Pré-luta (o laço do Marco A não muda); depois do Novato, abre a escada com o Duelista disponível e o Mestre
## bloqueado; escolher o Duelista abre a Pré-luta contra ele e guarda a escolha. Desde a H1, o Duelista precisa ter
## sido encontrado na região: sem isso, o oponente do Desafiar continua sendo o Novato (revanche).

var _raiz: Node


func before_test() -> void:
	Jogo.novo_jogo(42)
	_raiz = Node.new()
	var cena_atual := Node.new()
	var interface := CanvasLayer.new()
	var pausa := CanvasLayer.new()
	pausa.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	var transicao := CanvasLayer.new()
	transicao.process_mode = Node.PROCESS_MODE_ALWAYS
	for n: Node in [cena_atual, interface, pausa, transicao]:
		_raiz.add_child(n)
	add_child(_raiz)
	Fluxo.registrar_moldura(cena_atual, interface, pausa, transicao)
	Fluxo.fades_zero = true


func after_test() -> void:
	Fluxo.limpar_moldura()
	Fluxo.fades_zero = false
	_raiz.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _scan() -> ScanDados:
	var s := ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	s.data_scan = 10
	s.nova = false
	return s


func _ir_ao_salao() -> Salao:
	Jogo.registrar_scan(_scan())
	Jogo.consumir_cartas_novas()
	Fluxo.ir_para_salao()
	for i in 600:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			break
	await get_tree().process_frame
	return Fluxo.cena() as Salao


func test_jogo_novo_desafiar_vai_direto_ao_novato() -> void:
	var salao: Salao = await _ir_ao_salao()
	var camada := salao.interagir(Salao.ESTACAO_DESAFIAR)
	assert_object(camada).is_instanceof(PreLuta)
	assert_object((camada as PreLuta).estado.npc).is_same(Dados.npc(&"novato"))


func test_novato_vencido_abre_a_escada_com_mestre_bloqueado() -> void:
	Jogo.registrar_vitoria(Dados.npc(&"novato"))
	# Duelista e Mestre já encontrados nas regiões (H1).
	Jogo.estado.npcs_conhecidos.assign([&"duelista", &"mestre"])
	var salao: Salao = await _ir_ao_salao()
	assert_object(salao.oponente()).is_same(Dados.npc(&"duelista"))
	var escada := salao.interagir(Salao.ESTACAO_DESAFIAR) as EscadaRede
	assert_object(escada).is_not_null()
	assert_int(escada.situacao(Dados.npc(&"novato"))).is_equal(EscadaNpcs.Situacao.VENCIDO)
	assert_int(escada.situacao(Dados.npc(&"duelista"))).is_equal(EscadaNpcs.Situacao.DISPONIVEL)
	assert_int(escada.situacao(Dados.npc(&"mestre"))).is_equal(EscadaNpcs.Situacao.BLOQUEADO)
	# O bloqueado cita o degrau imediatamente anterior a ele (o Vigia, antes do Mestre).
	assert_str(escada.texto_linha(Dados.npc(&"mestre"))).contains(Dados.npc(&"vigia").nome)
	await get_tree().process_frame
	assert_object(get_viewport().gui_get_focus_owner()).is_same(escada.botao(Dados.npc(&"duelista")))
	# Escolher o bloqueado não faz nada.
	escada.escolher(Dados.npc(&"mestre"))
	assert_object(salao.camada_aberta()).is_same(escada)


func test_escolher_o_duelista_abre_a_pre_luta_e_guarda_a_escolha() -> void:
	Jogo.registrar_vitoria(Dados.npc(&"novato"))
	# Duelista e Mestre já encontrados nas regiões (H1).
	Jogo.estado.npcs_conhecidos.assign([&"duelista", &"mestre"])
	var salao: Salao = await _ir_ao_salao()
	var escada := salao.interagir(Salao.ESTACAO_DESAFIAR) as EscadaRede
	var capturadas: Array[ConfigPartida] = []
	salao.iniciar_luta = func(c: ConfigPartida) -> void: capturadas.append(c)
	escada.escolher(Dados.npc(&"duelista"))
	var pre := salao.camada_aberta() as PreLuta
	assert_object(pre).is_not_null()
	assert_object(pre.estado.npc).is_same(Dados.npc(&"duelista"))
	assert_str(String(Jogo.estado.adversario_escolhido)).is_equal("duelista")
	pre.lutar()
	assert_int(capturadas.size()).is_equal(1)
	assert_object(capturadas[0].npc).is_same(Dados.npc(&"duelista"))


func test_voltar_ao_novato_pela_escada() -> void:
	Jogo.registrar_vitoria(Dados.npc(&"novato"))
	# Duelista e Mestre já encontrados nas regiões (H1).
	Jogo.estado.npcs_conhecidos.assign([&"duelista", &"mestre"])
	var salao: Salao = await _ir_ao_salao()
	var escada := salao.interagir(Salao.ESTACAO_DESAFIAR) as EscadaRede
	escada.escolher(Dados.npc(&"novato"))
	var pre := salao.camada_aberta() as PreLuta
	assert_object(pre.estado.npc).is_same(Dados.npc(&"novato"))
	assert_object(salao.oponente()).is_same(Dados.npc(&"novato"))


func test_duelista_ainda_nao_encontrado_abre_a_escada_com_a_pista() -> void:
	Jogo.registrar_vitoria(Dados.npc(&"novato"))
	var salao: Salao = await _ir_ao_salao()
	var duelista := Dados.npc(&"duelista")
	# O oponente padrão continua o Novato (revanche), mas o Desafiar abre a escada no Duelista, com a pista.
	assert_object(salao.oponente()).is_same(Dados.npc(&"novato"))
	var escada := salao.interagir(Salao.ESTACAO_DESAFIAR) as EscadaRede
	assert_object(escada).is_not_null()
	assert_int(escada.situacao(duelista)).is_equal(EscadaNpcs.Situacao.DESCONHECIDO)
	assert_str(escada.texto_linha(duelista)).contains("Procure na Colmeia de Rocha")
	await get_tree().process_frame
	assert_object(get_viewport().gui_get_focus_owner()).is_same(escada.botao(duelista))
	assert_object(escada.painel.npc).is_same(duelista)
	# Escolher o desconhecido não faz nada; o Novato continua escolhível.
	escada.escolher(duelista)
	assert_object(salao.camada_aberta()).is_same(escada)


func test_jogo_novo_continua_direto_ao_novato_sem_escada() -> void:
	# O 1º da escada nunca precisa ser encontrado: o laço do Marco A não muda.
	var salao: Salao = await _ir_ao_salao()
	assert_object(salao.interagir(Salao.ESTACAO_DESAFIAR)).is_instanceof(PreLuta)
