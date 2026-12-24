extends Node
## Evidência das cenas de câmera (design/conteudo/historia-e-cenas.md): joga pelo Fluxo a chegada a uma região e o
## encontro com o rival dela (ou o Novato, no Salão) e salva quadros de cada plano. Usa preferências de teste e não grava
## save. Rodar sem --headless, uma cena por vez (dá para abrir várias ao mesmo tempo):
##   godot --path prototipo res://ferramentas/capturar_cenas.tscn -- --cena=cinzas --saida=C:/pasta
## --cena: bosque (padrão), cinzas, mares, dunas, rocha, novato, abertura, prologo, despertar, recaida, ultima-luta, detalhes (colunas da Clareira e
## primeira leitura), nara (o cabide), posto (a casa por fora e por
## dentro), craguil (perdido, a virada e a noite), fumarel e velamar, lembranca (a do Posto e o que muda depois), momentos (a vida de todo dia), lugar-<mares, cinzas, dunas ou rocha> (o lugar, a criatura, a virada, a lembrança e o que muda), pagamentos (a mesa do Posto, as ilhas da luneta e o Mestre com a Campeã), miragem (a caravana no horizonte e uma perseguição, nas Dunas), conversa-<mestre, duelista ou andarilha>
## (a que eles têm depois das lembranças), especies-<cinzas, mares ou rocha> (como as outras se dão entre si), luz-<rival> ou uma parte do final: final-aetheris,
## final-sinal, final-guardioes, final-quarto (com os créditos) e final-depois (Salão, luneta e revanche). As três do meio chegam pela passagem e a Colmeia
## chega andando, como no jogo.
## Vídeo com som (sem fotos, cada fala do rival espera a voz acabar):
##   godot --path prototipo --write-movie C:/pasta/cenas.avi --fixed-fps 30 res://ferramentas/capturar_cenas.tscn -- --video

## Região -> [cena, chegada, rival].
const LUGARES := {
	"bosque": [&"teralume", &"central", &"vigia"],
	"cinzas": [&"cinzas", &"sul_bosque", &"campeao"],
	"mares": [&"mares", &"norte_bosque", &"mestre"],
	"dunas": [&"dunas", &"oeste_bosque", &"andarilha"],
	"rocha": [&"teralume", &"central", &"duelista"],
}

var _pasta := ""
var _video := false
var _cena := "bosque"


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	_video = OS.get_cmdline_user_args().has("--video")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--cena="):
			_cena = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(110.0 if _video else 85.0).timeout.connect(func() -> void: get_tree().quit(1))
	# Mexer no mouse, no teclado ou no controle durante a gravação não muda a cena.
	get_viewport().set_disable_input(true)
	Preferencias.caminho = "user://captura_cenas_%s.cfg" % _cena
	Preferencias.recarregar()
	for id: StringName in [&"mover", &"camera", &"pular", &"correr", &"interagir", &"agachar"]:
		Preferencias.marcar_licao(id)
	add_child((load("res://main.tscn") as PackedScene).instantiate())
	await Fluxo.cena_trocada
	# Só agora: o Salão em que o jogo abre não toca o prólogo.
	OuvinteCenas.forcar = true
	Jogo.novo_jogo(11)
	Preferencias.marcar_guia_visto(RegrasGuia.REGIAO)
	Preferencias.marcar_guia_visto(RegrasGuia.SALAO)
	if _cena == "recaida":
		await _recaida()
	elif _cena in ["abertura", "prologo", "despertar"] or _cena.begins_with("luz-"):
		await _salao()
	elif _cena.begins_with("final-"):
		await _final(_cena.trim_prefix("final-"))
	elif _cena == "novato":
		await _novato()
	elif _cena == "detalhes":
		await _detalhes()
	elif _cena == "nara":
		await _nara()
	elif _cena == "posto":
		await _posto()
	elif _cena == "craguil":
		await _craguil()
	elif _cena == "fumarel":
		await _fumarel()
	elif _cena == "velamar":
		await _velamar()
	elif _cena == "lembranca":
		await _lembranca()
	elif _cena == "momentos":
		await _momentos()
	elif _cena.begins_with("conversa-"):
		await _conversa_nova(_cena.trim_prefix("conversa-"))
	elif _cena.begins_with("especies-"):
		await _especies(StringName(_cena.trim_prefix("especies-")))
	elif _cena == "miragem":
		await _miragem()
	elif _cena == "pagamentos":
		await _pagamentos()
	elif _cena.begins_with("lugar-"):
		await _lugar(StringName(_cena.trim_prefix("lugar-")))
	elif _cena == "ultima-luta":
		await _ultima_luta()
	else:
		await _regiao()
	print("vistas: ", Jogo.estado.cenas_vistas, " contexto: ", Entrada.contexto)
	get_tree().quit()


func _regiao() -> void:
	var lugar: Array = LUGARES[_cena]
	if _cena == "rocha":
		Jogo.marcar_cena_vista(&"chegada_bosque")
	Fluxo.ir_para_regiao(lugar[0], lugar[1])
	await get_tree().create_timer(0.3).timeout
	while Fluxo.etapa != Fluxo.Etapa.OCIOSO:
		await get_tree().process_frame
	var mundo := Fluxo.cena() as MundoTeralume
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _cena == "rocha":
		var p := Vector3(-52.0, 0.0, 3.0)
		p.y = mundo.altura_chao(p.x, p.z) + 0.05
		mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, PI * 0.5), p))
		mundo.camera.iniciar_exploracao(mundo.explorador, PI * 0.5)
		while not is_instance_valid(mundo.cenas.diretor):
			mundo.explorador.global_position.x -= 0.08
			await get_tree().physics_frame
		print("a pé: a cena começou em ", mundo.explorador.global_position)
	await _fotografar(mundo.cenas, "cena-%s" % _cena, [0.0, 0.5, 0.95])
	await _segundos(1.2)
	await _foto("cena-%s-fim" % _cena)
	print("vistas: ", Jogo.estado.cenas_vistas, " contexto: ", Entrada.contexto, " HUD: ", mundo.get_node(^"HUD").visible)
	var a := mundo.rivais.acampamento(Dados.npc(lugar[2]))
	var p := a.global_transform * Vector3(0, 0, -2.6)
	p.y = mundo.altura_chao(p.x, p.z) + 0.05
	mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, a.global_rotation.y + PI), p))
	mundo.camera.iniciar_exploracao(mundo.explorador, a.global_rotation.y + PI)
	await _segundos(1.0)
	await _conversar(mundo.rivais.abrir_conversa(a), mundo.cenas, "cena-%s" % lugar[2])


