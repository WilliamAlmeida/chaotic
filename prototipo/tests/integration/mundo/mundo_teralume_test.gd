extends GdUnitTestSuite
## Mundo de Teralume (design/conteudo/mundo-de-teralume.md; frente 3, etapa 1): carrega com os Nós (as Cinzas têm
## cena própria desde o plano de regiões, E2: cinzas_cena_test); as espécies
## estão nas regiões e quantidades do documento, cada criatura sobre a malha de navegação; há caminho da Clareira a
## cada Nó; só as criaturas a até 60 m do jogador decidem; o scan de uma espécie nova registra a carta e os poderes;
## a grade salva bate com a função de altura; o HUD mostra a região e a bússola.

const CENA := "res://cenas/mundo/teralume.tscn"
const PASSO := 1.0 / 60.0
## Quantidades do documento: região -> {espécie: quantidade}.
const QUANTIDADES := {
	&"bosque": {&"fumarel": 1, &"craguil": 1, &"velamar": 1},
	&"mares": {&"velamar": 2, &"abissarca": 1, &"nacarim": 2},
	&"rocha": {&"craguil": 2, &"talhuno": 1, &"prismolito": 2},
	&"dunas": {&"sirocal": 2, &"dunamonte": 1, &"miralume": 2, &"aerisca": 2},
}

var _mundo: MundoTeralume
var _ms_carga := 0
var _contexto_antes: Entrada.Contexto


func before() -> void:
	_contexto_antes = Entrada.contexto
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Jogo.novo_jogo(42)
	var t0 := Time.get_ticks_msec()
	var cena := load(CENA) as PackedScene
	_mundo = cena.instantiate() as MundoTeralume
	add_child(_mundo)
	_ms_carga = Time.get_ticks_msec() - t0
	# Espera a malha de navegação entrar no mapa (a sincronização do servidor é feita nos quadros de física).
	var alvo: Vector3 = (_mundo.nos[&"dunas"] as Node3D).global_position
	for i in 240:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(_mundo.get_world_3d().navigation_map) == 0:
			continue
		var p := NavigationServer3D.map_get_closest_point(_mundo.get_world_3d().navigation_map, alvo)
		if p.distance_to(alvo) < 5.0:
			break


func after() -> void:
	_mundo.free()
	Entrada.definir_contexto(_contexto_antes)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _quadros_fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _mapa() -> RID:
	return _mundo.get_world_3d().navigation_map


func test_mundo_carrega_rapido_com_os_nos_e_as_chegadas() -> void:
	# Limite de carregamento de fluxo-de-cenas.md (3 s), medido aqui em headless.
	assert_int(_ms_carga).is_less(3000)
	assert_array(_mundo.nos.keys()).contains_exactly_in_any_order([&"central", &"mares", &"rocha", &"dunas"])
	for id: StringName in _mundo.nos:
		assert_object(_mundo.spawns.get_node_or_null(NodePath(String(id)))).is_not_null()
	assert_object(_mundo.spawns.get_node_or_null(^"Inicio")).is_not_null()
	var nav := _mundo.get_node(^"Navegacao") as NavigationRegion3D
	assert_int(nav.navigation_mesh.get_polygon_count()).is_greater(1000)


func test_desfiladeiro_do_norte_tem_a_passagem_para_as_cinzas() -> void:
	# Plano de regiões (E2): o setor Norte é serra; o desfiladeiro leva à cena própria das Cinzas.
	var p := _mundo.passagem_por_id(&"norte_cinzas")
	assert_object(p).is_not_null()
	assert_str(String(p.destino)).is_equal("cinzas")
	assert_str(String(p.chegada_no_destino)).is_equal("sul_bosque")
	# A serra dos lados do desfiladeiro é alta demais para pular (o chão do desfiladeiro fica baixo).
	var fundo := _mundo.altura_chao(p.global_position.x, p.global_position.z)
	assert_float(_mundo.altura_chao(p.global_position.x + 18.0, p.global_position.z) - fundo).is_greater(10.0)
	assert_float(_mundo.altura_chao(p.global_position.x - 18.0, p.global_position.z) - fundo).is_greater(10.0)


