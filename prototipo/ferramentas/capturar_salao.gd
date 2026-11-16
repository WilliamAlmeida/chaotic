extends Node
## Evidência da story pasta-e-salao/002, lançada pelo jogo (main.tscn): painel de carta nova, Salão com estações,
## Tela da pasta, Pré-luta, Pré-luta bloqueada e Desafiar sem carta de monstro. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_salao.tscn -- --pasta=C:/caminho/production/qa/evidence

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_pasta = arg.get_slice("=", 1)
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
	await _quadros(45)
	await _foto("salao-carta-nova.png")
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	await _quadros(20)
	await _foto("salao-estacoes.png")
	var tela := salao.interagir(Salao.ESTACAO_PASTA) as TelaPasta
	await _quadros(40)
	await _foto("salao-tela-pasta.png")
	tela.fechar()
	await _quadros(5)
	var pre := salao.interagir(Salao.ESTACAO_DESAFIAR) as PreLuta
	await _quadros(40)
	await _foto("salao-pre-luta.png")
	pre.estado.limpar()
	pre.atualizar()
	await _quadros(10)
	await _foto("salao-pre-luta-bloqueada.png")
	pre.fechar()
	Jogo.novo_jogo(8)
	salao.interagir(Salao.ESTACAO_DESAFIAR)
	await _quadros(10)
	await _foto("salao-desafiar-sem-monstro.png")
	get_tree().quit()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_pasta.path_join(nome))
	print("Captura: ", _pasta.path_join(nome))
