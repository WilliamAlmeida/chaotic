extends GdUnitTestSuite
## Armadilhas da arena (CogumeloMola, Geiser, PilarInstavel, Redemoinho, JatoAgua, TorreChoque): o
## que aciona, quem é pego, tempos e volta ao começo do round.

const TICK := 1.0 / 60.0

var _raiz: Node3D
var _arena: Arena
var _aj: AjustesCombate


func before_test() -> void:
	_aj = AjustesCombate.new()
	_raiz = Node3D.new()
	add_child(_raiz)
	var chao := StaticBody3D.new()
	chao.collision_layer = Camadas.TERRENO
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(60, 1, 60)
	forma.shape = caixa
	chao.add_child(forma)
	chao.position = Vector3(0, -0.5, 0)
	_raiz.add_child(chao)


func after_test() -> void:
	_raiz.free()


func _montar(forma: String, raio: float) -> Armadilha:
	_arena = Arena.new()
	for nome: String in ["Obstaculos", "Perigos"]:
		var grupo := Node3D.new()
		grupo.name = nome
		_arena.add_child(grupo)
	_arena.arrumar({"obstaculos": [], "perigos": [], "armadilhas": [{"forma": forma, "raio": raio, "posicao": Vector2.ZERO}]})
	_arena.ajustes_armadilhas = _aj
	_raiz.add_child(_arena)
	return _arena.armadilhas()[0]


func _lutador(especie: StringName, pos: Vector3) -> Lutador:
	var cfg := ConfigLutador.new()
	cfg.monstro = Dados.monstro(especie)
	var l := (load("res://cenas/lutador.tscn") as PackedScene).instantiate() as Lutador
	l.configurar(cfg, _aj, null, Sorteio.gerador(1, &"mao_teste"))
	l.arena = _arena
	_raiz.add_child(l)
	l.global_position = pos
	return l


## Anda `segundos` de luta, com a física de verdade; devolve a maior altura do lutador.
func _andar(segundos: float, l: Lutador) -> float:
	var maior := 0.0
	for _i: int in roundi(segundos / TICK):
		_arena.processar_armadilhas(TICK, [l])
		await get_tree().physics_frame
		maior = maxf(maior, l.global_position.y)
	return maior


func test_cogumelo_joga_para_o_alto_e_murcha() -> void:
	var a := _montar("cogumelo_mola", 1.3)
	var l := _lutador(&"fumarel", Vector3(0.5, 0.05, 0))
	var maior: float = await _andar(1.0, l)
	assert_float(maior).is_greater(4.0)
	assert_int(a.estado).is_equal(Armadilha.Fase.RECARGA)
	# Mais 2 s: já desinchou a recarga (2,5 s) e pode pular de novo.
	await _andar(2.0, l)
	assert_float(a.restante).is_less_equal(_aj.cogumelo_recarga)


func test_cogumelo_ignora_quem_esta_fora_e_quem_voa() -> void:
	var a := _montar("cogumelo_mola", 1.3)
	var longe := _lutador(&"fumarel", Vector3(3, 0.05, 0))
	await _andar(0.3, longe)
	assert_int(a.estado).is_equal(Armadilha.Fase.PRONTA)
	var voador: MonstroDados = null
	for m: MonstroDados in Dados.catalogo.monstros:
		if m.voa:
			voador = m
	assert_object(voador).is_not_null()
	var v := _lutador(StringName(voador.id), Vector3(0, 1.6, 0))
	await _andar(0.3, v)
	assert_int(a.estado).is_equal(Armadilha.Fase.PRONTA)


func test_geiser_so_dispara_com_golpe_perto_da_boca() -> void:
	var a := _montar("geiser", 2.5)
	_arena.golpe_passou(Vector3(4, 1, 0), 0.3)
	assert_int(a.estado).is_equal(Armadilha.Fase.PRONTA)
	_arena.golpe_passou(Vector3(1.0, 1, 0), 0.3)
	assert_int(a.estado).is_equal(Armadilha.Fase.AVISO)
	a.reiniciar()
	_arena.danificar_area(Vector3(3.0, 0, 0), 2.0, 10.0)
	assert_int(a.estado).is_equal(Armadilha.Fase.AVISO)


