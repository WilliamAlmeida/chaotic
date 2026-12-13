extends GdUnitTestSuite
## Segredos de Teralume (design/conteudo/mundo-de-teralume.md, "Segredos"; travessia-e-bloqueios.md, regras 7–10,
## AC 8): um segredo por região com bloqueio e prêmio; medidas que só o eco certo vence; o poço ergue a plataforma
## até perto do mirante; a névoa volta a fechar; as anciãs nascem no lugar delas, contam como auge e não renascem
## depois de escaneadas; o marco de cenário dá a carta uma vez.

const CENA := "res://cenas/mundo/teralume.tscn"

var _mundo: MundoTeralume
var _t: TravessiaTeralume
var _contexto_antes: Entrada.Contexto


func before() -> void:
	_contexto_antes = Entrada.contexto
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Jogo.novo_jogo(42)
	_mundo = (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	_t = _mundo.travessia as TravessiaTeralume
	for i in 30:
		await get_tree().physics_frame


func after() -> void:
	_mundo.free()
	Entrada.definir_contexto(_contexto_antes)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _bloqueio(nome: String) -> Bloqueio:
	return _t.get_node(NodePath(nome)) as Bloqueio


func _criatura(nome: String) -> Criatura:
	return _mundo.get_node(NodePath("Criaturas/" + nome)) as Criatura


func test_cada_segredo_tem_bloqueio_de_tipo_diferente_e_medidas_validas() -> void:
	var aj := AjustesTravessia.padrao()
	var tipos: Array[StringName] = []
	for nome: String in ["AguaFunda", "NevoaFenda", "VentoRuina", "VaoAndaime", "PocoAndaime"]:
		var b := _bloqueio(nome)
		assert_object(b).override_failure_message(nome).is_not_null()
		assert_bool(RegrasTravessia.bloqueio_valido(b.dados, b.medida, aj)).override_failure_message(nome).is_true()
		tipos.append(b.dados.id)
	assert_int(tipos.size()).is_equal(5)
	# A ilhota: só a ponte cruza (investir não alcança).
	var gap: float = _t.pontos_segredos["gap_ilhota"]
	assert_float(gap).is_greater(aj.investir_distancia)
	assert_float(gap).is_less_equal(aj.ponte_comprimento)
	# Ilhota e plataformas acima do que o salto alto sobe.
	assert_float(SegredosTeralume.ILHOTA_ALTURA).is_greater(aj.saltar_alto_altura)
	assert_float(SegredosTeralume.ANDAIME_ALTURA).is_greater(aj.saltar_alto_altura)
	assert_float(SegredosTeralume.MIRANTE_ALTURA).is_greater(aj.saltar_alto_altura)
	assert_float(SegredosTeralume.VAO_LARGURA).is_less_equal(aj.investir_vao)


func test_poco_cheio_ergue_a_plataforma_ao_alcance_do_mirante() -> void:
	# Arrange
	var poco := _bloqueio("PocoAndaime")
	Jogo.estado.bloqueios_abertos.clear()
	# Act
	var r := poco.receber_efeito(&"encharcar")
	for i in 90:
		await get_tree().physics_frame
	# Assert: a plataforma existe e fica abaixo do topo do mirante a menos do que se sobe pulando (escalada_sem_eco),
	# com folga (playtest de 2026-12-13: a 1,6 m, o pulo de 1,2 m não subia).
	assert_str(String(r)).is_equal(String(RegrasTravessia.ABRIU))
	assert_object(poco.plataforma).is_not_null()
	var topo_plataforma := poco.plataforma.global_position.y + 0.25
	var topo_mirante: float = (_t.pontos_segredos["marco_jardim"] as Vector3).y
	assert_float(topo_mirante - topo_plataforma).is_between(0.3, AjustesTravessia.padrao().escalada_sem_eco - 0.15)
	assert_bool(Jogo.estado.bloqueios_abertos.has(SegredosTeralume.ID_POCO)).is_true()


func test_nevoa_abre_com_soprar_e_volta_a_fechar() -> void:
	var nevoa := _bloqueio("NevoaFenda")
	nevoa.fechar()
	assert_str(String(nevoa.receber_efeito(&"incendiar"))).is_equal(String(RegrasTravessia.NAO_SERVE))
	assert_str(String(nevoa.receber_efeito(&"soprar"))).is_equal(String(RegrasTravessia.ABRIU))
	nevoa.passo(31.0)
	assert_bool(nevoa.aberto).is_false()


func test_ancias_nascem_no_lugar_e_contam_como_auge() -> void:
	var abissarca := _criatura("Mares_Abissarca_Ancia")
	var braseonte := _criatura("Cinzas_Braseonte_Ancio")
	assert_bool(abissarca.ancia).is_true()
	assert_bool(braseonte.ancia).is_true()
	# A da ilhota nasce em cima dela, não no fundo da lagoa.
	assert_float(abissarca.global_position.y).is_greater((_t.pontos_segredos["ilhota"] as Vector3).y - 0.5)
	assert_str(String(abissarca.estado_momento())).is_equal(String(RegrasCriatura.AUGE))
	assert_str(String(braseonte.estado_momento())).is_equal(String(RegrasCriatura.AUGE))
	# A Abissarca comum continua seguindo o relógio.
	assert_bool(_criatura("Mares_Abissarca").ancia).is_false()


func test_marco_da_a_carta_uma_vez() -> void:
	var marco := _t.get_node(^"MarcoPatio") as MarcoCenario
	marco.usar_entrada = false
	Jogo.estado.colecao.locais.erase(&"patio_primeiro_eco")
	var ganhos: Array = []
	marco.escaneado.connect(func(l: LocalDados) -> void: ganhos.append(l))
	marco.passo(0.5, true)
	marco.passo(0.5, false)
	assert_bool(Jogo.estado.colecao.locais.has(&"patio_primeiro_eco")).is_false()
	for i in 4:
		marco.passo(0.5, true)
	assert_bool(Jogo.estado.colecao.locais.has(&"patio_primeiro_eco")).is_true()
	marco.passo(2.0, true)
	assert_int(ganhos.size()).is_equal(1)
	assert_bool(marco.ganho()).is_true()


func test_tres_marcos_dao_cartas_que_existem_e_nao_vem_de_npc() -> void:
	var de_npc: Array[StringName] = []
	for n: NpcDados in Dados.npcs_em_ordem():
		if n.local != null:
			de_npc.append(StringName(n.local.id))
	var ids: Array[StringName] = []
	for m: Node in _t.find_children("*", "MarcoCenario", true, false):
		var marco := m as MarcoCenario
		assert_object(marco.local).is_not_null()
		ids.append(StringName(marco.local.id))
		assert_bool(de_npc.has(StringName(marco.local.id))).override_failure_message(marco.local.id).is_false()
	assert_array(ids).contains_exactly_in_any_order(
			[&"bosque_sussurrante", &"patio_primeiro_eco", &"jardim_condutores"] as Array[StringName])