## Chegada ao Salão no jogo novo, com a primeira carta ou depois de vencer um rival.
func _salao() -> void:
	var ctx := {}
	if _cena == "prologo":
		Jogo.marcar_cena_vista(AberturaQuarto.ID)
	elif _cena != "abertura":
		Jogo.marcar_cena_vista(RegrasCena.PROLOGO)
		var carta := ScanDados.new()
		carta.especie_id = StringName(Dados.monstros.keys()[0])
		Jogo.estado.colecao.scans.append(carta)
	if _cena.begins_with("luz-"):
		Jogo.marcar_cena_vista(RegrasCena.DESPERTAR)
		var rival := _cena.trim_prefix("luz-")
		for npc in Dados.npcs_em_ordem():
			Jogo.estado.npcs_vencidos.append(StringName(npc.id))
			if npc.id == rival:
				break
			Jogo.marcar_cena_vista(RegrasCena.luz(npc.id))
		ctx = {"rival": StringName(rival)}
	Fluxo.ir_para_salao(ctx)
	var salao: Salao = null
	while salao == null or not (is_instance_valid(salao.cenas.diretor) or is_instance_valid(salao.cenas.abertura)):
		await get_tree().process_frame
		salao = Fluxo.cena() as Salao
	(salao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var nome := "cena-%s" % _cena
	if _cena == "abertura":
		await _fotografar(salao.cenas.abertura, nome, [0.12, 0.5, 0.95])
		await _segundos(0.6)
		await _foto(nome + "-fim")
		if not _video:
			return
	await _fotografar(salao.cenas, nome, [0.12, 0.5, 0.95])
	if is_instance_valid(salao.cenas.luneta):
		await _fotografar(salao.cenas.luneta, "cena-virada", [0.12, 0.5, 0.95])
	await _segundos(1.5)
	await _foto(nome + "-fim")


## Uma parte do final, começando nela (as anteriores contam como vistas).
func _final(parte: String) -> void:
	var partes: Array[StringName] = [RegrasCena.AETHERIS, RegrasCena.SINAL, RegrasCena.GUARDIOES, RegrasCena.QUARTO_FINAL]
	var qual := {"aetheris": 0, "sinal": 1, "guardioes": 2, "quarto": 3, "depois": 4}[parte] as int
	if OS.get_cmdline_user_args().has("--com-lembranca"):
		Jogo.marcar_cena_vista(&"lembranca_bosque")
	for id: StringName in [RegrasCena.PROLOGO, RegrasCena.DESPERTAR, RegrasCena.VIRADA, RegrasCena.ULTIMA_LUTA]:
		Jogo.marcar_cena_vista(id)
	for i in qual:
		Jogo.marcar_cena_vista(partes[i])
	Jogo.estado.colecao.scans.append(ScanDados.new())
	Jogo.estado.colecao.scans[0].especie_id = &"craguil"
	for npc in Dados.npcs_em_ordem():
		Jogo.conhecer_rival(npc)
		Jogo.estado.npcs_vencidos.append(StringName(npc.id))
		Jogo.marcar_cena_vista(RegrasCena.luz(npc.id))
	Jogo.marcar_final_visto()
	Fluxo.ir_para_salao({} if qual < 4 else {"rival": &"campeao"})
	await Fluxo.cena_trocada
	var salao := Fluxo.cena() as Salao
	(salao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	var nome := "cena-final-" + parte
	if qual == 4:
		await _depois_do_final(salao, nome)
		return
	for i in 3:
		await get_tree().process_frame
	var c := salao.cenas
	var dono: Node = [c, c.luneta, c, c.fim][qual]
	await _fotografar(dono, nome, [0.12, 0.5, 0.95])
	if qual == 3:
		var t := 0
		while is_instance_valid(c.fim) and is_instance_valid(c.fim.creditos) and not c.fim.creditos._acabou:
			await _segundos(2.0)
			t += 1
			await _foto("%s-creditos-%02d" % [nome, t])
		await _segundos(2.5)
		await _foto(nome + "-fim")


func _depois_do_final(salao: Salao, nome: String) -> void:
	await _segundos(1.0)
	salao._ao_desafiar_base(Dados.npc(&"campeao"))
	await _segundos(2.4)
	await _foto(nome + "-revanche")
	(salao._camada as ConversaRival).encerrar(false)
	await _segundos(1.5)
	salao.explorador.teleportar(Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 6.5)))
	salao.camera.iniciar_exploracao(salao.explorador, 0.0)
	await _segundos(1.0)
	await _foto(nome + "-nucleo")
	var tela := salao.olhar_pelo_telescopio()
	await _segundos(2.5)
	tela.palco().mira = tela.palco().direcao(4)
	await _segundos(1.6)
	await _foto(nome + "-luneta-1")
	for i in 3:
		tela._resposta.cobrir()
		await _segundos(0.6)
	await _segundos(0.3)
	await _foto(nome + "-luneta-2")


## As nove colunas da Clareira, a fala do Lume e a primeira criatura lida.
func _detalhes() -> void:
	for id: StringName in [RegrasCena.PROLOGO, &"chegada_bosque"]:
		Jogo.marcar_cena_vista(id)
	Fluxo.ir_para_regiao(&"teralume", &"central")
	await Fluxo.cena_trocada
	var mundo := Fluxo.cena() as MundoTeralume
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	var alto := Camera3D.new()
	mundo.add_child(alto)
	alto.fov = 60.0
	alto.look_at_from_position(Vector3(4, 25, 27), Vector3(0, 0, 0))
	alto.make_current()
	await _segundos(1.0)
	await _foto("detalhe-clareira-alto")
	alto.look_at_from_position(Vector3(-2, 2.2, 1), Vector3(-15, 1.6, 4))
	await _segundos(0.4)
	await _foto("detalhe-clareira-lado")
	mundo.camera.camera.make_current()
	_por(mundo, Vector3(-9.0, 0, 5.0), Vector3(-15.0, 0, 5.0))
	await _segundos(10.0)
	await _foto("detalhe-clareira-fala")
	var c := mundo.criaturas.get_node(^"Bosque_Craguil") as Criatura
	var d := (mundo.explorador.global_position - c.global_position).normalized()
	_por(mundo, c.global_position + Vector3(d.x, 0, d.z) * 4.5, c.global_position)
	await _segundos(0.5)
	# De lado, para o Leitor não ficar na frente dela.
	mundo.camera.iniciar_exploracao(mundo.explorador, mundo.explorador.global_rotation.y + 0.55)
	var carta := ScanDados.new()
	carta.especie_id = &"craguil"
	mundo.scan.ultima_escaneada = c
	mundo.scan.carta_concluida.emit(carta)
	for i in 4:
		await _segundos([0.3, 1.0, 2.2, 2.0][i])
		await _foto("detalhe-leitura-%d" % (i + 1))