func test_geiser_avisa_arremessa_uma_vez_e_recarrega() -> void:
	var a := _montar("geiser", 2.5)
	var l := _lutador(&"fumarel", Vector3(1.5, 0.05, 0))
	await _andar(0.1, l)
	_arena.golpe_passou(Vector3(0, 1, 0), 0.3)
	var no_aviso: float = await _andar(_aj.geiser_aviso * 0.9, l)
	assert_float(no_aviso).is_less(0.5)
	assert_bool(a.ameaca(l.global_position)).is_true()
	var maior: float = await _andar(0.75, l)
	assert_float(maior).is_greater(2.5)
	# Caiu ainda dentro do jato: não é pego de novo.
	await _andar(0.7, l)
	var depois: float = await _andar(0.3, l)
	assert_float(depois).is_less(1.0)
	await _andar(0.7, l)
	assert_int(a.estado).is_equal(Armadilha.Fase.RECARGA)
	# Recarregando: golpe não aciona.
	_arena.golpe_passou(Vector3(0, 1, 0), 0.3)
	assert_int(a.estado).is_equal(Armadilha.Fase.RECARGA)


func test_esquiva_protege_do_geiser() -> void:
	var a := _montar("geiser", 2.5)
	var l := _lutador(&"fumarel", Vector3(1.5, 0.05, 0))
	a.golpe(Vector3.ZERO, 0.3, _aj)
	for _i: int in 40:
		l.invulneravel_t = 1.0
		_arena.processar_armadilhas(TICK, [l])
	assert_int(a.estado).is_equal(Armadilha.Fase.ATIVA)
	assert_bool(l.atordoado()).is_false()


func test_pilar_aguenta_ate_a_resistencia_e_cai_para_longe_do_golpe() -> void:
	var a := _montar("pilar_instavel", 2.6) as PilarInstavel
	assert_int(_arena.obstaculos().size()).is_equal(1)
	_arena.danificar_area(Vector3(-2, 0, 0), 2.0, _aj.pilar_resistencia * 0.6)
	_arena.processar_armadilhas(TICK, [])
	assert_int(a.estado).is_equal(Armadilha.Fase.PRONTA)
	# O golpe que derruba vem do lado -X: cai para +X.
	_arena.danificar_area(Vector3(-2, 0, 0), 2.0, _aj.pilar_resistencia * 0.6)
	_arena.processar_armadilhas(TICK, [])
	assert_int(a.estado).is_equal(Armadilha.Fase.AVISO)
	assert_vector(a.direcao).is_equal_approx(Vector3.RIGHT, Vector3.ONE * 0.01)
	assert_bool(a.ameaca(Vector3(4, 0, 0))).is_true()
	assert_bool(a.ameaca(Vector3(-4, 0, 0))).is_false()
	assert_bool(a.ameaca(Vector3(4, 0, 2))).is_false()
	assert_float(absf(a.fuga(Vector3(4, 0, 0.3)).z)).is_equal_approx(1.0, 0.01)


