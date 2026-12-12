extends GdUnitTestSuite
## Provocação com a pedra na Região cinza (provocacao-e-estimulos.md AC 2, 7, 8, 9, 12): mirar mostra o arco,
## cancelar não arremessa, a recarga bloqueia, e a pedra que acerta faz a criatura anunciar um poder em ~1 s
## sem feri-la.

const CENA := "res://cenas/regiao_cinza.tscn"
const PASSO := 1.0 / 60.0

var _regiao: Regiao
var _c: Criatura
var _contexto_antes: Entrada.Contexto


func before_test() -> void:
	_contexto_antes = Entrada.contexto
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	_regiao = (load(CENA) as PackedScene).instantiate() as Regiao
	add_child(_regiao)
	_regiao.provocacao.usar_entrada = false
	_c = _regiao.get_node(^"Criaturas/Craguil") as Criatura
	_c.parar()
	_c.set_physics_process(false)


func after_test() -> void:
	_regiao.free()
	Entrada.definir_contexto(_contexto_antes)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _quadros_fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Explorador a `dist` m da criatura, num trecho sem rocha no meio.
func _aproximar(dist: float) -> void:
	_regiao.explorador.teleportar(Transform3D(Basis.IDENTITY, _c.global_position + Vector3(0, 0, dist)))
	await _quadros_fisica(8)


func test_regiao_tem_duas_criaturas_de_especies_diferentes_em_pontos_diferentes() -> void:
	var lista := _regiao.lista_criaturas()
	assert_int(lista.size()).is_equal(2)
	assert_object(lista[0].especie).is_not_same(lista[1].especie)
	assert_object(lista[0].especie.faccao).is_not_same(lista[1].especie.faccao)
	assert_float(lista[0].origem.distance_to(lista[1].origem)).is_greater(15.0)
	assert_object(lista[0].cerebro.pontos).is_not_equal(lista[1].cerebro.pontos)
	assert_int(lista[1].cerebro.pontos.size()).is_greater_equal(2)


func test_segurar_mostra_o_arco_cancelar_esconde_e_nao_arremessa() -> void:
	await _aproximar(8.0)
	var p := _regiao.provocacao
	p.passo(PASSO, true, false)
	assert_int(p.fase).is_equal(Provocacao.Fase.MIRANDO)
	assert_bool(p.mira_visivel()).is_true()
	var mao := _regiao.explorador.global_position
	var plano := Vector2(p.ponto_queda.x - mao.x, p.ponto_queda.z - mao.z).length()
	assert_float(plano).is_less_equal(_regiao.explorador.ajustes.alcance_arremesso + 0.01)
	# A2: Interagir cancela; continuar segurando não reabre a mira.
	p.passo(PASSO, true, true)
	assert_int(p.fase).is_equal(Provocacao.Fase.PRONTO)
	assert_bool(p.mira_visivel()).is_false()
	p.passo(PASSO, true, false)
	assert_int(p.fase).is_equal(Provocacao.Fase.PRONTO)
	assert_int(p.arremessos).is_equal(0)
	# Soltar e segurar de novo mira; soltar arremessa.
	p.passo(PASSO, false, false)
	p.passo(PASSO, true, false)
	assert_bool(p.mira_visivel()).is_true()
	p.passo(PASSO, false, false)
	assert_int(p.arremessos).is_equal(1)
	assert_int(p.fase).is_equal(Provocacao.Fase.ARREMESSANDO)
	assert_bool(p.mira_visivel()).is_false()


func test_recarga_bloqueia_o_segundo_arremesso_por_1_9s() -> void:
	await _aproximar(8.0)
	var p := _regiao.provocacao
	var longe := _regiao.explorador.global_position + Vector3(0, 0, 10)
	assert_bool(p.arremessar_para(longe)).is_true()
	assert_bool(p.arremessar_para(longe)).is_false()
	assert_float(p.recarga_fracao()).is_less(0.1)
	var aj := _regiao.explorador.ajustes
	var quadros := int((aj.pausa_arremesso + aj.recarga_arremesso) / PASSO) + 2
	for i in quadros - 20:
		p.passo(PASSO, false, false)
	assert_bool(p.arremessar_para(longe)).is_false()
	for i in 20:
		p.passo(PASSO, false, false)
	assert_float(p.recarga_fracao()).is_equal(1.0)
	assert_bool(p.arremessar_para(longe)).is_true()
	assert_int(p.arremessos).is_equal(2)