func _bosque(com_carta: bool) -> MundoTeralume:
	for id: StringName in [RegrasCena.PROLOGO, &"chegada_bosque", FalaDasColunas.VISTA, PrimeiraLeitura.VISTA]:
		Jogo.marcar_cena_vista(id)
	if com_carta:
		Jogo.estado.colecao.scans.append(ScanDados.new())
		Jogo.estado.colecao.scans[0].especie_id = &"craguil"
	Fluxo.ir_para_regiao(&"teralume", &"central")
	await Fluxo.cena_trocada
	var mundo := Fluxo.cena() as MundoTeralume
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	return mundo


func _olho(mundo: MundoTeralume, de: Vector3, para: Vector3, fov := 55.0) -> void:
	var c := mundo.get_node_or_null(^"OlhoCaptura") as Camera3D
	if c == null:
		c = Camera3D.new()
		c.name = "OlhoCaptura"
		mundo.add_child(c)
	c.fov = fov
	c.look_at_from_position(de, para)
	c.make_current()


## O Posto dos Leitores: por fora, soterrado; depois, aberto e por dentro, com a câmera do jogo.
func _posto() -> void:
	var mundo := await _bosque(false)
	var posto := (mundo.travessia as TravessiaTeralume).posto
	var em := func(x: float, y: float, z: float) -> Vector3: return posto.to_global(Vector3(x, y, z))
	mundo.criaturas.process_mode = Node.PROCESS_MODE_DISABLED
	_por(mundo, em.call(1.0, 0, 14.0), posto.porta())
	await _segundos(2.0)
	await _foto("posto-1-chegando")
	for v: Array in [["2-frente", Vector3(-5, 3.2, 12), Vector3(0, 1.2, 1)], ["3-lado", Vector3(11, 4.5, 5), Vector3(0, 1.0, -0.5)],
			["4-atras", Vector3(-9, 6, -9), Vector3(0, 1.0, 0)], ["5-alto", Vector3(0, 13, 9), Vector3(0, 0, 0)]]:
		_olho(mundo, em.call(v[1].x, v[1].y, v[1].z), em.call(v[2].x, v[2].y, v[2].z))
		await _segundos(0.3)
		await _foto("posto-" + v[0])
	posto.entulho.abrir(false)
	mundo.camera.camera.make_current()
	_por(mundo, em.call(0.0, 0, 4.2), posto.porta())
	mundo.explorador.global_position.y = em.call(0, 0.05, 0).y
	await _segundos(0.8)
	await _foto("posto-6-varanda")
	for v: Array in [["7-mesa", Vector3(0.2, 0.05, 0.7), Vector3(0.3, 0, -1)], ["8-palha", Vector3(-1.0, 0.05, 0.6), Vector3(-2.2, 0, -1.2)]]:
		var p: Vector3 = em.call(v[1].x, v[1].y, v[1].z)
		var rumo := OuvinteCenas.rumo(p, em.call(v[2].x, 0, v[2].z))
		mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, rumo), p))
		mundo.camera.iniciar_exploracao(mundo.explorador, rumo)
		await _segundos(1.0)
		await _foto("posto-" + v[0])
	_olho(mundo, em.call(0.35, 1.75, 0.5), em.call(0.35, 0.8, -0.75), 60.0)
	mundo.explorador.visible = false
	await _segundos(0.3)
	await _foto("posto-9-tampo")
	posto.ler(1)
	await _segundos(0.5)
	await _foto("posto-10-bilhete")


## O Craguil: mordendo pedra, indo ao Posto, quebrando o entulho, comendo e dormindo lá dentro.
func _craguil() -> void:
	var mundo := await _bosque(false)
	var h := mundo.historia_craguil
	var c := h.criatura
	var posto := h.posto
	_por(mundo, c.global_position + Vector3(4, 0, 9), c.global_position)
	while h.passo != HistoriaCraguil.Passo.MORDENDO:
		await get_tree().process_frame
	var lado := c.global_basis * Vector3(-1.6, 2.6, -2.6)
	_olho(mundo, c.global_position + lado, c.global_position + Vector3.UP * 0.6)
	for t: float in [0.5, 0.75, 0.7]:
		await _segundos(t)
		await _foto("craguil-1-morde-%d" % int(h._t * 100))
	Jogo.estado.colecao.scans.append(ScanDados.new())
	Jogo.estado.colecao.scans[0].especie_id = &"craguil"
	h._t = 99.0
	_por(mundo, posto.to_global(Vector3(4.5, 0, 9.5)), posto.porta())
	mundo.camera.camera.make_current()
	while h.passo != HistoriaCraguil.Passo.INDO:
		await get_tree().process_frame
	await _segundos(2.0)
	await _foto("craguil-3-vai")
	while h.passo != HistoriaCraguil.Passo.QUEBRANDO:
		await get_tree().process_frame
	print("chegou em ", h._t, " perto ", c.global_position.distance_to(posto.frente_da_porta()))
	_olho(mundo, posto.to_global(Vector3(4.5, 2.6, 8.5)), posto.to_global(Vector3(0, 0.9, 3.0)))
	await _segundos(1.7)
	await _foto("craguil-4-quebra")
	while h.passo != HistoriaCraguil.Passo.COMENDO:
		await get_tree().process_frame
	for t: float in [0.5, 1.2, 1.7]:
		await _segundos(t)
		await _foto("craguil-5-abriu-%d" % int(t * 10))
	_olho(mundo, posto.to_global(Vector3(-3.2, 1.5, 4.3)), posto.to_global(Vector3(0, 0.5, 3.9)))
	await _segundos(0.4)
	await _foto("craguil-5-come")
	await _segundos(3.0 if _video else 0.0)
	while h.fase() != RegrasPosto.Fase.VIDA_NOVA:
		await get_tree().process_frame
	Jogo.relogio.descansar()
	Jogo.relogio.descansar()
	mundo.clima.ajustar_agora()
	while h.passo != HistoriaCraguil.Passo.INDO_DORMIR:
		await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	while h.passo == HistoriaCraguil.Passo.INDO_DORMIR:
		await get_tree().process_frame
	print("deitou em ", (Time.get_ticks_msec() - t0) / 1000.0, " em ", posto.to_local(c.global_position))
	_por(mundo, posto.to_global(Vector3(0, 0, 1.2)), posto.palha())
	mundo.explorador.global_position.y = posto.global_position.y + 0.05
	mundo.camera.camera.make_current()
	await _segundos(3.0)
	await _foto("craguil-6-dorme")