func test_especies_nas_regioes_e_quantidades_do_documento() -> void:
	var contagem := {}
	var ancias := 0
	for c: Criatura in _mundo.lista_criaturas():
		# As anciãs dos segredos ficam fora das quantidades do documento (contadas à parte).
		if c.ancia:
			ancias += 1
			continue
		var regiao: StringName = MapaTeralume.regiao_em(c.origem.x, c.origem.z)["id"]
		var chave := "%s:%s" % [regiao, c.especie.id]
		contagem[chave] = int(contagem.get(chave, 0)) + 1
	var esperado := {}
	var especies := {}
	for regiao: StringName in QUANTIDADES:
		for especie: StringName in QUANTIDADES[regiao]:
			esperado["%s:%s" % [regiao, especie]] = QUANTIDADES[regiao][especie]
			especies[especie] = true
	assert_dict(contagem).is_equal(esperado)
	# Cindravil, Braseonte, Pirocanto e Cinzalar (e o Braseonte ancião) vivem na cena própria das Cinzas (E2).
	assert_int(especies.size()).is_equal(11)
	assert_int(ancias).is_equal(1)


func test_cada_criatura_nasce_sobre_a_malha_de_navegacao() -> void:
	var aj := Dados.ajustes(&"criatura") as AjustesCriatura
	for c: Criatura in _mundo.lista_criaturas():
		var pe := c.origem - (Vector3.UP * aj.altura_voo if c.especie.voa else Vector3.ZERO)
		var perto := NavigationServer3D.map_get_closest_point(_mapa(), pe)
		assert_float(Vector2(perto.x - pe.x, perto.z - pe.z).length()).override_failure_message(
				"%s fora da malha de navegação (%.1f m)" % [c.name, Vector2(perto.x - pe.x, perto.z - pe.z).length()]) \
				.is_less(0.9)
		assert_float(absf(perto.y - pe.y)).is_less(1.0)


func test_ha_caminho_da_clareira_a_cada_no() -> void:
	var inicio := (_mundo.spawns.get_node(^"Inicio") as Marker3D).global_position
	for id: StringName in _mundo.nos:
		if id == &"central":
			continue
		var alvo := (_mundo.spawns.get_node(NodePath(String(id))) as Marker3D).global_position
		var caminho := NavigationServer3D.map_get_path(_mapa(), inicio, alvo, true, 1)
		assert_int(caminho.size()).is_greater(1)
		assert_float(caminho[caminho.size() - 1].distance_to(alvo)).override_failure_message(
				"sem caminho até o Nó %s" % id).is_less(1.5)
		var comprimento := 0.0
		for k: int in range(1, caminho.size()):
			comprimento += caminho[k].distance_to(caminho[k - 1])
		# Linha razoável: no máximo 40% mais longo que a reta.
		assert_float(comprimento).is_less(inicio.distance_to(alvo) * 1.4)


func test_so_criaturas_ate_60_m_do_jogador_decidem() -> void:
	_mundo.posicionar_explorador(&"central")
	_mundo.agendador.atualizar_conjunto()
	var antes := {}
	for c: Criatura in _mundo.lista_criaturas():
		antes[c] = c.cerebro.tempo_total
	for i in 30:
		_mundo.agendador.avancar(0.1)
	var p := _mundo.explorador.global_position
	var ativas := 0
	for c: Criatura in _mundo.lista_criaturas():
		var d := Vector2(c.global_position.x - p.x, c.global_position.z - p.z).length()
		var pensou: bool = c.cerebro.tempo_total > float(antes[c])
		if d > 60.0 + _mundo.agendador.histerese:
			assert_bool(pensou).override_failure_message("%s a %.0f m decidiu" % [c.name, d]).is_false()
			assert_bool(c.is_physics_processing()).is_false()
		if pensou:
			ativas += 1
	assert_int(ativas).is_greater_equal(2)
	assert_int(ativas).is_less_equal(_mundo.agendador.max_ativas)


func test_scan_do_velamar_registra_a_carta_e_os_dois_poderes() -> void:
	Jogo.novo_jogo(42)
	var c := _mundo.get_node(^"Criaturas/Bosque_Velamar") as Criatura
	_mundo.agendador.set_process(false)
	c.parar()
	c.set_physics_process(false)
	_mundo.scan.usar_entrada = false
	_mundo.posicionar_explorador(&"central")
	_mundo.camera.pitch = -0.08
	_mundo.camera.rotation = Vector3(_mundo.camera.pitch, _mundo.camera.yaw, 0.0)
	await get_tree().process_frame
	var r := _mundo.camera.raio_visor()
	var ponto: Vector3 = (r["origem"] as Vector3) + (r["direcao"] as Vector3) * 12.0
	c.global_position = ponto - Vector3.UP * (Dados.ajustes(&"scan") as AjustesScan).altura_mira
	for i in 90:
		_mundo.scan.passo(PASSO, true, true)
	assert_object(_mundo.scan.marcada).is_same(c)
	for poder: PoderDados in c.especie.poderes_assinatura:
		c.poder_anunciado.emit(poder, c)
	_mundo.scan.concluir_pendente()
	assert_int(Jogo.estado.colecao.scans.size()).is_equal(1)
	assert_str(String(Jogo.estado.colecao.scans[0].especie_id)).is_equal("velamar")
	assert_int(c.especie.poderes_assinatura.size()).is_equal(2)
	for poder: PoderDados in c.especie.poderes_assinatura:
		assert_bool(Jogo.estado.colecao.poderes_registrados.has(StringName(poder.id))).is_true()
	c.global_position = c.origem
	_mundo.agendador.set_process(true)
	c.set_physics_process(true)


