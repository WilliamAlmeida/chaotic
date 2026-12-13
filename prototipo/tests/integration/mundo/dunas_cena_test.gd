extends GdUnitTestSuite
## Mar de Dunas em cena própria (plano de regiões, E4, 2026-12-13; fluxo-de-cenas.md regras 1 e 9;
## ia-de-criatura.md regra 2a): carrega dentro do limite, com o Portal e a passagem para o Bosque; as criaturas vêm da
## tabela de aparições (de noite elas ficam, dormindo); os cristais ficam ao Norte e as ossadas ao Sul; a ruína do
## vento não se vence com o salto alto e o marco do Pátio dá a carta; saves antigos trocam o id da ruína; o scan aqui
## libera as Dunas como destino.

const CENA := "res://cenas/mundo/dunas.tscn"
## Eco de encharcar + salto alto: o encharcar não abre o vento da ruína.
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


func before_test() -> void:
	Jogo.estado.bloqueios_abertos.clear()
	for b: Bloqueio in _t.bloqueios():
		b.fechar()
	_mundo.ecos.recarga = 0.0
	_mundo.explorador.zerar_comando()
	_mundo.explorador.correr = false


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _no_chao(p: Vector2) -> Vector3:
	return Vector3(p.x, _mundo.altura_chao(p.x, p.y) + 0.05, p.y)


## Põe o explorador em `de` (posição 3D) olhando para `para` (x, z), com a câmera atrás dele.
func _posicionar(de: Vector3, para: Vector2) -> void:
	var d := (para - Vector2(de.x, de.z)).normalized()
	var yaw := atan2(-d.x, -d.y)
	_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), de))
	_mundo.camera.iniciar_exploracao(_mundo.explorador, yaw)
	_mundo.explorador.yaw_camera = yaw


## Usa o salto alto em `de` mirando em `alvo` (x, z) e devolve onde o explorador parou (2,5 s depois).
func _saltar(de: Vector2, alvo: Vector2) -> Vector3:
	if not Jogo.estado.colecao.poderes_registrados.has(ECO_SALTO):
		Jogo.estado.colecao.poderes_registrados.append(ECO_SALTO)
	Jogo.definir_ecos([ECO_SALTO] as Array[StringName])
	_mundo.ecos.ativo = 0
	_mundo.ecos.recarga = 0.0
	_posicionar(_no_chao(de), alvo)
	await _quadros(6)
	_mundo.ecos.usar_no_ponto(Vector3(alvo.x, _mundo.altura_chao(alvo.x, alvo.y), alvo.y), null)
	await _quadros(150)
	return _mundo.explorador.global_position


## Quantas instâncias tem a camada de enfeites `grupo` (nome do nó em Cenario/Enfeites).
func _instancias(grupo: String) -> int:
	var n := 0
	var no := _mundo.get_node_or_null(NodePath("Cenario/Enfeites/" + grupo))
	if no == null:
		return 0
	for mmi: Node in no.get_children():
		n += (mmi as MultiMeshInstance3D).multimesh.instance_count
	return n


func test_carrega_rapido_com_portal_chegada_e_navegacao() -> void:
	assert_int(_ms_carga).is_less(3000)
	assert_array(_mundo.nos.keys()).contains_exactly([&"dunas"])
	assert_object(_mundo.spawns.get_node_or_null(^"dunas")).is_not_null()
	assert_object(_mundo.spawns.get_node_or_null(^"Inicio")).is_not_null()
	var nav := _mundo.get_node(^"Navegacao") as NavigationRegion3D
	assert_int(nav.navigation_mesh.get_polygon_count()).is_greater(500)
	assert_str(String(_mundo.regiao_do_explorador())).is_equal("dunas")


func test_passagem_do_oeste_leva_ao_desfiladeiro_de_teralume() -> void:
	var p := _mundo.passagem_por_id(&"oeste_bosque")
	assert_object(p).is_not_null()
	assert_str(String(p.destino)).is_equal("teralume")
	assert_str(String(p.chegada_no_destino)).is_equal("leste_dunas")
	# Chegando por ela, o explorador fica para dentro (Leste) da passagem.
	_mundo.posicionar_explorador(&"oeste_bosque")
	assert_float(_mundo.explorador.global_position.x).is_greater(p.global_position.x + p.tamanho.z)


func test_criaturas_vem_da_tabela_pelo_periodo_sem_ancia() -> void:
	var periodo: StringName = Jogo.relogio.periodo() if Jogo.relogio != null else RegrasTempo.DIA
	var clima: StringName = Jogo.relogio.clima(&"dunas") if Jogo.relogio != null else RegrasTempo.LIMPO
	var comuns := 0
	for c: Criatura in _mundo.lista_criaturas():
		assert_bool(c.ancia).is_false()
		comuns += 1
		var ponto := StringName(String(c.name).get_slice("_", 0))
		var vale := false
		for l: AparicaoDados in _mundo.aparicoes.linhas:
			if l.especie == StringName(c.especie.id) and l.vale(ponto, periodo, clima):
				vale = true
		assert_bool(vale).override_failure_message("%s não vale em %s" % [c.name, periodo]).is_true()
	assert_int(comuns).is_greater_equal(3)