func _virar_de_perto(mundo: MundoTeralume, h: HistoriaCriatura) -> void:
	Jogo.estado.colecao.scans.append(ScanDados.new())
	Jogo.estado.colecao.scans[-1].especie_id = h.especie()
	while h.passo != HistoriaCriatura.LIVRE:
		await get_tree().process_frame
	h._t = 99.0
	while not h.em_virada():
		await get_tree().process_frame


## O Fumarel: o susto com a fumaça, a ida ao Posto, o fogo e a guarda, de noite.
func _fumarel() -> void:
	Jogo.estado.periodo = RegrasTempo.NOITE
	Jogo.estado.bloqueios_abertos.append(RegrasPosto.PORTA)
	var mundo := await _bosque(false)
	var h := mundo.historia_fumarel
	var posto := h.posto
	_por(mundo, posto.to_global(Vector3(9, 0, 13)), posto.porta())
	while h.passo != HistoriaFumarel.Passo.SUSTO:
		await get_tree().process_frame
	var c := h.criatura
	_olho(mundo, c.global_position + c.global_basis * Vector3(3.0, 1.7, -2.2), c.global_position + Vector3.UP * 0.7)
	for t: float in [0.4, 0.4, 0.5]:
		await _segundos(t)
		await _foto("fumarel-1-susto-%d" % int(h._t * 100))
	await _virar_de_perto(mundo, h)
	c.global_position = h._chao(Vector2(-14, -8))
	mundo.camera.camera.make_current()
	await _segundos(2.0)
	await _foto("fumarel-2-vai")
	while h.passo < HistoriaFumarel.Passo.CHEGANDO:
		await get_tree().process_frame
	_olho(mundo, posto.to_global(Vector3(-3.0, 2.2, 8.5)), posto.to_global(Vector3(1.4, 0.9, 3.6)))
	while h.passo != HistoriaFumarel.Passo.ACENDENDO:
		await get_tree().process_frame
	for t: float in [0.5, 0.9]:
		await _segundos(t)
		await _foto("fumarel-3-acende-%d" % int(h._t * 100))
	await _segundos(6.0)
	await _foto("fumarel-4-guarda")
	mundo.camera.camera.make_current()
	_por(mundo, Vector3(-6, 0, 3), posto.porta())
	await _segundos(1.5)
	await _foto("fumarel-5-da-clareira")


## O Velamar: a pata na água, o mergulho, a lente na margem e o nado.
func _velamar() -> void:
	Jogo.estado.periodo = RegrasTempo.AMANHECER
	var mundo := await _bosque(false)
	var h := mundo.historia_velamar
	var c := h.criatura
	_por(mundo, h._chao(Vector2(13, 12)), h._chao(MapaTeralume.LAGO))
	while h.passo != HistoriaVelamar.Passo.PATA:
		await get_tree().process_frame
	_olho(mundo, c.global_position + Vector3(-3.0, 1.8, -2.6), c.global_position + Vector3.UP * 0.8)
	for t: float in [1.0, 0.5]:
		await _segundos(t)
		await _foto("velamar-1-pata-%d" % int(h._t * 100))
	await _virar_de_perto(mundo, h)
	_olho(mundo, h._chao(Vector2(14.5, 14.5)) + Vector3.UP * 3.0, h._chao(MapaTeralume.LAGO) + Vector3(0, 0.6, -2.0))
	while h.passo != HistoriaVelamar.Passo.ENTRANDO:
		await get_tree().process_frame
	for i in 2:
		await _segundos(1.2)
		await _foto("velamar-2-entra-%d" % i)
	while h.passo != HistoriaVelamar.Passo.SUMIDO:
		await get_tree().process_frame
	await _segundos(0.25)
	await _foto("velamar-3-some")
	while h.passo != HistoriaVelamar.Passo.VOLTANDO:
		await get_tree().process_frame
	await _segundos(1.0)
	await _foto("velamar-4-volta")
	while h.fase() != RegrasPosto.Fase.VIDA_NOVA:
		await get_tree().process_frame
	await _segundos(0.8)
	await _foto("velamar-5-lente")
	h._comecar_a_nadar()
	for i in 2:
		await _segundos(3.5)
		await _foto("velamar-6-nada-%d" % i)
	mundo.camera.camera.make_current()
	_por(mundo, h.posto.lente.global_position + Vector3(-0.8, 0, -1.4), h.posto.lente.global_position)
	await _segundos(1.2)
	await _foto("velamar-7-pega")


