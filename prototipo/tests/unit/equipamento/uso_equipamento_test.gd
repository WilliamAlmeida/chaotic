extends GdUnitTestSuite
## Ativo de ambiente do equipamento (design/gdd/equipamento-multiuso.md, Acceptance Criteria 1–12):
## cada tipo de efeito, a recarga, o que fica na arena e quando o ativo não sai (atordoado, derrotado, sem controle).

const CENA_LUTADOR := "res://cenas/lutador.tscn"
const CENA_PERIGO := "res://cenas/cenario/perigo.tscn"
const CENA_OBSTACULO := "res://cenas/cenario/obstaculo.tscn"
## Ticks a mais depois do aviso, para o efeito com certeza ter saído.
const FOLGA := 0.05

var _raiz: Node3D
var _arena: Arena
var _a: Lutador
var _b: Lutador
var _aj: AjustesCombate


func before_test() -> void:
	_aj = (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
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
	# Arena mínima: só os dois grupos que o Arena lê (Obstaculos e Perigos).
	_arena = Arena.new()
	for nome: String in ["Obstaculos", "Perigos"]:
		var grupo := Node3D.new()
		grupo.name = nome
		_arena.add_child(grupo)
	_raiz.add_child(_arena)


func after_test() -> void:
	if is_instance_valid(_raiz):
		_raiz.free()


func _equip(id: String) -> EquipamentoDados:
	return load("res://dados/equipamentos/%s.tres" % id) as EquipamentoDados


func _lutador(especie: StringName, pos: Vector3, equip: EquipamentoDados) -> Lutador:
	var cfg := ConfigLutador.new()
	cfg.monstro = Dados.monstro(especie)
	cfg.scan = ConfigLutador.scan_da_especie(cfg.monstro)
	cfg.equipamento = equip
	var l := (load(CENA_LUTADOR) as PackedScene).instantiate() as Lutador
	l.configurar(cfg, _aj, null, Sorteio.gerador(1, &"mao_teste"))
	l.arena = _arena
	_raiz.add_child(l)
	l.global_position = pos
	return l


## Jogador (a) em z = 4 olhando para o oponente (b) em z = -4, os dois com controle.
func _montar(equip_a: String, pos_b := Vector3(0, 0, -4)) -> void:
	_a = _lutador(&"fumarel", Vector3(0, 0, 4), _equip(equip_a) if equip_a != "" else null)
	_b = _lutador(&"cindravil", pos_b, null)
	_a.alvo = _b
	_b.alvo = _a
	_a.controles_ativos = true
	_b.controles_ativos = true


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _perigo(tipo: String, pos: Vector3, raio: float) -> Perigo:
	var p := (load(CENA_PERIGO) as PackedScene).instantiate() as Perigo
	p.tipo = tipo
	p.raio = raio
	_arena.adicionar_perigo(p, pos)
	return p


func _obstaculo(pos: Vector3) -> Obstaculo:
	var o := (load(CENA_OBSTACULO) as PackedScene).instantiate() as Obstaculo
	o.raio = 0.8
	o.altura = 2.8
	_arena.adicionar_obstaculo(o, pos)
	return o


# ---------------------------------------------------------------------
# Dados
# ---------------------------------------------------------------------

func test_oito_equipamentos_tem_passivo_e_ativo_completos() -> void:
	assert_int(Dados.catalogo.equipamentos.size()).is_equal(8)
	var tipos: Dictionary = {}
	for e in Dados.catalogo.equipamentos:
		assert_bool(e.tem_ativo()).override_failure_message(e.id + " sem ativo").is_true()
		assert_bool(EquipamentoDados.TIPOS_ATIVO.has(e.ativo_tipo)).is_true()
		assert_str(e.ativo_nome).is_not_empty()
		assert_str(e.ativo_descricao).is_not_empty()
		assert_float(e.ativo_recarga).is_greater(0.0)
		assert_bool(e.bonus_atributos.is_empty()).is_false()
		tipos[e.ativo_tipo] = true
		match e.ativo_tipo:
			"fenda", "rajada":
				assert_float(e.ativo_alcance * e.ativo_raio * e.ativo_forca).is_greater(0.0)
				assert_float(e.ativo_preparo).is_greater(0.0)
			"poca", "nuvem":
				assert_str(e.ativo_perigo).is_not_empty()
				assert_float(e.ativo_raio * e.ativo_duracao).is_greater(0.0)
				assert_float(e.ativo_preparo).is_greater(0.0)
			"parede":
				assert_float(e.ativo_raio * e.ativo_duracao * e.ativo_altura * e.ativo_alcance).is_greater(0.0)
				assert_float(e.ativo_preparo).is_greater(0.0)
			"apagar":
				assert_float(e.ativo_alcance * e.ativo_duracao).is_greater(0.0)
				assert_float(e.ativo_preparo).is_greater(0.0)
			"impulso":
				assert_float(e.ativo_forca).is_greater(0.0)
	# Os 7 tipos aparecem em alguma carta.
	assert_int(tipos.size()).is_equal(EquipamentoDados.TIPOS_ATIVO.size())


# ---------------------------------------------------------------------
# Recarga e quando não usa
# ---------------------------------------------------------------------

func test_usar_entra_na_recarga_e_nao_repete_antes_dela() -> void:
	_montar("lamina_basalto")
	var usados: Array = []
	_a.equipamento_usado.connect(func(e: EquipamentoDados) -> void: usados.append(e))
	assert_bool(_a.uso_equipamento.pronto()).is_true()
	assert_float(_a.uso_equipamento.progresso()).is_equal(1.0)
	assert_bool(_a.usar_equipamento()).is_true()
	assert_int(usados.size()).is_equal(1)
	assert_float(_a.uso_equipamento.recarga).is_equal_approx(_a.equipamento.ativo_recarga, 0.001)
	assert_float(_a.uso_equipamento.progresso()).is_equal_approx(0.0, 0.001)
	assert_bool(_a.usar_equipamento()).is_false()
	assert_int(usados.size()).is_equal(1)


func test_recarga_anda_no_tick_e_o_round_novo_deixa_pronto() -> void:
	_montar("lamina_fluxo")
	assert_bool(_a.usar_equipamento()).is_true()
	var antes := _a.uso_equipamento.recarga
	await _ticks(6)
	assert_float(_a.uso_equipamento.recarga).is_less(antes)
	_a.uso_equipamento.processar(_a.equipamento.ativo_recarga)
	assert_bool(_a.uso_equipamento.pronto()).is_true()
	assert_bool(_a.usar_equipamento()).is_true()
	_a.preparar_round(Transform3D(Basis.IDENTITY, Vector3(0, 0, 4)))
	assert_bool(_a.uso_equipamento.pronto()).is_true()


func test_sem_equipamento_nao_tem_ativo() -> void:
	_montar("")
	assert_bool(_a.uso_equipamento.tem_ativo()).is_false()
	assert_float(_a.uso_equipamento.progresso()).is_equal(0.0)
	assert_bool(_a.usar_equipamento()).is_false()


func test_nao_usa_atordoado_derrotado_ou_sem_controle() -> void:
	_montar("lamina_fluxo")
	_a.controles_ativos = false
	assert_bool(_a.usar_equipamento()).is_false()
	_a.controles_ativos = true
	_a.atordoar(1.0)
	assert_bool(_a.atordoado()).is_true()
	assert_bool(_a.usar_equipamento()).is_false()
	assert_bool(_a.uso_equipamento.pronto()).is_true()
	_a._atordoado.preparar(0.0, false)
	_a.preparar_round(Transform3D(Basis.IDENTITY, Vector3(0, 0, 4)))
	_a.controles_ativos = true
	_a.receber_dano(_a.energia + 10.0)
	assert_bool(_a.vivo()).is_false()
	assert_bool(_a.usar_equipamento()).is_false()


func test_nao_usa_no_meio_de_um_golpe() -> void:
	_montar("lamina_fluxo")
	_a.ataque_basico()
	assert_str(_a.acao_atual()).is_equal("basico")
	assert_bool(_a.usar_equipamento()).is_false()
	assert_bool(_a.uso_equipamento.pronto()).is_true()


# ---------------------------------------------------------------------
# Efeitos
# ---------------------------------------------------------------------

func test_fenda_derruba_obstaculo_na_faixa_e_empurra_o_alvo() -> void:
	_montar("lamina_basalto")
	var no_caminho := _obstaculo(Vector3(0, 0, 0))
	var de_lado := _obstaculo(Vector3(6, 0, 0))
	var empurroes: Array = []
	_b.empurrado.connect(func(i: float) -> void: empurroes.append(i))
	var energia_b := _b.energia
	assert_bool(_a.usar_equipamento()).is_true()
	# Durante o aviso nada acontece.
	_a.uso_equipamento.processar(_a.equipamento.ativo_preparo * 0.5)
	assert_bool(_arena.obstaculos().has(no_caminho)).is_true()
	assert_int(empurroes.size()).is_equal(0)
	_a.uso_equipamento.processar(_a.equipamento.ativo_preparo)
	assert_bool(_arena.obstaculos().has(no_caminho)).is_false()
	assert_bool(_arena.obstaculos().has(de_lado)).is_true()
	assert_int(empurroes.size()).is_equal(1)
	# Sem dano direto: o dano é das cartas e habilidades.
	assert_float(_b.energia).is_equal(energia_b)


func test_rajada_empurra_so_quem_esta_na_faixa() -> void:
	_montar("sabre_siroco")
	var empurroes: Array = []
	_b.empurrado.connect(func(i: float) -> void: empurroes.append(i))
	assert_bool(_a.usar_equipamento()).is_true()
	_a.uso_equipamento.processar(_a.equipamento.ativo_preparo + FOLGA)
	assert_int(empurroes.size()).is_equal(1)
	# O alvo saiu da faixa durante o aviso: não é empurrado.
	_a.uso_equipamento.processar(_a.equipamento.ativo_recarga)
	assert_bool(_a.usar_equipamento()).is_true()
	_b.global_position = Vector3(8, 0, 2)
	_a.uso_equipamento.processar(_a.equipamento.ativo_preparo + FOLGA)
	assert_int(empurroes.size()).is_equal(1)


func test_poca_de_lava_nasce_no_alvo_e_some_depois_da_duracao() -> void:
	_montar("cutelo_brasal")
	var ponto := _b.global_position
	assert_bool(_a.usar_equipamento()).is_true()
	assert_str(_arena.perigo_em(ponto)).is_equal("")
	_a.uso_equipamento.processar(_a.equipamento.ativo_preparo + FOLGA)
	assert_str(_arena.perigo_em(ponto)).is_equal("lava")
	assert_int(_a.uso_equipamento.temporarios()).is_equal(1)
	_a.uso_equipamento.processar(_a.equipamento.ativo_duracao)
	assert_str(_arena.perigo_em(ponto)).is_equal("")
	assert_int(_a.uso_equipamento.temporarios()).is_equal(0)


func test_poca_longe_cai_no_limite_do_alcance() -> void:
	_montar("concha_memoria", Vector3(0, 0, -14))
	var esperado := _a.global_position + Vector3(0, 0, -_a.equipamento.ativo_alcance)
	assert_float(_a.uso_equipamento.ponto_lancado().distance_to(Vector3(esperado.x, 0, esperado.z))).is_less(0.01)


func test_agua_nova_sobre_lava_vale_primeiro() -> void:
	_montar("concha_memoria")
	_perigo("lava", _b.global_position, 3.0)
	assert_str(_arena.perigo_em(_b.global_position)).is_equal("lava")
	assert_bool(_a.usar_equipamento()).is_true()
	_a.uso_equipamento.processar(_a.equipamento.ativo_preparo + FOLGA)
	assert_str(_arena.perigo_em(_b.global_position)).is_equal("agua")
	_a.uso_equipamento.processar(_a.equipamento.ativo_duracao)
	assert_str(_arena.perigo_em(_b.global_position)).is_equal("lava")


func test_parede_bloqueia_a_linha_e_afunda_no_fim() -> void:
	_montar("broquel_cinza")
	assert_bool(_arena.linha_livre(_a.centro(), _b.centro())).is_true()
	assert_bool(_a.usar_equipamento()).is_true()
	_a.uso_equipamento.processar(_a.equipamento.ativo_preparo + FOLGA)
	assert_bool(_arena.linha_livre(_a.centro(), _b.centro())).is_false()
	var blocos := _a.uso_equipamento.temporarios()
	assert_int(blocos).is_greater(1)
	_a.uso_equipamento.processar(_a.equipamento.ativo_duracao)
	assert_bool(_arena.linha_livre(_a.centro(), _b.centro())).is_true()
	assert_int(_a.uso_equipamento.temporarios()).is_equal(0)


func test_parede_nao_nasce_em_cima_de_um_lutador() -> void:
	# O alvo está exatamente onde a parede nasceria (2,5 m à frente): o bloco do meio fica de fora.
	_montar("broquel_cinza", Vector3(0, 0, 4 - 2.5))
	assert_bool(_a.usar_equipamento()).is_true()
	_a.uso_equipamento.processar(_a.equipamento.ativo_preparo + FOLGA)
	for o in _arena.obstaculos():
		var d := Vector2(o.global_position.x - _b.global_position.x, o.global_position.z - _b.global_position.z)
		assert_float(d.length()).is_greater_equal(UsoEquipamento.RAIO_BLOCO_PAREDE + _b.raio_acerto() - 0.001)


func test_bloco_da_parede_destruido_nao_trava_o_resto() -> void:
	# Regressão: um bloco quebrado (liberado) fazia processar() parar com erro e nada mais expirava.
	_montar("broquel_cinza")
	assert_bool(_a.usar_equipamento()).is_true()
	_a.uso_equipamento.processar(_a.equipamento.ativo_preparo + FOLGA)
	var blocos := _arena.obstaculos().duplicate()
	assert_int(blocos.size()).is_greater(1)
	# Quebra como no jogo (sai da lista da arena) e espera o afundar terminar e liberar o nó.
	var quebrado := blocos[0] as Obstaculo
	quebrado.danificar(1.0e6)
	await _ticks(40)
	assert_bool(is_instance_valid(quebrado)).is_false()
	_a.uso_equipamento.processar(0.1)
	assert_int(_a.uso_equipamento.temporarios()).is_equal(blocos.size() - 1)
	_a.uso_equipamento.processar(_a.equipamento.ativo_duracao)
	assert_int(_a.uso_equipamento.temporarios()).is_equal(0)
	assert_bool(_arena.linha_livre(_a.centro(), _b.centro())).is_true()


func test_nuvem_de_areia_esconde_no_lugar_do_dono() -> void:
	_montar("talisma_duna")
	var ponto := _a.global_position
	assert_bool(_a.usar_equipamento()).is_true()
	_a.uso_equipamento.processar(_a.equipamento.ativo_preparo + FOLGA)
	assert_str(_arena.perigo_em(ponto)).is_equal("nevoa")
	assert_bool(_arena.esconderijo_proximo(ponto) != Vector3.INF).is_true()
	_a.uso_equipamento.processar(_a.equipamento.ativo_duracao)
	assert_str(_arena.perigo_em(ponto)).is_equal("")


func test_selo_apaga_o_perigo_proximo_e_ele_volta() -> void:
	_montar("selo_prismatico")
	var lava := _perigo("lava", Vector3(3, 0, 4), 1.5)
	assert_bool(_a.uso_equipamento.perigo_para_apagar() == lava).is_true()
	assert_bool(_a.usar_equipamento()).is_true()
	_a.uso_equipamento.processar(_a.equipamento.ativo_preparo + FOLGA)
	assert_bool(lava.ativo).is_false()
	assert_str(_arena.perigo_em(lava.global_position)).is_equal("")
	_a.uso_equipamento.processar(_a.equipamento.ativo_duracao)
	assert_bool(lava.ativo).is_true()
	assert_str(_arena.perigo_em(lava.global_position)).is_equal("lava")


func test_selo_sem_perigo_ao_alcance_nao_gasta_a_recarga() -> void:
	_montar("selo_prismatico")
	_perigo("lava", Vector3(15, 0, -10), 1.0)
	assert_object(_a.uso_equipamento.perigo_para_apagar()).is_null()
	assert_bool(_a.usar_equipamento()).is_false()
	assert_bool(_a.uso_equipamento.pronto()).is_true()


func test_impulso_leva_o_lutador_na_direcao_do_movimento() -> void:
	_montar("lamina_fluxo")
	await _ticks(2)
	var x0 := _a.global_position.x
	_a.direcao_movimento = Vector3.RIGHT
	assert_bool(_a.usar_equipamento()).is_true()
	# Sem controle o lutador não anda sozinho: o que o leva para o lado é só o impulso.
	_a.controles_ativos = false
	await _ticks(20)
	assert_float(_a.global_position.x - x0).is_greater(2.0)


func test_impulso_sem_direcao_vai_para_a_frente() -> void:
	_montar("lamina_fluxo")
	await _ticks(2)
	_a.direcao_movimento = Vector3.ZERO
	var frente := _a.frente()
	var p0 := _a.global_position
	assert_bool(_a.usar_equipamento()).is_true()
	_a.controles_ativos = false
	await _ticks(20)
	var desloc := _a.global_position - p0
	desloc.y = 0.0
	assert_float(desloc.dot(frente)).is_greater(2.0)


func test_efeito_sai_mesmo_se_o_dono_for_atordoado_no_aviso() -> void:
	_montar("cutelo_brasal")
	var ponto := _b.global_position
	assert_bool(_a.usar_equipamento()).is_true()
	_a.atordoar(2.0)
	_a.uso_equipamento.processar(_a.equipamento.ativo_preparo + FOLGA)
	assert_str(_arena.perigo_em(ponto)).is_equal("lava")


func test_round_novo_tira_da_arena_o_que_o_ativo_deixou() -> void:
	_montar("cutelo_brasal")
	var ponto := _b.global_position
	assert_bool(_a.usar_equipamento()).is_true()
	_a.uso_equipamento.processar(_a.equipamento.ativo_preparo + FOLGA)
	assert_str(_arena.perigo_em(ponto)).is_equal("lava")
	_a.preparar_round(Transform3D(Basis.IDENTITY, Vector3(0, 0, 4)))
	assert_str(_arena.perigo_em(ponto)).is_equal("")
	assert_int(_a.uso_equipamento.temporarios()).is_equal(0)
	# Aviso pendente também é cancelado.
	_a.controles_ativos = true
	assert_bool(_a.usar_equipamento()).is_true()
	_a.preparar_round(Transform3D(Basis.IDENTITY, Vector3(0, 0, 4)))
	_a.uso_equipamento.processar(_a.equipamento.ativo_preparo + FOLGA)
	assert_str(_arena.perigo_em(ponto)).is_equal("")


# ---------------------------------------------------------------------
# IA
# ---------------------------------------------------------------------

func test_ia_lanca_a_poca_so_no_alcance() -> void:
	_montar("cutelo_brasal")
	assert_bool(_a.uso_equipamento.deve_usar_ia(_a.distancia_plana(_b))).is_true()
	_b.global_position = Vector3(0, 0, -14)
	assert_bool(_a.uso_equipamento.deve_usar_ia(_a.distancia_plana(_b))).is_false()


func test_ia_do_novato_nao_usa_o_ativo() -> void:
	_montar("cutelo_brasal")
	_a.limitar_assinaturas(0)
	assert_bool(_a.uso_equipamento.deve_usar_ia(_a.distancia_plana(_b))).is_false()
	# O jogador (ou a IA de outro nível) continua usando.
	assert_bool(_a.usar_equipamento()).is_true()


func test_ia_usa_o_selo_para_sair_da_lava() -> void:
	_montar("selo_prismatico")
	_perigo("lava", _a.global_position, 2.0)
	assert_bool(_a.uso_equipamento.deve_usar_ia(_a.distancia_plana(_b))).is_true()


func test_ia_nao_usa_atordoada() -> void:
	_montar("cutelo_brasal")
	_a.atordoar(1.0)
	assert_bool(_a.uso_equipamento.deve_usar_ia(_a.distancia_plana(_b))).is_false()


func test_ia_foge_com_impulso_de_golpe_grande_perto() -> void:
	_montar("lamina_fluxo")
	assert_bool(_a.uso_equipamento.deve_usar_ia(_a.distancia_plana(_b))).is_false()
	_b.ataque_basico()
	# Básico não é golpe grande; só investida, salto e área.
	assert_bool(_a.uso_equipamento.deve_usar_ia(_a.distancia_plana(_b))).is_false()


func test_faixa_mede_distancia_ao_segmento() -> void:
	var o := Vector3.ZERO
	assert_float(UsoEquipamento.distancia_faixa(Vector3(1, 0, -3), o, Vector3.FORWARD, 5.0)).is_equal_approx(1.0, 0.001)
	assert_float(UsoEquipamento.distancia_faixa(Vector3(0, 0, -8), o, Vector3.FORWARD, 5.0)).is_equal_approx(3.0, 0.001)
	assert_float(UsoEquipamento.distancia_faixa(Vector3(0, 0, 2), o, Vector3.FORWARD, 5.0)).is_equal_approx(2.0, 0.001)
