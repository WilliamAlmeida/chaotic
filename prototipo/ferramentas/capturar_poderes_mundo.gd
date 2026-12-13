extends Node
## Capturas do visual das skills no mundo (prefixo poder-v2-mundo-): na sala do bestiário (Sala de Treino,
## "Criatura no mundo"), força cada assinatura de uma espécie por facção e salva o anúncio e o golpe acontecendo
## (efeito nascido pelo ExecutorPoder). Rodar com janela (sem --headless):
##   godot --path prototipo res://ferramentas/capturar_poderes_mundo.tscn -- --saida=C:/pasta

const ESPECIES: Array[StringName] = [&"pirocanto", &"abissarca", &"prismolito", &"dunamonte"]

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	Fluxo.fades_zero = true
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(main)
	await Fluxo.cena_trocada
	for especie in ESPECIES:
		Fluxo.ir_para_treino_mundo(especie)
		await Fluxo.cena_trocada
		await _segundos(1.5)
		var sala := Fluxo.cena() as SalaBestiario
		if sala == null:
			continue
		_esconder_interface(sala)
		for i in 2:
			if not sala.forcar_poder(i):
				continue
			var anuncio: float = sala.criatura.executor.duracao_anuncio()
			await _segundos(anuncio * 0.6)
			await _foto("poder-v2-mundo-%s-%d-anuncio.png" % [especie, i + 1])
			await _segundos(anuncio * 0.4 + 0.18)
			await _foto("poder-v2-mundo-%s-%d-golpe.png" % [especie, i + 1])
			await _segundos(2.0)
	get_tree().quit()


func _esconder_interface(no: Node) -> void:
	for c in no.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
		else:
			_esconder_interface(c)


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)
	print("Captura: ", _pasta.path_join(nome))


func _segundos(s: float) -> void:
	await get_tree().create_timer(s).timeout