## A lembrança do Posto, de noite, e o que muda depois: a caneca, as pegadas, a mesa e a fala nova do Vigia.
func _lembranca() -> void:
	Jogo.estado.periodo = RegrasTempo.NOITE
	Jogo.estado.bloqueios_abertos.append_array([RegrasPosto.PORTA, RegrasPosto.FOGO])
	for id: StringName in [RegrasPosto.VIRADA_CRAGUIL, RegrasPosto.VIRADA_FUMAREL, RegrasPosto.VIRADA_VELAMAR, RegrasPosto.LENTE_ACHADA]:
		Jogo.marcar_cena_vista(id)
	Jogo.conhecer_rival(Dados.npc(&"vigia"))
	var mundo := await _bosque(true)
	var posto := (mundo.travessia as TravessiaTeralume).posto
	await _segundos(1.0)
	var p := posto.to_global(Vector3(0.6, 0.05, 0.6))
	mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, posto.rotation.y), p))
	mundo.camera.iniciar_exploracao(mundo.explorador, posto.rotation.y)
	while not is_instance_valid(posto.lembranca):
		await get_tree().process_frame
	await _fotografar(posto.lembranca, "lembranca", [0.12, 0.5, 0.95])
	await _segundos(1.5)
	await _foto("lembranca-fim")
	posto._receber_visita()
	_olho(mundo, posto.to_global(Vector3(0.9, 2.2, 1.9)), posto.to_global(Vector3(-0.6, 0.5, -0.2)), 60.0)
	mundo.ouvinte_lume.lume.visible = false
	mundo.explorador.visible = false
	await _segundos(0.4)
	await _foto("lembranca-visita")
	posto.ler(PostoLeitores.LIVRO)
	await _segundos(0.5)
	await _foto("lembranca-livro")
	posto._tela.fechar()
	mundo.ouvinte_lume.lume.visible = true
	mundo.explorador.visible = true
	mundo.camera.camera.make_current()
	var a := mundo.rivais.acampamento(Dados.npc(&"vigia"))
	_por(mundo, a.global_transform * Vector3(0, 0, -2.6), a.global_position)
	await _segundos(0.5)
	await _conversar(mundo.rivais.abrir_conversa(a), mundo.cenas, "lembranca-vigia")


## Os momentos da vida de todo dia no Bosque, um atrás do outro.
func _momentos() -> void:
	Jogo.estado.bloqueios_abertos.append_array([RegrasPosto.PORTA, RegrasPosto.FOGO])
	for id: StringName in [RegrasPosto.VIRADA_CRAGUIL, RegrasPosto.VIRADA_FUMAREL, RegrasPosto.VIRADA_VELAMAR, RegrasPosto.LENTE_POSTA, &"lembranca_bosque"]:
		Jogo.marcar_cena_vista(id)
	Jogo.estado.periodo = RegrasTempo.DIA
	var mundo := await _bosque(true)
	var vida := mundo.get_node(^"VidaBosque") as VidaBosque
	var posto := vida.posto
	mundo.explorador.visible = false
	mundo.get_node(^"HUD").visible = false
	vida.set_process(false)
	await _segundos(1.0)
	var filmar := func(id: StringName, quem: StringName, de: Vector3, tempos: Array) -> void:
		var h := vida.historia(quem)
		h._soltar()
		vida.momento = id
		vida.encenar()
		for i in tempos.size():
			await _segundos(tempos[i])
			_olho(mundo, h.criatura.global_position + de, h.criatura.global_position + Vector3.UP * 0.6)
			await _foto("momento-%s-%d" % [id, i])
	await filmar.call(RegrasMomentos.ESCORREGA, &"craguil", Vector3(-3, 1.8, -3.2), [0.5, 0.6, 0.5, 1.0])
	var c := vida.historia(&"craguil")
	var v := vida.historia(&"velamar").criatura.global_position
	c._por_em(c._chao(Vector2(v.x - 6, v.z + 1)))
	await _segundos(1.0)
	await filmar.call(RegrasMomentos.CHEIRA, &"craguil", Vector3(-3.5, 2.2, 3.5), [3.0, 1.2, 1.2, 1.5])
	Jogo.relogio.descansar()
	Jogo.relogio.descansar()
	mundo.clima.ajustar_agora()
	await _segundos(0.5)
	c._soltar()
	c._por_em(posto.palha())
	c._deitar()
	await _segundos(1.0)
	await filmar.call(RegrasMomentos.RONCA, &"craguil", posto.global_basis * Vector3(2.6, 1.6, 2.2), [0.5, 1.2, 1.6])
	var f := vida.historia(&"fumarel")
	f._por_em(f._chao(Vector2(4, -8)))
	await filmar.call(RegrasMomentos.ATRAVESSA, &"fumarel", Vector3(-3.4, 1.8, -2.4), [0.9, 0.6, 1.0, 0.7])
	var a := vida.historia(&"velamar")
	a._por_em(posto.to_global(Vector3(0, 0, 9)))
	f._por_em(posto.guarda())
	vida.momento = RegrasMomentos.OS_TRES
	vida.encenar()
	_olho(mundo, posto.to_global(Vector3(-5.5, 3.2, 10)), posto.to_global(Vector3(0, 0.8, 3)))
	await _segundos(9.0)
	await _foto("momento-os-tres")
	a._soltar()
	f._soltar()
	a._por_em(a._chao(HistoriaVelamar.MARGEM[0] + Vector2(-1, -2)))
	f._por_em(f._chao(HistoriaVelamar.MARGEM[0] + Vector2(-4, -2)))
	vida.momento = RegrasMomentos.ENCARAM
	vida.encenar()
	_olho(mundo, a._chao(HistoriaVelamar.MARGEM[0] + Vector2(-1.3, 5.5)) + Vector3.UP * 2.6, a._chao(HistoriaVelamar.MARGEM[0] + Vector2(-1.3, 0)) + Vector3.UP * 0.7)
	for i in 3:
		await _segundos(2.6)
		await _foto("momento-encaram-%d" % i)


