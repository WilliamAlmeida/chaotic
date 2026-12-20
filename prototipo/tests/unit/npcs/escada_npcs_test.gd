extends GdUnitTestSuite
## Escada da Rede (ia-de-duelista.md, regra 12; fluxo-de-cenas R9): destravamento em ordem, próximo desafio,
## adversário escolhido e o registro da vitória no Jogo. Seis degraus desde o plano de finalização v1 (F1):
## Novato, Duelista, Andarilha, Vigia, Mestre e Campeã. Desde a H1 (rivais dentro das regiões), desafiar pede também
## que o rival seja conhecido: os testes de destravamento por vitória passam `_todos` (todos conhecidos); os da H1
## testam a regra das duas condições.

const JOGO: GDScript = preload("res://scripts/jogo.gd")

var _ordem: Array[NpcDados] = []
var _novato: NpcDados
var _duelista: NpcDados
var _mestre: NpcDados
var _andarilha: NpcDados
var _vigia: NpcDados
var _campea: NpcDados
## Todos os rivais conhecidos (para testar só a ordem das vitórias).
var _todos: Array[StringName] = []


func before_test() -> void:
	_ordem = Dados.npcs_em_ordem()
	_novato = Dados.npc(&"novato")
	_duelista = Dados.npc(&"duelista")
	_mestre = Dados.npc(&"mestre")
	_andarilha = Dados.npc(&"andarilha")
	_vigia = Dados.npc(&"vigia")
	_campea = Dados.npc(&"campeao")
	_todos.clear()
	for npc in _ordem:
		_todos.append(StringName(npc.id))


func _vencidos(ids: Array) -> Array[StringName]:
	var lista: Array[StringName] = []
	for id: String in ids:
		lista.append(StringName(id))
	return lista


func test_escada_tem_os_seis_rivais_em_ordem() -> void:
	assert_int(_ordem.size()).is_equal(6)
	assert_array(_ordem).contains_exactly([_novato, _duelista, _andarilha, _vigia, _mestre, _campea])


func test_jogo_novo_so_o_novato_destravado() -> void:
	var v := _vencidos([])
	assert_bool(EscadaNpcs.destravado(_novato, _ordem, v, _todos)).is_true()
	assert_bool(EscadaNpcs.destravado(_duelista, _ordem, v, _todos)).is_false()
	assert_bool(EscadaNpcs.destravado(_mestre, _ordem, v, _todos)).is_false()
	assert_array(EscadaNpcs.destravados(_ordem, v, _todos)).contains_exactly([_novato])
	assert_object(EscadaNpcs.proximo(_ordem, v)).is_same(_novato)


func test_vencer_o_novato_destrava_so_o_duelista() -> void:
	var v := _vencidos(["novato"])
	assert_int(EscadaNpcs.situacao(_novato, _ordem, v, _todos)).is_equal(EscadaNpcs.Situacao.VENCIDO)
	assert_int(EscadaNpcs.situacao(_duelista, _ordem, v, _todos)).is_equal(EscadaNpcs.Situacao.DISPONIVEL)
	assert_int(EscadaNpcs.situacao(_mestre, _ordem, v, _todos)).is_equal(EscadaNpcs.Situacao.BLOQUEADO)
	assert_object(EscadaNpcs.proximo(_ordem, v)).is_same(_duelista)


func test_vencer_o_duelista_destrava_a_andarilha_e_nao_o_mestre() -> void:
	var v := _vencidos(["novato", "duelista"])
	assert_bool(EscadaNpcs.destravado(_andarilha, _ordem, v, _todos)).is_true()
	assert_bool(EscadaNpcs.destravado(_mestre, _ordem, v, _todos)).is_false()
	assert_object(EscadaNpcs.proximo(_ordem, v)).is_same(_andarilha)


func test_cada_degrau_destrava_o_seguinte_ate_a_campea() -> void:
	var v := _vencidos([])
	for i in _ordem.size():
		assert_object(EscadaNpcs.proximo(_ordem, v)).is_same(_ordem[i])
		if i + 1 < _ordem.size():
			assert_bool(EscadaNpcs.destravado(_ordem[i + 1], _ordem, v, _todos)).is_false()
		v.append(StringName(_ordem[i].id))
	assert_bool(EscadaNpcs.completa(_ordem, v)).is_true()
	assert_int(EscadaNpcs.quantos_vencidos(_ordem, v)).is_equal(6)