func test_pilar_fere_so_quem_esta_na_faixa_e_vira_toco() -> void:
	var a := _montar("pilar_instavel", 2.6) as PilarInstavel
	var embaixo := _lutador(&"craguil", Vector3(4, 0.05, 0))
	var atras := _lutador(&"craguil", Vector3(-4, 0.05, 0))
	var antes := embaixo.energia
	var antes_atras := atras.energia
	_arena.danificar_area(Vector3(-2, 0, 0), 2.0, 99.0)
	for _i: int in roundi((_aj.pilar_aviso + _aj.pilar_queda) / TICK) + 4:
		_arena.processar_armadilhas(TICK, [embaixo, atras])
	assert_int(a.estado).is_equal(Armadilha.Fase.RECARGA)
	assert_float(antes - embaixo.energia).is_equal_approx(_aj.pilar_dano, 0.01)
	assert_float(atras.energia).is_equal(antes_atras)
	# Sobrou só o toco, baixo.
	assert_int(_arena.obstaculos().size()).is_equal(1)
	assert_float(_arena.obstaculos()[0].altura).is_equal(PilarInstavel.ALTURA_TOCO)
	# Uso único no round; no seguinte volta de pé.
	_arena.reiniciar_armadilhas()
	assert_int(a.estado).is_equal(Armadilha.Fase.PRONTA)
	assert_int(_arena.obstaculos().size()).is_equal(1)
	assert_float(_arena.obstaculos()[0].altura).is_equal(PilarInstavel.ALTURA)


func test_round_novo_com_o_toco_ja_quebrado() -> void:
	var a := _montar("pilar_instavel", 2.6) as PilarInstavel
	_arena.danificar_area(Vector3(-2, 0, 0), 2.0, 99.0)
	for _i: int in roundi((_aj.pilar_aviso + _aj.pilar_queda) / TICK) + 4:
		_arena.processar_armadilhas(TICK, [])
	var toco := _arena.obstaculos()[0]
	_arena.danificar_area(Vector3(-1, 0, 0), 2.0, 999.0)
	toco.free()
	_arena.reiniciar_armadilhas()
	assert_int(a.estado).is_equal(Armadilha.Fase.PRONTA)
	assert_int(_arena.obstaculos().size()).is_equal(1)


func test_esquiva_protege_do_pilar() -> void:
	_montar("pilar_instavel", 2.6)
	var l := _lutador(&"craguil", Vector3(4, 0.05, 0))
	var antes := l.energia
	_arena.danificar_area(Vector3(-2, 0, 0), 2.0, 99.0)
	for _i: int in roundi((_aj.pilar_aviso + _aj.pilar_queda) / TICK) + 4:
		l.invulneravel_t = 1.0
		_arena.processar_armadilhas(TICK, [l])
	assert_float(l.energia).is_equal(antes)


func test_ia_ve_o_pilar_que_cairia_no_alvo() -> void:
	_montar("pilar_instavel", 2.6)
	assert_object(_arena.armadilha_no_tiro(Vector3(-6, 0, 0), Vector3(4, 0, 0))).is_not_null()
	# Longe demais para a queda alcançar, ou fora da linha.
	assert_object(_arena.armadilha_no_tiro(Vector3(-6, 0, 0), Vector3(9, 0, 0))).is_null()
	assert_object(_arena.armadilha_no_tiro(Vector3(-6, 0, 4), Vector3(4, 0, 4))).is_null()


func test_redemoinho_puxa_e_cospe_quem_chega_ao_miolo() -> void:
	var a := _montar("redemoinho", 2.4)
	var l := _lutador(&"craguil", Vector3(3.5, 0.05, 0))
	await _andar(0.1, l)
	assert_float(l.global_position.x).is_equal_approx(3.5, 0.1)
	_arena.golpe_passou(Vector3(1.0, 1, 0), 0.3)
	assert_int(a.estado).is_equal(Armadilha.Fase.AVISO)
	await _andar(_aj.redemoinho_aviso + 0.3, l)
	assert_float(l.global_position.x).is_less(3.2)
	# Chega ao miolo, é jogado para cima e sai do outro lado; o mesmo redemoinho não o pega de novo.
	var maior: float = await _andar(2.0, l)
	assert_float(maior).is_greater(1.0)
	assert_float(l.global_position.x).is_less(-1.0)
	var parado := l.global_position.x
	await _andar(0.4, l)
	assert_float(l.global_position.x).is_equal_approx(parado, 0.1)


