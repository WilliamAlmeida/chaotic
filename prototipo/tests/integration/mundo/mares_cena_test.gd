extends GdUnitTestSuite
## Costa das Marés em cena própria (plano de regiões, E4, 2026-12-13; fluxo-de-cenas.md regras 1 e 9;
## ia-de-criatura.md regra 2a): carrega dentro do limite, com o Portal, a passagem para o Bosque, a ilhota e a anciã;
## as criaturas vêm da tabela de aparições (de dia elas ficam, dormindo); a ilhota só se alcança com a ponte; saves
## antigos trocam o id da ilhota; o scan aqui libera as Marés como destino.

const CENA := "res://cenas/mundo/mares.tscn"
const PASSO := 1.0 / 60.0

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
	assert_array(_mundo.nos.keys()).contains_exactly([&"mares"])
	assert_object(_mundo.spawns.get_node_or_null(^"mares")).is_not_null()
	assert_object(_mundo.spawns.get_node_or_null(^"Inicio")).is_not_null()
	var nav := _mundo.get_node(^"Navegacao") as NavigationRegion3D
	assert_int(nav.navigation_mesh.get_polygon_count()).is_greater(500)
	assert_str(String(_mundo.regiao_do_explorador())).is_equal("mares")


func test_passagem_do_norte_leva_a_enseada_de_teralume() -> void:
	var p := _mundo.passagem_por_id(&"norte_bosque")
	assert_object(p).is_not_null()
	assert_str(String(p.destino)).is_equal("teralume")
	assert_str(String(p.chegada_no_destino)).is_equal("sul_mares")
	# Chegando por ela, o explorador fica para dentro (Sul) da passagem.
	_mundo.posicionar_explorador(&"norte_bosque")
	assert_float(_mundo.explorador.global_position.z).is_greater(p.global_position.z + p.tamanho.z)


func test_criaturas_vem_da_tabela_pelo_periodo_e_a_ancia_fica() -> void:
	var periodo: StringName = Jogo.relogio.periodo() if Jogo.relogio != null else RegrasTempo.DIA
	var clima: StringName = Jogo.relogio.clima(&"mares") if Jogo.relogio != null else RegrasTempo.LIMPO
	var comuns := 0
	for c: Criatura in _mundo.lista_criaturas():
		# A da história da região não vem da tabela: está sempre no lugar dela.
		if c.name == HistoriaRegional.CRIATURAS[&"mares"][1]:
			continue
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
	var ancia := _mundo.get_node_or_null(^"Criaturas/Mares_Abissarca_Ancia") as Criatura
	assert_object(ancia).is_not_null()
	assert_str(String(ancia.estado_momento())).is_equal(String(RegrasCriatura.AUGE))
	# Em cima da ilhota, não no fundo da lagoa.
	assert_float(ancia.global_position.y).is_greater((_t.pontos_segredos["ilhota"] as Vector3).y - 0.5)


func test_tabela_tem_criaturas_em_todo_periodo() -> void:
	var pontos: Array[StringName] = []
	for m: Node in _mundo.get_node(^"Aparicoes").get_children():
		pontos.append(StringName(m.name))
	for periodo: StringName in RegrasTempo.PERIODOS:
		var minimo := INF
		for semente: int in 20:
			minimo = minf(minimo, _mundo.aparicoes.sortear(pontos, periodo, RegrasTempo.LIMPO, semente).size())
		assert_float(minimo).override_failure_message("poucas em %s" % periodo).is_greater_equal(2.0)


func test_tronco_da_ilhota_e_valido_e_tem_o_id_das_mares() -> void:
	# Regra 9 / 16: o tronco preso por corda (Queimar) é a ponte até a ilhota; a água entre eles não se cruza pulando.
	var aj := AjustesTravessia.padrao()
	var b := _t.get_node(^"TroncoIlhota") as Bloqueio
	assert_str(String(b.id_bloqueio)).is_equal(String(SegredosTeralume.ID_ILHOTA))
	assert_str(String(b.dados.efeito_principal)).is_equal("incendiar")
	assert_bool(RegrasTravessia.bloqueio_valido(b.dados, b.medida, aj)).is_true()
	var gap: float = _t.pontos_segredos["gap_ilhota"]
	assert_float(b.rampa_ate.length()).is_greater(gap)


func test_save_antigo_troca_o_id_da_ilhota() -> void:
	var e := EstadoJogo.new()
	e.bloqueios_abertos = [SegredosTeralume.ID_ILHOTA_ANTIGO, &"teralume:espinheiro_grota"] as Array[StringName]
	Jogo._sanear(e)
	assert_array(e.bloqueios_abertos).contains_exactly([SegredosTeralume.ID_ILHOTA, &"teralume:espinheiro_grota"])


func test_scan_aqui_e_das_mares() -> void:
	for c: Criatura in _mundo.lista_criaturas():
		assert_str(String(_mundo.regiao_do_scan(c))).is_equal("mares")