func test_save_antigo_com_o_mestre_vencido_nao_pula_os_degraus_novos() -> void:
	# Save de quando a escada tinha 3 degraus: Novato, Duelista e Mestre vencidos.
	var v := _vencidos(["novato", "duelista", "mestre"])
	assert_int(EscadaNpcs.situacao(_mestre, _ordem, v, _todos)).is_equal(EscadaNpcs.Situacao.VENCIDO)
	assert_bool(EscadaNpcs.destravado(_andarilha, _ordem, v, _todos)).is_true()
	assert_bool(EscadaNpcs.destravado(_vigia, _ordem, v, _todos)).is_false()
	assert_bool(EscadaNpcs.destravado(_campea, _ordem, v, _todos)).is_false()
	assert_str(EscadaNpcs.requisito(_campea, _ordem, v, _todos)).is_equal("Vença a %s" % _andarilha.nome)
	assert_object(EscadaNpcs.proximo(_ordem, v)).is_same(_andarilha)
	assert_bool(EscadaNpcs.completa(_ordem, v)).is_false()


func test_ultimo_e_completa() -> void:
	assert_object(EscadaNpcs.ultimo(_ordem)).is_same(_campea)
	assert_object(EscadaNpcs.ultimo([] as Array[NpcDados])).is_null()
	assert_bool(EscadaNpcs.completa([] as Array[NpcDados], _vencidos([]))).is_false()
	# Id fora da escada não conta.
	assert_int(EscadaNpcs.quantos_vencidos(_ordem, _vencidos(["novato", "nao_existe"]))).is_equal(1)


func test_mestre_nao_destrava_pulando_o_duelista() -> void:
	# Vencer só o Novato (ou só um NPC fora de ordem) não abre o Mestre.
	assert_bool(EscadaNpcs.destravado(_mestre, _ordem, _vencidos(["novato"]), _todos)).is_false()
	assert_bool(EscadaNpcs.destravado(_mestre, _ordem, _vencidos(["mestre"]), _todos)).is_false()


func test_todos_vencidos_proximo_e_o_ultimo() -> void:
	var todos := _vencidos(["novato", "duelista", "andarilha", "vigia", "mestre", "campeao"])
	assert_object(EscadaNpcs.proximo(_ordem, todos)).is_same(_campea)


func test_requisito_do_bloqueado_cita_o_anterior() -> void:
	var v := _vencidos(["novato"])
	assert_str(EscadaNpcs.requisito(_andarilha, _ordem, v, _todos)).is_equal("Vença a %s" % _duelista.nome)
	# Mais de um degrau acima: cita o degrau imediatamente anterior (o artigo vem do NpcDados).
	assert_str(EscadaNpcs.requisito(_mestre, _ordem, v, _todos)).is_equal("Vença o %s" % _vigia.nome)
	assert_str(EscadaNpcs.requisito(_campea, _ordem, v, _todos)).is_equal("Vença o %s" % _mestre.nome)
	assert_str(EscadaNpcs.requisito(_duelista, _ordem, v, _todos)).is_empty()
	assert_str(EscadaNpcs.requisito(_duelista, _ordem, _vencidos([]), _todos)).is_equal("Vença o %s" % _novato.nome)


func test_adversario_escolhido_vale_so_se_destravado() -> void:
	var v := _vencidos(["novato"])
	assert_object(EscadaNpcs.adversario(_ordem, v, &"novato", _todos)).is_same(_novato)
	assert_object(EscadaNpcs.adversario(_ordem, v, &"duelista", _todos)).is_same(_duelista)
	# Escolha bloqueada ou vazia cai no próximo da escada.
	assert_object(EscadaNpcs.adversario(_ordem, v, &"mestre", _todos)).is_same(_duelista)
	assert_object(EscadaNpcs.adversario(_ordem, v, &"", _todos)).is_same(_duelista)