func test_redemoinho_nao_alcanca_longe_nem_quem_esquiva() -> void:
	var a := _montar("redemoinho", 2.4)
	var longe := _lutador(&"craguil", Vector3(_aj.redemoinho_alcance + 1.0, 0.05, 0))
	a.golpe(Vector3.ZERO, 0.3, _aj)
	await _andar(1.5, longe)
	assert_int(a.estado).is_equal(Armadilha.Fase.ATIVA)
	assert_float(longe.global_position.x).is_equal_approx(_aj.redemoinho_alcance + 1.0, 0.1)
	longe.global_position = Vector3(3.0, 0.05, 0)
	for _i: int in 30:
		longe.invulneravel_t = 1.0
		await _andar(TICK, longe)
	assert_float(longe.global_position.x).is_equal_approx(3.0, 0.1)


func test_da_para_sair_do_redemoinho_andando_da_borda() -> void:
	# A criatura mais lenta, na borda do puxão, anda mais que ele puxa.
	var mais_lenta := INF
	for m: MonstroDados in Dados.catalogo.monstros:
		mais_lenta = minf(mais_lenta, maxf(_aj.velocidade_base, _aj.velocidade_base + m.atributo("agilidade") * _aj.velocidade_por_agilidade))
	assert_float(mais_lenta).is_greater(_aj.redemoinho_puxao_borda * 1.5)


func test_jato_sustenta_quem_pisa_e_depois_solta() -> void:
	var a := _montar("jato_agua", 1.5)
	var l := _lutador(&"craguil", Vector3(0.3, 0.05, 0))
	var antes := l.energia
	await _andar(0.2, l)
	assert_int(a.estado).is_equal(Armadilha.Fase.AVISO)
	await _andar(_aj.jato_aviso + 1.2, l)
	assert_int(a.estado).is_equal(Armadilha.Fase.ATIVA)
	assert_float(l.global_position.y).is_equal_approx(_aj.jato_altura, 0.3)
	assert_bool(l.no_alto()).is_true()
	assert_bool(l.atordoado()).is_false()
	await _andar(_aj.jato_duracao, l)
	assert_int(a.estado).is_equal(Armadilha.Fase.RECARGA)
	assert_float(l.global_position.y).is_less(0.5)
	assert_bool(l.no_alto()).is_false()
	assert_float(l.energia).is_equal(antes)


func test_quem_sai_do_jato_cai() -> void:
	_montar("jato_agua", 1.5)
	var l := _lutador(&"craguil", Vector3(0.3, 0.05, 0))
	await _andar(_aj.jato_aviso + 1.2, l)
	assert_bool(l.no_alto()).is_true()
	l.global_position.x = 3.0
	await _andar(1.0, l)
	assert_float(l.global_position.y).is_less(0.5)


func test_golpe_tambem_aciona_o_jato() -> void:
	var a := _montar("jato_agua", 1.5)
	_arena.golpe_passou(Vector3(1.0, 1, 0), 0.3)
	assert_int(a.estado).is_equal(Armadilha.Fase.AVISO)
	# Ajuda em vez de ferir: a IA não foge dele nem o usa contra o alvo.
	assert_bool(a.ameaca(Vector3.ZERO)).is_false()
	a.reiniciar()
	assert_object(_arena.armadilha_pronta_em(Vector3.ZERO)).is_null()


func _poca(pos: Vector3, raio: float) -> void:
	var p := Perigo.new()
	p.tipo = "agua"
	p.raio = raio
	_arena.adicionar_perigo(p, pos)


## Aciona a torre e passa o aviso e a descarga, sem física.
func _descarregar(lutadores: Array[Lutador]) -> void:
	_arena.golpe_passou(Vector3(-1.0, 1, 0), 0.3)
	for _i: int in roundi((_aj.torre_aviso + _aj.torre_duracao) / TICK) + 4:
		_arena.processar_armadilhas(TICK, lutadores)