func test_grade_salva_bate_com_a_funcao_de_altura() -> void:
	var g := _mundo.terreno.grade
	var meio := g.lado * 0.5
	for k: int in 40:
		var i := (k * 37) % g.n
		var j := (k * 61 + 11) % g.n
		# Grade desatualizada: rode ferramentas/mundo_gerar_terreno.tscn.
		assert_float(g.amostra(i, j)).is_equal_approx(MapaTeralume.altura(-meio + i * g.passo, -meio + j * g.passo), 0.001)


func test_hud_mostra_a_regiao_ao_entrar_e_a_bussola_com_os_nos() -> void:
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	var no: NoTeralume = _mundo.nos[&"dunas"]
	_mundo.explorador.teleportar(no.transformacao_chegada())
	await _quadros_fisica(3)
	assert_str(String(_mundo.regiao_atual)).is_equal("dunas")
	assert_str(_mundo.hud_exploracao.texto_regiao()).is_equal("Mar de Dunas")
	assert_bool(_mundo.hud_exploracao.tem_bussola()).is_true()
	var rotulos: Array[String] = []
	for it: Dictionary in _mundo.hud_exploracao.itens_bussola():
		rotulos.append(String(it["rotulo"]))
	assert_array(rotulos).contains(["N"])
	# Perto do Nó: aviso e Interagir grava o Nó como o último usado.
	_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, no.global_position + no.global_basis.z * 1.2))
	await _quadros_fisica(3)
	assert_object(_mundo.no_perto).is_same(no)
	assert_str(_mundo.texto_aviso()).contains("Voltar ao Salão")
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	await _quadros_fisica(2)
	_mundo.posicionar_explorador(&"central")


func test_toda_especie_alcanca_o_auge_na_propria_regiao() -> void:
	for c: Criatura in _mundo.lista_criaturas():
		var b := Dados.regiao(c.regiao_clima)
		assert_object(b).is_not_null()
		var alcanca := false
		for p: StringName in c.especie.periodos_favoritos:
			for k: StringName in c.especie.climas_favoritos:
				if int(b.pesos_do_periodo(p).get(k, 0)) > 0:
					alcanca = true
		assert_bool(alcanca).override_failure_message("%s (%s) nunca chega ao auge em %s" % [c.name,
				c.especie.nome, b.nome]).is_true()


func test_virada_poe_a_criatura_no_auge_no_proprio_sinal_e_a_carta_sai_no_auge() -> void:
	Jogo.novo_jogo(42)
	var relogio: RelogioMundo = Jogo.relogio
	var bosque_antes: BiomaDados = relogio.regioes[&"bosque"]
	var so_chuva := BiomaDados.new()
	so_chuva.pesos_clima = {&"amanhecer": {&"chuva": 100}, &"dia": {&"chuva": 100}, &"entardecer": {&"chuva": 100},
		&"noite": {&"chuva": 100}}
	relogio.regioes[&"bosque"] = so_chuva
	Jogo.estado.periodo = &"entardecer"
	var c := _mundo.get_node(^"Criaturas/Bosque_Velamar") as Criatura
	c.recalcular_estado()
	assert_str(String(c.estado_atual)).is_not_equal("auge")
	# A virada para a noite com chuva: a criatura recalcula no próprio sinal, sem esperar quadro nem tick.
	relogio.descansar()
	assert_str(String(relogio.periodo())).is_equal("noite")
	assert_str(String(c.estado_atual)).is_equal("auge")
	assert_bool(c.cerebro.auge).is_true()
	assert_object(c.get_node_or_null(^"AuraAuge")).is_not_null()
	# O scan concluído agora grava o auge e os traços do mesmo instante.
	_mundo.agendador.set_process(false)
	c.parar()
	c.set_physics_process(false)
	_mundo.scan.usar_entrada = false
	_mundo.posicionar_explorador(&"central")
	_mundo.camera.pitch = -0.08
	_mundo.camera.rotation = Vector3(_mundo.camera.pitch, _mundo.camera.yaw, 0.0)
	await get_tree().process_frame
	var r := _mundo.camera.raio_visor()
	c.global_position = (r["origem"] as Vector3) + (r["direcao"] as Vector3) * 12.0 \
			- Vector3.UP * (Dados.ajustes(&"scan") as AjustesScan).altura_mira
	for i in 90:
		_mundo.scan.passo(PASSO, true, true)
	for poder: PoderDados in c.especie.poderes_assinatura:
		c.poder_anunciado.emit(poder, c)
	_mundo.scan.concluir_pendente()
	var carta: ScanDados = Jogo.estado.colecao.scans[Jogo.estado.colecao.scans.size() - 1]
	assert_str(String(carta.estado)).is_equal("auge")
	assert_array(carta.tracos).contains([&"noite", &"chuva", &"bosque"])
	relogio.regioes[&"bosque"] = bosque_antes
	Jogo.novo_jogo(42)
	c.recalcular_estado()
	c.global_position = c.origem
	_mundo.agendador.set_process(true)
	c.set_physics_process(true)


