extends GdUnitTestSuite
## Opções de "Oponente faz" da Sala de Treino (ConfigTreino): cada IA leva o NPC certo para a partida, a IA difícil
## é a do rival mais forte da escada e os nomes cobrem todas as opções.


func _aj() -> AjustesFluxo:
	return Dados.ajustes(&"fluxo") as AjustesFluxo


func _config(comportamento: ConfigTreino.Comportamento) -> ConfigTreino:
	var c := ConfigTreino.new()
	c.monstro_id = &"fumarel"
	c.oponente_id = StringName((Dados.catalogo.monstros[1] as MonstroDados).id)
	c.local_id = StringName((Dados.catalogo.locais[0] as LocalDados).id)
	c.comportamento = comportamento
	return c


func test_nomes_cobrem_todas_as_opcoes_sem_quebra_de_linha() -> void:
	# Arrange
	var total := ConfigTreino.Comportamento.size()
	# Act
	var nomes := ConfigTreino.NOMES_COMPORTAMENTO
	# Assert
	assert_int(nomes.size()).is_equal(total)
	for nome in nomes:
		assert_bool(nome.contains("\n")).is_false()
	assert_str(nomes[ConfigTreino.Comportamento.IA]).is_equal("IA do Novato")


func test_ia_dificil_leva_o_npc_dificil_dos_ajustes() -> void:
	# Arrange
	var c := _config(ConfigTreino.Comportamento.IA_DIFICIL)
	# Act
	var partida := c.montar_partida(7)
	# Assert
	assert_object(partida.npc).is_not_null()
	assert_str(partida.npc.id).is_equal(String(_aj().npc_ia_dificil_treino))
	assert_bool(c.usa_ia()).is_true()


func test_ia_dificil_e_mais_forte_que_a_do_novato() -> void:
	# Arrange
	var novato := _config(ConfigTreino.Comportamento.IA).npc_da_ia(_aj())
	var dificil := _config(ConfigTreino.Comportamento.IA_DIFICIL).npc_da_ia(_aj())
	# Act + Assert: mais alto na escada e pensa mais rápido.
	assert_str(novato.id).is_equal(String(_aj().npc_ia_treino))
	assert_int(dificil.posicao_escada).is_greater(novato.posicao_escada)
	assert_float(dificil.pensar_max).is_less(novato.pensar_max)


func test_ia_dificil_e_o_ultimo_degrau_da_escada() -> void:
	# Arrange
	var ordem := Dados.npcs_em_ordem()
	# Act
	var dificil := _config(ConfigTreino.Comportamento.IA_DIFICIL).npc_da_ia(_aj())
	# Assert
	assert_object(dificil).is_same(ordem[ordem.size() - 1])


func test_bonecos_nao_levam_npc() -> void:
	for comp: ConfigTreino.Comportamento in [ConfigTreino.Comportamento.PARADO, ConfigTreino.Comportamento.ESQUIVA]:
		# Arrange
		var c := _config(comp)
		# Act
		var partida := c.montar_partida(1)
		# Assert
		assert_object(partida.npc).is_null()
		assert_bool(c.usa_ia()).is_false()