## A história de uma região inteira: o lugar, a criatura perdida, a virada, a lembrança e o que muda depois.
func _lugar(id: StringName) -> void:
	var periodo := {&"mares": RegrasTempo.ENTARDECER, &"cinzas": RegrasTempo.ENTARDECER, &"dunas": RegrasTempo.ENTARDECER, &"rocha": RegrasTempo.DIA}
	Jogo.estado.periodo = periodo[id]
	for v: StringName in [RegrasCena.PROLOGO, &"chegada_bosque", StringName("chegada_%s" % id), FalaDasColunas.VISTA, PrimeiraLeitura.VISTA, RegrasCena.luz("andarilha"), RegrasCena.luz("duelista")]:
		Jogo.marcar_cena_vista(v)
	Fluxo.ir_para_regiao(LUGARES[String(id)][0], LUGARES[String(id)][1])
	await Fluxo.cena_trocada
	var mundo := Fluxo.cena() as MundoTeralume
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	var lugar := (mundo.travessia as TravessiaTeralume).lugar
	var h := mundo.historia_regiao
	var n := "lugar-%s-" % id
	# Só para a gravação: ninguém ataca o Leitor.
	for c in mundo.lista_criaturas():
		if c != h.criatura:
			c.percepcao.alvo = null
	h.criatura.percepcao.alvo = null
	await _segundos(0.6)
	_por(mundo, lugar.em(1.0, 0, 13.0), lugar.global_position)
	await _segundos(1.5)
	await _foto(n + "01-chegando")
	_olho(mundo, lugar.em(-7.5, 5.0, 11.0), lugar.em(0, 0.8, -0.5), 55.0)
	await _segundos(0.3)
	await _foto(n + "02-frente")
	_olho(mundo, lugar.em(0.5, 3.4, 5.6), lugar.em(0, 0.8, -1.5), 62.0)
	await _segundos(0.3)
	await _foto(n + "03-dentro")
	h._pausa = 0.0
	h._vagar()
	for i in 3:
		await _segundos(1.6)
		var c := h.criatura.global_position
		_olho(mundo, c + Vector3(-4.0, 2.4, 4.4), c + Vector3.UP * 0.9)
		await _foto(n + "04-perdida-%d" % i)
	Jogo.estado.colecao.scans.append(ScanDados.new())
	Jogo.estado.colecao.scans[-1].especie_id = h.especie()
	while h.passo != HistoriaCriatura.LIVRE:
		await get_tree().process_frame
	h._t = 99.0
	_por(mundo, lugar.em(1.5, 0, 11.0), lugar.global_position)
	mundo.camera.camera.make_current()
	while not h.em_virada():
		await get_tree().process_frame
	await _segundos(1.5)
	await _foto(n + "05-virada")
	if id == &"cinzas" or id == &"dunas":
		var alvo := 20
		var t0 := Time.get_ticks_msec()
		while h.passo != alvo and Time.get_ticks_msec() - t0 < 30000:
			await get_tree().process_frame
		print("esperando em ", lugar.to_local(h.criatura.global_position))
		_olho(mundo, lugar.em(-4.5, 3.2, 8.5), lugar.em(0.8, 0.6, 2.0), 58.0)
		await _segundos(0.8)
		await _foto(n + "06-espera")
		if id == &"cinzas":
			mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, lugar.em(2.4, 0.05, 2.6)))
		else:
			(h as HistoriaDunamonte).tirar_carga()
	var i := 0
	while h.em_virada() and i < 24:
		await _segundos(1.2)
		if i % 2 == 0:
			var c := h.criatura.global_position
			_olho(mundo, c + lugar.global_basis * Vector3(-3.6, 2.6, 5.0), c + Vector3.UP * 0.9)
			await _foto(n + "07-vira-%02d" % i)
		i += 1
	print("virou: ", lugar.virou(), " passo ", h.passo, " em ", lugar.to_local(h.criatura.global_position))
	await _segundos(1.0)
	_olho(mundo, lugar.em(0.5, 3.4, 5.6), lugar.em(0, 0.8, -1.5), 62.0)
	await _foto(n + "08-depois")
	await _fotografar(lugar.lembrar(), n + "09-lembranca", [0.5, 0.95])
	mundo.camera.camera.make_current()
	await _segundos(1.0)
	await _foto(n + "10-fim")
	if id == &"mares":
		_olho(mundo, Vector3(16, 4, -40), Vector3(18, 16, 190), 50.0)
		await _segundos(0.4)
		await _foto(n + "11-farol")