func test_torre_da_um_choque_so_em_quem_esta_perto() -> void:
	var a := _montar("torre_choque", 2.5)
	var perto := _lutador(&"craguil", Vector3(3, 0.05, 0))
	var longe := _lutador(&"craguil", Vector3(-6, 0.05, 0))
	var antes := perto.energia
	var antes_longe := longe.energia
	_descarregar([perto, longe])
	assert_int(a.estado).is_equal(Armadilha.Fase.RECARGA)
	assert_float(antes - perto.energia).is_equal_approx(_aj.torre_dano, 0.01)
	assert_float(longe.energia).is_equal(antes_longe)
	# Continua de pé: é cobertura e não quebra.
	_arena.danificar_area(Vector3(0, 0, 0), 2.0, 999.0)
	assert_int(_arena.obstaculos().size()).is_equal(1)


func test_agua_conduz_o_choque_da_torre() -> void:
	_montar("torre_choque", 2.5)
	_poca(Vector3(5, 0, 0), 2.0)
	_poca(Vector3(-9, 0, 0), 2.0)
	var na_poca := _lutador(&"craguil", Vector3(6.5, 0.05, 0))
	var em_outra := _lutador(&"craguil", Vector3(-9, 0.05, 0))
	var pulando := _lutador(&"craguil", Vector3(6.0, 1.5, 1.0))
	var antes: Array[float] = [na_poca.energia, em_outra.energia, pulando.energia]
	_descarregar([na_poca, em_outra, pulando])
	assert_float(antes[0] - na_poca.energia).is_equal_approx(_aj.torre_dano, 0.01)
	assert_float(em_outra.energia).is_equal(antes[1])
	assert_float(pulando.energia).is_equal(antes[2])


func test_ia_atira_na_torre_quando_o_alvo_levaria_choque() -> void:
	_montar("torre_choque", 2.5)
	assert_object(_arena.armadilha_no_tiro(Vector3(-7, 0, 0), Vector3(3, 0, 0))).is_not_null()
	# De perto demais ela mesma levaria o choque; longe demais o alvo não leva.
	assert_object(_arena.armadilha_no_tiro(Vector3(-3, 0, 0), Vector3(3, 0, 0))).is_null()
	assert_object(_arena.armadilha_no_tiro(Vector3(-7, 0, 0), Vector3(7, 0, 0))).is_null()


func test_toda_arena_menos_as_neutras_tem_surpresa() -> void:
	for l: LocalDados in Dados.catalogo.locais:
		var tem := not PainelDetalhe.surpresas_do_local(l).is_empty()
		assert_bool(tem).override_failure_message(l.id).is_equal(not l.id in ["central_da_rede", "patio_primeiro_eco"])


func test_round_novo_deixa_tudo_pronto() -> void:
	var a := _montar("geiser", 2.5)
	a.golpe(Vector3.ZERO, 0.3, _aj)
	_arena.reiniciar_armadilhas()
	assert_int(a.estado).is_equal(Armadilha.Fase.PRONTA)
	assert_bool(a.ameaca(Vector3.ZERO)).is_false()


func test_painel_explica_cada_armadilha() -> void:
	assert_str(", ".join(PainelDetalhe.surpresas_do_local(Dados.local(&"bosque_sussurrante")))).contains("cogumelo")
	assert_str(", ".join(PainelDetalhe.surpresas_do_local(Dados.local(&"caldeira_rubra")))).contains("gêiser")
	assert_str(", ".join(PainelDetalhe.surpresas_do_local(Dados.local(&"pedreira_viva")))).contains("pilar")
	assert_str(", ".join(PainelDetalhe.surpresas_do_local(Dados.local(&"dunas_vidro")))).contains("redemoinho")
	assert_str(", ".join(PainelDetalhe.surpresas_do_local(Dados.local(&"terraco_mares")))).contains("jato")
	assert_int(PainelDetalhe.surpresas_do_local(Dados.local(&"central_da_rede")).size()).is_equal(0)
