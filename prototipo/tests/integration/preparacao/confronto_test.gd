extends GdUnitTestSuite
## Preparação como confronto (2026-12-22): as criaturas ficam em pé num lugar livre de cada arena. (O foco da barra da
## Formação é testado em salao_pasta_pre_luta_test.gd.)

const ARENAS: Array[String] = ["bosque_sussurrante", "caldeira_rubra", "central_da_rede", "dunas_vidro",
	"jardim_condutores", "patio_primeiro_eco", "pedreira_viva", "terraco_mares"]


func test_criatura_fica_fora_de_obstaculos_e_perigos_em_toda_arena() -> void:
	for nome in ARENAS:
		var arena := (load("res://cenas/arenas/%s.tscn" % nome) as PackedScene).instantiate() as Arena
		add_child(arena)
		var resumo := arena.resumo()
		var lugar := LadoConfronto.lugar_livre(resumo)
		for chave: String in ["obstaculos", "perigos"]:
			for o: Dictionary in resumo[chave]:
				var folga := (lugar["ponto"] as Vector2).distance_to(o["posicao"]) - float(o["raio"])
				assert_float(folga).override_failure_message("%s: folga %.2f" % [nome, folga]).is_greater(0.6)
		arena.free()
