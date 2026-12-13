extends Node
## Evidência da story exploracao-e-scan/001: abre a Região cinza pelo Fluxo e salva 4 capturas
## (Explorar, Mirar com retículo, câmera empurrada pela rocha, pilar `fino` transparente). Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_exploracao.tscn -- --saida=C:/pasta


func _ready() -> void:
	var saida := ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			saida = arg.get_slice("=", 1)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(main)
	await Fluxo.cena_trocada
	await _esperar(5)
	Fluxo.ir_para_regiao(&"regiao_cinza", &"Inicio")
	await Fluxo.cena_trocada
	var regiao := Fluxo.cena() as Regiao
	await _esperar(40)
	_salvar(saida, "explorador-explorar.png", regiao)

	Input.action_press(&"expl_mirar")
	await _esperar(30)
	_salvar(saida, "explorador-mirar.png", regiao)
	Input.action_release(&"expl_mirar")
	await _esperar(30)

	_atras_de(regiao, regiao.get_node(^"Cenario/Rocha1") as Node3D, 4.5)
	await _esperar(30)
	_salvar(saida, "camera-colisao-rocha.png", regiao)

	_atras_de(regiao, regiao.get_node(^"Cenario/Pilar") as Node3D, 2.5)
	await _esperar(30)
	_salvar(saida, "camera-colisao-fino.png", regiao)
	get_tree().quit()


func _esperar(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Põe o explorador na frente do obstáculo (câmera atrás dele, com yaw 0 olhando para −Z).
func _atras_de(regiao: Regiao, obstaculo: Node3D, recuo: float) -> void:
	var p := obstaculo.global_position
	var t := Transform3D(Basis.IDENTITY, Vector3(p.x - 0.5, 0, p.z - recuo))
	regiao.explorador.teleportar(t)
	regiao.camera.iniciar_exploracao(regiao.explorador, 0.0)


func _salvar(pasta: String, nome: String, regiao: Regiao) -> void:
	var caminho := pasta.path_join(nome)
	get_viewport().get_texture().get_image().save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
	print("captura %s: modo=%d distancia=%.2f fov=%.1f visor=%s" % [caminho, regiao.camera.modo,
			regiao.camera.distancia_atual(), regiao.camera.camera.fov, regiao.camera.ponto_visor()])
