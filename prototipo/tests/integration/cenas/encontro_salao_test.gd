extends GdUnitTestSuite
## Encontro com o Novato no Salão: o primeiro desafio abre a conversa com a cena; no fim ela pede a luta, uma vez só.

var _salao: Salao


func before_test() -> void:
	OuvinteCenas.forcar = true
	Jogo.novo_jogo(7)
	_salao = (load("res://cenas/salao.tscn") as PackedScene).instantiate() as Salao
	add_child(_salao)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)


func after_test() -> void:
	OuvinteCenas.forcar = false
	_salao.free()


## Conversa até o fim (ou sai com B) e deixa a câmera voltar. Devolve o que o `acabou` disse: [vezes, completa].
func _conversar(ate_o_fim: bool) -> Array:
	var disse := [0, false]
	_salao.encontro.acabou.connect(func(_n: NpcDados, completa: bool) -> void:
		disse[0] += 1
		disse[1] = completa)
	var conversa := _salao.camada_aberta() as ConversaRival
	var d := _salao.encontro.diretor
	assert_int(conversa.total()).is_equal(d.cena.planos.size())
	if ate_o_fim:
		for i in conversa.total() * 2:
			conversa.avancar()
	else:
		conversa.encerrar(false)
	d._process(DiretorCena.VOLTA_CONVERSA + 0.1)
	return disse


func test_primeiro_desafio_conversa_e_depois_pede_a_luta() -> void:
	var novato := Dados.npc(&"novato")
	assert_bool(_salao.encontro.tentar(novato)).is_true()
	assert_bool(_salao.explorador.protegido).is_true()
	assert_bool(_salao.encontro.diretor.camera.current).is_true()
	assert_array(_conversar(true)).is_equal([1, true])
	assert_bool(_salao.explorador.protegido).is_false()
	assert_bool(_salao.camera.camera.current).is_true()
	assert_bool((_salao.get_node(^"HUD") as CanvasLayer).visible).is_true()
	assert_bool(Entrada.em(Entrada.Contexto.EXPLORACAO)).is_true()
	assert_array(Jogo.estado.cenas_vistas).contains([&"encontro_novato"])
	assert_bool(_salao.encontro.tentar(novato)).is_false()


func test_campea_conta_o_que_viu_antes_da_ultima_luta_uma_vez() -> void:
	var campea := Dados.npc(&"campeao")
	assert_bool(_salao.encontro.tentar(campea)).is_true()
	assert_str(String(_salao.encontro.diretor.cena.id)).is_equal("ultima_luta")
	assert_array(_conversar(true)).is_equal([1, true])
	assert_array(Jogo.estado.cenas_vistas).contains([&"ultima_luta"])
	assert_bool(_salao.encontro.tentar(campea)).is_false()


func test_sair_no_meio_nao_pede_a_luta() -> void:
	_salao.encontro.tentar(Dados.npc(&"novato"))
	assert_array(_conversar(false)).is_equal([1, false])


func test_vencido_ou_com_acampamento_vai_direto_para_a_luta() -> void:
	assert_bool(_salao.encontro.tentar(Dados.npc(&"duelista"))).is_false()
	Jogo.estado.npcs_vencidos.append(&"novato")
	assert_bool(_salao.encontro.tentar(Dados.npc(&"novato"))).is_false()
