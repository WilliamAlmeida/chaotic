extends GdUnitTestSuite
## PalcoResultado: no fim da luta a arena vira o fundo do Resultado, com a criatura do jogador inteira na metade direita
## da tela, sem HUD nem rival.


func _batalha(especie: StringName, local: String) -> Batalha:
	var rng := Sorteio.gerador(7, &"teste")
	var cfg := ConfigPartida.new()
	cfg.jogador = Dados.gerar_loadout_ia(null, rng)
	cfg.jogador.monstro = Dados.monstro(especie)
	cfg.inimigo = Dados.gerar_loadout_ia(cfg.jogador.monstro, rng)
	cfg.local = load("res://dados/locais/%s.tres" % local) as LocalDados
	cfg.semente = 7
	cfg.simulacao = true
	var b := (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	b.config = cfg
	add_child(b)
	auto_free(b)
	return b


func test_criatura_fica_na_metade_direita_em_toda_arena() -> void:
	for local: String in ["bosque_sussurrante", "caldeira_rubra", "central_da_rede", "dunas_vidro", "jardim_condutores",
			"patio_primeiro_eco", "pedreira_viva", "terraco_mares"]:
		# Arrange
		var b := _batalha(&"fumarel", local)
		await get_tree().physics_frame
		await get_tree().physics_frame
		# Act
		PalcoResultado.criar(b, true)
		await get_tree().process_frame
		# Assert
		var camera := get_viewport().get_camera_3d()
		var tela := get_viewport().get_visible_rect().size
		assert_bool(b.hud.visible).is_false()
		assert_bool(b.inimigo.visible).is_false()
		var p := camera.unproject_position(b.jogador.centro())
		assert_float(p.x / tela.x).override_failure_message("%s: x %.2f" % [local, p.x / tela.x]).is_between(0.55, 0.92)
		assert_float(p.y / tela.y).override_failure_message("%s: y %.2f" % [local, p.y / tela.y]).is_between(0.2, 0.85)
		assert_str(b.arena.perigo_em(b.jogador.global_position)).is_empty()
		b.queue_free()
		await get_tree().process_frame


func test_queda_da_arena_volta_para_o_palco() -> void:
	# Quem perdeu por cair da arena aparece de novo em cima do chão.
	var b := _batalha(&"aerisca", "patio_primeiro_eco")
	await get_tree().physics_frame
	await get_tree().physics_frame
	b.jogador.global_position = Vector3(40, -30, 0)
	PalcoResultado.criar(b, false)
	assert_float(b.jogador.global_position.y).is_between(-0.7, 0.7)
	assert_bool(b.jogador.is_physics_processing()).is_false()