func test_vitoria_registrada_no_jogo_destrava_o_seguinte() -> void:
	var jogo: Node = auto_free(JOGO.new())
	jogo.novo_jogo(7)
	var estado: EstadoJogo = jogo.get(&"estado")
	assert_bool(EscadaNpcs.destravado(_duelista, _ordem, estado.npcs_vencidos, _todos)).is_false()
	assert_bool(jogo.registrar_vitoria(_novato)).is_true()
	assert_array(estado.npcs_vencidos).contains([&"novato"])
	assert_bool(estado.colecao.locais.has(StringName(_novato.local.id))).is_true()
	assert_bool(EscadaNpcs.destravado(_duelista, _ordem, estado.npcs_vencidos, _todos)).is_true()
	assert_bool(EscadaNpcs.destravado(_mestre, _ordem, estado.npcs_vencidos, _todos)).is_false()
	assert_bool(jogo.registrar_vitoria(_duelista)).is_true()
	assert_bool(EscadaNpcs.destravado(_andarilha, _ordem, estado.npcs_vencidos, _todos)).is_true()


func test_escolher_adversario_guarda_no_estado() -> void:
	var jogo: Node = auto_free(JOGO.new())
	jogo.novo_jogo(7)
	var estado: EstadoJogo = jogo.get(&"estado")
	assert_str(String(estado.adversario_escolhido)).is_empty()
	jogo.escolher_adversario(&"duelista")
	assert_str(String(estado.adversario_escolhido)).is_equal("duelista")


func test_npc_seguinte_e_anterior() -> void:
	assert_object(EscadaNpcs.npc_seguinte(_novato, _ordem)).is_same(_duelista)
	assert_object(EscadaNpcs.npc_seguinte(_mestre, _ordem)).is_same(_campea)
	assert_object(EscadaNpcs.npc_seguinte(_campea, _ordem)).is_null()
	assert_object(EscadaNpcs.npc_anterior(_novato, _ordem)).is_null()
	assert_object(EscadaNpcs.npc_anterior(_mestre, _ordem)).is_same(_vigia)


# --- H1: rivais dentro das regiões (conhecido + anterior vencido) -------------------------------------------------

func test_jogo_novo_so_o_novato_e_conhecido() -> void:
	var v := _vencidos([])
	var c := _vencidos([])
	assert_bool(EscadaNpcs.conhecido(_novato, _ordem, v, c)).is_true()
	for npc: NpcDados in _ordem.slice(1):
		assert_bool(EscadaNpcs.conhecido(npc, _ordem, v, c)).override_failure_message(npc.id).is_false()
		assert_int(EscadaNpcs.situacao(npc, _ordem, v, c)).is_equal(EscadaNpcs.Situacao.DESCONHECIDO)


func test_vencer_o_anterior_sem_conhecer_nao_destrava() -> void:
	var v := _vencidos(["novato"])
	var c := _vencidos([])
	assert_bool(EscadaNpcs.destravado(_duelista, _ordem, v, c)).is_false()
	assert_int(EscadaNpcs.situacao(_duelista, _ordem, v, c)).is_equal(EscadaNpcs.Situacao.DESCONHECIDO)
	assert_str(EscadaNpcs.requisito(_duelista, _ordem, v, c)).is_equal("Procure na Colmeia de Rocha")


func test_conhecer_sem_vencer_o_anterior_nao_destrava() -> void:
	var v := _vencidos([])
	var c := _vencidos(["duelista"])
	assert_bool(EscadaNpcs.conhecido(_duelista, _ordem, v, c)).is_true()
	assert_bool(EscadaNpcs.destravado(_duelista, _ordem, v, c)).is_false()
	assert_int(EscadaNpcs.situacao(_duelista, _ordem, v, c)).is_equal(EscadaNpcs.Situacao.BLOQUEADO)
	assert_str(EscadaNpcs.requisito(_duelista, _ordem, v, c)).is_equal("Vença o %s" % _novato.nome)


func test_conhecido_e_anterior_vencido_fica_desafiavel() -> void:
	var v := _vencidos(["novato"])
	var c := _vencidos(["duelista"])
	assert_bool(EscadaNpcs.destravado(_duelista, _ordem, v, c)).is_true()
	assert_int(EscadaNpcs.situacao(_duelista, _ordem, v, c)).is_equal(EscadaNpcs.Situacao.DISPONIVEL)
	assert_str(EscadaNpcs.requisito(_duelista, _ordem, v, c)).is_empty()
	assert_array(EscadaNpcs.destravados(_ordem, v, c)).contains_exactly([_novato, _duelista])


