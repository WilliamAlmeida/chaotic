extends GdUnitTestSuite
## Toda criatura do mundo de Teralume anda entre os pontos de rotina, inclusive as voadoras (que pairam 1,6 m acima
## da malha de navegação) e as que nascem onde a malha fica um pouco acima ou abaixo dos pés. Regressão: o
## NavigationAgent3D só dava um ponto do caminho por alcançado a menos de 0,6 m em 3D, e essas criaturas empacavam
## em cima do primeiro ponto (Cinzalar, Aerisca e um Prismolito não saíam do lugar).

const CENA := "res://cenas/mundo/teralume.tscn"
## Tempo de jogo simulado e o mínimo que cada criatura deve andar nele (m). Com velocidade de rotina de 2,2 m/s e
## esperas de alguns segundos nos pontos, qualquer criatura que segue o caminho passa de longe deste mínimo.
const SEGUNDOS := 20.0
const MINIMO_ANDADO := 8.0
## Acelera o relógio para o teste não levar 20 s de verdade (a física continua a 60 passos por segundo de jogo).
const ACELERAR := 8.0

var _mundo: MundoTeralume


func before() -> void:
	Jogo.novo_jogo(42)
	_mundo = (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	for i in 300:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(_mundo.get_world_3d().navigation_map) != 0:
			break
	for i in 10:
		await get_tree().physics_frame


func after() -> void:
	Engine.time_scale = 1.0
	_mundo.free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func test_toda_criatura_sai_do_lugar_na_rotina() -> void:
	# Arrange: todas ativas (sem o limite de distância do Explorador).
	_mundo.agendador.referencia = null
	_mundo.agendador.atualizar_conjunto()
	var criaturas := _mundo.lista_criaturas()
	var andou := {}
	var ultima := {}
	for c: Criatura in criaturas:
		andou[c] = 0.0
		ultima[c] = c.global_position
	# Act
	Engine.time_scale = ACELERAR
	for q in int(SEGUNDOS * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		for c: Criatura in criaturas:
			var p := c.global_position
			var u: Vector3 = ultima[c]
			andou[c] = float(andou[c]) + Vector2(p.x - u.x, p.z - u.z).length()
			ultima[c] = p
	Engine.time_scale = 1.0
	# Assert: as que estão no período de sono dormem paradas (ia-de-criatura.md, regra 4); as outras andam.
	for c: Criatura in criaturas:
		if c.cerebro.periodo_de_sono:
			assert_bool(c.dormindo()).override_failure_message("%s deveria dormir" % c.especie.nome).is_true()
			continue
		assert_float(float(andou[c])).override_failure_message("%s (%s) andou só %.1f m em %.0f s" % [c.name,
				c.especie.nome, float(andou[c]), SEGUNDOS]).is_greater(MINIMO_ANDADO)