func test_escolha_do_no_mostra_tres_opcoes_e_descansar_vira_o_periodo() -> void:
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	var no: NoTeralume = _mundo.nos[&"central"]
	_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, no.global_position + no.global_basis.z * 1.2))
	await _quadros_fisica(3)
	assert_object(_mundo.no_perto).is_same(no)
	var periodo_antes: StringName = Jogo.relogio.periodo()
	var escolha := _mundo.abrir_escolha_no()
	assert_object(escolha).is_not_null()
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.INTERFACE)
	assert_int(escolha.opcoes().size()).is_equal(3)
	assert_str(escolha.opcoes()[0]).is_equal("Voltar ao Salão")
	assert_str(escolha.texto_previsao()).contains("Próximo período")
	escolha.escolher(EscolhaNo.DESCANSAR)
	for i in 120:
		await get_tree().process_frame
		if Jogo.relogio.periodo() != periodo_antes:
			break
	assert_str(String(Jogo.relogio.periodo())).is_equal(String(RegrasTempo.proximo_periodo(periodo_antes)))
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)
	assert_object(_mundo.escolha_aberta()).is_null()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_mundo.posicionar_explorador(&"central")


func test_ganchos_do_som_superficie_grupos_e_sinal_de_regiao() -> void:
	assert_bool(_mundo.is_in_group(&"mundo_superficie")).is_true()
	assert_int(get_tree().get_nodes_in_group(&"no_portal").size()).is_equal(4)
	assert_str(String(_mundo.superficie_em(Vector3(0, 0, 0)))).is_equal("grama")
	assert_str(String(_mundo.superficie_em(Vector3(0, 0, -110)))).is_equal("pedra")
	assert_str(String(_mundo.superficie_em(Vector3(110, 0, 0)))).is_equal("areia")
	assert_str(String(_mundo.superficie_em(Vector3(-8, 0, 92)))).is_equal("areia")
	assert_str(String(_mundo.superficie_em(Vector3(MapaTeralume.LAGO.x, 0, MapaTeralume.LAGO.y)))).is_equal("agua")
	assert_str(String(_mundo.superficie_em(Vector3(0, 0, 132)))).is_equal("agua")
	var recebidos: Array = []
	var ouvir := func(b: BiomaDados) -> void: recebidos.append(b.id)
	_mundo.regiao_mudou.connect(ouvir)
	_mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, (_mundo.spawns.get_node(^"rocha") as Marker3D).global_position))
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	await _quadros_fisica(3)
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	_mundo.regiao_mudou.disconnect(ouvir)
	assert_array(recebidos).contains([&"rocha"])
	_mundo.posicionar_explorador(&"central")
	await _quadros_fisica(2)


## Playtest 2026-12-12: as pedras grandes do deserto (e das outras regiões sem colisão antes) barram o Explorador.
func test_pedras_grandes_das_dunas_tem_colisao() -> void:
	var enfeites := _mundo.get_node(^"Cenario/Enfeites") as CenarioTeralume
	var dunas := MapaTeralume.indice(&"dunas")
	var achadas := 0
	for no: Node in enfeites.find_children("*", "CollisionShape3D", true, false):
		var cs := no as CollisionShape3D
		var cil := cs.shape as CylinderShape3D
		if cil == null:
			continue
		var p := cs.global_position
		# Raio de pedra grande (0,9 × escala 0,75–1,3) e altura de pedra (não de coluna nem de cristal).
		if cil.radius < 0.67 or cil.radius > 1.18 or cil.height > 1.8:
			continue
		if MapaTeralume.pesos(p.x, p.z)[dunas] >= 0.6:
			achadas += 1
	assert_int(achadas).is_greater(3)