## Onde as cinco lembranças aparecem depois: a mesa do Posto, a luneta e a Arena.
func _pagamentos() -> void:
	for id: StringName in [&"lembranca_bosque", &"lembranca_mares", &"lembranca_cinzas", &"lembranca_dunas", &"lembranca_rocha", RegrasPosto.LENTE_POSTA, RegrasCena.DESPERTAR]:
		Jogo.marcar_cena_vista(id)
	Jogo.estado.bloqueios_abertos.append(RegrasPosto.PORTA)
	var mundo := await _bosque(true)
	var posto := (mundo.travessia as TravessiaTeralume).posto
	await _segundos(0.8)
	mundo.explorador.teleportar(Transform3D(Basis.IDENTITY, posto.to_global(Vector3(-1.9, 0.05, 1.4))))
	_olho(mundo, posto.to_global(Vector3(0.35, 1.9, 0.45)), posto.to_global(Vector3(0.35, 0.8, -0.8)), 62.0)
	await _segundos(0.6)
	await _foto("pagamento-1-mesa")
	posto.ler(PostoLeitores.MESA)
	await _segundos(0.5)
	await _foto("pagamento-2-texto")
	posto._tela.fechar()
	for npc in Dados.npcs_em_ordem():
		Jogo.conhecer_rival(npc)
		if npc.id != "campeao":
			Jogo.estado.npcs_vencidos.append(StringName(npc.id))
			Jogo.marcar_cena_vista(RegrasCena.luz(npc.id))
	Jogo.marcar_cena_vista(RegrasCena.VIRADA)
	Fluxo.ir_para_salao({"rival": &"mestre"})
	await Fluxo.cena_trocada
	var salao := Fluxo.cena() as Salao
	(salao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	await _segundos(1.5)
	await _foto("pagamento-3-arena")
	var tela := salao.olhar_pelo_telescopio()
	await _segundos(2.5)
	for i in 4:
		tela.palco().mira = tela.palco().direcao(i)
		await _segundos(1.4)
		await _foto("pagamento-4-ilha-%d" % (i + 1))


## A miragem da caravana, ao entardecer, e a Aerisca atrás do Sirocal.
func _miragem() -> void:
	Jogo.estado.periodo = RegrasTempo.ENTARDECER
	for v: StringName in [RegrasCena.PROLOGO, &"chegada_dunas", PrimeiraLeitura.VISTA]:
		Jogo.marcar_cena_vista(v)
	Fluxo.ir_para_regiao(&"dunas", &"oeste_bosque")
	await Fluxo.cena_trocada
	var mundo := Fluxo.cena() as MundoTeralume
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	for x: float in [-78.0, -58.0, -30.0]:
		_por(mundo, Vector3(x, 0, -34), Vector3(2, 0, -52))
		await _segundos(3.0)
		await _foto("miragem-%d" % int(-x))
	print("especies: ", mundo.lista_criaturas().map(func(c: Criatura) -> String: return c.especie.id))


## A conversa nova de um Guardião no acampamento dele, depois das lembranças.
func _conversa_nova(quem: String) -> void:
	var npc := Dados.npc(StringName(quem))
	for id: StringName in [RegrasCena.PROLOGO, &"chegada_bosque", PrimeiraLeitura.VISTA, FalaDasColunas.VISTA, StringName("chegada_%s" % npc.acampamento.regiao), StringName("encontro_" + quem)] + npc.acampamento.marcas_depois:
		Jogo.marcar_cena_vista(id)
	Jogo.conhecer_rival(npc)
	var lugar: Array = LUGARES[String(npc.acampamento.regiao)]
	Fluxo.ir_para_regiao(lugar[0], lugar[1])
	await Fluxo.cena_trocada
	var mundo := Fluxo.cena() as MundoTeralume
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	var a := mundo.rivais.acampamento(npc)
	_por(mundo, a.global_transform * Vector3(0, 0, -2.6), a.global_position)
	await _segundos(1.0)
	await _conversar(mundo.rivais.abrir_conversa(a), mundo.cenas, "conversa-" + quem)


## Como as outras espécies se dão: Cinzalar (cinzas), quem dorme perto da anciã (mares), o Prismolito no sol e o Craguil
## comendo atrás do Talhuno (rocha).
func _especies(id: StringName) -> void:
	Jogo.estado.periodo = RegrasTempo.AMANHECER if id == &"cinzas" else RegrasTempo.DIA
	for v: StringName in [RegrasCena.PROLOGO, &"chegada_bosque", StringName("chegada_%s" % id), FalaDasColunas.VISTA, PrimeiraLeitura.VISTA, &"virada_talhuno"]:
		Jogo.marcar_cena_vista(v)
	Fluxo.ir_para_regiao(LUGARES[String(id)][0], LUGARES[String(id)][1])
	await Fluxo.cena_trocada
	var mundo := Fluxo.cena() as MundoTeralume
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	var r := mundo.get_node(^"RelacoesCriaturas") as RelacoesCriaturas
	for c in mundo.lista_criaturas():
		c.percepcao.alvo = null
	await _segundos(0.6)
	if id == &"cinzas":
		var achadas := {}
		for c in mundo.lista_criaturas():
			achadas[c.especie.id] = c
		print("achadas ", achadas.keys())
		if not achadas.has("cinzalar"):
			return
		var z := achadas["cinzalar"] as Criatura
		_por(mundo, z.global_position + Vector3(9, 0, 9), z.global_position)
		z.cerebro._esperando = true
		z.cerebro._espera = 30.0
		await _segundos(2.0)
		_olho(mundo, z.global_position + Vector3(3.5, 2.0, 4.0), z.global_position + Vector3.UP * 0.8)
		await _foto("especies-cinzalar-1-pousado")
		if achadas.has("cindravil"):
			var f := achadas["cindravil"] as Criatura
			f.global_position = z.global_position + Vector3(-7, 1, -3)
			await _segundos(3.0)
			_olho(mundo, z.global_position + Vector3(4.5, 0.5, 8.0), z.global_position + Vector3(-2, -0.5, 0))
			await _foto("especies-cinzalar-2-alto")
	elif id == &"mares":
		print("dormem ", r.dormem.map(func(c: Criatura) -> String: return c.especie.id))
		_por(mundo, Vector3(-52, 0, 76), Vector3(-50, 0, 60))
		await _segundos(2.0)
		_olho(mundo, Vector3(-40, 9.0, 76), Vector3(-54, 1.5, 58))
		await _foto("especies-mares-1")
		mundo.camera.camera.make_current()
		await _segundos(1.0)
		await _foto("especies-mares-2")
	else:
		var sol := mundo.get_node(^"Sol_Rocha_Prismolito1") as SolPrismolito
		_por(mundo, sol.global_position + Vector3(7, 0, 5), sol.global_position)
		await _segundos(2.0)
		_olho(mundo, sol.global_position + Vector3(5.0, 3.2, 5.5), sol.global_position + Vector3.UP * 1.2)
		await _segundos(0.4)
		await _foto("especies-prismolito")
		var h := mundo.historia_regiao
		var c := mundo.criaturas.get_node(RelacoesCriaturas.SEGUIDOR) as Criatura
		_por(mundo, h.criatura.global_position + Vector3(5, 0, 6), h.criatura.global_position)
		await _segundos(1.0)
		c.global_position = h.criatura.global_position + h.criatura.global_basis.z * 3.5 + Vector3.UP * 0.2
		h._soltar()
		h._descansos = 1
		h._viver()
		for i in 6:
			await _segundos(1.4)
			var p := h.criatura.global_position
			_olho(mundo, p + Vector3(4.5, 3.4, 5.5), p + Vector3.UP * 0.6 - h.criatura.global_basis.z)
			await _foto("especies-talhuno-%d" % i)


func _por(mundo: MundoTeralume, p: Vector3, para: Vector3) -> void:
	p.y = mundo.altura_chao(p.x, p.z) + 0.05
	var rumo := OuvinteCenas.rumo(p, para)
	mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, rumo), p))
	mundo.camera.iniciar_exploracao(mundo.explorador, rumo)


