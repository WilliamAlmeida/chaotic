extends Node
## Gera os retratos dos rivais (plano de finalização v1, G1): para cada NPC da escada e pessoa do Salão, a FiguraDuelista parada na pose
## de espera, com a luz dos retratos de criatura (cenas/ui/retrato_monstro.tscn), fundo transparente:
##   res://ui/duelistas/<id>_rosto.webp (busto, LADO x LADO) e <id>_corpo.webp (corpo inteiro, LADO x ALTURA_CORPO).
## Rodar sem --headless (o GL Compatibility precisa de janela), e depois --import:
##   godot --path prototipo res://ferramentas/gerar_retratos_rivais.tscn
## Rodar de novo quando um visual (dados/npcs/visuais) mudar.

## Pessoas do Salão que não são rivais (NpcSalaoDados).
const SALAO := "res://dados/npcs/salao/"
const LADO := 384
const ALTURA_CORPO := 512
const QUALIDADE := 0.88
## Momento da espera usado na foto (s): fora do gesto pequeno de todos os rivais.
const TEMPO_POSE := 2.0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RetratoDuelista.PASTA))
	var npcs := Dados.npcs_em_ordem().duplicate()
	for arquivo in DirAccess.get_files_at(SALAO):
		npcs.append(load(SALAO + arquivo) as NpcDados)
	for npc in npcs:
		for enq: String in ["rosto", "corpo"]:
			await _gerar(npc, enq)
	get_tree().quit()


func _gerar(npc: NpcDados, enq: String) -> void:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = Vector2i(LADO, LADO if enq == "rosto" else ALTURA_CORPO)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var amb := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.6, 0.75)
	env.ambient_light_energy = 0.55
	amb.environment = env
	vp.add_child(amb)
	var luz := DirectionalLight3D.new()
	# A luz dos retratos de criatura, virada para a frente da figura (-Z).
	luz.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3(-0.9396926, 0, 0.34202015),
		Vector3(0.19617471, 0.81915206, 0.53898555), Vector3(-0.2801665, 0.57357645, -0.76975113)), Vector3.ZERO)
	luz.light_energy = 1.15
	vp.add_child(luz)
	var fig := FiguraDuelista.do_npc(npc)
	fig.animar = false
	vp.add_child(fig)
	fig.posar(TEMPO_POSE)
	var a := fig.visual.altura
	var cam := Camera3D.new()
	vp.add_child(cam)
	if enq == "rosto":
		cam.fov = 30.0
		cam.position = Vector3(0.5 * a, 1.66 * a, -1.95 * a)
		cam.look_at(Vector3(0.02, 1.5 * a, 0), Vector3.UP)
	else:
		cam.fov = 30.0
		cam.position = Vector3(1.1 * a, 1.35 * a, -4.3 * a)
		cam.look_at(Vector3(0.0, 0.92 * a, 0), Vector3.UP)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	var caminho := RetratoDuelista.caminho(npc.id, enq)
	print(caminho, ": ", error_string(img.save_webp(ProjectSettings.globalize_path(caminho), true, QUALIDADE)))
	vp.queue_free()
	await get_tree().process_frame
