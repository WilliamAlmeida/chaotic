extends GdUnitTestSuite
## Poderes-assinatura na luta (combate-na-rede.md regra 11; poderes-assinatura.md recarga_poder; ADR-0009)
## e os ajustes do playtest do Marco A: esquiva, avisos do Novato e as formas novas dos golpes.

const CENA_LUTADOR := "res://cenas/lutador.tscn"

var _raiz: Node3D
var _a: Lutador
var _b: Lutador
var _aj: AjustesCombate
var _aj_poderes: AjustesPoderes


func before_test() -> void:
	_aj = (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
	_aj_poderes = Dados.ajustes(&"poderes") as AjustesPoderes
	_raiz = Node3D.new()
	add_child(_raiz)
	# Chão: sem ele os lutadores caem durante os ticks do teste.
	var chao := StaticBody3D.new()
	chao.collision_layer = Camadas.TERRENO
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(60, 1, 60)
	forma.shape = caixa
	chao.add_child(forma)
	chao.position = Vector3(0, -0.5, 0)
	_raiz.add_child(chao)
	_a = _lutador(&"fumarel", Vector3(0, 0, 4))
	_b = _lutador(&"cindravil", Vector3(0, 0, -4))
	_a.alvo = _b
	_b.alvo = _a
	_a.controles_ativos = true
	_b.controles_ativos = true


func after_test() -> void:
	if is_instance_valid(_raiz):
		_raiz.free()


func _lutador(especie: StringName, pos: Vector3) -> Lutador:
	var cfg := ConfigLutador.new()
	cfg.monstro = Dados.monstro(especie)
	cfg.scan = ConfigLutador.scan_da_especie(cfg.monstro)
	var l := (load(CENA_LUTADOR) as PackedScene).instantiate() as Lutador
	# Sem gerador de combate: nenhum crítico (dano previsível).
	l.configurar(cfg, _aj, null, Sorteio.gerador(1, &"mao_teste"))
	_raiz.add_child(l)
	l.global_position = pos
	return l


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func test_assinaturas_vem_da_especie_e_comecam_prontas() -> void:
	var especie := Dados.monstro(&"fumarel")
	assert_int(_a.assinaturas.size()).is_equal(2)
	assert_object(_a.assinaturas[0]).is_same(especie.poderes_assinatura[0])
	assert_object(_a.assinaturas[1]).is_same(especie.poderes_assinatura[1])
	assert_bool(_a.assinatura_pronta(0)).is_true()
	assert_bool(_a.assinatura_pronta(1)).is_true()
	assert_float(_a.progresso_assinatura(0)).is_equal(1.0)


func test_usar_assinatura_executa_o_golpe_e_entra_na_recarga_de_regras_poder() -> void:
	var usados: Array = []
	_a.poder_usado.connect(func(p: PoderDados, assinatura: bool) -> void: usados.append([p, assinatura]))
	assert_bool(_a.usar_assinatura(0)).is_true()
	var garra := _a.assinaturas[0]
	assert_array(usados).is_equal([[garra, true]])
	assert_str(_a.acao_atual()).is_equal(garra.arquetipo)
	var esperada := RegrasPoder.recarga(garra, 0, _a.atributo("mente"), false, _aj_poderes)
	assert_float(_a.recarga_assinatura[0]).is_equal_approx(esperada, 0.001)
	assert_bool(_a.assinatura_pronta(0)).is_false()
	assert_float(_a.progresso_assinatura(0)).is_equal_approx(0.0, 0.001)
	# No meio do golpe (e depois, recarregando) não usa de novo.
	assert_bool(_a.usar_assinatura(0)).is_false()


func test_segunda_assinatura_recarrega_mais_devagar() -> void:
	assert_bool(_a.usar_assinatura(1)).is_true()
	var bote := _a.assinaturas[1]
	var esperada := RegrasPoder.recarga(bote, 1, _a.atributo("mente"), false, _aj_poderes)
	assert_float(_a.recarga_assinatura[1]).is_equal_approx(esperada, 0.001)
	assert_float(esperada).is_equal_approx(bote.recarga_base * _aj_poderes.mult_slot_segunda
		* maxf(_aj_poderes.fator_mente_min, 1.0 - _a.atributo("mente") * _aj_poderes.fator_mente_por_ponto), 0.001)


func test_assinatura_recusada_sem_poder_sem_alvo_ou_sem_controle() -> void:
	assert_bool(_a.usar_assinatura(2)).is_false()
	assert_bool(_a.usar_assinatura(-1)).is_false()
	# O Cindravil ainda não tem assinaturas no catálogo: nada a usar.
	if _b.assinaturas.is_empty():
		assert_bool(_b.usar_assinatura(0)).is_false()
	_a.controles_ativos = false
	assert_bool(_a.usar_assinatura(0)).is_false()
	_a.controles_ativos = true
	_a.alvo = null
	assert_bool(_a.usar_assinatura(0)).is_false()
	assert_bool(_a.assinatura_pronta(0)).is_true()


func test_recarga_anda_no_tick_e_o_round_novo_deixa_pronta() -> void:
	assert_bool(_a.usar_assinatura(0)).is_true()
	var antes := _a.recarga_assinatura[0]
	await _ticks(6)
	assert_float(_a.recarga_assinatura[0]).is_less(antes)
	assert_bool(_a.assinatura_pronta(0)).is_false()
	_a.preparar_round(Transform3D(Basis.IDENTITY, Vector3(0, 0, 4)))
	assert_bool(_a.assinatura_pronta(0)).is_true()
	assert_bool(_a.assinatura_pronta(1)).is_true()


func test_aviso_do_golpe_dobra_com_o_multiplicador_do_npc() -> void:
	var garra := Dados.poder(&"garra_cinzenta")
	var gota := Dados.poder(&"gota_ressonante")
	var bote := Dados.poder(&"bote_na_fumaca")
	var base_garra := _a.tempo_preparo(garra)
	var base_gota := _a.tempo_preparo(gota)
	var base_bote := _a.tempo_preparo(bote)
	assert_float(base_garra).is_equal_approx(_aj.preparo_investida, 0.0001)
	assert_float(base_gota).is_equal_approx(gota.preparo, 0.0001)
	_a.mult_preparo = 2.0
	assert_float(_a.tempo_preparo(garra)).is_equal_approx(base_garra * 2.0, 0.0001)
	assert_float(_a.tempo_preparo(gota)).is_equal_approx(base_gota * 2.0, 0.0001)
	# No salto o aviso conta o voo: o total (preparo + voo) é que dobra.
	assert_float(_a.tempo_preparo(bote) + _aj.duracao_salto).is_equal_approx((base_bote + _aj.duracao_salto) * 2.0, 0.0001)


func test_bote_na_fumaca_atordoa_e_talho_empurra_mais_que_a_agulha() -> void:
	var bote := Dados.poder(&"bote_na_fumaca")
	Combate.aplicar_ataque(bote, _a, _b, null)
	assert_bool(_b.atordoado()).is_true()
	assert_float(_b.energia).is_less(_b.energia_max)
	# Empurrão: o Talho (empurrao 4) soma ao impulso base; a Agulha só tem o base.
	var talho := Dados.poder(&"seixo_retorno")
	var agulha := Dados.poder(&"cinza_agulha")
	assert_float(talho.empurrao).is_greater(agulha.empurrao)
	assert_float(_aj.empurrao_base + talho.empurrao * _aj.escala_empurrao).is_greater(_aj.empurrao_base)


func test_golpe_durante_a_esquiva_nao_fere_e_avisa_o_desvio() -> void:
	var desvios := [0]
	var atingidos := [0]
	_b.desviou.connect(func(_l: Lutador) -> void: desvios[0] += 1)
	_b.atingido.connect(func(_l: Lutador, _d: float, _c: bool) -> void: atingidos[0] += 1)
	_b.esquivar(Vector3.RIGHT)
	assert_float(_b.invulneravel_t).is_equal_approx(_aj.esquiva_invulneravel, 0.0001)
	Combate.aplicar_ataque(Dados.poder(&"garra_cinzenta"), _a, _b, null)
	assert_float(_b.energia).is_equal(_b.energia_max)
	assert_array([desvios[0], atingidos[0]]).is_equal([1, 0])
	# Passada a invulnerabilidade, o mesmo golpe fere e emite `atingido`.
	_b.invulneravel_t = 0.0
	Combate.aplicar_ataque(Dados.poder(&"garra_cinzenta"), _a, _b, null)
	assert_float(_b.energia).is_less(_b.energia_max)
	assert_array([desvios[0], atingidos[0]]).is_equal([1, 1])


func test_area_lancada_cai_no_ponto_do_aviso_depois_do_preparo() -> void:
	var gota := Dados.poder(&"gota_ressonante")
	assert_bool(gota.area_lancada()).is_true()
	# Dá a carta direto ao estado de ação pelo caminho público: a mão recebe só a Gota.
	_a.deck = [gota]
	_a.iniciar_round(0.0)
	assert_bool(_a.usar_carta(0)).is_true()
	assert_float(_b.energia).is_equal(_b.energia_max)
	await _ticks(int(gota.preparo * 60.0) + 4)
	# O alvo ficou parado dentro do raio: a Gota acerta só depois do aviso.
	assert_float(_b.energia).is_less(_b.energia_max)


func test_area_lancada_erra_quem_sai_do_circulo() -> void:
	var gota := Dados.poder(&"gota_ressonante")
	_a.deck = [gota]
	_a.iniciar_round(0.0)
	assert_bool(_a.usar_carta(0)).is_true()
	_b.global_position += Vector3(gota.raio() + 3.0, 0, 0)
	await _ticks(int(gota.preparo * 60.0) + 4)
	assert_float(_b.energia).is_equal(_b.energia_max)


func test_invulnerabilidade_da_esquiva_vem_dos_ajustes() -> void:
	assert_float(_aj.esquiva_invulneravel).is_equal(0.5)
	assert_float(_aj.buffer_entrada).is_equal(0.25)
	assert_float(_a.passivas.invulnerabilidade_esquiva()).is_equal(_aj.esquiva_invulneravel)


func test_esquiva_no_botao_direito_e_ctrl_sem_shift() -> void:
	var tem_direito := false
	var tem_ctrl := false
	var tem_b := false
	for ev: InputEvent in InputMap.action_get_events(&"rede_esquivar"):
		var mouse := ev as InputEventMouseButton
		var tecla := ev as InputEventKey
		var botao := ev as InputEventJoypadButton
		if mouse != null and mouse.button_index == MOUSE_BUTTON_RIGHT:
			tem_direito = true
		if tecla != null:
			assert_int(tecla.physical_keycode).is_not_equal(KEY_SHIFT)
			if tecla.physical_keycode == KEY_CTRL:
				tem_ctrl = true
		if botao != null and botao.button_index == JOY_BUTTON_B:
			tem_b = true
	assert_array([tem_direito, tem_ctrl, tem_b]).is_equal([true, true, true])


func test_novato_vencivel_em_dados() -> void:
	var npc := Dados.npc(&"novato")
	assert_int(npc.monstro.agilidade).is_equal(58)
	assert_int(npc.monstro.energia).is_equal(230)
	assert_float(npc.taxa_erro).is_equal(0.4)
	assert_float(npc.pensar_min).is_equal(1.3)
	assert_float(npc.pensar_max).is_equal(2.2)
	assert_float(npc.mult_preparo).is_equal(2.0)
	assert_float(npc.mult_esquiva).is_equal(0.3)
	assert_bool(npc.deck.has(Dados.poder(&"cinza_agulha"))).is_false()
	var ia: ControleIA = auto_free(ControleIA.new())
	ia.configurar_npc(npc)
	assert_float(ia.mult_esquiva).is_equal(0.3)


func test_dados_dos_poderes_refeitos() -> void:
	var agulha := Dados.poder(&"cinza_agulha")
	var gota := Dados.poder(&"gota_ressonante")
	var talho := Dados.poder(&"seixo_retorno")
	var garra := Dados.poder(&"garra_cinzenta")
	var bote := Dados.poder(&"bote_na_fumaca")
	assert_array([agulha.dano_base, gota.dano_base, talho.dano_base, garra.dano_base, bote.dano_base]) \
		.is_equal([5.0, 8.0, 7.0, 12.0, 13.0])
	assert_str(talho.nome).is_equal("Talho de Seixo")
	assert_array([garra.arquetipo, bote.arquetipo]).is_equal(["investida", "salto"])
	assert_array([garra.recarga_base, bote.recarga_base, bote.atordoamento]).is_equal([6.0, 9.0, 0.8])
	# Investida longa: vai mais longe que a investida padrão.
	assert_float(garra.velocidade_investida() * garra.duracao_investida(Lutador.DURACAO_INVESTIDA)) \
		.is_greater(talho.velocidade_investida() * talho.duracao_investida(Lutador.DURACAO_INVESTIDA))
	# O kit da Rede continua com custo 0 (desvio registrado).
	for p: PoderDados in [agulha, gota, talho]:
		assert_int(p.custo).is_equal(0)


func test_campos_novos_dos_poderes_dentro_da_faixa() -> void:
	for p: PoderDados in Dados.catalogo.poderes:
		var onde := "poder " + p.id
		assert_float(p.teleguiado).override_failure_message(onde + ": teleguiado").is_between(0.0, 360.0)
		assert_float(p.raio_teleguiado).override_failure_message(onde + ": raio_teleguiado").is_between(0.0, 30.0)
		assert_float(p.alcance).override_failure_message(onde + ": alcance").is_between(0.0, 20.0)
		assert_float(p.preparo).override_failure_message(onde + ": preparo").is_between(0.0, 2.0)
		assert_float(p.empurrao).override_failure_message(onde + ": empurrao").is_between(0.0, 10.0)
		assert_float(p.atordoamento).override_failure_message(onde + ": atordoamento").is_between(0.0, 3.0)


func test_projeteis_das_cartas_da_rede_corrigem_a_trajetoria() -> void:
	# Os projéteis que já existiam no playtest do Marco A: teleguiado fraco (o kit, mais forte).
	for id: StringName in [&"agulha_siroco", &"centelha_lance", &"estilhaco_basaltico", &"jato_laminar",
			&"lanca_vidro", &"cinza_agulha"]:
		var p := Dados.poder(id)
		assert_str(p.arquetipo).is_equal("projetil")
		assert_float(p.teleguiado).override_failure_message("%s sem teleguiado" % id).is_greater(0.0)
	assert_float(Dados.poder(&"cinza_agulha").teleguiado).is_greater(Dados.poder(&"centelha_lance").teleguiado)


func test_limitar_assinaturas_corta_as_listas_juntas() -> void:
	var l: Lutador = auto_free(Lutador.new())
	l.assinaturas.assign([PoderDados.new(), PoderDados.new()])
	l.recarga_assinatura.assign([0.0, 3.0])
	l.recarga_assinatura_total.assign([1.0, 9.0])
	l.limitar_assinaturas(1)
	assert_int(l.assinaturas.size()).is_equal(1)
	assert_int(l.recarga_assinatura.size()).is_equal(1)
	assert_int(l.recarga_assinatura_total.size()).is_equal(1)
	assert_bool(l.assinatura_pronta(0)).is_true()
	assert_bool(l.assinatura_pronta(1)).is_false()
	l.limitar_assinaturas(0)
	assert_int(l.assinaturas.size()).is_equal(0)


func test_novato_nao_usa_assinaturas() -> void:
	assert_int(Dados.npc(&"novato").assinaturas_max).is_equal(0)