func test_tabela_tem_as_quatro_especies_em_todo_periodo() -> void:
	var pontos: Array[StringName] = []
	for m: Node in _mundo.get_node(^"Aparicoes").get_children():
		pontos.append(StringName(m.name))
	for periodo: StringName in RegrasTempo.PERIODOS:
		var minimo := INF
		for semente: int in 20:
			minimo = minf(minimo, _mundo.aparicoes.sortear(pontos, periodo, RegrasTempo.LIMPO, semente).size())
		assert_float(minimo).override_failure_message("poucas em %s" % periodo).is_greater_equal(2.0)
		# Nenhuma espécie some fora do período dela: de noite as quatro ficam, dormindo (decisão de 2026-12-13).
		assert_array(_mundo.aparicoes.fora_de_hora(periodo, RegrasTempo.LIMPO)).is_empty()


## Em headless o servidor de render não guarda as instâncias dos MultiMesh (voltam na origem): a regra é testada na
## geografia, que o CenarioTeralume consulta para cada enfeite; a evidência visual é dunas-cristais/ossadas.webp.
func test_cristais_ao_norte_e_ossadas_ao_sul() -> void:
	var geo := _mundo.terreno.geografia
	var cristais := 0
	var ossadas := 0
	for i: int in 41:
		for j: int in 41:
			var x := -100.0 + i * 5.0
			var z := -100.0 + j * 5.0
			if geo.aceita_enfeite("cristal", x, z):
				cristais += 1
				assert_float(z).override_failure_message("cristal ao Sul: %s" % Vector2(x, z)).is_less(0.0)
			if geo.aceita_enfeite("ossada", x, z):
				ossadas += 1
				assert_float(z).override_failure_message("ossada ao Norte: %s" % Vector2(x, z)).is_greater(0.0)
			assert_bool(geo.aceita_enfeite("rocha", x, z)).is_true()
	assert_int(cristais).is_greater(400)
	assert_int(ossadas).is_greater(400)
	# Cada canto recebeu a sua camada (os grupos existem com instâncias).
	assert_int(_instancias("dunas_cristal_61")).is_greater(5)
	assert_int(_instancias("dunas_ossada_66")).is_greater(3)


## Playtest 2026-12-12: as pedras grandes do deserto barram o Explorador (antes em mundo_teralume_test).
func test_pedras_grandes_tem_colisao() -> void:
	var enfeites := _mundo.get_node(^"Cenario/Enfeites") as CenarioTeralume
	var achadas := 0
	for no: Node in enfeites.find_children("*", "CollisionShape3D", true, false):
		var cil := (no as CollisionShape3D).shape as CylinderShape3D
		if cil == null:
			continue
		# Raio de pedra grande (0,9 × escala 0,75–1,3) e altura de pedra (não de coluna nem de cristal).
		if cil.radius < 0.67 or cil.radius > 1.18 or cil.height > 1.8:
			continue
		achadas += 1
	assert_int(achadas).is_greater(3)


func test_vento_da_ruina_e_valido_e_tem_o_id_das_dunas() -> void:
	var b := _t.get_node(^"VentoRuina") as Bloqueio
	assert_str(String(b.id_bloqueio)).is_equal(String(SegredosTeralume.ID_RUINA))
	assert_str(String(SegredosTeralume.ID_RUINA)).starts_with("dunas:")
	assert_bool(RegrasTravessia.bloqueio_valido(b.dados, b.medida, AjustesTravessia.padrao())).is_true()


func test_salto_alto_nao_passa_pela_porta_da_ruina_nem_pelos_muros() -> void:
	var b := _t.get_node(^"VentoRuina") as Bloqueio
	var porta: Vector3 = _t.pontos_segredos["ruina_porta"]
	var fora := Vector2(porta.x - 2.0, porta.z)
	var dentro := Vector2(porta.x + 8.0, porta.z)
	# De fora, colado na face do vento (a caixa tem tamanho.z de fundo, no rumo da porta).
	var c := Vector2(b.global_position.x, b.global_position.z)
	var rumo := (dentro - fora).normalized()
	var p := await _saltar(c - rumo * (b.tamanho.z * 0.5 + 0.6), dentro)
	assert_float((Vector2(p.x, p.z) - c).dot(rumo)).override_failure_message("passou pela porta: %s" % p).is_less(0.0)
	# O muro do Sul, de fora, colado nele.
	var sul := Vector2(GeografiaDunas.RUINA.x + SegredosTeralume.COMODO * 0.5, GeografiaDunas.RUINA.y - 1.6)
	var q := await _saltar(sul, sul + Vector2(0.0, 8.0))
	assert_float(q.z).override_failure_message("passou pelo muro: %s" % q).is_less(GeografiaDunas.RUINA.y)


func test_marco_do_patio_da_a_carta_uma_vez() -> void:
	var marco := _t.get_node(^"MarcoPatio") as MarcoCenario
	marco.usar_entrada = false
	Jogo.estado.colecao.locais.erase(&"patio_primeiro_eco")
	var ganhos: Array = []
	marco.escaneado.connect(func(l: LocalDados) -> void: ganhos.append(l))
	for i in 5:
		marco.passo(0.5, true)
	assert_bool(Jogo.estado.colecao.locais.has(&"patio_primeiro_eco")).is_true()
	marco.passo(2.0, true)
	assert_int(ganhos.size()).is_equal(1)


func test_save_antigo_troca_o_id_da_ruina() -> void:
	var e := EstadoJogo.new()
	e.bloqueios_abertos = [SegredosTeralume.ID_RUINA_ANTIGO, &"teralume:espinheiro_grota"] as Array[StringName]
	Jogo._sanear(e)
	assert_array(e.bloqueios_abertos).contains_exactly([SegredosTeralume.ID_RUINA, &"teralume:espinheiro_grota"])


func test_scan_aqui_e_das_dunas() -> void:
	for c: Criatura in _mundo.lista_criaturas():
		assert_str(String(_mundo.regiao_do_scan(c))).is_equal("dunas")
