extends Node
## Evidência dos rivais nas telas (plano de finalização v1, G1), lançada pelo jogo (main.tscn): a escada da Rede com o
## rival em foco (disponível, vencido e bloqueado), a Preparação contra a Andarilha (faixa do oponente), o Resultado
## (vitória sobre a Andarilha, com o Vigia destravado, e derrota para a Campeã) e o Salão com as bases dos rivais (de
## longe e de perto). Grava v1-g1-<prefixo>-*.webp.
## Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_rivais_telas.tscn -- --prefixo=depois [--tamanho=1280x720]
##   [--so=escada,preparacao,resultado,salao,final] [--saida=C:/caminho]
## Sem --saida, grava em production/qa/evidence do repositório.

const CENA_RESULTADO := "res://cenas/ui/resultado.tscn"

var _pasta := ""
var _tamanho := Vector2i(1920, 1080)
var _prefixo := "depois"
var _so := PackedStringArray()


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida=") or arg.begins_with("--pasta="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--tamanho="):
			var partes := arg.get_slice("=", 1).split("x")
			_tamanho = Vector2i(int(partes[0]), int(partes[1]))
		elif arg.begins_with("--prefixo="):
			_prefixo = arg.get_slice("=", 1)
		elif arg.begins_with("--so="):
			_so = arg.get_slice("=", 1).split(",")
	get_window().size = _tamanho
	Entrada.set_process_input(false)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(150.0).timeout.connect(func() -> void: get_tree().quit(1))
	_preparar_jogo()
	add_child((load("res://main.tscn") as PackedScene).instantiate())
	await Fluxo.cena_trocada
	await _quadros(40)
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	(salao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	var ordem := Dados.npcs_em_ordem()

	if _quer("escada"):
		var escada := (load("res://cenas/ui/rivais/tela_rivais.tscn") as PackedScene).instantiate() as TelaRivais
		var camada_rivais := CanvasLayer.new()
		add_child(camada_rivais)
		camada_rivais.add_child(escada)
		escada.abrir()
		await _quadros(50)
		await _foto("escada-andarilha.png")
		escada.escolher(ordem.find(Dados.npc(&"vigia")))
		await _quadros(30)
		await _foto("escada-bloqueado.png")
		escada.escolher(ordem.find(Dados.npc(&"novato")))
		await _quadros(45)
		await _foto("escada-vencido-gesto.png")
		camada_rivais.free()
		await _quadros(5)

	if _quer("preparacao"):
		salao.desafiar(Dados.npc(&"andarilha"))
		await _quadros(50)
		await _foto("preparacao.png")
		salao.fechar_camada()
		await _quadros(5)

	if _quer("resultado"):
		var camada := CanvasLayer.new()
		camada.layer = 50
		add_child(camada)
		var andarilha := Dados.npc(&"andarilha")
		var vitoria := _resultado(true, "2-1", 107.0, andarilha)
		vitoria.primeira_vitoria = true
		vitoria.local_ganho = andarilha.local
		await _tela_resultado(camada, vitoria, "resultado-vitoria.png")
		var derrota := _resultado(false, "0-2", 74.0, ordem[ordem.size() - 1])
		derrota.motivo = "ring_out"
		await _tela_resultado(camada, derrota, "resultado-derrota.png")
		camada.queue_free()

	if _quer("salao"):
		var cam := Camera3D.new()
		cam.fov = 55.0
		salao.add_child(cam)
		cam.make_current()
		# Na frente da base da Andarilha (disponível): a dica "Desafiar Andarilha das Dunas" e o gesto dela.
		var base := salao.bases_rivais.base(Dados.npc(&"andarilha"))
		var frente := base.ponto_frente()
		var olhar := (base.global_position - frente) * Vector3(1, 0, 1)
		salao.explorador.teleportar(Transform3D(Basis(Vector3.UP, atan2(-olhar.x, -olhar.z)), frente))
		await _quadros(20)
		var atras := frente - olhar.normalized() * 2.6 + Vector3(0.6, 1.9, 0)
		await _de(cam, atras, base.global_position + Vector3(0, 1.6, 0))
		await _foto("salao-base-dica.png")
		salao.explorador.teleportar((salao.get_node(^"Spawns/Inicio") as Marker3D).global_transform)
		(salao.get_node(^"HUD") as CanvasLayer).visible = false
		var d := (salao.get_node(^"Portoes/Desafiar") as Node3D).global_position
		await _de(cam, Vector3(-3.0, 7.5, 7.0), d + Vector3(1.5, 0.5, -1.5))
		await _foto("salao-longe.png")
		await _de(cam, d + Vector3(-5.5, 2.4, 3.2), d + Vector3(2.0, 1.2, -2.0))
		await _foto("salao-perto.png")
		await _de(cam, Vector3(0, 26.0, 31.0), Vector3(0, 1.0, -2.0))
		await _foto("salao-aerea.png")
	if _quer("final"):
		# Tela "Campeão da Rede" com a Campeã viva ao lado das estatísticas (por último: vence a escada inteira).
		(salao.get_node(^"HUD") as CanvasLayer).visible = true
		for npc in ordem:
			Jogo.registrar_vitoria(npc)
		Jogo.estado.tempo_jogo = 2.0 * 3600.0 + 17.0 * 60.0
		salao.abrir_final()
		await _quadros(70)
		await _foto("final.png")
		salao.fechar_camada()

	if _so.has("topo"):
		# Vista de cima do canto do Desafiar (planejar e conferir a posição das bases).
		(salao.get_node(^"HUD") as CanvasLayer).visible = false
		var topo := Camera3D.new()
		topo.projection = Camera3D.PROJECTION_ORTHOGONAL
		topo.size = 20.0
		salao.add_child(topo)
		topo.make_current()
		topo.global_position = Vector3(7.0, 30.0, -2.0)
		topo.rotation = Vector3(-PI / 2.0, 0, 0)
		await _quadros(20)
		await _foto("salao-topo.png")
	get_tree().quit()


func _quer(parte: String) -> bool:
	return _so.is_empty() or _so.has(parte)


## Jogo com algumas espécies escaneadas, o kit da Rede montado e os dois primeiros rivais vencidos.
func _preparar_jogo() -> void:
	Jogo.novo_jogo(11)
	for id: StringName in [&"fumarel", &"craguil", &"sirocal", &"velamar", &"nacarim", &"talhuno", &"aerisca"]:
		var scan := ConfigLutador.scan_da_especie(Dados.monstro(id))
		scan.data_scan = 1
		scan.nova = false
		Jogo.registrar_scan(scan)
		var ids: Array[StringName] = []
		for p in Dados.monstro(id).poderes_assinatura:
			ids.append(StringName(p.id))
		Jogo.registrar_poderes(ids)
	Jogo.consumir_cartas_novas()
	var m := Montagem.new()
	m.scan = Jogo.estado.colecao.scans[0]
	m.poderes.assign(Jogo.estado.colecao.poderes_registrados.slice(0, 3))
	m.equipamento_id = Jogo.estado.colecao.equipamentos[0]
	m.local_id = &"central_da_rede"
	Jogo.salvar_montagem(m)
	Jogo.registrar_vitoria(Dados.npc(&"novato"))
	Jogo.registrar_vitoria(Dados.npc(&"duelista"))
	GuiaObjetivos.pasta_vista_cartas = Jogo.estado.colecao.scans.size()
	Preferencias.marcar_guia_visto(RegrasGuia.SALAO)


func _resultado(vitoria: bool, rounds: String, tempo: float, npc: NpcDados) -> ResultadoLuta:
	var cfg := ConfigPartida.new()
	cfg.npc = npc
	var r := ResultadoLuta.new()
	r.vitoria_jogador = vitoria
	r.rounds = rounds
	r.tempo = tempo
	r.config = cfg
	return r


func _tela_resultado(camada: CanvasLayer, r: ResultadoLuta, nome: String) -> void:
	var tela := (load(CENA_RESULTADO) as PackedScene).instantiate() as TelaResultado
	camada.add_child(tela)
	tela.mostrar(r)
	await _quadros(180)
	await _foto(nome)
	tela.queue_free()
	await _quadros(2)


func _de(cam: Camera3D, pos: Vector3, alvo: Vector3) -> void:
	cam.global_position = pos
	cam.look_at(alvo, Vector3.UP)
	await _quadros(30)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	nome = "v1-g1-%s-%s" % [_prefixo, nome]
	if _tamanho != Vector2i(1920, 1080):
		nome = "%s-%dx%d.png" % [nome.get_basename(), _tamanho.x, _tamanho.y]
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)
	print("Captura: ", nome)
