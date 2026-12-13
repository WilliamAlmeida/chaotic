extends GdUnitTestSuite
## DicaRevanche (melhorias P5, 2026-12-13): a dica da derrota vem do motivo do último round e do estilo do rival.


func _npc() -> NpcDados:
	var n := NpcDados.new()
	n.nome = "Duelista da Pedreira"
	n.estilo = "Cauteloso: guarda a distância."
	return n


func test_queda_da_arena_vira_dica_de_borda_e_estilo_do_rival() -> void:
	var t := DicaRevanche.texto("ring_out", _npc())
	assert_str(t).contains("bordas")
	assert_str(t).contains("Como Duelista da Pedreira luta: Cauteloso")


func test_nocaute_so_traz_o_estilo() -> void:
	assert_str(DicaRevanche.texto("ko", _npc())).is_equal("Como Duelista da Pedreira luta: Cauteloso: guarda a distância.")


func test_sem_rival_e_sem_motivo_sugere_trocar_a_pasta() -> void:
	assert_str(DicaRevanche.texto("ko", null)).contains("Pré-luta")
