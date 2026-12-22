extends GdUnitTestSuite
## Salão pelo Fluxo (playtest de 2026-12-12): guia de controles só na primeira chegada, rastro de passos até a
## estação do objetivo, sentar e levantar nos bancos, e agachar no Salão.

const CAMINHO := "user://teste_preferencias_salao.cfg"

var _raiz: Node


func before_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = CAMINHO
	Preferencias.recarregar()
	Jogo.novo_jogo(42)
	_raiz = Node.new()
	var cena_atual := Node.new()
	var interface := CanvasLayer.new()
	var pausa := CanvasLayer.new()
	pausa.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	var transicao := CanvasLayer.new()
	transicao.process_mode = Node.PROCESS_MODE_ALWAYS
	for n: Node in [cena_atual, interface, pausa, transicao]:
		_raiz.add_child(n)
	add_child(_raiz)
	Fluxo.registrar_moldura(cena_atual, interface, pausa, transicao)
	Fluxo.fades_zero = true


func after_test() -> void:
	Fluxo.limpar_moldura()
	Fluxo.fades_zero = false
	_raiz.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CAMINHO))
	Preferencias.caminho = ""
	Preferencias.forcar_guia_automatico = false
	Preferencias.recarregar()


func _esperar_ocioso() -> void:
	for i in 600:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			break
	await get_tree().process_frame


func _ir_ao_salao() -> Salao:
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	return Fluxo.cena() as Salao


func _quadros_fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func test_guia_de_controles_abre_so_na_primeira_chegada() -> void:
	Preferencias.forcar_guia_automatico = true
	var salao: Salao = await _ir_ao_salao()
	var guia := salao.camada_aberta() as GuiaControles
	assert_object(guia).is_not_null()
	assert_str(String(guia.cena)).is_equal("salao")
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.INTERFACE)
	guia.fechar()
	await get_tree().process_frame
	assert_object(salao.camada_aberta()).is_null()
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)
	assert_bool(Preferencias.guia_visto(&"salao")).is_true()
	# Segunda chegada: sem guia.
	salao = await _ir_ao_salao()
	assert_object(salao.camada_aberta()).is_null()


func test_rastro_leva_a_saida_no_jogo_novo_e_some_perto_dela() -> void:
	var salao: Salao = await _ir_ao_salao()
	await _quadros_fisica(3)
	await get_tree().process_frame
	assert_str(String(salao.guia.objetivo)).is_equal(String(RegrasGuia.IR_SAIDA))
	var saida := salao.estacao(Salao.ESTACAO_SAIDA) as Node3D
	assert_object(salao.ponto_objetivo()).is_same(saida)
	assert_bool(salao.rastro.ativo()).is_true()
	var n := salao.rastro.n_pegadas()
	assert_int(n).is_greater(3)
	var alvo := Vector2(saida.global_position.x, saida.global_position.z)
	var primeira := salao.rastro.pegada(0)
	var ultima := salao.rastro.pegada(n - 1)
	assert_float(Vector2(ultima.x, ultima.z).distance_to(alvo)).is_less(Vector2(primeira.x, primeira.z).distance_to(alvo))
	# Pegadas no chão do Salão (não flutuando nem enterradas).
	assert_float(absf(primeira.y - salao.explorador.global_position.y)).is_less(0.5)
	# Perto da Saída, o rastro some.
	salao.explorador.teleportar(Transform3D(Basis.IDENTITY, saida.global_position + Vector3(1.5, 0.2, 0)))
	await _quadros_fisica(2)
	await get_tree().process_frame
	assert_bool(salao.rastro.ativo()).is_false()


func test_sentar_no_banco_e_levantar() -> void:
	var salao: Salao = await _ir_ao_salao()
	assert_int(salao.assentos.size()).is_equal(8)
	var assento: Transform3D = salao.assentos[0]["sentar"]
	var levantar: Transform3D = salao.assentos[0]["levantar"]
	salao.explorador.teleportar(levantar)
	await _quadros_fisica(3)
	assert_int(salao.assento_proximo).is_greater_equal(0)
	salao.sentar(0)
	await _quadros_fisica(3)
	assert_bool(salao.explorador.sentado).is_true()
	var p := salao.explorador.global_position
	assert_float(Vector2(p.x - assento.origin.x, p.z - assento.origin.z).length()).is_less(0.05)
	assert_str(salao.get_node("%Aviso").text).contains("Levantar")
	# Olha para a frente do banco: o -Z do Explorador aponta para o ponto de levantar.
	var olhar := -salao.explorador.global_basis.z
	var para_frente := (levantar.origin - assento.origin).normalized()
	assert_float(Vector2(olhar.x, olhar.z).normalized().dot(Vector2(para_frente.x, para_frente.z))).is_greater(0.95)
	salao.levantar()
	await _quadros_fisica(2)
	assert_bool(salao.explorador.sentado).is_false()
	p = salao.explorador.global_position
	assert_float(Vector2(p.x - levantar.origin.x, p.z - levantar.origin.z).length()).is_less(0.3)


func test_agachar_funciona_no_salao() -> void:
	var salao: Salao = await _ir_ao_salao()
	var evento := InputEventAction.new()
	evento.action = &"expl_agachar"
	evento.pressed = true
	Input.parse_input_event(evento)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_bool(salao.explorador.agachado).is_true()
