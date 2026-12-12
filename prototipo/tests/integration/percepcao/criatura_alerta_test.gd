extends GdUnitTestSuite
## Criatura com percepção num mundo mínimo (sem cenário, sem navegação): vê pelo cone, ouve e age pelo temperamento
## em Alerta (percepcao-e-furtividade.md AC 1, 8; ia-de-criatura.md AC 4, 5, 6, 16). O cérebro é avançado à mão
## (tick de 10 Hz), sem o AgendadorIA; o explorador é um dublê que registra os golpes.

const TICK := 0.1


## Dublê do Explorador: postura e golpes recebidos.
class Duble extends Node3D:
	var agachado := false
	var esconder := false
	var golpes: Array[float] = []

	func escondido() -> bool:
		return esconder

	func parado() -> bool:
		return true

	func receber_golpe(dano: float, _origem: Vector3) -> bool:
		golpes.append(dano)
		return true


var _mundo: Node3D
var _expl: Duble
var _c: Criatura


func before_test() -> void:
	_mundo = Node3D.new()
	add_child(_mundo)
	_expl = Duble.new()
	_mundo.add_child(_expl)


func after_test() -> void:
	if is_instance_valid(_mundo):
		_mundo.free()


func _criar(especie: StringName) -> Criatura:
	var c := (load("res://cenas/mundo/criatura.tscn") as PackedScene).instantiate() as Criatura
	_mundo.add_child(c)
	c.configurar(Dados.monstro(especie), Vector3.ZERO, PackedVector3Array(), null, null,
			Sorteio.gerador(5, StringName("percepcao:%s" % especie)), Dados.ajustes(&"criatura") as AjustesCriatura, null)
	c.set_physics_process(false)
	c.ligar_percepcao(_expl, AjustesPercepcao.new())
	return c


func _ticks(n: int) -> void:
	for i in n:
		_c.cerebro.tick(TICK)


## Põe em Alerta com o explorador em `pos` e dá um tick (o cérebro entra na camada Alerta).
func _alertar(pos: Vector3) -> void:
	_expl.global_position = pos
	_c.percepcao.medidor.definir(100.0, pos)
	_ticks(1)


func test_em_pe_a_10m_a_frente_fica_desconfiada_no_14o_tick() -> void:
	# Arrange (AC 1, no tick de 10 Hz: 30/s → 39 em 1,3 s e 42 em 1,4 s)
	_c = _criar(&"fumarel")
	_expl.global_position = Vector3(0, 0, -10)
	# Act / Assert
	_ticks(13)
	assert_str(_c.estado_percepcao()).is_equal(RegrasPercepcao.CALMA)
	_ticks(1)
	assert_str(_c.estado_percepcao()).is_equal(RegrasPercepcao.DESCONFIADA)


func test_atras_da_criatura_e_parado_nao_e_notado() -> void:
	_c = _criar(&"fumarel")
	_expl.global_position = Vector3(0, 0, 6)
	_ticks(50)
	assert_float(_c.percepcao.medidor.medidor).is_equal(0.0)


func test_escondido_a_5m_a_frente_nao_e_notado() -> void:
	# AC 3
	_c = _criar(&"fumarel")
	_expl.esconder = true
	_expl.agachado = true
	_expl.global_position = Vector3(0, 0, -5)
	_ticks(50)
	assert_float(_c.percepcao.medidor.medidor).is_equal(0.0)


func test_ruido_de_corrida_a_5m_enche_o_medidor() -> void:
	_c = _criar(&"fumarel")
	_expl.global_position = Vector3(0, 0, 5)
	for i in 20:
		if i % 3 == 0:
			_c.percepcao.ouvir(_expl.global_position, 16.0)
		_ticks(1)
	assert_float(_c.percepcao.medidor.medidor).is_greater(40.0)


func test_pedra_perto_nao_mexe_no_medidor() -> void:
	# AC 8: estímulos não denunciam o explorador.
	_c = _criar(&"fumarel")
	_expl.global_position = Vector3(0, 0, 20)
	_c.receber_estimulo(Estimulo.criar(Estimulo.SOM, Vector3(0, 0, -2), 0.4, 10.0))
	_ticks(1)
	assert_float(_c.percepcao.medidor.medidor).is_equal(0.0)


func test_territorial_colada_golpeia_leve_a_cada_1_5s() -> void:
	# Arrange (regra 12)
	_c = _criar(&"fumarel")
	_alertar(Vector3(0, 0, -1.0))
	# Act: 2 s de Alerta colado
	_ticks(20)
	# Assert
	assert_str(_c.cerebro.comportamento_atual()).is_equal(&"alerta")
	assert_array(_expl.golpes).is_equal([15.0, 15.0])


