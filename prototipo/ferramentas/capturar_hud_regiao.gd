extends Node
## HUD da Região nos momentos dos conceitos (design/ux/hud-regiao-conceitos.md, direção F + H): explorando,
## escaneando (agachado, marcada, desconfiada), notado trocando de eco (Alerta, correndo) e mirando um bloqueio. Grava hud-regiao-*.webp. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_hud_regiao.tscn -- --saida=C:/caminho/production/qa/evidence
##   (--controle mostra os glifos do controle; --sem-hud grava só hud-regiao-base-sem-hud.webp, o jogo limpo com uma
##   criatura por perto, base para os conceitos de design/ux/hud-regiao-conceitos.md)

const CENA := "res://cenas/mundo/teralume.tscn"

var _pasta := ""
var _mundo: MundoTeralume
var _sufixo := ""
var _sem_hud := false


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		elif arg == "--controle":
			_sufixo = "-controle"
		elif arg == "--sem-hud":
			_sem_hud = true
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(240.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	_rodar()


func _rodar() -> void:
	_mundo = (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	(_mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	_mundo.ecos.usar_entrada = false
	if _sufixo != "":
		Entrada.dispositivo = Entrada.CONTROLE
		Entrada.dispositivo_mudou.emit(Entrada.CONTROLE)
	Jogo.estado.periodo = &"dia"
	Jogo.estado.tempo_no_periodo = 0.0
	_mundo.clima.ajustar_agora()
	await _fisica(60)
	var t := _mundo.travessia as TravessiaTeralume
	var esp := t.bloqueio(TravessiaTeralume.ID_ESPINHEIRO)
	var de := TravessiaTeralume.ponto_boca(TravessiaTeralume.ANG_ENTRADA, TravessiaTeralume.GROTA_RAIO + 7.0)

	var ids: Array[StringName] = [&"garra_cinzenta", &"bote_na_fumaca", &"rasante"]
	for id: StringName in ids:
		if not Jogo.estado.colecao.poderes_registrados.has(id):
			Jogo.estado.colecao.poderes_registrados.append(id)
	Jogo.definir_ecos(ids)
	_mundo.ecos.ativo = 0

	if _sem_hud:
		await _base_sem_hud()
		return
	var perto := _criatura_perto()
	var p := perto.global_position
	var de2 := Vector2(p.x + 2.5, p.z + 7.5)

	# 1) Explorando: andando, sem criatura marcada; objetivo já recolhido.
	await _olhar_de(de2, p + Vector3.UP)
	_mundo.camera.pitch = -0.18
	await _fisica(560)
	await _mover(Vector2(0.0, -0.5), false)
	await _foto("hud-regiao-01-explorando%s.png" % _sufixo)

	# 2) Escaneando: agachado e escondido, criatura marcada com 1 de 2 habilidades e desconfiada.
	await _olhar_de(de2, p + Vector3.UP)
	_mundo.camera.pitch = -0.18
	_mundo.explorador.agachado = true
	_mundo.scan._marcar(perto)
	if not perto.especie.poderes_assinatura.is_empty():
		_mundo.scan.poder_registrado.emit(perto.especie.poderes_assinatura[0], 1, perto.especie.poderes_assinatura.size())
	perto.percepcao.medidor.definir(45.0, _mundo.explorador.global_position)
	await _fisica(20)
	perto.percepcao.medidor.definir(45.0, _mundo.explorador.global_position)
	await _mover(Vector2(0.15, 0.0), false)
	await _foto("hud-regiao-02-escaneando%s.png" % _sufixo)

	# 3) Notado e trocando de eco: Alerta, correndo com o Fôlego em 60%.
	_mundo.explorador.agachado = false
	_mundo.explorador.folego.valor = 60.0
	perto.percepcao.medidor.definir(100.0, _mundo.explorador.global_position)
	_mundo.ecos.trocar_para(1)
	await _fisica(25)
	_mundo.explorador.folego.valor = 60.0
	perto.percepcao.medidor.definir(100.0, _mundo.explorador.global_position)
	await _mover(Vector2(0.3, 0.0), true)
	await _foto("hud-regiao-03-notado-eco%s.png" % _sufixo)

	# 4) Mirando um bloqueio com os ecos (ícones do que abre o caminho).
	perto.percepcao.medidor.zerar()
	await _olhar_de(de, esp.centro())
	await _fisica(20)
	await _foto("hud-regiao-04-bloqueio%s.png" % _sufixo)
	get_tree().quit()


func _olhar_de(de: Vector2, alvo: Vector3) -> void:
	var p := Vector3(de.x, _mundo.altura_chao(de.x, de.y) + 0.05, de.y)
	var d := alvo - p
	var yaw := atan2(-d.x, -d.z)
	_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), p))
	_mundo.explorador.yaw_camera = yaw
	_mundo.camera.yaw = yaw
	_mundo.camera.pitch = -0.12
	_mundo.clima.ajustar_agora()
	await _fisica(20)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", error_string(img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)))


## Jogo sem HUD: o Explorador agachado a 7 m de uma criatura, de lado para ela (base dos conceitos gerados por IA).
func _base_sem_hud() -> void:
	(_mundo.get_node(^"HUD") as CanvasLayer).visible = false
	var perto: Criatura
	for c: Criatura in _mundo.lista_criaturas():
		if c.fora_de_cena or c.ancia:
			continue
		if perto == null or c.global_position.distance_to(_mundo.explorador.global_position) \
				< perto.global_position.distance_to(_mundo.explorador.global_position):
			perto = c
	var p := perto.global_position
	await _olhar_de(Vector2(p.x + 2.5, p.z + 7.5), p + Vector3.UP)
	_mundo.explorador.agachado = true
	_mundo.camera.pitch = -0.18
	await _fisica(40)
	await _foto("hud-regiao-base-sem-hud.png")
	get_tree().quit()


func _criatura_perto() -> Criatura:
	var perto: Criatura
	for c: Criatura in _mundo.lista_criaturas():
		if c.fora_de_cena or c.ancia:
			continue
		if perto == null or c.global_position.distance_to(_mundo.explorador.global_position) \
				< perto.global_position.distance_to(_mundo.explorador.global_position):
			perto = c
	return perto


## Anda alguns quadros na direção dada (o ritmo do Explorador vem do comando de movimento) e para o comando.
func _mover(direcao: Vector2, correr: bool) -> void:
	_mundo.explorador.correr = correr
	_mundo.explorador.direcao = direcao
	await _fisica(4)
	_mundo.explorador.direcao = direcao
