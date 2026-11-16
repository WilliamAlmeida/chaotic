extends GdUnitTestSuite
## Criatura na Região cinza: Rotina pelo navmesh, poder espontâneo com anúncio e renascimento semeado
## (story exploracao-e-scan/002; ia-de-criatura.md AC 1 e 13; ADR-0010).

const CENA := "res://cenas/regiao_cinza.tscn"
## Tolerância de um tick de 0,1 s na medição pelo tempo dos ticks.
const TICK := 0.1

var _regiao: Regiao
var _contexto_antes: Entrada.Contexto
var _semente_antes: int
var _escala_antes: float


func before_test() -> void:
	_contexto_antes = Entrada.contexto
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	_semente_antes = Jogo.estado.semente_mundo
	_escala_antes = Engine.time_scale


func after_test() -> void:
	Engine.time_scale = _escala_antes
	if is_instance_valid(_regiao):
		_regiao.free()
	Jogo.estado.semente_mundo = _semente_antes
	Entrada.definir_contexto(_contexto_antes)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _abrir(semente: int) -> Criatura:
	Jogo.estado.semente_mundo = semente
	_regiao = (load(CENA) as PackedScene).instantiate() as Regiao
	add_child(_regiao)
	return _regiao.agendador.criaturas_ativas()[0]


func test_rotina_anda_e_usa_poder_com_anuncio_em_35s() -> void:
	var c := _abrir(7)
	var anuncios: Array = []
	var textos: Array = []
	var nomes: Array = []
	c.poder_anunciado.connect(func(p: PoderDados, cr: Criatura) -> void:
		anuncios.append(cr.cerebro.tempo_total)
		nomes.append(p.nome)
		textos.append(cr.aviso.text if cr.aviso.visible else ""))
	var origem := c.global_position
	var max_dist := 0.0
	var custo_max := 0.0
	Engine.time_scale = 4.0
	var guarda := 0
	while c.cerebro.tempo_total < 35.0 and guarda < 30000:
		await get_tree().process_frame
		var d := c.global_position - origem
		max_dist = maxf(max_dist, Vector2(d.x, d.z).length())
		custo_max = maxf(custo_max, _regiao.agendador.custo_ultimo_quadro_ms())
		guarda += 1
	Engine.time_scale = 1.0
	prints("[criatura] anuncios:", anuncios, "dist max:", max_dist, "custo IA max (ms):", custo_max)
	assert_int(anuncios.size()).is_greater_equal(1)
	assert_float(float(anuncios[0])).is_between(12.0 - TICK, 20.0 + TICK)
	for i in range(1, anuncios.size()):
		assert_float(float(anuncios[i]) - float(anuncios[i - 1])).is_between(20.0 - TICK, 35.0 + TICK)
	assert_array(textos).is_equal(nomes)
	assert_float(max_dist).is_greater(2.0)
	assert_float(custo_max).is_less(1.5)


func test_composicao_e_navegacao_explicita() -> void:
	var c := _abrir(7)
	assert_int(c.agente.navigation_layers).is_equal(1)
	assert_bool(c.agente.avoidance_enabled).is_false()
	assert_int(c.executor.perfil).is_equal(ExecutorPoder.Perfil.CRIATURA)
	assert_int(c.collision_layer).is_equal(Camadas.CRIATURAS)
	assert_int(_regiao.agendador.process_priority).is_equal(Prioridades.IA)
	assert_int(c.executor.assinaturas().size()).is_equal(2)


func test_renascimento_semeado() -> void:
	var c := _abrir(4242)
	var origem_cena := (_regiao.get_node(^"Criaturas/Fumarel") as Node3D).global_position
	var a := [c.cerebro.primeiro_intervalo, c.cerebro.destino, c.estado_momento()]
	assert_vector(c.origem).is_equal_approx(origem_cena, Vector3.ONE * 0.001)
	_regiao.free()
	c = _abrir(4242)
	var b := [c.cerebro.primeiro_intervalo, c.cerebro.destino, c.estado_momento()]
	assert_array(b).is_equal(a)
	assert_str(String(c.estado_momento())).is_equal("normal")
	_regiao.free()
	c = _abrir(99)
	assert_float(c.cerebro.primeiro_intervalo).is_not_equal(float(a[0]))
