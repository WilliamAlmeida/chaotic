extends Node
## Evidência da tela de Resultado (fluxo-de-cenas R6, R9): vitória sobre o Novato (placar 2-1, fala do NPC,
## carta de Cenário ganha e Duelista destravado) e derrota para o Duelista (placar 0-2, fala de vitória dele).
## Grava resultado-vitoria.webp, resultado-vitoria-sem-recompensa.webp, resultado-vitoria-recompensas.webp e resultado-derrota.webp. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_resultado.tscn -- --saida=C:/caminho/production/qa/evidence
## Sem --saida, grava em production/qa/evidence do repositório.

const CENA_RESULTADO := "res://cenas/ui/resultado.tscn"

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida=") or arg.begins_with("--pasta="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(60.0).timeout.connect(func() -> void: get_tree().quit(1))
	var fundo := ColorRect.new()
	fundo.color = Color("#2a3a4a")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	var camada := CanvasLayer.new()
	add_child(camada)
	camada.add_child(fundo)

	var novato := Dados.npc(&"novato")
	var vitoria := _resultado(true, "2-1", 107.0, novato)
	vitoria.primeira_vitoria = true
	vitoria.local_ganho = novato.local
	await _foto(camada, vitoria, "resultado-vitoria.png")
	# 2ª etapa da mesma vitória: as recompensas em destaque.
	await _foto(camada, vitoria, "resultado-vitoria-recompensas.png", true)

	# Revanche já vencida: sem carta nem adversário novo, o painel encolhe (playtest 2026-12-19).
	await _foto(camada, _resultado(true, "2-0", 112.0, novato), "resultado-vitoria-sem-recompensa.png")

	var derrota := _resultado(false, "0-2", 74.0, Dados.npc(&"duelista"))
	# Melhorias P5: a derrota mostra a dica de revanche (aqui, caiu da arena no round decisivo).
	derrota.motivo = "ring_out"
	await _foto(camada, derrota, "resultado-derrota.png")
	get_tree().quit()


func _resultado(vitoria: bool, rounds: String, tempo: float, npc: NpcDados) -> ResultadoLuta:
	var cfg := ConfigPartida.new()
	cfg.npc = npc
	var r := ResultadoLuta.new()
	r.vitoria_jogador = vitoria
	r.rounds = rounds
	r.tempo = tempo
	r.config = cfg
	return r


func _foto(camada: CanvasLayer, r: ResultadoLuta, nome: String, recompensas := false) -> void:
	var tela := (load(CENA_RESULTADO) as PackedScene).instantiate() as TelaResultado
	camada.add_child(tela)
	tela.mostrar(r)
	if recompensas:
		for i in 60:
			await get_tree().process_frame
		tela.ver_recompensas()
	for i in 180:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)
	print("Captura: ", nome)
	tela.queue_free()
	await get_tree().process_frame
