extends Node
## Evidência das cenas de câmera (design/conteudo/historia-e-cenas.md): joga pelo Fluxo a chegada a uma região e o
## encontro com o rival dela (ou o Novato, no Salão) e salva quadros de cada plano. Usa preferências de teste e não grava
## save. Rodar sem --headless, uma cena por vez (dá para abrir várias ao mesmo tempo):
##   godot --path prototipo res://ferramentas/capturar_cenas.tscn -- --cena=cinzas --saida=C:/pasta
## --cena: bosque (padrão), cinzas, mares, dunas, rocha, novato, abertura, prologo, despertar, recaida, ultima-luta, detalhes (colunas da Clareira e
## primeira leitura), nara (o cabide), luz-<rival> ou uma parte do final: final-aetheris,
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
