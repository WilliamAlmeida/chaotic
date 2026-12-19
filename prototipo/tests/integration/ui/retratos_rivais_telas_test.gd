extends GdUnitTestSuite
## Rivais com rosto nas telas (plano de finalização v1, G1): a faixa do oponente da Preparação e o balão do Resultado
## mostram o retrato do rival, não só o nome e a criatura.

var _tela: Node


func after_test() -> void:
	if is_instance_valid(_tela):
		_tela.free()


func test_faixa_do_oponente_mostra_o_rival_e_a_criatura() -> void:
	var faixa := (load("res://cenas/ui/pasta/faixa_oponente.tscn") as PackedScene).instantiate() as FaixaOponente
	_tela = faixa
	add_child(faixa)
	var npc := Dados.npc(&"andarilha")
	var especie := Dados.monstro(npc.monstro.especie_id)
	faixa.mostrar(npc, especie, [npc.local, npc.local] as Array[LocalDados], 2)
	assert_object(faixa.retrato().npc).is_same(npc)
	assert_bool(faixa.retrato().tem_retrato()).is_true()
	assert_object((faixa.get_node("%Imagem") as TextureRect).texture).is_not_null()


func test_resultado_mostra_quem_fala() -> void:
	var tela := (load("res://cenas/ui/resultado.tscn") as PackedScene).instantiate() as TelaResultado
	_tela = tela
	add_child(tela)
	var npc := Dados.npc(&"campeao")
	var cfg := ConfigPartida.new()
	cfg.npc = npc
	var r := ResultadoLuta.new()
	r.vitoria_jogador = false
	r.rounds = "0-2"
	r.tempo = 60.0
	r.config = cfg
	tela.mostrar(r)
	var imagem := tela.get_node("%Imagem") as TextureRect
	assert_object(imagem.texture).is_same(RetratoDuelista.textura(npc, "rosto"))
	assert_object((tela.get_node("%Criatura") as TextureRect).texture).is_not_null()
