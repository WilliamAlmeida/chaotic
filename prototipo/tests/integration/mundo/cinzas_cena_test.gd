extends GdUnitTestSuite
## Encostas de Cinza em cena própria (plano de regiões, E2, 2026-12-13; fluxo-de-cenas.md regras 1 e 9;
## ia-de-criatura.md regra 2a): carrega dentro do limite, com o Portal, a passagem para o Bosque, a fenda da fumaça e a
## anciã; as criaturas vêm da tabela de aparições pelo período; o salto alto não vence a névoa da fenda; saves antigos
## trocam o id da fenda; o scan aqui libera as Cinzas como destino.

const CENA := "res://cenas/mundo/cinzas.tscn"
const PASSO := 1.0 / 60.0
## Eco de encharcar + salto alto (o encharcar não abre a névoa).
const ECO_SALTO: StringName = &"ancora_viva"

var _mundo: MundoTeralume
var _t: TravessiaTeralume
var _ms_carga := 0
var _contexto_antes: Entrada.Contexto


func before() -> void:
	_contexto_antes = Entrada.contexto
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Jogo.novo_jogo(42)
	var t0 := Time.get_ticks_msec()
	_mundo = (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	_ms_carga = Time.get_ticks_msec() - t0
	_t = _mundo.travessia as TravessiaTeralume
	_mundo.agendador.process_mode = Node.PROCESS_MODE_DISABLED
	for c: Criatura in _mundo.lista_criaturas():
		c.definir_ativa(false)
	await _quadros(30)


func after() -> void:
	_mundo.free()
	Entrada.definir_contexto(_contexto_antes)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func test_carrega_rapido_com_portal_chegada_e_navegacao() -> void:
	assert_int(_ms_carga).is_less(3000)
	assert_array(_mundo.nos.keys()).contains_exactly([&"cinzas"])
	assert_object(_mundo.spawns.get_node_or_null(^"cinzas")).is_not_null()
	assert_object(_mundo.spawns.get_node_or_null(^"Inicio")).is_not_null()
	var nav := _mundo.get_node(^"Navegacao") as NavigationRegion3D
	assert_int(nav.navigation_mesh.get_polygon_count()).is_greater(500)
	assert_str(String(_mundo.regiao_do_explorador())).is_equal("cinzas")


func test_passagem_do_sul_leva_ao_desfiladeiro_de_teralume() -> void:
	var p := _mundo.passagem_por_id(&"sul_bosque")
	assert_object(p).is_not_null()
	assert_str(String(p.destino)).is_equal("teralume")
	assert_str(String(p.chegada_no_destino)).is_equal("norte_cinzas")
	# Chegando por ela, o explorador fica para dentro (Norte) da passagem.
	_mundo.posicionar_explorador(&"sul_bosque")
	assert_float(_mundo.explorador.global_position.z).is_less(p.global_position.z - p.tamanho.z)


func test_criaturas_vem_da_tabela_pelo_periodo_e_a_ancia_fica() -> void:
	var periodo: StringName = Jogo.relogio.periodo() if Jogo.relogio != null else RegrasTempo.DIA
	var clima: StringName = Jogo.relogio.clima(&"cinzas") if Jogo.relogio != null else RegrasTempo.LIMPO
	var comuns := 0
	for c: Criatura in _mundo.lista_criaturas():
		if c.ancia:
			continue
		comuns += 1
		var ponto := StringName(String(c.name).get_slice("_", 0))
		var vale := false
		for l: AparicaoDados in _mundo.aparicoes.linhas:
			if l.especie == StringName(c.especie.id) and l.vale(ponto, periodo, clima):
				vale = true
		assert_bool(vale).override_failure_message("%s não vale em %s" % [c.name, periodo]).is_true()
	assert_int(comuns).is_greater_equal(3)
	var ancia := _mundo.get_node_or_null(^"Criaturas/Cinzas_Braseonte_Ancio") as Criatura
	assert_object(ancia).is_not_null()
	assert_str(String(ancia.estado_momento())).is_equal(String(RegrasCriatura.AUGE))
	# Na câmara da fenda, atrás da névoa.
	assert_float(ancia.global_position.z).is_less(GeografiaCinzas.FENDA.y - SegredosTeralume.FENDA_COMPRIMENTO)


func test_tabela_tem_criaturas_em_todo_periodo() -> void:
	var pontos: Array[StringName] = []
	for m: Node in _mundo.get_node(^"Aparicoes").get_children():
		pontos.append(StringName(m.name))
	for periodo: StringName in RegrasTempo.PERIODOS:
		var minimo := INF
		for semente: int in 20:
			minimo = minf(minimo, _mundo.aparicoes.sortear(pontos, periodo, RegrasTempo.LIMPO, semente).size())
		assert_float(minimo).override_failure_message("poucas em %s" % periodo).is_greater_equal(2.0)


func test_nevoa_da_fenda_abre_com_soprar_e_volta_a_fechar() -> void:
	var nevoa := _t.get_node(^"NevoaFenda") as Bloqueio
	assert_str(String(nevoa.id_bloqueio)).is_equal(String(SegredosTeralume.ID_FENDA))
	nevoa.fechar()
	assert_str(String(nevoa.receber_efeito(&"incendiar"))).is_equal(String(RegrasTravessia.NAO_SERVE))
	assert_str(String(nevoa.receber_efeito(&"soprar"))).is_equal(String(RegrasTravessia.ABRIU))
	nevoa.passo(31.0)
	assert_bool(nevoa.aberto).is_false()


func test_salto_alto_nao_passa_por_cima_da_nevoa_da_fenda() -> void:
	# Arrange
	var b := _t.get_node(^"NevoaFenda") as Bloqueio
	b.fechar()
	var fora := GeografiaCinzas.FENDA + Vector2(0.0, 5.0)
	var dentro := GeografiaCinzas.FENDA + Vector2(0.0, -5.0)
	if not Jogo.estado.colecao.poderes_registrados.has(ECO_SALTO):
		Jogo.estado.colecao.poderes_registrados.append(ECO_SALTO)
	Jogo.definir_ecos([ECO_SALTO] as Array[StringName])
	_mundo.ecos.ativo = 0
	_mundo.ecos.recarga = 0.0
	var c := Vector2(b.global_position.x, b.global_position.z)
	var rumo := (dentro - fora).normalized()
	var de2 := c - rumo * (b.tamanho.z * 0.5 + 0.6)
	var de := Vector3(de2.x, _mundo.altura_chao(de2.x, de2.y) + 0.05, de2.y)
	var yaw := atan2(-rumo.x, -rumo.y)
	_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), de))
	_mundo.camera.iniciar_exploracao(_mundo.explorador, yaw)
	_mundo.explorador.yaw_camera = yaw
	await _quadros(6)
	# Act
	_mundo.ecos.usar_no_ponto(Vector3(dentro.x, _mundo.altura_chao(dentro.x, dentro.y), dentro.y), null)
	await _quadros(150)
	# Assert: ficou do lado de fora e no chão.
	var p := _mundo.explorador.global_position
	assert_float((Vector2(p.x, p.z) - c).dot(rumo)).override_failure_message("passou: %s" % p).is_less(0.0)
	assert_float(p.y - _mundo.altura_chao(p.x, p.z)).override_failure_message("ficou em cima: %s" % p).is_less(1.0)


func test_save_antigo_troca_o_id_da_fenda() -> void:
	var e := EstadoJogo.new()
	e.bloqueios_abertos = [SegredosTeralume.ID_FENDA_ANTIGO, &"teralume:espinheiro_grota"] as Array[StringName]
	Jogo._sanear(e)
	assert_array(e.bloqueios_abertos).contains_exactly([SegredosTeralume.ID_FENDA, &"teralume:espinheiro_grota"])


func test_scan_aqui_e_das_cinzas() -> void:
	for c: Criatura in _mundo.lista_criaturas():
		assert_str(String(_mundo.regiao_do_scan(c))).is_equal("cinzas")