func test_pedra_que_acerta_faz_a_criatura_anunciar_um_poder_em_ate_1_5s_sem_ferir() -> void:
	await _aproximar(8.0)
	var anuncios: Array = []
	var quedas: Array = []
	var faixas: Array = []
	_c.poder_anunciado.connect(func(poder: PoderDados, _cr: Criatura) -> void: anuncios.append(poder))
	_c.estimulo_recebido.connect(func(_cr: Criatura, tipo: StringName, faixa: StringName) -> void:
		faixas.append([tipo, faixa]))
	_regiao.provocacao.pedra_caiu.connect(func(_ponto: Vector3, atingida: Criatura) -> void: quedas.append(atingida))
	assert_bool(_regiao.provocacao.arremessar_para(_c.global_position + Vector3.UP * 0.7)).is_true()
	var quadros := 0
	while anuncios.is_empty() and quadros < 90:
		await get_tree().physics_frame
		quadros += 1
	assert_array(quedas).has_size(1)
	assert_object(quedas[0]).is_same(_c)
	assert_array(faixas).has_size(1)
	assert_str(String(faixas[0][0])).is_equal("impacto_direto")
	assert_str(String(faixas[0][1])).is_equal("reagir")
	assert_array(anuncios).has_size(1)
	assert_bool(_c.especie.poderes_assinatura.has(anuncios[0])).is_true()
	assert_bool(_c.ferida).is_false()
	assert_bool(_regiao.hud_exploracao.avisando_poder(_c)).is_true()


func test_pedra_que_cai_perto_tambem_faz_reagir_e_a_outra_criatura_nao_recebe() -> void:
	await _aproximar(8.0)
	var outra := _regiao.get_node(^"Criaturas/Fumarel") as Criatura
	var faixas: Array = []
	var da_outra: Array = []
	_c.estimulo_recebido.connect(func(_cr: Criatura, tipo: StringName, faixa: StringName) -> void:
		faixas.append([tipo, faixa]))
	outra.estimulo_recebido.connect(func(_cr: Criatura, _t: StringName, faixa: StringName) -> void:
		da_outra.append(faixa))
	assert_bool(_regiao.provocacao.arremessar_para(_c.global_position + Vector3(1.6, 0, 0))).is_true()
	var quadros := 0
	while faixas.is_empty() and quadros < 90:
		await get_tree().physics_frame
		quadros += 1
	assert_array(faixas).has_size(1)
	assert_str(String(faixas[0][0])).is_equal("som")
	assert_str(String(faixas[0][1])).is_equal("reagir")
	assert_array(da_outra).is_empty()


## Playtest 2026-12-12: a pedra que acerta a criatura (superfície em pé) quica e termina no chão, não parada no ar.
func test_pedra_que_acerta_a_criatura_quica_e_assenta_no_chao() -> void:
	await _aproximar(6.0)
	var p := _regiao.provocacao
	assert_bool(p.arremessar_para(_c.global_position + Vector3.UP * 0.9)).is_true()
	for i in 360:
		await get_tree().physics_frame
		if p.pedras_no_ar() == 0:
			break
	assert_int(p.pedras_no_ar()).is_equal(0)
	# A pedra (esfera) que ficou: logo acima do chão embaixo dela.
	var pedra: MeshInstance3D = p.ultima_pedra
	assert_object(pedra).is_not_null()
	var q := PhysicsRayQueryParameters3D.create(pedra.global_position + Vector3.UP * 0.5,
			pedra.global_position + Vector3.DOWN * 3.0, Camadas.TERRENO | Camadas.OBSTACULOS)
	var chao := _regiao.get_world_3d().direct_space_state.intersect_ray(q)
	assert_bool(chao.is_empty()).is_false()
	assert_float(pedra.global_position.y - (chao["position"] as Vector3).y).is_less(0.4)
