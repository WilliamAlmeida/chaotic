extends Node
## Capturas da Sala de Treino: a tela de configuração, a luta de treino com o log aberto e o bestiário com a
## criatura anunciando um poder.
##   godot --path prototipo res://ferramentas/capturar_treino.tscn -- --saida=C:/pasta


func _ready() -> void:
	var pasta := ProjectSettings.globalize_path("res://capturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			pasta = arg.get_slice("=", 1)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	add_child(main)
	await Fluxo.cena_trocada
	await _quadros(20)
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	await _quadros(5)
	var tela := salao.abrir_treino()
	await _quadros(20)
	_salvar(pasta, "treino-config.png")

	tela.config.comportamento = ConfigTreino.Comportamento.IA
	tela.config.energia_infinita = true
	tela.entrar()
	await Fluxo.cena_trocada
	await _segundos(14.0)
	_salvar(pasta, "treino-luta-log.png")

	Fluxo.ir_para_treino_mundo(&"fumarel")
	await Fluxo.cena_trocada
	await _segundos(1.5)
	var sala := Fluxo.cena() as SalaBestiario
	sala.forcar_poder(0)
	await _segundos(0.3)
	_salvar(pasta, "treino-bestiario.png")
	get_tree().quit()


func _salvar(pasta: String, nome: String) -> void:
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome))
	print("Captura: ", pasta.path_join(nome))


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _segundos(s: float) -> void:
	await get_tree().create_timer(s).timeout
