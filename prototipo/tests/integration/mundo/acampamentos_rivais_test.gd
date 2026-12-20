extends GdUnitTestSuite
## Rivais dentro das regiões (plano de finalização v1, H1): o mundo de Teralume monta os acampamentos do Duelista (na
## Colmeia de Rocha) e do Vigia (no Bosque) sobre o chão, com a figura e o sinal aceso; perto de um, a dica oferece a
## conversa; o botão de interagir abre a ConversaRival com as falas do acampamento; ao fim, o rival vira conhecido e,
## com o anterior vencido, fica desafiável na escada. Sair com B também conta como conversa.

const CENA := "res://cenas/mundo/teralume.tscn"

var _mundo: MundoTeralume
var _contexto_antes: Entrada.Contexto


func before() -> void:
	_contexto_antes = Entrada.contexto
	Jogo.novo_jogo(42)
	_mundo = (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	_mundo.agendador.process_mode = Node.PROCESS_MODE_DISABLED
	for c: Criatura in _mundo.lista_criaturas():
		c.definir_ativa(false)
	await _quadros(10)


func after() -> void:
	_mundo.free()
	Entrada.definir_contexto(_contexto_antes)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func before_test() -> void:
	Jogo.estado.npcs_conhecidos.clear()
	Jogo.estado.npcs_vencidos.clear()
	for a in _mundo.rivais.acampamentos:
		a.definir_conhecido(false)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Põe o Explorador na frente do rival, a `d` metros, e espera a física.
func _chegar(a: AcampamentoRival, d: float) -> void:
	var frente := a.global_transform * Vector3(0, 0, -d)
	frente.y = _mundo.altura_chao(frente.x, frente.z) + 0.1
	_mundo.explorador.teleportar(Transform3D(Basis(), frente))
	await _quadros(4)


func _apertar_interagir() -> void:
	var e := InputEventAction.new()
	e.action = &"expl_interagir"
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var solta := InputEventAction.new()
	solta.action = &"expl_interagir"
	solta.pressed = false
	Input.parse_input_event(solta)
	await get_tree().process_frame


func test_teralume_tem_os_acampamentos_do_duelista_e_do_vigia_no_chao() -> void:
	var r := _mundo.rivais
	assert_int(r.acampamentos.size()).is_equal(2)
	for id: StringName in [&"duelista", &"vigia"]:
		var a := r.acampamento(Dados.npc(id))
		assert_object(a).override_failure_message(String(id)).is_not_null()
		var p := a.global_position
		assert_float(absf(p.y - _mundo.altura_chao(p.x, p.z))).is_less(0.1)
		assert_float(Vector2(p.x, p.z).distance_to(a.dados.posicao)).is_less(0.01)
		assert_object(a.figura).is_not_null()
		assert_bool(a.tem_sinal()).is_true()
		# O rival fica na região dele.
		assert_str(String(_mundo.terreno.geografia.regiao_em(p.x, p.z)["id"])).is_equal(String(a.dados.regiao))


func test_perto_do_rival_a_dica_oferece_a_conversa() -> void:
	var a := _mundo.rivais.acampamento(Dados.npc(&"duelista"))
	await _chegar(a, 2.0)
	assert_object(_mundo.rivais.perto).is_same(a)
	assert_str(_mundo.rivais.texto_dica()).is_equal("Conversar com a Duelista da Pedreira")
	await _chegar(a, 12.0)
	assert_object(_mundo.rivais.perto).is_null()
	assert_str(_mundo.rivais.texto_dica()).is_empty()


func test_conversar_ate_o_fim_torna_o_rival_conhecido_e_desafiavel() -> void:
	var duelista := Dados.npc(&"duelista")
	var ordem := Dados.npcs_em_ordem()
	Jogo.registrar_vitoria(Dados.npc(&"novato"))
	assert_bool(EscadaNpcs.destravado(duelista, ordem, Jogo.estado.npcs_vencidos)).is_false()
	var a := _mundo.rivais.acampamento(duelista)
	await _chegar(a, 2.0)
	var conhecidos: Array = []
	_mundo.rivais.rival_conhecido.connect(func(npc: NpcDados, novo: bool) -> void: conhecidos.append([npc, novo]))
	await _apertar_interagir()
	var conversa := _mundo.rivais.conversa
	assert_object(conversa).is_not_null()
	assert_bool(Entrada.em(Entrada.Contexto.INTERFACE)).is_true()
	assert_int(conversa.total()).is_equal(duelista.acampamento.falas.size())
	assert_str(conversa.texto_atual()).is_equal(duelista.acampamento.falas[0])
	# A HUD da exploração (título da região, bússola) some sob a conversa.
	assert_float(_mundo.hud_exploracao.modulate.a).is_equal(0.0)
	# A completa a fala sendo escrita; o A seguinte passa à próxima.
	conversa.avancar()
	assert_bool(conversa.escrevendo()).is_false()
	assert_int(conversa.indice).is_equal(0)
	for i in conversa.total():
		conversa.avancar()
		conversa.avancar()
	await _quadros(2)
	assert_object(_mundo.rivais.conversa).is_null()
	assert_bool(Entrada.em(Entrada.Contexto.EXPLORACAO)).is_true()
	assert_array(Jogo.estado.npcs_conhecidos).contains([&"duelista"])
	assert_bool(a.tem_sinal()).is_false()
	assert_int(conhecidos.size()).is_equal(1)
	assert_bool(conhecidos[0][1]).is_true()
	assert_bool(EscadaNpcs.destravado(duelista, ordem, Jogo.estado.npcs_vencidos)).is_true()
	assert_int(EscadaNpcs.situacao(duelista, ordem, Jogo.estado.npcs_vencidos)).is_equal(
		EscadaNpcs.Situacao.DISPONIVEL)
	assert_float(_mundo.hud_exploracao.modulate.a).is_equal(1.0)
	# Aviso em faixa com o retrato: o rival entrou na escada e já pode ser desafiado.
	assert_str(_mundo.rivais.aviso.texto()).contains("NA SUA ESCADA: Duelista da Pedreira") \
		.contains("Desafie no Salão.")


func test_sair_com_b_tambem_conta_e_sem_o_anterior_vencido_fica_bloqueado() -> void:
	var vigia := Dados.npc(&"vigia")
	var ordem := Dados.npcs_em_ordem()
	var a := _mundo.rivais.acampamento(vigia)
	await _chegar(a, 2.0)
	var conversa := _mundo.rivais.abrir_conversa(a)
	assert_object(conversa).is_not_null()
	var b := InputEventAction.new()
	b.action = &"ui_cancel"
	b.pressed = true
	Input.parse_input_event(b)
	await _quadros(2)
	assert_object(_mundo.rivais.conversa).is_null()
	assert_bool(EscadaNpcs.conhecido(vigia, ordem, Jogo.estado.npcs_vencidos)).is_true()
	# Conhecido, mas a Andarilha ainda não foi vencida: bloqueado, com o requisito de vencer.
	assert_int(EscadaNpcs.situacao(vigia, ordem, Jogo.estado.npcs_vencidos)).is_equal(EscadaNpcs.Situacao.BLOQUEADO)
	assert_str(EscadaNpcs.requisito(vigia, ordem, Jogo.estado.npcs_vencidos)).is_equal(
		"Vença a Andarilha das Dunas")


func test_rival_ja_conhecido_carrega_sem_o_sinal() -> void:
	Jogo.estado.npcs_conhecidos.assign([&"vigia"])
	var outro := (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(outro)
	await _quadros(2)
	assert_bool(outro.rivais.acampamento(Dados.npc(&"vigia")).tem_sinal()).is_false()
	assert_bool(outro.rivais.acampamento(Dados.npc(&"duelista")).tem_sinal()).is_true()
	outro.free()
