extends Node
## Capturas da Sala de Treino (prefixo treino-v2-): a tela de configuração em 1280×720 e em 1920×1080, as opções
## ligadas, o seletor de assinatura aberto, a aba "Criatura no mundo", a luta de treino com o log aberto e o bestiário com a criatura anunciando
## um poder. Rodar com janela (sem --headless):
##   godot --path prototipo res://ferramentas/capturar_treino.tscn -- --saida=C:/pasta

const BASE := Vector2i(1280, 720)
const GRANDE := Vector2i(1920, 1080)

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
	await _quadros(20)
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	await _quadros(5)
	var tela := salao.abrir_treino()
	await _quadros(40)

	# Configuração padrão, com uma ficha do deck em foco (o painel de detalhe mostra o efeito).
	_focar_ficha_do_deck(tela)
	await _quadros(20)
	await _foto("treino-v2-config-720.png")

	# Opções ligadas: assinaturas trocadas, outro Local, IA e os três interruptores.
	var poderes: Array[PoderDados] = []
	poderes.assign(Dados.catalogo.poderes)
	tela.config.trocar_assinaturas = true
	tela.config.assinatura_ids = [StringName(poderes[3].id), StringName(poderes[7].id)]
	tela.config.local_id = StringName((Dados.catalogo.locais[1] as LocalDados).id)
	tela.config.oponente_id = StringName((Dados.catalogo.monstros[4] as MonstroDados).id)
	tela.config.comportamento = ConfigTreino.Comportamento.IA
	tela.config.energia_infinita = true
	tela.config.recargas_instantaneas = true
	tela.config.camera_lenta = true
	tela.filtrar("investida")
	(tela.get_node("%EnergiaInfinita") as Control).grab_focus()
	await _quadros(30)
	await _foto("treino-v2-config-opcoes-720.png")
	(tela.get_node("%OpcaoE") as OptionButton).show_popup()
	await _quadros(20)
	await _foto("treino-v2-config-seletor-720.png")
	(tela.get_node("%OpcaoE") as OptionButton).get_popup().hide()
	await _quadros(5)

	tela.mostrar_aba(TreinoConfig.ABA_MUNDO)
	tela.foco_inicial()
	await _quadros(30)
	await _foto("treino-v2-mundo-720.png")

	await _redimensionar(GRANDE)
	await _foto("treino-v2-mundo-1080.png")
	tela.config.trocar_assinaturas = false
	tela.config.camera_lenta = false
	tela.config.recargas_instantaneas = false
	tela.filtrar("")
	tela.mostrar_aba(TreinoConfig.ABA_LUTA)
	_focar_ficha_do_deck(tela)
	await _quadros(30)
	await _foto("treino-v2-config-1080.png")
	await _redimensionar(BASE)

	tela.entrar()
	await Fluxo.cena_trocada
	await _segundos(14.0)
	await _foto("treino-v2-luta-log-720.png")
	await _redimensionar(GRANDE)
	await _segundos(1.0)
	await _foto("treino-v2-luta-log-1080.png")
	await _redimensionar(BASE)

	Fluxo.ir_para_treino_mundo(&"fumarel")
	await Fluxo.cena_trocada
	await _segundos(1.5)
	var sala := Fluxo.cena() as SalaBestiario
	sala.forcar_poder(0)
	await _segundos(0.3)
	await _foto("treino-v2-bestiario-720.png")
	get_tree().quit()


func _focar_ficha_do_deck(tela: TreinoConfig) -> void:
	for f in tela.fichas():
		if f.no_deck and f.is_visible_in_tree():
			f.grab_focus()
			return


func _redimensionar(tamanho: Vector2i) -> void:
	var janela := get_window()
	janela.borderless = tamanho != BASE
	janela.size = tamanho
	janela.position = Vector2i.ZERO if tamanho != BASE else Vector2i(60, 60)
	await _quadros(30)


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var imagem := get_viewport().get_texture().get_image()
	imagem.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)
	print("Captura: ", _pasta.path_join(nome), " ", imagem.get_size())


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _segundos(s: float) -> void:
	await get_tree().create_timer(s).timeout
