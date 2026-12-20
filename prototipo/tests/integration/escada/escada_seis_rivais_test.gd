extends GdUnitTestSuite
## Escada com os seis rivais (plano de finalização v1, F1): as seis linhas cabem na tela com o painel inteiro à vista,
## o subtítulo conta os vencidos e o D-pad desce da 1ª à 6ª linha.

var _tela: EscadaRede


func after_test() -> void:
	if is_instance_valid(_tela):
		_tela.free()


func _abrir(vencidos: Array[StringName]) -> EscadaRede:
	_tela = (load("res://cenas/ui/escada_rede.tscn") as PackedScene).instantiate() as EscadaRede
	add_child(_tela)
	var ordem := Dados.npcs_em_ordem()
	# Todos conhecidos (H1): aqui só a ordem das vitórias importa.
	var todos: Array[StringName] = []
	for npc in ordem:
		todos.append(StringName(npc.id))
	_tela.mostrar(ordem, vencidos, EscadaNpcs.proximo(ordem, vencidos), todos)
	return _tela


func test_seis_linhas_cabem_na_tela() -> void:
	var tela := _abrir([&"novato", &"duelista"] as Array[StringName])
	for i in 3:
		await get_tree().process_frame
	var visivel := tela.get_viewport_rect()
	var ordem := Dados.npcs_em_ordem()
	assert_int(ordem.size()).is_equal(6)
	for npc in ordem:
		var r := tela.botao(npc).get_global_rect()
		assert_bool(visivel.encloses(r)).override_failure_message("%s fora da tela: %s" % [npc.id, r]).is_true()
	var ultimo := tela.botao(ordem[ordem.size() - 1])
	assert_float(ultimo.get_global_rect().end.y).is_less(visivel.end.y - 150.0)


func test_subtitulo_conta_os_vencidos_e_requisito_da_campea() -> void:
	var tela := _abrir([&"novato", &"duelista"] as Array[StringName])
	var achou := false
	for l in tela.find_children("*", "Label", true, false):
		if (l as Label).text.begins_with("Vencidos: 2 de 6"):
			achou = true
	assert_bool(achou).is_true()
	var campea := Dados.npc(&"campeao")
	assert_str(tela.texto_linha(campea)).contains("Bloqueado").contains("Desafio final")
	# Cada bloqueado cita o rival imediatamente anterior a ele.
	assert_str(tela.texto_linha(Dados.npc(&"vigia"))).contains("Vença a Andarilha das Dunas")
	assert_str(tela.texto_linha(Dados.npc(&"mestre"))).contains("Vença o Vigia do Santuário")
	assert_str(tela.texto_linha(campea)).contains("Vença o Mestre das Marés")


func test_d_pad_desce_ate_a_ultima_linha() -> void:
	var tela := _abrir([] as Array[StringName])
	await get_tree().process_frame
	var ordem := Dados.npcs_em_ordem()
	for i in range(1, ordem.size()):
		assert_object(tela.botao(ordem[i - 1]).find_valid_focus_neighbor(SIDE_BOTTOM)).is_same(tela.botao(ordem[i]))
