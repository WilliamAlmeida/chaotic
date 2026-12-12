extends GdUnitTestSuite
## Luta contra o Duelista em simulação (ia-de-duelista.md, regra 12): a partida montada como o jogador a encontra
## (Pasta.montar_config, Local sorteado) roda até o fim com a IA do Duelista configurada pelo perfil dele.
## Acelerada como em atributos_mudam_resultado_test: ticks × ACELERAR e time_scale × ACELERAR mantêm delta = 1/60 s.

const ACELERAR := 16
const SEMENTE := 4242
const SIMULADOR := preload("res://ferramentas/simular_balanco.gd")

var _ticks := 60
var _escala := 1.0
var _passos_max := 8
var _aj: AjustesCombate


func before() -> void:
	_ticks = Engine.physics_ticks_per_second
	_escala = Engine.time_scale
	_passos_max = Engine.max_physics_steps_per_frame
	_aj = (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
	_aj.intro_local = 0.05
	_aj.intro_iniciativa = 0.05
	_aj.intro_equipamentos = 0.05
	_aj.intervalo_rounds = 0.05


func after() -> void:
	Engine.physics_ticks_per_second = _ticks
	Engine.time_scale = _escala
	Engine.max_physics_steps_per_frame = _passos_max


func test_luta_contra_o_duelista_roda_ate_o_fim(timeout := 12000000) -> void:
	Engine.max_physics_steps_per_frame = 64
	Engine.physics_ticks_per_second = 60 * ACELERAR
	Engine.time_scale = ACELERAR
	var duelista := Dados.npc(&"duelista")
	var cfg: ConfigPartida = SIMULADOR.config_contra_npc(duelista, &"fumarel", "sugerido", SEMENTE)
	assert_object(cfg.npc).is_same(duelista)
	assert_bool(cfg.locais_candidatos.has(duelista.local)).is_true()

	var b := (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	b.config = cfg
	b.ajustes = _aj
	var fim: Array = []
	b.terminou.connect(func(v: bool, d: Dictionary) -> void: fim.append_array([v, d]))
	add_child(b)
	# A IA do inimigo leu o perfil do Duelista (1 assinatura, leitura de aviso).
	var ia := b.inimigo.get_node(^"Controle") as ControleIA
	assert_object(ia.perfil).is_same(duelista.perfil)
	assert_int(b.inimigo.assinaturas.size()).is_equal(duelista.assinaturas_max)
	var teto := int(_aj.duracao_round * 4.0 * 60.0)
	for t in teto:
		if not fim.is_empty():
			break
		await get_tree().physics_frame
	b.free()

	assert_bool(fim.is_empty()).override_failure_message("a luta não terminou").is_false()
	var detalhes: Dictionary = fim[1]
	assert_str(String(detalhes.get("vencedor", ""))).is_not_empty()
	assert_str(String(detalhes.get("rounds", ""))).is_not_empty()