func test_territorial_a_6m_usa_habilidade_e_acerta_se_ele_ficar() -> void:
	# Arrange (AC 4 e 6 da IA: médio 30 / pesado 50 pelo custo)
	_c = _criar(&"fumarel")
	var anunciados: Array = []
	_c.poder_anunciado.connect(func(p: PoderDados, _cr: Criatura) -> void: anunciados.append(p))
	_alertar(Vector3(0, 0, -6))
	# Act: o explorador fica parado durante o anúncio
	_ticks(1)
	_c.executor.avancar(1.0)
	# Assert
	assert_int(anunciados.size()).is_equal(1)
	assert_int(_expl.golpes.size()).is_equal(1)
	var esperado := RegrasCriatura.dano_habilidade((anunciados[0] as PoderDados).custo, _c.ajustes)
	assert_float(_expl.golpes[0]).is_equal(esperado)


func test_curiosa_a_6m_nao_ataca_e_a_2_5m_golpeia_leve() -> void:
	# AC 4 e 5 da IA
	_c = _criar(&"craguil")
	_alertar(Vector3(0, 0, -6))
	_ticks(20)
	assert_array(_expl.golpes).is_empty()
	_expl.global_position = Vector3(0, 0, -1.2)
	_ticks(2)
	assert_array(_expl.golpes).is_equal([15.0])


func test_curiosa_atingida_pela_pedra_em_alerta_passa_a_perseguir() -> void:
	# Arrange: a 5 m ela só segue de longe (vai para 8–10 m).
	_c = _criar(&"craguil")
	_alertar(Vector3(0, 0, -5))
	_ticks(5)
	assert_float(_c.agente.target_position.distance_to(_expl.global_position)).is_greater(7.0)
	# Act: a pedra acerta (impacto_direto) e ela vai atrás do explorador para golpear (regra 10).
	_c.receber_estimulo(Estimulo.criar(Estimulo.IMPACTO_DIRETO, _c.global_position, 1.0, 0.0, true, _expl.global_position))
	_ticks(5)
	# Assert
	assert_float(_c.agente.target_position.distance_to(_expl.global_position)).is_less(0.5)
	_expl.global_position = Vector3(0, 0, -1.2)
	_ticks(1)
	assert_array(_expl.golpes).is_equal([15.0])


func test_arisca_alem_de_30m_sai_de_cena_e_volta_a_origem() -> void:
	# Arrange (A5; IA AC 16)
	_c = _criar(&"cinzalar")
	var saiu: Array = []
	_c.saiu_de_cena.connect(func(cr: Criatura) -> void: saiu.append(cr))
	_alertar(Vector3(0, 0, -6))
	assert_str(_c.cerebro.comportamento_atual()).is_equal(&"alerta")
	# Act
	_c.global_position = Vector3(0, 0, 26)
	_ticks(1)
	# Assert
	assert_bool(_c.fora_de_cena).is_true()
	assert_bool(_c.visible).is_false()
	assert_array(saiu).has_size(1)
	_c._process(_c.ajustes.tempo_fora_de_cena + 0.1)
	assert_bool(_c.fora_de_cena).is_false()
	assert_vector(_c.global_position).is_equal(_c.origem)
	assert_str(_c.estado_percepcao()).is_equal(RegrasPercepcao.CALMA)


func test_alerta_sai_quando_some_de_vista_por_4s() -> void:
	_c = _criar(&"fumarel")
	_alertar(Vector3(0, 0, -6))
	_expl.global_position = Vector3(0, 0, 12)
	_c.executor.interromper()
	_ticks(41)
	assert_str(_c.estado_percepcao()).is_equal(RegrasPercepcao.PROCURANDO)
	assert_float(_c.percepcao.medidor.medidor).is_less_equal(60.0)


## Playtest 2026-12-12: perseguindo longe demais da origem, a criatura desiste e não volta a notar na hora.
func test_alerta_fora_do_territorio_desiste_e_fica_calma_mesmo_vendo() -> void:
	_c = _criar(&"craguil")
	_alertar(Vector3(0, 0, -6))
	assert_str(_c.estado_percepcao()).is_equal(RegrasPercepcao.ALERTA)
	# Arrastada para 40 m da origem, com o explorador colado à frente dela.
	_c.global_position = Vector3(0, 0, -40)
	_expl.global_position = Vector3(0, 0, -43)
	_c.executor.interromper()
	_ticks(3)
	assert_str(_c.estado_percepcao()).is_equal(RegrasPercepcao.CALMA)
	assert_float(_c.percepcao.medidor.medidor).is_equal(0.0)