func test_vencido_conta_como_conhecido() -> void:
	# Save migrado ou vitória antiga: quem já foi vencido não precisa ser encontrado de novo.
	var v := _vencidos(["novato", "duelista"])
	var c := _vencidos([])
	assert_bool(EscadaNpcs.conhecido(_duelista, _ordem, v, c)).is_true()
	assert_bool(EscadaNpcs.destravado(_duelista, _ordem, v, c)).is_true()
	assert_int(EscadaNpcs.situacao(_andarilha, _ordem, v, c)).is_equal(EscadaNpcs.Situacao.DESCONHECIDO)


func test_pista_de_cada_rival_com_acampamento() -> void:
	assert_str(EscadaNpcs.pista(_novato)).is_empty()
	assert_str(EscadaNpcs.pista(_duelista)).is_equal("Procure na Colmeia de Rocha")
	assert_str(EscadaNpcs.pista(_andarilha)).is_equal("Procure no Mar de Dunas")
	assert_str(EscadaNpcs.pista(_vigia)).is_equal("Procure no Bosque Sussurrante")
	assert_str(EscadaNpcs.pista(_mestre)).is_equal("Procure na Costa das Marés")
	assert_str(EscadaNpcs.pista(_campea)).is_equal("Procure nas Encostas de Cinza")


func test_proximo_ignora_conhecido_e_adversario_nao_pula_para_desconhecido() -> void:
	var v := _vencidos(["novato"])
	var c := _vencidos([])
	# O próximo degrau a vencer continua sendo o Duelista; o Desafiar cai na revanche do Novato até conhecê-lo.
	assert_object(EscadaNpcs.proximo(_ordem, v)).is_same(_duelista)
	assert_object(EscadaNpcs.adversario(_ordem, v, &"", c)).is_same(_novato)
	assert_object(EscadaNpcs.adversario(_ordem, v, &"duelista", c)).is_same(_novato)
	assert_object(EscadaNpcs.adversario(_ordem, v, &"", _vencidos(["duelista"]))).is_same(_duelista)


func test_marcar_conhecido_grava_uma_vez() -> void:
	var c := _vencidos([])
	assert_bool(EscadaNpcs.marcar_conhecido(c, _vigia)).is_true()
	assert_bool(EscadaNpcs.marcar_conhecido(c, _vigia)).is_false()
	assert_bool(EscadaNpcs.marcar_conhecido(c, null)).is_false()
	assert_array(c).contains_exactly([&"vigia"])


func test_sem_lista_usa_os_conhecidos_do_jogo() -> void:
	var antes: Array[StringName] = Jogo.estado.npcs_conhecidos.duplicate()
	var vencidos_antes: Array[StringName] = Jogo.estado.npcs_vencidos.duplicate()
	Jogo.estado.npcs_vencidos.assign([&"novato"])
	Jogo.estado.npcs_conhecidos.assign([])
	assert_bool(EscadaNpcs.destravado(_duelista, _ordem, Jogo.estado.npcs_vencidos)).is_false()
	Jogo.estado.npcs_conhecidos.assign([&"duelista"])
	assert_bool(EscadaNpcs.destravado(_duelista, _ordem, Jogo.estado.npcs_vencidos)).is_true()
	Jogo.estado.npcs_conhecidos.assign(antes)
	Jogo.estado.npcs_vencidos.assign(vencidos_antes)


func test_jogo_conhecer_rival_grava_uma_vez_e_avisa() -> void:
	var jogo: Node = auto_free(JOGO.new())
	jogo.novo_jogo(7)
	var estado: EstadoJogo = jogo.get(&"estado")
	var avisados: Array[NpcDados] = []
	jogo.connect(&"rival_conhecido", func(npc: NpcDados) -> void: avisados.append(npc))
	assert_bool(jogo.conhecer_rival(_vigia)).is_true()
	assert_bool(jogo.conhecer_rival(_vigia)).is_false()
	assert_array(estado.npcs_conhecidos).contains_exactly([&"vigia"])
	assert_array(avisados).contains_exactly([_vigia])
