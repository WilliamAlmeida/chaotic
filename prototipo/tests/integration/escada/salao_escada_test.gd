extends GdUnitTestSuite
## Escolha do adversário no Salão (ia-de-duelista.md, regra 12): fala-se com o rival na Arena; destravado, abre a
## Pré-luta contra ele e guarda a escolha. Desde a H1 o rival precisa ter sido encontrado na região: sem isso, só a
## pista de onde procurar, e o oponente continua o último destravado (revanche).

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


func test_jogo_novo_o_oponente_e_o_novato() -> void:
	var salao: Salao = await _ir_ao_salao()
	assert_object(salao.oponente()).is_same(Dados.npc(&"novato"))
	assert_object((salao.interagir(Salao.ESTACAO_DESAFIAR) as PreLuta).estado.npc).is_same(Dados.npc(&"novato"))


func test_falar_com_o_duelista_abre_a_pre_luta_e_guarda_a_escolha() -> void:
	Jogo.registrar_vitoria(Dados.npc(&"novato"))
	# Duelista e Mestre já encontrados nas regiões (H1).
	Jogo.estado.npcs_conhecidos.assign([&"duelista", &"mestre"])
	var salao: Salao = await _ir_ao_salao()
	assert_object(salao.oponente()).is_same(Dados.npc(&"duelista"))
	var capturadas: Array[ConfigPartida] = []
	salao.iniciar_luta = func(c: ConfigPartida) -> void: capturadas.append(c)
	salao.bases_rivais.interagir(salao.bases_rivais.base(Dados.npc(&"duelista")))
	var pre := salao.camada_aberta() as PreLuta
	assert_object(pre).is_not_null()
	assert_object(pre.estado.npc).is_same(Dados.npc(&"duelista"))
	assert_str(String(Jogo.estado.adversario_escolhido)).is_equal("duelista")
	pre.lutar()
	assert_int(capturadas.size()).is_equal(1)
	assert_object(capturadas[0].npc).is_same(Dados.npc(&"duelista"))


func test_revanche_com_o_novato_falando_com_ele() -> void:
	Jogo.registrar_vitoria(Dados.npc(&"novato"))
	Jogo.estado.npcs_conhecidos.assign([&"duelista"])
	var salao: Salao = await _ir_ao_salao()
	salao.bases_rivais.interagir(salao.bases_rivais.base(Dados.npc(&"novato")))
	assert_object((salao.camada_aberta() as PreLuta).estado.npc).is_same(Dados.npc(&"novato"))
	assert_object(salao.oponente()).is_same(Dados.npc(&"novato"))


func test_duelista_ainda_nao_encontrado_so_da_a_pista() -> void:
	Jogo.registrar_vitoria(Dados.npc(&"novato"))
	var salao: Salao = await _ir_ao_salao()
	# O oponente padrão continua o Novato (revanche) enquanto o próximo não é encontrado.
	assert_object(salao.oponente()).is_same(Dados.npc(&"novato"))
	salao.bases_rivais.interagir(salao.bases_rivais.base(Dados.npc(&"duelista")))
	assert_object(salao.camada_aberta()).is_null()
	assert_str(salao.mensagem_visivel()).contains("Procure na Colmeia de Rocha")
