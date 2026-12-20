extends GdUnitTestSuite
## Resultado da 1ª vitória com o próximo rival ainda não encontrado na região dele (plano de finalização v1, H1): no
## lugar de "NOVO ADVERSÁRIO / Destravado", a linha mostra a silhueta e a pista de onde procurá-lo. Já conhecido,
## continua "NOVO ADVERSÁRIO".

const CENA := "res://cenas/ui/resultado.tscn"

var _tela: TelaResultado


func before_test() -> void:
	Jogo.novo_jogo(5)
	Jogo.registrar_vitoria(Dados.npc(&"novato"))


func after_test() -> void:
	if is_instance_valid(_tela):
		_tela.free()
	Jogo.novo_jogo(0)


func _mostrar() -> PanelContainer:
	var cfg := ConfigPartida.new()
	cfg.npc = Dados.npc(&"novato")
	var r := ResultadoLuta.new()
	r.vitoria_jogador = true
	r.rounds = "2-0"
	r.tempo = 60.0
	r.config = cfg
	r.primeira_vitoria = true
	r.local_ganho = cfg.npc.local
	_tela = (load(CENA) as PackedScene).instantiate() as TelaResultado
	add_child(_tela)
	_tela.mostrar(r)
	return _tela.get_node(^"%NovoAdversario") as PanelContainer


func _textos(no: Node) -> String:
	var r := PackedStringArray()
	for l in no.find_children("*", "Label", true, false):
		r.append((l as Label).text)
	return " | ".join(r)


func _miniatura(no: Node) -> MiniaturaRival:
	var m := no.find_children("*", "MiniaturaRival", true, false)
	return m[0] as MiniaturaRival if not m.is_empty() else null


func test_proximo_desconhecido_mostra_a_pista() -> void:
	var linha := _mostrar()
	assert_str(_textos(linha)).contains("PRÓXIMO RIVAL").contains("Procure na Colmeia de Rocha") \
		.not_contains("Destravado")
	assert_int(_miniatura(linha).estado).is_equal(MiniaturaRival.Estado.BLOQUEADO)


func test_proximo_conhecido_continua_novo_adversario() -> void:
	Jogo.conhecer_rival(Dados.npc(&"duelista"))
	var linha := _mostrar()
	assert_str(_textos(linha)).contains("NOVO ADVERSÁRIO").contains("Destravado")
	assert_int(_miniatura(linha).estado).is_equal(MiniaturaRival.Estado.DISPONIVEL)
