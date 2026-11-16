extends GdUnitTestSuite
## Fluxo: moldura, troca de cena com fades de 0 s, contextos de entrada, recusa de pedido duplo e Revanche
## (story 003 do epic jogo-e-fluxo).

var _raiz: Node
var _cena_atual: Node
var _interface: CanvasLayer
var _pausa: CanvasLayer
var _transicao: CanvasLayer


func before_test() -> void:
	_raiz = Node.new()
	_cena_atual = Node.new()
	_cena_atual.name = "CenaAtual"
	_interface = CanvasLayer.new()
	_pausa = CanvasLayer.new()
	_pausa.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	_transicao = CanvasLayer.new()
	_transicao.process_mode = Node.PROCESS_MODE_ALWAYS
	for n: Node in [_cena_atual, _interface, _pausa, _transicao]:
		_raiz.add_child(n)
	add_child(_raiz)
	Fluxo.registrar_moldura(_cena_atual, _interface, _pausa, _transicao)
	Fluxo.fades_zero = true


func after_test() -> void:
	Fluxo.limpar_moldura()
	Fluxo.fades_zero = false
	_raiz.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _esperar_ocioso() -> void:
	for i in 600:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			return


func _config_sim() -> ConfigPartida:
	var p := ConfigPartida.new()
	p.jogador = Dados.gerar_loadout_ia()
	p.inimigo = Dados.gerar_loadout_ia(p.jogador.monstro)
	p.local = Dados.catalogo.locais[0]
	p.simulacao = true
	return p


func test_autoloads_na_ordem_da_adr() -> void:
	var nomes: Array[String] = []
	for prop in ProjectSettings.get_property_list():
		var nome: String = prop["name"]
		if nome.begins_with("autoload/"):
			nomes.append(nome.trim_prefix("autoload/"))
	assert_array(nomes.slice(0, 4)).is_equal(["Dados", "Entrada", "Jogo", "Fluxo"])


func test_moldura_de_main_tem_as_camadas_da_adr() -> void:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	auto_free(main)
	assert_int(main.get_node("CenaAtual").process_mode).is_equal(Node.PROCESS_MODE_PAUSABLE)
	assert_int((main.get_node("CamadaInterface") as CanvasLayer).layer).is_equal(10)
	assert_int(main.get_node("CamadaPausa").process_mode).is_equal(Node.PROCESS_MODE_WHEN_PAUSED)
	assert_int((main.get_node("CamadaPausa") as CanvasLayer).layer).is_equal(50)
	assert_int(main.get_node("CamadaTransicao").process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)
	assert_int((main.get_node("CamadaTransicao") as CanvasLayer).layer).is_equal(100)


func test_percurso_regiao_salao_preluta_luta_resultado_salao() -> void:
	var trocas: Array[StringName] = []
	Fluxo.cena_trocada.connect(func(t: StringName) -> void: trocas.append(t))

	Fluxo.ir_para_regiao(&"regiao_cinza")
	await _esperar_ocioso()
	assert_int(_cena_atual.get_child_count()).is_equal(1)
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)

	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	assert_int(_cena_atual.get_child_count()).is_equal(1)
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)

	var pre_luta := Fluxo.abrir_camada(load("res://cenas/ui/pre_luta.tscn"))
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.INTERFACE)
	assert_int(_interface.get_child_count()).is_equal(1)
	assert_int(_cena_atual.get_child_count()).is_equal(1)

	Fluxo.fechar_camada(pre_luta)
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)

	Fluxo.iniciar_luta(_config_sim())
	await _esperar_ocioso()
	assert_int(_cena_atual.get_child_count()).is_equal(1)
	assert_object(Fluxo.cena()).is_instanceof(Batalha)
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.REDE)

	Fluxo.abrir_camada(load("res://cenas/ui/resultado.tscn"))
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.INTERFACE)

	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	assert_int(_cena_atual.get_child_count()).is_equal(1)
	assert_int(_interface.get_child_count()).is_equal(0)
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)
	assert_array(trocas).is_equal([&"regiao", &"salao", &"luta", &"salao"])


func test_segundo_pedido_durante_transicao_e_recusado() -> void:
	var trocas: Array[StringName] = []
	Fluxo.cena_trocada.connect(func(t: StringName) -> void: trocas.append(t))
	Fluxo.ir_para_salao()
	assert_int(Fluxo.etapa).is_not_equal(Fluxo.Etapa.OCIOSO)
	Fluxo.ir_para_regiao(&"regiao_cinza")
	await _esperar_ocioso()
	await get_tree().process_frame
	assert_array(trocas).is_equal([&"salao"])
	assert_int(_cena_atual.get_child_count()).is_equal(1)


func test_revanche_chama_o_preparador_injetado() -> void:
	var chamadas: Array[int] = [0]
	var original := _config_sim()
	Fluxo.preparar_partida = func(anterior: ConfigPartida) -> ConfigPartida:
		chamadas[0] += 1
		assert_object(anterior).is_same(original)
		return _config_sim()
	Fluxo.iniciar_luta(original)
	await _esperar_ocioso()
	Fluxo.revanche()
	await _esperar_ocioso()
	assert_int(chamadas[0]).is_equal(1)
	assert_object(Fluxo.cena()).is_instanceof(Batalha)
	assert_int(_cena_atual.get_child_count()).is_equal(1)


func test_threaded_load_chega_a_loaded_e_instancia() -> void:
	var caminho := "res://cenas/batalha.tscn"
	assert_int(ResourceLoader.load_threaded_request(caminho, "PackedScene")).is_equal(OK)
	var status := ResourceLoader.THREAD_LOAD_IN_PROGRESS
	for i in 600:
		status = ResourceLoader.load_threaded_get_status(caminho)
		if status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			break
		await get_tree().process_frame
	assert_int(status).is_equal(ResourceLoader.THREAD_LOAD_LOADED)
	var ps := ResourceLoader.load_threaded_get(caminho) as PackedScene
	assert_object(ps).is_not_null()
	var no := ps.instantiate()
	assert_object(no).is_not_null()
	no.free()
