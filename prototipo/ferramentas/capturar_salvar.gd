extends Node
## Captura da tela inicial com "Continuar" (evidência de salvar-e-carregar.md). Grava um save de captura num caminho
## próprio em user:// (nunca o save real), abre main.tscn com a tela inicial forçada, fotografa, fotografa também a
## confirmação do Novo jogo e apaga o save de captura. Rodar com janela (sem --headless):
##   godot --path prototipo res://ferramentas/capturar_salvar.tscn -- --saida=C:/pasta

const CAMINHO_SAVE := "user://captura_salvar.json"

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	Fluxo.fades_zero = true
	Jogo.novo_jogo(11)
	var s := Salvamento.new(CAMINHO_SAVE)
	if s.salvar(Jogo.estado) != OK:
		push_error("capturar_salvar: não gravou o save de captura (%s)" % s.mensagem)
		get_tree().quit(1)
		return
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	main.set(&"forcar_tela_inicial", true)
	main.set(&"caminho_save", CAMINHO_SAVE)
	add_child(main)
	await _quadros(90)
	var tela: TelaInicial = main.call(&"tela_inicial")
	if tela == null or not tela.continuar_visivel():
		push_error("capturar_salvar: a tela inicial não mostrou Continuar")
	_foto("salvar-continuar.png")
	(tela.get_node("%NovoJogo") as Button).pressed.emit()
	await _quadros(10)
	_foto("salvar-confirmar-novo-jogo.png")
	s.apagar()
	Jogo.salvamento = null
	get_tree().quit()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	var caminho := _pasta.path_join(nome)
	get_viewport().get_texture().get_image().save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
	print("Captura: ", caminho)
