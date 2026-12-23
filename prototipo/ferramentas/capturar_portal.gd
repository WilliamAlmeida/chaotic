extends Node
## Evidência do Portal da Rede (EscolhaNo) no mundo de Teralume, com o explorador diante do Portal da Rocha: o momento
## de agora, as opções e a previsão do próximo período. Grava portal-rede.webp e portal-rede-foco.webp. Rodar sem
## --headless:
##   godot --path prototipo res://ferramentas/capturar_portal.tscn -- --saida=C:/caminho/production/qa/evidence
## Sem --saida, grava em production/qa/evidence do repositório.

const CENA := "res://cenas/mundo/teralume.tscn"

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(60.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	var mundo := (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(mundo)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	var no: NoTeralume = mundo.nos[&"rocha"]
	Jogo.estado.periodo = RegrasTempo.NOITE
	Jogo.estado.tempo_no_periodo = 0.0
	Jogo.estado.climas[&"rocha"] = &"vento"
	mundo.clima.ajustar_agora()
	var frente := no.global_basis.z.normalized()
	mundo.explorador.teleportar(Transform3D(Basis.looking_at(-frente), no.global_position + frente * 2.2))
	mundo.camera.yaw = atan2(frente.x, frente.z) + 0.25
	mundo.camera.pitch = -0.12
	await _fisica(40)
	mundo.no_perto = no
	var escolha := mundo.abrir_escolha_no()
	await _fisica(50)
	await _foto("portal-rede.png")
	# Foco no Descansar: a faixa e a tag acompanham.
	(escolha.get_node(^"%Descansar") as Button).grab_focus()
	await _fisica(20)
	await _foto("portal-rede-foco.png")
	get_tree().quit()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var caminho := Captura.webp(_pasta.path_join(nome))
	get_viewport().get_texture().get_image().save_webp(caminho, true, Captura.QUALIDADE)
	print("Captura: ", caminho)
