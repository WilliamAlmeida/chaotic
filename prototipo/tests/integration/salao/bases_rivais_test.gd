extends GdUnitTestSuite
## Bases dos rivais no Salão (plano de finalização v1, G1): seis pedestais junto do Desafiar, cada um com o rival no
## estado da escada (vencido, disponível, bloqueado em holograma, desconhecido em silhueta escura: H1); a base
## destravada abre a Pré-luta contra o rival e a bloqueada só avisa o que falta (vencer o anterior ou onde procurá-lo).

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


## `conhecidos`: rivais já encontrados nas regiões (H1); os vencidos contam como conhecidos.
func _ir_ao_salao(vencidos: Array[StringName], conhecidos: Array[StringName] = []) -> Salao:
	Jogo.estado.npcs_conhecidos.assign(conhecidos)
	var s := ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	s.data_scan = 10
	s.nova = false
	Jogo.registrar_scan(s)
	Jogo.consumir_cartas_novas()
	for id in vencidos:
		Jogo.registrar_vitoria(Dados.npc(id))
	Fluxo.ir_para_salao()
	for i in 600:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			break
	await get_tree().process_frame
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	return salao


func test_seis_bases_com_o_estado_da_escada() -> void:
	var salao: Salao = await _ir_ao_salao([&"novato", &"duelista"] as Array[StringName],
		[&"andarilha", &"vigia"] as Array[StringName])
	var bases := salao.bases_rivais.bases()
	assert_int(bases.size()).is_equal(6)
	var e := MiniaturaRival.Estado
	assert_int(salao.bases_rivais.base(Dados.npc(&"novato")).estado).is_equal(e.VENCIDO)
	assert_int(salao.bases_rivais.base(Dados.npc(&"duelista")).estado).is_equal(e.VENCIDO)
	assert_int(salao.bases_rivais.base(Dados.npc(&"andarilha")).estado).is_equal(e.DISPONIVEL)
	# Conhecido, esperando um degrau: holograma.
	var vigia := salao.bases_rivais.base(Dados.npc(&"vigia"))
	assert_int(vigia.estado).is_equal(e.BLOQUEADO)
	assert_bool(vigia.desconhecido).is_false()
	assert_int(vigia.figura.aparencia).is_equal(FiguraDuelista.Aparencia.HOLOGRAMA)
	# Ainda não encontrado na região: silhueta escura.
	for id: StringName in [&"mestre", &"campeao"]:
		var b := salao.bases_rivais.base(Dados.npc(id))
		assert_int(b.estado).is_equal(e.BLOQUEADO)
		assert_bool(b.desconhecido).is_true()
		assert_int(b.figura.aparencia).is_equal(FiguraDuelista.Aparencia.SILHUETA)
	# Disponível: feixe e luz acesos; vencido e bloqueado, não.
	var disponivel := salao.bases_rivais.base(Dados.npc(&"andarilha"))
	assert_bool((disponivel.get_node(^"Feixe") as Node3D).visible).is_true()
	assert_bool((salao.bases_rivais.base(Dados.npc(&"novato")).get_node(^"Feixe") as Node3D).visible).is_false()
	assert_int(disponivel.figura.aparencia).is_equal(FiguraDuelista.Aparencia.NORMAL)


func test_degraus_sobem_e_bases_ficam_fora_do_alcance_das_estacoes() -> void:
	var salao: Salao = await _ir_ao_salao([] as Array[StringName])
	var bases := salao.bases_rivais.bases()
	for i in range(1, bases.size()):
		assert_float(bases[i].altura).is_greater(bases[i - 1].altura)
	for b in bases:
		var f := b.ponto_frente()
		for estacao: Node3D in salao.get_node(^"Estacoes").get_children():
			var d := Vector2(f.x - estacao.global_position.x, f.z - estacao.global_position.z).length()
			assert_float(d).override_failure_message("%s perto de %s" % [b.npc.id, estacao.name]) \
				.is_greater(salao.raio_interacao)


func test_base_destravada_abre_a_pre_luta_contra_o_rival() -> void:
	var salao: Salao = await _ir_ao_salao([&"novato", &"duelista"] as Array[StringName])
	var duelista := Dados.npc(&"duelista")
	var b := salao.bases_rivais.base(duelista)
	assert_object(salao.bases_rivais.base_perto(b.ponto_frente())).is_same(b)
	salao.bases_rivais.interagir(b)
	var pre := salao.camada_aberta() as PreLuta
	assert_object(pre).is_not_null()
	assert_object(pre.estado.npc).is_same(duelista)
	assert_str(String(Jogo.estado.adversario_escolhido)).is_equal(duelista.id)


func test_base_bloqueada_so_avisa() -> void:
	var salao: Salao = await _ir_ao_salao([&"novato"] as Array[StringName], [&"mestre"] as Array[StringName])
	var b := salao.bases_rivais.base(Dados.npc(&"mestre"))
	salao.bases_rivais.interagir(b)
	assert_object(salao.camada_aberta()).is_null()
	assert_str(salao.mensagem_visivel()).contains("Vença")


func test_base_do_rival_desconhecido_diz_onde_procurar() -> void:
	var salao: Salao = await _ir_ao_salao([&"novato"] as Array[StringName])
	var b := salao.bases_rivais.base(Dados.npc(&"duelista"))
	assert_bool(b.destravada()).is_false()
	salao.bases_rivais.interagir(b)
	assert_object(salao.camada_aberta()).is_null()
	assert_str(salao.mensagem_visivel()).contains("Procure na Colmeia de Rocha")


func test_perto_da_base_mostra_a_dica_e_o_rival_reage() -> void:
	var salao: Salao = await _ir_ao_salao([&"novato", &"duelista"] as Array[StringName],
		[&"andarilha"] as Array[StringName])
	(salao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	var b := salao.bases_rivais.base(Dados.npc(&"andarilha"))
	salao.explorador.teleportar(Transform3D(Basis(), b.ponto_frente()))
	for i in 6:
		await get_tree().physics_frame
	assert_object(salao.bases_rivais.base_proxima).is_same(b)
	assert_str(salao.bases_rivais.texto_dica()).contains("Andarilha das Dunas")
	assert_bool(b.figura.em_gesto()).is_true()
