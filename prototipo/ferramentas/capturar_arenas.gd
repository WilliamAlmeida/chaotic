extends Node
## Capturas das arenas (evidência do cenário): para cada Local sobe uma luta de verdade e grava
## três PNG com o prefixo arena-v3-<local>-:
##   a-luta      a câmera da luta como o jogador vê no início do round;
##   b-luta-180  a mesma câmera girada 180 graus;
##   c-aerea     vista aérea aberta, sem HUD;
##   d-longe     oponente na distância máxima (38 m), com um aviso de golpe no chão;
##   e-colado    oponente colado no jogador (2,2 m), com um aviso de golpe no chão.
##   godot --path prototipo res://ferramentas/capturar_arenas.tscn -- --saida=C:/pasta [--local=caldeira_rubra]
## Precisa de janela (não use --headless).

const LOCAIS: Array[String] = ["caldeira_rubra", "bosque_sussurrante", "dunas_vidro", "jardim_condutores",
	"patio_primeiro_eco", "pedreira_viva", "terraco_mares", "central_da_rede"]
## Posição e campo de visão da vista aérea.
const POSICAO_AEREA := Vector3(0.0, 46.0, 66.0)
const FOV_AEREA := 55.0

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas")
	var so := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--local="):
			so = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	for id in LOCAIS:
		if so.is_empty() or so == id:
			await _capturar_local(id)
	get_tree().quit()


func _capturar_local(id: String) -> void:
	var rng := Sorteio.gerador(7, &"captura")
	var cfg := ConfigPartida.new()
	cfg.jogador = Dados.gerar_loadout_ia(null, rng)
	cfg.inimigo = Dados.gerar_loadout_ia(cfg.jogador.monstro, rng)
	cfg.local = Dados.local(StringName(id))
	cfg.semente = 7
	cfg.simulacao = true
	var aj := (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
	aj.intro_local = 0.2
	aj.intro_iniciativa = 0.2
	aj.intro_equipamentos = 0.2
	var batalha := (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	batalha.config = cfg
	batalha.ajustes = aj
	add_child(batalha)
	await batalha.round_iniciado
	# Os dois parados no lugar de início: a foto é do cenário.
	batalha.jogador.controles_ativos = false
	batalha.inimigo.controles_ativos = false
	await get_tree().create_timer(1.4).timeout
	_acender_efeitos(batalha)
	await _quadros(4)
	await _salvar("arena-v3-%s-a-luta.png" % id)
	await _medir_desenho(id, batalha)

	await _posicionar(batalha, Vector3(0.0, 0.2, 19.0), Vector3(0.0, 0.2, -19.0), 3.0)
	await _salvar("arena-v3-%s-d-longe.png" % id)
	await _posicionar(batalha, Vector3(0.0, 0.2, 9.0), Vector3(1.6, 0.2, 6.9), 2.2)
	await _salvar("arena-v3-%s-e-colado.png" % id)
	await _posicionar(batalha, Vector3(0.0, 0.2, 9.0), Vector3(0.0, 0.2, -9.0), 0.0)

	batalha.camera.travada = false
	batalha.camera.yaw += PI
	await _quadros(8)
	await _salvar("arena-v3-%s-b-luta-180.png" % id)

	batalha.hud.visible = false
	var aerea := Camera3D.new()
	aerea.fov = FOV_AEREA
	batalha.add_child(aerea)
	aerea.look_at_from_position(POSICAO_AEREA, Vector3(0.0, 2.0, -6.0))
	aerea.make_current()
	await _quadros(8)
	await _salvar("arena-v3-%s-c-aerea.png" % id)
	batalha.queue_free()
	await _quadros(4)


## Põe os dois lutadores nos pontos dados (a câmera ainda os segue), acende um aviso de golpe de `raio_aviso`
## sob o oponente (0 = sem aviso) e espera a câmera assentar.
func _posicionar(batalha: Batalha, a: Vector3, b: Vector3, raio_aviso: float) -> void:
	batalha.jogador.global_position = a
	batalha.inimigo.global_position = b
	var d := a - b
	batalha.inimigo.rotation.y = atan2(-d.x, -d.z) + PI
	batalha.jogador.rotation.y = atan2(d.x, d.z) + PI
	if raio_aviso > 0.0:
		Efeitos.telegrafo(batalha, Vector3(b.x, 0.05, b.z), raio_aviso, Color(1.0, 0.3, 0.2), 6.0)
	await _quadros(50)


## Imprime quantas chamadas de desenho o cenário (paisagem, borda, clima, céu) acrescenta à vista da luta.
func _medir_desenho(id: String, batalha: Batalha) -> void:
	var com := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var primitivas := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var escondidos: Array[Node3D] = []
	for nome: String in ["Paisagem", "Borda", "Clima", "Ceu"]:
		var no := batalha.arena.get_node_or_null(nome) as Node3D
		if no != null:
			no.visible = false
			escondidos.append(no)
	await _quadros(3)
	var sem := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var primitivas_sem := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	for no in escondidos:
		no.visible = true
	await _quadros(3)
	print("Desenho %s: %d chamadas (%d sem cenário, +%d); %d primitivas (+%d)" % [id, com, sem, com - sem, primitivas,
		primitivas - primitivas_sem])


## Efeitos que só aparecem de vez em quando (raio, arcos elétricos): acende na hora da foto.
func _acender_efeitos(batalha: Batalha) -> void:
	for no in batalha.arena.find_children("*", "Tempestade", true, false):
		(no as Tempestade).disparar(-PI * 0.5 - 0.35)
	for no in batalha.arena.find_children("*", "ArcoEletrico", true, false):
		(no as ArcoEletrico).acender(3.0)


func _salvar(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)
	print("Captura: ", _pasta.path_join(nome))


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame
