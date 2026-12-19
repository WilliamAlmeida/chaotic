extends GdUnitTestSuite
## Estações do Salão travadas no jogo novo (playtest de 2026-12-19): Acervo, Desafiar e Treino só abrem depois do
## primeiro scan; a Saída sempre abre.


func _colecao(com_scan: bool) -> Colecao:
	var c := Colecao.new()
	if com_scan:
		var s := ScanDados.new()
		s.especie_id = &"fumarel"
		c.scans.append(s)
	return c


func test_sem_scan_acervo_desafiar_e_treino_ficam_travados() -> void:
	var c := _colecao(false)
	for e: StringName in [Salao.ESTACAO_PASTA, Salao.ESTACAO_DESAFIAR, Salao.ESTACAO_TREINO]:
		assert_bool(Salao.estacao_liberada(e, c)).is_false()


func test_saida_sempre_abre() -> void:
	assert_bool(Salao.estacao_liberada(Salao.ESTACAO_SAIDA, _colecao(false))).is_true()


func test_com_um_scan_tudo_abre() -> void:
	var c := _colecao(true)
	for e: StringName in [Salao.ESTACAO_PASTA, Salao.ESTACAO_DESAFIAR, Salao.ESTACAO_TREINO, Salao.ESTACAO_SAIDA]:
		assert_bool(Salao.estacao_liberada(e, c)).is_true()
