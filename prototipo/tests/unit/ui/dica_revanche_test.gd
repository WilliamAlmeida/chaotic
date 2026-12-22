extends GdUnitTestSuite
## DicaRevanche (melhorias P5, 2026-12-13): a dica da derrota vem do motivo do último round e do conselho contra o rival.


func _npc() -> NpcDados:
	var n := NpcDados.new()
	n.nome = "Duelista da Pedreira"
	n.estilo = "Cauteloso: guarda a distância. Prefira golpes rápidos."
	return n


func test_queda_da_arena_vira_dica_de_borda_e_conselho() -> void:
	var t := DicaRevanche.texto("ring_out", _npc())
	assert_str(t).contains("bordas")
	assert_str(t).contains("Prefira golpes rápidos.").not_contains("Cauteloso")


func test_motivo_que_a_batalha_manda_na_queda_tambem_vira_dica_de_borda() -> void:
	var b: Batalha = auto_free(Batalha.new())
	assert_str(DicaRevanche.texto(b._motivo_texto(&"ring_out"), _npc())).contains("bordas")


func test_nocaute_so_traz_o_conselho() -> void:
	assert_str(DicaRevanche.texto("ko", _npc())).is_equal("Prefira golpes rápidos.")


func test_sem_rival_e_sem_motivo_sugere_trocar_a_pasta() -> void:
	assert_str(DicaRevanche.texto("ko", null)).contains("Pré-luta")
