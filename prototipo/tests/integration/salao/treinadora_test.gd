extends GdUnitTestSuite
## Treinadora do Anexo de Treino (NpcSalao, NpcSalaoDados): fala-se com ela para abrir a Sala de Treino. A primeira
## conversa explica o lugar; as outras são curtas; sem carta ela só diz o que falta.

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


## Salão pelo Fluxo com o Explorador parado na frente da treinadora.
func _na_frente_dela(com_scan := true) -> Salao:
	if com_scan:
		var s := ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
		s.nova = false
		Jogo.registrar_scan(s)
		Jogo.consumir_cartas_novas()
	Fluxo.ir_para_salao()
	for i in 600:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			break
	await get_tree().process_frame
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	(salao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	var treino := salao.estacao(Salao.ESTACAO_TREINO)
	salao.explorador.teleportar(Transform3D(Basis.IDENTITY, treino.global_position + treino.global_basis.z * 1.6))
	await _fisica(8)
	return salao


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Aperta o interagir de verdade e devolve a conversa aberta.
func _apertar(salao: Salao) -> ConversaRival:
	var e := InputEventAction.new()
	e.action = &"expl_interagir"
	e.pressed = true
	salao._unhandled_input(e)
	return salao.camada_aberta() as ConversaRival


## Lê a conversa até o fim.
func _ler_tudo(conversa: ConversaRival) -> void:
	for i in conversa.total() * 2:
		conversa.avancar()
	await _fisica(3)


func test_primeira_conversa_explica_e_abre_a_sala_de_treino() -> void:
	var salao := await _na_frente_dela()
	var nara := salao.npc_da_estacao(Salao.ESTACAO_TREINO)
	assert_bool(nara.tem_sinal()).is_true()
	assert_str(salao._dica_aviso.texto()).is_equal("Falar com a Treinadora Nara")
	var conversa := _apertar(salao)
	assert_object(conversa).is_not_null()
	assert_int(conversa.total()).is_equal(nara.dados.falas_primeira.size())
	assert_str((conversa.get_node(^"%Sub") as Label).text).is_equal(nara.dados.funcao)
	assert_bool((conversa.get_node(^"%Retrato") as MiniaturaRival).tem_retrato()).is_true()
	await _ler_tudo(conversa)
	assert_object(salao.camada_aberta()).is_instanceof(TreinoConfig)
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.INTERFACE)
	assert_bool(nara.tem_sinal()).is_false()


func test_da_segunda_vez_em_diante_a_conversa_e_curta() -> void:
	var salao := await _na_frente_dela()
	await _ler_tudo(_apertar(salao))
	salao.fechar_camada()
	await _fisica(4)
	# A segunda é a do cabide, uma vez.
	var nara := salao.npc_da_estacao(Salao.ESTACAO_TREINO)
	var conversa := _apertar(salao)
	assert_int(conversa.total()).is_equal(nara.dados.falas_misterio.size())
	await _ler_tudo(conversa)
	assert_object(salao.camada_aberta()).is_instanceof(TreinoConfig)
	salao.fechar_camada()
	await _fisica(4)
	conversa = _apertar(salao)
	assert_int(conversa.total()).is_equal(1)
	await _ler_tudo(conversa)
	assert_object(salao.camada_aberta()).is_instanceof(TreinoConfig)


func test_depois_do_final_ela_pendura_as_nove_faixas() -> void:
	var salao := await _na_frente_dela()
	var cabide := salao.get_node(^"Extensoes/AnexoTreino/Cabide") as CabideFaixas
	var novas := cabide.get_node(^"Novas") as Node3D
	assert_bool(novas.visible).is_false()
	# O gerador junta as caixas num lote: no primeiro, a régua e as quatro faixas; no outro, as cinco sem cor.
	assert_int((cabide.get_node(^"LoteCaixas") as MultiMeshInstance3D).multimesh.instance_count).is_equal(
		CabideFaixas.POVOS + 1)
	assert_int((novas.get_node(^"LoteCaixas") as MultiMeshInstance3D).multimesh.instance_count).is_equal(
		CabideFaixas.GANCHOS - CabideFaixas.POVOS)
	await _ler_tudo(_apertar(salao))
	salao.fechar_camada()
	Jogo.marcar_cena_vista(RegrasCena.QUARTO_FINAL)
	get_tree().call_group(CabideFaixas.GRUPO, &"atualizar")
	assert_bool(novas.visible).is_true()
	await _fisica(4)
	var nara := salao.npc_da_estacao(Salao.ESTACAO_TREINO)
	assert_array(nara.falas(false)).is_equal(nara.dados.falas_final)
	await _ler_tudo(_apertar(salao))
	assert_array(nara.falas(false)).is_equal(nara.dados.falas_volta)


func test_sair_no_meio_nao_abre_o_treino_nem_conta_como_conversa() -> void:
	var salao := await _na_frente_dela()
	_apertar(salao).encerrar(false)
	await _fisica(3)
	assert_object(salao.camada_aberta()).is_null()
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)
	assert_bool(salao.npc_da_estacao(Salao.ESTACAO_TREINO).tem_sinal()).is_true()


func test_sem_carta_ela_diz_o_que_falta_e_nao_abre_o_treino() -> void:
	var salao := await _na_frente_dela(false)
	var nara := salao.npc_da_estacao(Salao.ESTACAO_TREINO)
	var conversa := _apertar(salao)
	assert_str(conversa.texto_atual()).is_equal(nara.dados.falas_travada[0])
	await _ler_tudo(conversa)
	assert_object(salao.camada_aberta()).is_null()
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)
	assert_bool(nara.conhecida()).is_false()


func test_ela_vira_para_quem_chega_e_nao_entra_na_escada_dos_rivais() -> void:
	var salao := await _na_frente_dela()
	var nara := salao.npc_da_estacao(Salao.ESTACAO_TREINO)
	salao.explorador.teleportar(Transform3D(Basis.IDENTITY, nara.global_position + nara.global_basis.x * 2.0))
	for i in 200:
		nara._process(0.05)
	var olhar := -nara.figura.global_basis.z
	assert_float(olhar.dot(nara.global_basis.x)).is_greater(0.95)
	assert_bool(Dados.npcs_em_ordem().has(nara.dados)).is_false()
