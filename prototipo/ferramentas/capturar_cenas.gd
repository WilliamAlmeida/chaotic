extends Node
## Evidência das cenas de câmera (design/conteudo/historia-e-cenas.md): joga pelo Fluxo a chegada ao Bosque e o encontro
## com o Vigia e salva quadros de cada plano (cena-chegada-*.webp, cena-vigia-*.webp). Usa um save e preferências de
## teste. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_cenas.tscn -- --saida=C:/pasta
## Vídeo com som (sem fotos, cada fala do Vigia espera a voz acabar):
##   godot --path prototipo --write-movie C:/pasta/cenas.avi --fixed-fps 30 res://ferramentas/capturar_cenas.tscn -- --video

var _pasta := ""
var _video := false


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	_video = OS.get_cmdline_user_args().has("--video")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(85.0).timeout.connect(func() -> void: get_tree().quit(1))
	OuvinteCenas.forcar = true
	# Mexer no mouse, no teclado ou no controle durante a gravação não muda a cena.
	get_viewport().set_disable_input(true)
	Preferencias.caminho = "user://captura_cenas.cfg"
	Preferencias.recarregar()
	for id: StringName in [&"mover", &"camera", &"pular", &"correr", &"interagir", &"agachar"]:
		Preferencias.marcar_licao(id)
	add_child((load("res://main.tscn") as PackedScene).instantiate())
	await Fluxo.cena_trocada
	Jogo.novo_jogo(11)
	Preferencias.marcar_guia_visto(RegrasGuia.REGIAO)
	Fluxo.ir_para_regiao(&"teralume", &"central")
	await Fluxo.cena_trocada
	var mundo := Fluxo.cena() as MundoTeralume
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _fotografar(mundo, "cena-chegada", [0.0, 0.5, 0.95])
	await _segundos(1.2)
	await _foto("cena-chegada-fim")
	print("vistas: ", Jogo.estado.cenas_vistas, " contexto: ", Entrada.contexto, " HUD: ", mundo.get_node(^"HUD").visible)
	var a := mundo.rivais.acampamentos[0]
	for c in mundo.rivais.acampamentos:
		if c.npc.id == "vigia":
			a = c
	var p := a.global_transform * Vector3(0, 0, -2.6)
	p.y = mundo.altura_chao(p.x, p.z) + 0.05
	mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, a.global_rotation.y + PI), p))
	mundo.camera.iniciar_exploracao(mundo.explorador, a.global_rotation.y + PI)
	await _segundos(1.0)
	mundo.rivais.abrir_conversa(a)
	for i in mundo.rivais.conversa.total():
		await _segundos(mundo.cenas.diretor._dur + 0.4 if _video else 2.2)
		await _foto("cena-vigia-%d" % (i + 1))
		mundo.rivais.conversa.avancar()
		if is_instance_valid(mundo.rivais.conversa) and mundo.rivais.conversa.indice == i:
			mundo.rivais.conversa.avancar()
	await _segundos(6.0 if _video else 1.6)
	await _foto("cena-vigia-fim")
	print("vistas: ", Jogo.estado.cenas_vistas, " contexto: ", Entrada.contexto)
	get_tree().quit()


## Quadros de cada plano da cena que está tocando, nas frações dadas.
func _fotografar(mundo: MundoTeralume, nome: String, fracoes: Array) -> void:
	var d := mundo.cenas.diretor
	while is_instance_valid(d) and not d.is_queued_for_deletion():
		var i := d.plano_atual()
		for f: float in fracoes:
			while is_instance_valid(d) and d.plano_atual() == i and d._t < f * d._dur:
				await get_tree().process_frame
			if not is_instance_valid(d) or d.plano_atual() != i:
				break
			await _foto("%s-%d-%02d" % [nome, i + 1, int(f * 100)])
		while is_instance_valid(d) and not d.is_queued_for_deletion() and d.plano_atual() == i:
			await get_tree().process_frame


func _segundos(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _foto(nome: String) -> void:
	if _video:
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(_pasta.path_join(nome + ".webp"), true, Captura.QUALIDADE)
	print("foto ", nome)
