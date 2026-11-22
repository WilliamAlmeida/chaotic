extends Node
## Evidência da legibilidade v2 da Pasta e da Pré-luta (deck em dois blocos, linhas largas, painel de detalhe).
## Rodar sem --headless, uma vez em cada resolução:
##   godot --path prototipo --resolution 1920x1080 res://ferramentas/capturar_ui_v2.tscn -- --pasta=C:/.../evidence --sufixo=1080
##   godot --path prototipo res://ferramentas/capturar_ui_v2.tscn -- --pasta=C:/.../evidence --sufixo=720

var _pasta := ""
var _sufixo := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--sufixo="):
			_sufixo = "-" + arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	Jogo.novo_jogo(7)
	var s := ScanDados.new()
	s.especie_id = StringName(Dados.catalogo.monstros[0].id)
	s.estado = &"auge"
	s.agilidade = 62
	s.forca = 71
	s.mente = 48
	s.animo = 55
	s.energia = 45
	s.tracos = [&"noite"]
	s.data_scan = 1
	Jogo.registrar_scan(s)
	Fluxo.fades_zero = true
	add_child((load("res://main.tscn") as PackedScene).instantiate())
	await Fluxo.cena_trocada
	await _quadros(30)
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	await _quadros(10)
	# Pré-luta primeiro: o deck salvo está vazio e a abertura aplica o Sugerir.
	var pre := salao.interagir(Salao.ESTACAO_DESAFIAR) as PreLuta
	await _quadros(40)
	await _foto("ui-v2-pre-luta%s.png" % _sufixo)
	pre.fechar()
	await _quadros(5)
	var tela := salao.interagir(Salao.ESTACAO_PASTA) as TelaPasta
	await _quadros(20)
	var linhas := tela.linhas_deck()
	if not linhas.is_empty():
		linhas[0].grab_focus()
	await _quadros(20)
	await _foto("ui-v2-pasta%s.png" % _sufixo)
	tela.estado.limpar()
	tela.atualizar()
	var livres := tela.linhas_disponiveis()
	if not livres.is_empty():
		tela.mover(StringName(livres[0].poder.id))
	await _quadros(20)
	await _foto("ui-v2-pasta-bloqueada%s.png" % _sufixo)
	get_tree().quit()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_pasta.path_join(nome))
	print("Captura: ", _pasta.path_join(nome))
