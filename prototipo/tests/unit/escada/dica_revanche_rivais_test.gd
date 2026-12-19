extends GdUnitTestSuite
## A dica de revanche (DicaRevanche) cobre os seis rivais da escada (plano de finalização v1, F1): cada um tem o
## estilo com o conselho, e a dica mais longa (com a frase do motivo) cabe nas 4 linhas do Resultado.

## Caracteres que cabem nas 4 linhas da dica do Resultado (22 px, ~65 por linha). Origem: medida na captura.
const MAX_CARACTERES := 250


func test_dica_de_cada_rival_traz_o_estilo_e_cabe() -> void:
	for npc in Dados.npcs_em_ordem():
		for motivo: String in ["ko", "ring_out", "tempo", "desempate"]:
			var t := DicaRevanche.texto(motivo, npc)
			assert_str(t).override_failure_message(npc.id).contains("Como %s luta:" % npc.nome)
			assert_str(t).contains(npc.estilo.get_slice(".", 1).strip_edges())
			assert_int(t.length()).override_failure_message("%s/%s: %d" % [npc.id, motivo, t.length()]) \
					.is_less_equal(MAX_CARACTERES)
