extends Node
## Ferramenta de evidência do juice da luta (etapa 2). Luta de verdade (sem simulação, para o juice ligar), Fumarel
## contra o Novato na Central da Rede, com os momentos roteirizados. Salva em production/qa/evidence/ e imprime os
## números que a foto não mostra (escala do modelo, FOV, offsets do tremor):
## - juice-luta-preparo.webp e juice-luta-golpe.webp: o Fumarel esticado na preparação e achatado ao soltar;
## - juice-luta-pouso.webp: achatado no quadro do pouso de um pulo;
## - juice-luta-critico.webp: soco de FOV e tremor na direção do golpe num crítico;
## - juice-luta-coracao.webp: Energia em 20%, aviso vermelho no pico da batida;
## - juice-luta-fim-round.webp: o flash e o congelamento do KO.
## Rodar sem --headless: godot --path prototipo res://ferramentas/capturar_juice_luta.tscn

var _batalha: Batalha


func _ready() -> void:
	var cat := Dados.para_pasta()
	var colecao := Colecao.new()
	Pasta.aplicar_kit_inicial(colecao, cat)
	var montagem := Montagem.new()
	montagem.scan = ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	montagem.poderes.assign(colecao.poderes_registrados)
	montagem.equipamento_id = colecao.equipamentos[0]
	montagem.local_id = &"central_da_rede"
	var cfg := Pasta.montar_config(montagem, Dados.npc(&"novato"), Sorteio.gerador(5, &"captura"), cat)
	var aj := (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
	aj.intro_local = 0.3
	aj.intro_iniciativa = 0.3
	aj.intro_equipamentos = 0.3
	# O guia de controles da 1ª luta pararia a captura: marca como visto num arquivo à parte, não no do jogador.
	Preferencias.caminho = "user://preferencias_captura.cfg"
	Preferencias.marcar_guia_visto(&"luta")
	_batalha = (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	_batalha.config = cfg
	_batalha.ajustes = aj
	add_child(_batalha)
	get_tree().create_timer(60.0).timeout.connect(func() -> void: get_tree().quit(1))
	await _batalha.round_iniciado
	_roteiro()


func _roteiro() -> void:
	var j := _batalha.jogador
	var i := _batalha.inimigo
	# O Novato fica parado: os momentos são só do Fumarel.
	i.controles_ativos = false
	await _quadros(20)

	# Golpe: esticado na preparação, achatado logo depois.
	var poder := j.poder_atual()
	j.ataque_basico()
	poder = j.poder_atual()
	var preparo := j.tempo_preparo(poder) if poder != null else 0.0
	var modelo := j.get_node("Modelo") as Node3D
	print("preparo do golpe básico: ", preparo)
	await _ate(func() -> bool: return j.tempo_acao() >= maxf(preparo, 0.08) * 0.8)
	print("preparo: escala do modelo = ", modelo.scale)
	await _foto("juice-luta-preparo.png")
	await _ate(func() -> bool: return j.tempo_acao() >= maxf(preparo, 0.08) + 0.03 or j.acao_atual() == "")
	print("golpe: escala do modelo = ", modelo.scale)
	await _foto("juice-luta-golpe.png")
	await _quadros(40)

	# Pouso de um pulo.
	j.pular()
	await _quadros(5)
	await _ate(func() -> bool: return j.is_on_floor())
	await _quadros(2)
	print("pouso: escala do modelo = ", modelo.scale)
	await _foto("juice-luta-pouso.png")
	await _quadros(40)

	# Crítico: o Fumarel acerta o Novato (direção de j para i).
	i.receber_dano(1.0, j)
	i.notificar_atingido(30.0, true, Color(1.0, 0.5, 0.2))
	await _quadros(3)
	print("crítico: fov = ", _batalha.camera.camera.fov, " (luta ", _batalha.camera.fov_luta, ") offsets = ",
			Vector2(_batalha.camera.camera.h_offset, _batalha.camera.camera.v_offset))
	await _foto("juice-luta-critico.png")
	await _quadros(60)

	# Energia baixa: 20% e espera o pico de uma batida.
	j._energia.atual = j.energia_max * 0.2
	await _quadros(5)
	var juice_luta := _batalha.get_node("JuiceLuta") as JuiceLuta
	print("coração batendo: ", juice_luta.batendo())
	await _ate(func() -> bool: return _batalha.hud.batida_perigo > 0.9)
	await _quadros(1)
	await _foto("juice-luta-coracao.png")

	# KO do Novato: congelamento e flash.
	var fim := {"t": false}
	_batalha.round_terminou.connect(func(_n: int, _v: int, _m: StringName) -> void: fim["t"] = true, CONNECT_ONE_SHOT)
	i.receber_dano(i.energia + 10.0, j)
	await _ate(func() -> bool: return bool(fim["t"]))
	await _quadros(1)
	var fl := _batalha.get_node("JuiceLuta/Flash") as ColorRect
	print("fim de round: time_scale = ", Engine.time_scale, " flash = ", snappedf(fl.color.a, 0.01))
	await _foto("juice-luta-fim-round.png")
	await get_tree().create_timer(1.0, true, false, true).timeout
	get_tree().quit()


func _quadros(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _ate(condicao: Callable, limite := 600) -> void:
	for k in limite:
		if condicao.call():
			return
		await get_tree().process_frame
	push_warning("condição não chegou em %d quadros" % limite)


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var caminho := ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/" + nome)
	print("foto ", nome, ": ", get_viewport().get_texture().get_image().save_webp(Captura.webp(caminho), true,
			Captura.QUALIDADE))
