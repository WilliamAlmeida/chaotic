extends GdUnitTestSuite
## Rota Salão ↔ mundo de Teralume pelo Fluxo (fluxo-de-cenas.md; mundo-de-teralume.md, "Nós"): a Saída do Salão
## leva a `teralume` no último Nó usado, e voltar por outro Nó grava esse Nó como o último.

var _raiz: Node


func before_test() -> void:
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


func _esperar_ocioso() -> void:
	for i in 900:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			break
	await get_tree().process_frame


func test_rota_da_regiao_teralume_e_a_cena_do_mundo() -> void:
	var aj := Dados.ajustes(&"fluxo") as AjustesFluxo
	assert_str(aj.cena_da_regiao(&"teralume")).is_equal("res://cenas/mundo/teralume.tscn")
	assert_str(aj.cena_da_regiao(&"regiao_cinza")).is_equal(aj.cena_regiao)
	assert_str(String(Salao.REGIAO_PADRAO)).is_equal("teralume")


func test_saida_do_salao_leva_ao_ultimo_no_e_voltar_grava_o_no_usado(timeout := 120000) -> void:
	Jogo.registrar_no(&"dunas")
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	var salao := Fluxo.cena() as Salao
	assert_object(salao).is_not_null()
	salao.fechar_camada()
	salao.interagir(Salao.ESTACAO_SAIDA)
	await _esperar_ocioso()
	var mundo := Fluxo.cena() as MundoTeralume
	assert_object(mundo).is_not_null()
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)
	var chegada := (mundo.spawns.get_node(^"dunas") as Marker3D).global_position
	assert_float(mundo.explorador.global_position.distance_to(chegada)).is_less(1.0)
	assert_str(String(mundo.regiao_do_explorador())).is_equal("dunas")
	# Volta pelo Nó da Rocha: o Salão guarda a Rocha como último Nó.
	var no: NoTeralume = mundo.nos[&"rocha"]
	mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, no.global_position + no.global_basis.z * 1.2))
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_object(mundo.no_perto).is_same(no)
	mundo.voltar_ao_salao()
	await _esperar_ocioso()
	assert_str(String(Jogo.estado.ultimo_no)).is_equal("rocha")
	assert_object(Fluxo.cena() as Salao).is_not_null()