## O cabide da Nara antes e depois do final.
func _nara() -> void:
	var carta := ScanDados.new()
	carta.especie_id = &"craguil"
	Jogo.estado.colecao.scans.append(carta)
	Jogo.marcar_cena_vista(&"conversa_treinadora")
	Fluxo.ir_para_salao()
	await Fluxo.cena_trocada
	var salao := Fluxo.cena() as Salao
	(salao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	var treino := salao.estacao(Salao.ESTACAO_TREINO)
	var p := treino.global_transform * Vector3(0, 0, 1.6)
	var rumo := OuvinteCenas.rumo(p, treino.global_position)
	salao.explorador.teleportar(Transform3D(Basis(Vector3.UP, rumo), p))
	salao.camera.iniciar_exploracao(salao.explorador, rumo)
	await _segundos(1.0)
	await _foto("detalhe-nara-antes")
	var conversa := salao.interagir(Salao.ESTACAO_TREINO) as ConversaRival
	conversa.avancar()
	conversa.avancar()
	await _segundos(2.5)
	await _foto("detalhe-nara-fala")
	conversa.encerrar(false)
	Jogo.marcar_cena_vista(RegrasCena.QUARTO_FINAL)
	get_tree().call_group(CabideFaixas.GRUPO, &"atualizar")
	await _segundos(0.6)
	await _foto("detalhe-nara-depois")


## A criatura do Bosque que esqueceu de novo: vista de longe, de perto e lembrando. O Vigia recusa a luta antes disso.
func _recaida() -> void:
	for id: StringName in [RegrasCena.PROLOGO, RegrasCena.DESPERTAR, &"chegada_bosque", &"luz_novato", &"luz_duelista", &"luz_andarilha"]:
		Jogo.marcar_cena_vista(id)
	var carta := ScanDados.new()
	carta.especie_id = &"craguil"
	Jogo.estado.colecao.scans.append(carta)
	Jogo.estado.npcs_vencidos.assign([&"novato", &"duelista", &"andarilha"])
	Jogo.conhecer_rival(Dados.npc(&"vigia"))
	Fluxo.ir_para_salao({"rival": &"vigia"})
	await Fluxo.cena_trocada
	var salao := Fluxo.cena() as Salao
	await _segundos(1.0)
	salao.desafiar(Dados.npc(&"vigia"))
	await _segundos(2.5)
	await _foto("recaida-vigia-1")
	(salao.camada_aberta() as ConversaRival).avancar()
	(salao.camada_aberta() as ConversaRival).avancar()
	await _segundos(3.5)
	await _foto("recaida-vigia-2")
	Fluxo.ir_para_regiao(&"teralume", &"central")
	await Fluxo.cena_trocada
	var mundo := Fluxo.cena() as MundoTeralume
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	await _segundos(1.0)
	await _foto("recaida-bosque-1-guia")
	var c := mundo.recaida.criatura
	var d := (mundo.explorador.global_position - c.global_position).normalized()
	var p := c.global_position + Vector3(d.x, 0.0, d.z) * 6.0
	p.y = mundo.altura_chao(p.x, p.z) + 0.05
	var rumo := OuvinteCenas.rumo(p, c.global_position)
	mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, rumo), p))
	mundo.camera.iniciar_exploracao(mundo.explorador, rumo)
	await _segundos(1.6)
	await _foto("recaida-bosque-2-perdida")
	mundo.scan.ultima_escaneada = c
	mundo.scan.carta_concluida.emit(carta)
	await _segundos(2.4)
	await _foto("recaida-bosque-3-lembrou")


## A conversa da Campeã antes da última luta, com as cinco luzes acesas, e o mapa com a Costa perdendo letras.
func _ultima_luta() -> void:
	if OS.get_cmdline_user_args().has("--com-lembranca"):
		Jogo.marcar_cena_vista(&"lembranca_bosque")
	for id: StringName in [RegrasCena.PROLOGO, RegrasCena.DESPERTAR, RegrasCena.VIRADA]:
		Jogo.marcar_cena_vista(id)
	Jogo.estado.colecao.scans.append(ScanDados.new())
	Jogo.estado.colecao.scans[0].especie_id = &"craguil"
	for npc in Dados.npcs_em_ordem():
		Jogo.conhecer_rival(npc)
		if npc.id != "campeao":
			Jogo.estado.npcs_vencidos.append(StringName(npc.id))
			Jogo.marcar_cena_vista(RegrasCena.luz(npc.id))
	Fluxo.ir_para_salao({"rival": &"campeao"})
	await Fluxo.cena_trocada
	var salao := Fluxo.cena() as Salao
	await _segundos(1.0)
	if not _video:
		Jogo.estado.destinos_liberados.assign([&"bosque", &"mares", &"cinzas"])
		await _segundos(0.5)
		var mapa := salao.abrir_mapa(&"mares")
		await _segundos(1.5)
		await _foto("costa-mapa")
		mapa.fechar_pedido.emit()
		await _segundos(0.5)
	salao._ao_desafiar_base(Dados.npc(&"campeao"))
	await _conversar(salao._camada as ConversaRival, salao.encontro, "cena-ultima-luta")
	print("camada depois: ", salao.camada_aberta())


func _novato() -> void:
	var salao := Fluxo.cena() as Salao
	var npc := Dados.npc(&"novato")
	salao.contexto = {"rival": npc.id}
	salao._chegar_no_lugar()
	await _segundos(1.0)
	if not salao.encontro.tentar(npc):
		push_error("o encontro não começou")
		return
	await _conversar(salao._camada as ConversaRival, salao.encontro, "cena-novato")
	print("camada depois: ", salao.camada_aberta())


## Passa as falas da conversa, com um quadro de cada plano. `dono` tem o `diretor`.
func _conversar(conversa: ConversaRival, dono: Node, nome: String) -> void:
	for i in conversa.total():
		await _segundos((dono.get(&"diretor") as DiretorCena)._dur + 0.4 if _video else 2.4)
		await _foto("%s-%d" % [nome, i + 1])
		if not _video:
			# E o fim do plano, onde a lente está mais perto.
			var d := dono.get(&"diretor") as DiretorCena
			while d._t < d._dur:
				await get_tree().process_frame
			await _foto("%s-%d-ultimo" % [nome, i + 1])
		conversa.avancar()
		if is_instance_valid(conversa) and not conversa.is_queued_for_deletion() and conversa.indice == i:
			conversa.avancar()
	await _segundos(6.0 if _video else 1.6)
	await _foto("%s-fim" % nome)


## Quadros de cada plano da cena que está tocando, nas frações dadas.
func _fotografar(dono: Node, nome: String, fracoes: Array) -> void:
	var d := dono.get(&"diretor") as DiretorCena
	# Quadros do vídeo em que a cena começa e acaba (para cortar).
	print("corte ", nome, " de ", Engine.get_frames_drawn())
	while is_instance_valid(d) and not d.is_queued_for_deletion():
		var i := d.plano_atual()
		for f: float in fracoes:
			while is_instance_valid(d) and d.plano_atual() == i and d._t < f * d._dur:
				await get_tree().process_frame
			if not is_instance_valid(d) or d.plano_atual() != i:
				break
			await _foto("%s-%d-%02d" % [nome, i + 1, int(f * 100)])
		while is_instance_valid(d) and not d.is_queued_for_deletion() and d.plano_atual() == i:
			# O plano espera o jogador: responde por ele.
			if d.cena.planos[i].esperar and d._t > d._dur:
				d.confirmou.emit()
				await _segundos(0.24)
				await _foto("%s-%d-coberta" % [nome, i + 1])
				await _segundos(0.5)
			await get_tree().process_frame
	print("corte ", nome, " ate ", Engine.get_frames_drawn())


func _segundos(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _foto(nome: String) -> void:
	if _video:
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(_pasta.path_join(nome + ".webp"), true, Captura.QUALIDADE)
	print("foto ", nome)
