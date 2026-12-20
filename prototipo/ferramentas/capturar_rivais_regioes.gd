extends Node
## Evidência da H1 (rivais dentro das regiões, plano de finalização v1): os acampamentos dos cinco rivais nas regiões
## (vista aberta), o Explorador perto do acampamento com a dica "Conversar com...", a conversa aberta, e a escada da
## Rede com um rival desconhecido (silhueta + pista) e um conhecido; o Resultado da 1ª vitória com o próximo rival
## ainda desconhecido (pista) e o Salão (guia "Procure..." e o Desafiar abrindo a escada no desconhecido). Grava
## v1-h1-*.webp.
## Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_rivais_regioes.tscn -- [--so=regioes,conversa,escada,resultado,salao]
##   [--saida=C:/caminho]
## Sem --saida, grava em production/qa/evidence do repositório.

## [id do rival, cena, recuo (m) da câmera aberta, altura (m) da câmera]
const VISTAS := [
	[&"duelista", &"teralume", 7.5, 3.2],
	[&"vigia", &"teralume", 7.5, 3.2],
	[&"andarilha", &"dunas", 7.5, 3.4],
	[&"mestre", &"mares", 7.5, 3.2],
	[&"campeao", &"cinzas", 7.5, 3.4],
]

var _pasta := ""
var _so := PackedStringArray()


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--so="):
			_so = arg.get_slice("=", 1).split(",")
	get_window().size = Vector2i(1920, 1080)
	Entrada.set_process_input(false)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(240.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	Jogo.registrar_vitoria(Dados.npc(&"novato"))
	Preferencias.marcar_guia_visto(RegrasGuia.REGIAO)
	if _quer("regioes"):
		await _regioes()
	if _quer("conversa"):
		await _conversa()
	if _quer("escada"):
		await _escada()
	# A conversa acima torna a Duelista conhecida; o Resultado e o Salão mostram ela ainda por encontrar.
	Jogo.estado.npcs_conhecidos.clear()
	if _quer("resultado"):
		await _resultado()
	if _quer("salao"):
		await _salao()
	get_tree().quit()


## Resultado da 1ª vitória sobre o Novato com a Duelista ainda não encontrada: a 2ª etapa mostra a pista.
func _resultado() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	var cfg := ConfigPartida.new()
	cfg.npc = Dados.npc(&"novato")
	var r := ResultadoLuta.new()
	r.vitoria_jogador = true
	r.rounds = "2-1"
	r.tempo = 84.0
	r.config = cfg
	r.primeira_vitoria = true
	r.local_ganho = cfg.npc.local
	var tela := (load("res://cenas/ui/resultado.tscn") as PackedScene).instantiate() as TelaResultado
	camada.add_child(tela)
	tela.mostrar(r)
	await _quadros(90)
	tela.ver_recompensas()
	await _quadros(120)
	await _foto("v1-h1-resultado-pista.png")
	camada.queue_free()
	await _quadros(2)


## Salão pelo jogo (main.tscn): o guia manda procurar a Duelista e o Desafiar abre a escada nela, com a pista.
func _salao() -> void:
	for id: StringName in [&"fumarel", &"craguil"]:
		var scan := ConfigLutador.scan_da_especie(Dados.monstro(id))
		scan.data_scan = 1
		scan.nova = false
		Jogo.registrar_scan(scan)
	Jogo.consumir_cartas_novas()
	GuiaObjetivos.pasta_vista_cartas = Jogo.estado.colecao.scans.size()
	Preferencias.marcar_guia_visto(RegrasGuia.SALAO)
	add_child((load("res://main.tscn") as PackedScene).instantiate())
	await Fluxo.cena_trocada
	await _quadros(40)
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	(salao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	await _quadros(30)
	await _foto("v1-h1-salao-guia-procurar.png")
	salao.abrir_desafio()
	await _quadros(50)
	await _foto("v1-h1-salao-desafiar-pista.png")


func _quer(parte: String) -> bool:
	return _so.is_empty() or _so.has(parte)


## Vista aberta de cada acampamento (rival ainda desconhecido: sinal dourado aceso).
func _regioes() -> void:
	var aj := load("res://dados/ajustes/fluxo.tres") as AjustesFluxo
	var cena_atual: StringName = &""
	var mundo: MundoTeralume = null
	for v: Array in VISTAS:
		if v[1] != cena_atual:
			if mundo != null:
				mundo.free()
			cena_atual = v[1]
			mundo = await _abrir_mundo(aj.cena_da_regiao(cena_atual))
		var a := mundo.rivais.acampamento(Dados.npc(v[0]))
		# Explorador a 6 m na frente do rival; câmera um pouco ao lado, olhando o acampamento.
		_por_explorador(mundo, a, 6.0)
		var cam := _camera(mundo)
		var de := a.global_transform * Vector3(2.6, 0, -float(v[2]))
		de.y = mundo.altura_chao(de.x, de.z) + float(v[3])
		cam.global_position = de
		cam.look_at(a.global_position + Vector3(0, 1.1, 0), Vector3.UP)
		(mundo.get_node(^"HUD") as CanvasLayer).visible = false
		mundo.explorador.visible = false
		await _quadros(40)
		await _foto("v1-h1-acampamento-%s.png" % v[0])
		cam.queue_free()
		mundo.explorador.visible = true
		(mundo.get_node(^"HUD") as CanvasLayer).visible = true
	if mundo != null:
		mundo.free()


## O Explorador chega na Duelista (dica na tela) e conversa (a caixa com o retrato e a fala).
func _conversa() -> void:
	var mundo := await _abrir_mundo("res://cenas/mundo/teralume.tscn")
	var a := mundo.rivais.acampamento(Dados.npc(&"duelista"))
	_por_explorador(mundo, a, 2.4)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	await _quadros(50)
	await _foto("v1-h1-dica-conversar.png")
	var conversa := mundo.rivais.abrir_conversa(a)
	conversa.avancar()
	await _quadros(5)
	conversa.avancar()
	await _quadros(60)
	conversa.avancar()
	await _quadros(10)
	await _foto("v1-h1-conversa.png")
	while is_instance_valid(mundo.rivais.conversa):
		mundo.rivais.conversa.avancar()
		await _quadros(2)
	await _quadros(30)
	await _foto("v1-h1-depois-da-conversa.png")
	mundo.free()


## Escada: Novato vencido; Duelista conhecido (disponível), Andarilha conhecida (bloqueada), o resto desconhecido.
func _escada() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	var fundo := ColorRect.new()
	fundo.color = Color("#2a3446")
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(fundo)
	var tela := (load("res://cenas/ui/escada_rede.tscn") as PackedScene).instantiate() as EscadaRede
	camada.add_child(tela)
	var ordem := Dados.npcs_em_ordem()
	var vencidos: Array[StringName] = [&"novato"]
	var conhecidos: Array[StringName] = [&"duelista", &"andarilha"]
	tela.mostrar(ordem, vencidos, Dados.npc(&"duelista"), conhecidos)
	await _quadros(50)
	await _foto("v1-h1-escada-conhecido.png")
	tela.botao(Dados.npc(&"vigia")).grab_focus()
	await _quadros(40)
	await _foto("v1-h1-escada-desconhecido.png")
	tela.botao(Dados.npc(&"andarilha")).grab_focus()
	await _quadros(40)
	await _foto("v1-h1-escada-conhecido-bloqueado.png")
	camada.queue_free()


func _abrir_mundo(caminho: String) -> MundoTeralume:
	var mundo := (load(caminho) as PackedScene).instantiate() as MundoTeralume
	add_child(mundo)
	mundo.agendador.process_mode = Node.PROCESS_MODE_DISABLED
	for c: Criatura in mundo.lista_criaturas():
		c.definir_ativa(false)
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	await _quadros(20)
	return mundo


## Explorador a `d` m na frente do rival, olhando para ele, e a câmera da exploração atrás.
func _por_explorador(mundo: MundoTeralume, a: AcampamentoRival, d: float) -> void:
	var frente := a.global_transform * Vector3(0, 0, -d)
	frente.y = mundo.altura_chao(frente.x, frente.z) + 0.05
	var olhar := a.global_position - frente
	var rumo := atan2(-olhar.x, -olhar.z)
	var t := Transform3D(Basis(Vector3.UP, rumo), frente)
	mundo.explorador.teleportar(t)
	mundo.camera.iniciar_exploracao(mundo.explorador, rumo)


func _camera(mundo: MundoTeralume) -> Camera3D:
	var cam := Camera3D.new()
	cam.fov = 55.0
	mundo.add_child(cam)
	cam.make_current()
	return cam


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)
	print("Captura: ", nome)
