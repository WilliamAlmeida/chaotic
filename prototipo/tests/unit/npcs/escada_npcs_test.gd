extends GdUnitTestSuite
## Escada da Rede (ia-de-duelista.md, regra 12; fluxo-de-cenas R9): destravamento em ordem, próximo desafio,
## adversário escolhido e o registro da vitória no Jogo. Seis degraus desde o plano de finalização v1 (F1):
## Novato, Duelista, Andarilha, Vigia, Mestre e Campeã.

const JOGO: GDScript = preload("res://scripts/jogo.gd")

var _ordem: Array[NpcDados] = []
var _novato: NpcDados
var _duelista: NpcDados
var _mestre: NpcDados
var _andarilha: NpcDados
var _vigia: NpcDados
var _campea: NpcDados


func before_test() -> void:
	_ordem = Dados.npcs_em_ordem()
	_novato = Dados.npc(&"novato")
	_duelista = Dados.npc(&"duelista")
	_mestre = Dados.npc(&"mestre")
	_andarilha = Dados.npc(&"andarilha")
	_vigia = Dados.npc(&"vigia")
	_campea = Dados.npc(&"campeao")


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
	assert_bool(EscadaNpcs.destravado(_novato, _ordem, v)).is_true()
	assert_bool(EscadaNpcs.destravado(_duelista, _ordem, v)).is_false()
	assert_bool(EscadaNpcs.destravado(_mestre, _ordem, v)).is_false()
	assert_array(EscadaNpcs.destravados(_ordem, v)).contains_exactly([_novato])
	assert_object(EscadaNpcs.proximo(_ordem, v)).is_same(_novato)


func test_vencer_o_novato_destrava_so_o_duelista() -> void:
	var v := _vencidos(["novato"])
	assert_int(EscadaNpcs.situacao(_novato, _ordem, v)).is_equal(EscadaNpcs.Situacao.VENCIDO)
	assert_int(EscadaNpcs.situacao(_duelista, _ordem, v)).is_equal(EscadaNpcs.Situacao.DISPONIVEL)
	assert_int(EscadaNpcs.situacao(_mestre, _ordem, v)).is_equal(EscadaNpcs.Situacao.BLOQUEADO)
	assert_object(EscadaNpcs.proximo(_ordem, v)).is_same(_duelista)


func test_vencer_o_duelista_destrava_a_andarilha_e_nao_o_mestre() -> void:
	var v := _vencidos(["novato", "duelista"])
	assert_bool(EscadaNpcs.destravado(_andarilha, _ordem, v)).is_true()
	assert_bool(EscadaNpcs.destravado(_mestre, _ordem, v)).is_false()
	assert_object(EscadaNpcs.proximo(_ordem, v)).is_same(_andarilha)


func test_cada_degrau_destrava_o_seguinte_ate_a_campea() -> void:
	var v := _vencidos([])
	for i in _ordem.size():
		assert_object(EscadaNpcs.proximo(_ordem, v)).is_same(_ordem[i])
		if i + 1 < _ordem.size():
			assert_bool(EscadaNpcs.destravado(_ordem[i + 1], _ordem, v)).is_false()
		v.append(StringName(_ordem[i].id))
	assert_bool(EscadaNpcs.completa(_ordem, v)).is_true()
	assert_int(EscadaNpcs.quantos_vencidos(_ordem, v)).is_equal(6)


func test_save_antigo_com_o_mestre_vencido_nao_pula_os_degraus_novos() -> void:
	# Save de quando a escada tinha 3 degraus: Novato, Duelista e Mestre vencidos.
	var v := _vencidos(["novato", "duelista", "mestre"])
	assert_int(EscadaNpcs.situacao(_mestre, _ordem, v)).is_equal(EscadaNpcs.Situacao.VENCIDO)
	assert_bool(EscadaNpcs.destravado(_andarilha, _ordem, v)).is_true()
	assert_bool(EscadaNpcs.destravado(_vigia, _ordem, v)).is_false()
	assert_bool(EscadaNpcs.destravado(_campea, _ordem, v)).is_false()
	assert_str(EscadaNpcs.requisito(_campea, _ordem, v)).is_equal("Vença a %s" % _andarilha.nome)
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
	assert_bool(EscadaNpcs.destravado(_mestre, _ordem, _vencidos(["novato"]))).is_false()
	assert_bool(EscadaNpcs.destravado(_mestre, _ordem, _vencidos(["mestre"]))).is_false()


func test_todos_vencidos_proximo_e_o_ultimo() -> void:
	var todos := _vencidos(["novato", "duelista", "andarilha", "vigia", "mestre", "campeao"])
	assert_object(EscadaNpcs.proximo(_ordem, todos)).is_same(_campea)


func test_requisito_do_bloqueado_cita_o_anterior() -> void:
	var v := _vencidos(["novato"])
	assert_str(EscadaNpcs.requisito(_andarilha, _ordem, v)).is_equal("Vença a %s" % _duelista.nome)
	# Mais de um degrau acima: cita o degrau imediatamente anterior (o artigo vem do NpcDados).
	assert_str(EscadaNpcs.requisito(_mestre, _ordem, v)).is_equal("Vença o %s" % _vigia.nome)
	assert_str(EscadaNpcs.requisito(_campea, _ordem, v)).is_equal("Vença o %s" % _mestre.nome)
	assert_str(EscadaNpcs.requisito(_duelista, _ordem, v)).is_empty()
	assert_str(EscadaNpcs.requisito(_duelista, _ordem, _vencidos([]))).is_equal("Vença o %s" % _novato.nome)


func test_adversario_escolhido_vale_so_se_destravado() -> void:
	var v := _vencidos(["novato"])
	assert_object(EscadaNpcs.adversario(_ordem, v, &"novato")).is_same(_novato)
	assert_object(EscadaNpcs.adversario(_ordem, v, &"duelista")).is_same(_duelista)
	# Escolha bloqueada ou vazia cai no próximo da escada.
	assert_object(EscadaNpcs.adversario(_ordem, v, &"mestre")).is_same(_duelista)
	assert_object(EscadaNpcs.adversario(_ordem, v, &"")).is_same(_duelista)


func test_vitoria_registrada_no_jogo_destrava_o_seguinte() -> void:
	var jogo: Node = auto_free(JOGO.new())
	jogo.novo_jogo(7)
	var estado: EstadoJogo = jogo.get(&"estado")
	assert_bool(EscadaNpcs.destravado(_duelista, _ordem, estado.npcs_vencidos)).is_false()
	assert_bool(jogo.registrar_vitoria(_novato)).is_true()
	assert_array(estado.npcs_vencidos).contains([&"novato"])
	assert_bool(estado.colecao.locais.has(StringName(_novato.local.id))).is_true()
	assert_bool(EscadaNpcs.destravado(_duelista, _ordem, estado.npcs_vencidos)).is_true()
	assert_bool(EscadaNpcs.destravado(_mestre, _ordem, estado.npcs_vencidos)).is_false()
	assert_bool(jogo.registrar_vitoria(_duelista)).is_true()
	assert_bool(EscadaNpcs.destravado(_andarilha, _ordem, estado.npcs_vencidos)).is_true()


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
