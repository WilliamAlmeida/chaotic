extends Node
## Capturas dos cenários para a galeria (capturar_interfaces.ps1, grupo 24-cenarios): uma imagem por Local, com a surpresa
## da arena já ativada e uma criatura no efeito. O Pátio e a Central não têm surpresa: saem como são.
## Grava cenario-<n>-<local>.webp (1920x1080, sem HUD). Precisa de janela (não use --headless).
##   godot --path prototipo res://ferramentas/capturar_surpresas.tscn -- --saida=C:/pasta [--local=caldeira_rubra]

const LOCAIS: Array[String] = ["bosque_sussurrante", "terraco_mares", "caldeira_rubra", "pedreira_viva", "dunas_vidro",
	"jardim_condutores", "patio_primeiro_eco", "central_da_rede"]
const TAMANHO := Vector2i(1920, 1080)
## Semente da arrumação e das lutas (a mesma foto toda vez).
const SEMENTE := 21
## Câmera: distância e altura (m) em relação à surpresa, e quantos ângulos tentar até achar um sem nada na frente.
const DISTANCIA := 9.5
const ALTURA := 4.4
const ANGULOS := 16

var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas")
	var so := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--local="):
			so = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_window().size = TAMANHO
	for i: int in LOCAIS.size():
		if so.is_empty() or so == LOCAIS[i]:
			await _capturar(i + 1, LOCAIS[i])
	get_tree().quit()


func _capturar(numero: int, id: String) -> void:
	var batalha := await _luta(id)
	var armadilhas := batalha.arena.armadilhas()
	var foco := armadilhas[0] if not armadilhas.is_empty() else null
	var centro := foco.global_position if foco != null else Vector3.ZERO
	# O oponente entra no efeito; o jogador assiste do outro lado do quadro.
	var lado := _lado_livre(batalha.arena, centro)
	var camera := Camera3D.new()
	camera.fov = 58.0
	batalha.add_child(camera)
	var recuo := 1.0 if foco != null else 1.7
	camera.look_at_from_position(centro + lado * DISTANCIA * recuo + Vector3(0, ALTURA * recuo, 0), centro + Vector3(0, 2.0, 0))
	camera.make_current()
	var direita := camera.global_basis.x
	_por(batalha.jogador, centro - direita * 4.6 - lado * 1.0)
	_por(batalha.inimigo, centro + direita * (_afastamento(foco) if foco != null else 3.0))
	await get_tree().create_timer(0.5).timeout
	if foco != null:
		await _ativar(batalha, foco, centro - direita * 1.2)
	await RenderingServer.frame_post_draw
	var caminho := _pasta.path_join("cenario-%d-%s.png" % [numero, id])
	get_viewport().get_texture().get_image().save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
	print("Captura: ", caminho)
	batalha.queue_free()
	await get_tree().process_frame


## Luta de verdade no Local, já no 1º round, com os dois parados e sem HUD.
func _luta(id: String) -> Batalha:
	var cfg := ConfigPartida.new()
	for lado: String in ["jogador", "inimigo"]:
		var c := ConfigLutador.new()
		c.monstro = Dados.monstro(&"craguil" if lado == "jogador" else &"fumarel")
		c.deck = Dados.deck_sugerido(c.monstro)
		cfg.set(lado, c)
	cfg.local = Dados.local(StringName(id))
	cfg.semente = SEMENTE
	cfg.simulacao = true
	var aj := (Dados.ajustes(&"combate") as AjustesCombate).duplicate() as AjustesCombate
	aj.intro_local = 0.2
	aj.intro_iniciativa = 0.2
	aj.intro_equipamentos = 0.2
	var batalha := (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
	batalha.config = cfg
	batalha.ajustes = aj
	add_child(batalha)
	await batalha.round_iniciado
	batalha.jogador.controles_ativos = false
	batalha.inimigo.controles_ativos = false
	batalha.hud.visible = false
	# A câmera da luta continua viva por trás da nossa e esmaece o que tampa a visão DELA: para e devolve os materiais.
	batalha.camera.process_mode = Node.PROCESS_MODE_DISABLED
	for no: Node in batalha.arena.find_children("*", "MeshInstance3D", true, false):
		batalha.camera._restaurar(no as GeometryInstance3D)
	return batalha


## Aciona a surpresa com um golpe vindo de `origem` e espera o melhor instante dela.
func _ativar(batalha: Batalha, foco: Armadilha, origem: Vector3) -> void:
	if foco is CogumeloMola:
		_por(batalha.inimigo, foco.global_position)
		await _esperar_fase(foco, Armadilha.Fase.RECARGA)
		await get_tree().create_timer(0.38).timeout
		return
	if foco is JatoAgua:
		_por(batalha.inimigo, foco.global_position)
	elif foco is PilarInstavel:
		batalha.arena.danificar_area(origem, 1.0, 999.0)
	else:
		batalha.arena.golpe_passou(foco.global_position, 0.3)
	await _esperar_fase(foco, Armadilha.Fase.ATIVA)
	var espera := 0.4
	if foco is PilarInstavel:
		espera = 0.2
	elif foco is TorreChoque:
		espera = 0.1
	elif foco is Redemoinho:
		espera = 0.7
	elif foco is JatoAgua:
		espera = 1.2
	await get_tree().create_timer(espera).timeout


## Espera a fase, com limite para a captura nunca ficar presa.
func _esperar_fase(foco: Armadilha, fase: Armadilha.Fase) -> void:
	for _i: int in 180:
		if foco.estado == fase:
			return
		await get_tree().physics_frame
	push_warning("Surpresa não ativou: %s" % foco.name)


## A que distância (m) do centro o oponente é pego em cheio por cada surpresa.
func _afastamento(foco: Armadilha) -> float:
	if foco is Geiser:
		return 1.6
	if foco is PilarInstavel:
		return 4.0
	if foco is Redemoinho:
		return 3.6
	if foco is TorreChoque:
		return 2.4
	return 3.0


func _por(l: Lutador, pos: Vector3) -> void:
	l.global_position = Vector3(pos.x, 1.6 if l.dados.voa else 0.8 if pos.length() > 0.0 else 0.1, pos.z)
	l.velocity = Vector3.ZERO
	l.reset_physics_interpolation()


## Direção (plana) de onde a câmera vê `centro` com menos obstáculos na frente; no empate, a que olha para o meio da arena.
func _lado_livre(arena: Arena, centro: Vector3) -> Vector3:
	var melhor := Vector3.BACK
	var melhor_nota := -INF
	for i: int in ANGULOS:
		var a := TAU * i / ANGULOS
		var lado := Vector3(sin(a), 0, cos(a))
		var olho := Vector2(centro.x, centro.z) + Vector2(lado.x, lado.z) * DISTANCIA
		var nota := lado.dot(centro.normalized()) * 0.5
		for o: Obstaculo in arena.obstaculos():
			# O corpo da própria surpresa (pilar, torre) não conta.
			if o.centro().distance_to(Vector2(centro.x, centro.z)) < 0.1:
				continue
			var perto := Geometry2D.get_closest_point_to_segment(o.centro(), olho, Vector2(centro.x, centro.z))
			if perto.distance_to(o.centro()) < o.raio + 1.8:
				nota -= 2.0
		if nota > melhor_nota:
			melhor_nota = nota
			melhor = lado
	return melhor
