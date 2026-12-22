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
	# A névoa da fenda, a água funda da ilhota e o vento da ruína foram com as Cinzas, as Marés e as Dunas para as
	# cenas próprias delas (cinzas_cena_test, mares_cena_test, dunas_cena_test).
	for nome: String in ["PilastraAndaime", "PocoAndaime"]:
		var b := _bloqueio(nome)
		assert_object(b).override_failure_message(nome).is_not_null()
		assert_bool(RegrasTravessia.bloqueio_valido(b.dados, b.medida, aj)).override_failure_message(nome).is_true()
		tipos.append(b.dados.id)
	assert_int(tipos.size()).is_equal(2)
	assert_str(String(tipos[0])).is_not_equal(String(tipos[1]))
	# Regra 16: o vão não se cruza com o pulo correndo, e o patamar e o mirante não se sobem pulando.
	assert_float(SegredosTeralume.VAO_LARGURA).is_greater(aj.vao_sem_chave)
	assert_float(SegredosTeralume.ANDAIME_ALTURA).is_greater(aj.escalada_sem_eco)
	assert_float(0.9).is_less_equal(aj.escalada_sem_eco)  # a plataforma do poço para 0,9 m abaixo do mirante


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
	var topo_plataforma := _topo_laje(poco)
	var topo_mirante: float = (_t.pontos_segredos["marco_jardim"] as Vector3).y
	assert_float(topo_mirante - topo_plataforma).is_between(0.3, AjustesTravessia.padrao().escalada_sem_eco - 0.15)
	# Não fica gravado: um save com o poço aberto volta com a laje embaixo.
	assert_bool(Jogo.estado.bloqueios_abertos.has(SegredosTeralume.ID_POCO)).is_false()
	poco.fechar()
	await _fisica(240)


## Regra 14 (sem beco sem saída; playtest de 2026-12-22): quem cai do mirante sobe de novo molhando o poço.
func test_quem_cai_do_mirante_molha_de_novo_e_volta_a_subir() -> void:
	# Arrange
	var poco := _bloqueio("PocoAndaime")
	var e := _mundo.explorador
	var chao: float = (_t.pontos_segredos["plataforma"] as Vector3).y
	var laje := poco.plataforma.global_position
	e.teleportar(Transform3D(Basis.IDENTITY, Vector3(laje.x, chao + 0.3, laje.z)))
	await _fisica(20)
	for vez in 2:
		# Act: molhar em cima da laje leva o explorador até o alto, e ela espera enquanto ele fica nela.
		assert_str(String(poco.receber_efeito(&"encharcar"))).is_equal(String(RegrasTravessia.ABRIU))
		await _fisica(120)
		poco.passo(poco.dados.duracao_aberto * 2.0)
		await _fisica(10)
		# Assert
		assert_float(e.global_position.y - chao).is_greater(4.0)
		assert_bool(poco.aberto).is_true()
		# Act: cai para debaixo da laje; o poço seca, mas ela não desce em cima dele.
		e.teleportar(Transform3D(Basis.IDENTITY, Vector3(laje.x, chao + 0.05, laje.z)))
		await _fisica(10)
		poco.passo(poco.dados.duracao_aberto)
		await _fisica(200)
		assert_bool(poco.aberto).is_false()
		assert_float(_topo_laje(poco) - chao).is_greater(1.7)
		assert_float(e.global_position.y - chao).is_greater(-0.1)
		# Act: sai de baixo, a laje pousa; ele sobe nela de novo.
		e.teleportar(Transform3D(Basis.IDENTITY, Vector3(laje.x, chao + 0.05, laje.z + 4.0)))
		await _fisica(200)
		assert_float(_topo_laje(poco) - chao).is_equal_approx(Bloqueio.LAJE_POUSADA, 0.02)
		e.teleportar(Transform3D(Basis.IDENTITY, Vector3(laje.x, chao + 0.3, laje.z)))
		await _fisica(20)


## O marco do Jardim se vê de baixo, mas só se escaneia do alto (2026-12-22): o puzzle do poço não se pula.
func test_marco_do_jardim_so_se_escaneia_do_alto() -> void:
	var marco := _t.get_node(^"MarcoJardim") as MarcoCenario
	var piso: float = (_t.pontos_segredos["plataforma"] as Vector3).y
	assert_bool(marco.altura_serve(piso)).is_false()
	assert_bool(marco.altura_serve(piso + AjustesTravessia.padrao().escalada_sem_eco)).is_false()
	assert_bool(marco.altura_serve(piso + _bloqueio("PocoAndaime").altura_plataforma)).is_true()
	assert_bool(marco.altura_serve(piso + SegredosTeralume.MIRANTE_ALTURA)).is_true()


## O marco do Bosque também só se escaneia do topo: nenhum chão de onde o scan alcança fica na altura dele.
func test_marco_do_bosque_so_se_escaneia_do_topo() -> void:
	var marco := _t.get_node(^"MarcoBosque") as MarcoCenario
	assert_bool(marco.altura_serve(_t.topo_mesa())).is_true()
	var c := marco.global_position
	for raio: float in [3.5, 5.0, 7.0, 9.0, 11.0, 13.0, 15.0]:
		for k: int in 24:
			var p := Vector2(c.x, c.z) + Vector2.from_angle(TAU * k / 24.0) * raio
			var y := _mundo.altura_chao(p.x, p.y)
			assert_bool(marco.altura_serve(y)).override_failure_message(
					"raio %.1f ponto %d: chão %.2f m abaixo do marco" % [raio, k, c.y - y]).is_false()


func _topo_laje(poco: Bloqueio) -> float:
	return poco.plataforma.global_position.y + Bloqueio.LAJE_TAMANHO.y * 0.5


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func test_marco_da_a_carta_uma_vez() -> void:
	var marco := _t.get_node(^"MarcoJardim") as MarcoCenario
	marco.usar_entrada = false
	Jogo.estado.colecao.locais.erase(&"jardim_condutores")
	var ganhos: Array = []
	marco.escaneado.connect(func(l: LocalDados) -> void: ganhos.append(l))
	marco.passo(0.5, true)
	marco.passo(0.5, false)
	assert_bool(Jogo.estado.colecao.locais.has(&"jardim_condutores")).is_false()
	for i in 4:
		marco.passo(0.5, true)
	assert_bool(Jogo.estado.colecao.locais.has(&"jardim_condutores")).is_true()
	marco.passo(2.0, true)
	assert_int(ganhos.size()).is_equal(1)
	assert_bool(marco.ganho()).is_true()


## O marco do Pátio foi com a ruína para o Mar de Dunas (E4; dunas_cena_test).
func test_marcos_dao_cartas_que_existem_e_nao_vem_de_npc() -> void:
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
			[&"bosque_sussurrante", &"jardim_condutores"] as Array[StringName])
