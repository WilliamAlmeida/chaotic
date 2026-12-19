extends GdUnitTestSuite
## Salvar e carregar pelo jogo (salvar-e-carregar.md, AC 11–13): voltar ao Salão pelo Nó (Portal) grava o save;
## carregar devolve a Pasta, o último Nó e o período iguais. O fim de uma luta da Rede também grava.
## Usa um caminho de teste em user:// (nunca o save real) e apaga ao terminar.

const Fabrica := preload("res://tests/unit/salvar/fabrica_estado.gd")
const CAMINHO := "user://teste_salvar_portal.json"

var _raiz: Node
var _salvos: Array[StringName] = []


func before_test() -> void:
	Jogo.novo_jogo(42)
	Jogo.ativar_salvamento(CAMINHO).apagar()
	_salvos.clear()
	Fluxo.jogo_salvo.connect(_ao_salvar)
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
	Fluxo.jogo_salvo.disconnect(_ao_salvar)
	Fluxo.limpar_moldura()
	Fluxo.fades_zero = false
	_raiz.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.salvamento.apagar()
	Jogo.salvamento = null
	Jogo.novo_jogo(0)


func _ao_salvar(motivo: StringName, erro: Error) -> void:
	if erro == OK:
		_salvos.append(motivo)


func _esperar_ocioso() -> void:
	for i in 900:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			break
	await get_tree().process_frame


func test_voltar_pelo_no_salva_e_carregar_devolve_pasta_no_e_periodo(timeout := 120000) -> void:
	# Pasta com uma carta escaneada, um poder novo e uma Formação; o mundo já virou de período uma vez.
	Jogo.registrar_scan(Fabrica.scan(&"fumarel", &"auge", 40, 1765500000))
	Jogo.registrar_poderes([&"poder_de_teste"] as Array[StringName])
	var m := Montagem.new()
	m.scan = Jogo.estado.colecao.scans.back()
	m.poderes.assign([&"poder_de_teste"])
	Jogo.salvar_montagem(m)
	Jogo.relogio.descansar()
	Jogo.registrar_no(&"central")
	Fluxo.ir_para_regiao(&"teralume", &"central")
	await _esperar_ocioso()
	var mundo := Fluxo.cena() as MundoTeralume
	assert_object(mundo).is_not_null()
	assert_array(_salvos).is_empty()
	assert_bool(Jogo.salvamento.existe()).is_false()
	# Volta pelo Nó da Rocha: chega ao Salão e salva.
	var no: NoTeralume = mundo.nos[&"rocha"]
	mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, no.global_position + no.global_basis.z * 1.2))
	await get_tree().physics_frame
	await get_tree().physics_frame
	mundo.voltar_ao_salao()
	await _esperar_ocioso()
	assert_object(Fluxo.cena() as Salao).is_not_null()
	assert_array(_salvos).contains_exactly([&"salao"])
	assert_bool(Jogo.salvamento.existe()).is_true()
	var antes: EstadoJogo = Jogo.estado.duplicate_deep()

	# Outro jogo na memória; carregar traz tudo de volta.
	Jogo.novo_jogo(1)
	assert_int(Jogo.estado.colecao.scans.size()).is_not_equal(antes.colecao.scans.size())
	assert_bool(Jogo.carregar_jogo()).is_true()
	# O tempo de jogo segue contando entre o save (na chegada) e a cópia `antes` (alguns quadros depois).
	assert_float(Jogo.estado.tempo_jogo).is_greater(0.0).is_less_equal(antes.tempo_jogo)
	antes.tempo_jogo = Jogo.estado.tempo_jogo
	assert_array(Fabrica.diferencas(antes, Jogo.estado)).is_empty()
	assert_str(String(Jogo.estado.ultimo_no)).is_equal("rocha")
	assert_str(String(Jogo.relogio.periodo())).is_equal(String(antes.periodo))
	assert_bool(Pasta.mesma_carta(Jogo.estado.colecao.scans.back(), antes.colecao.scans.back())).is_true()
	assert_array(Jogo.estado.colecao.poderes_registrados).contains([&"poder_de_teste"])
	assert_array(Jogo.montagem_atual().poderes).contains_exactly([&"poder_de_teste"])


func test_fim_de_luta_da_rede_salva_a_vitoria() -> void:
	var partida := ConfigPartida.new()
	partida.jogador = Dados.gerar_loadout_ia()
	partida.inimigo = Dados.gerar_loadout_ia(partida.jogador.monstro)
	partida.local = Dados.catalogo.locais[0]
	partida.npc = Dados.npc(&"novato")
	Fluxo.iniciar_luta(partida)
	await _esperar_ocioso()
	_salvos.clear()
	var batalha: Batalha = Fluxo.cena()
	batalha.terminou.emit(true, {"vencedor": "a", "perdedor": "b", "local": "x", "tempo": 1.0,
			"motivo": "derrota", "energia_restante": 1.0})
	assert_array(_salvos).contains_exactly([&"luta"])
	var lido := Jogo.salvamento.carregar()
	assert_array(lido.npcs_vencidos).contains([&"novato"])


func test_luta_de_treino_nao_salva() -> void:
	var partida := ConfigPartida.new()
	partida.jogador = Dados.gerar_loadout_ia()
	partida.inimigo = Dados.gerar_loadout_ia(partida.jogador.monstro)
	partida.local = Dados.catalogo.locais[0]
	partida.modo_treino = true
	Fluxo.iniciar_luta(partida)
	await _esperar_ocioso()
	_salvos.clear()
	var batalha: Batalha = Fluxo.cena()
	batalha.terminou.emit(true, {"vencedor": "a", "perdedor": "b", "local": "x", "tempo": 1.0,
			"motivo": "derrota", "energia_restante": 1.0})
	assert_array(_salvos).is_empty()
