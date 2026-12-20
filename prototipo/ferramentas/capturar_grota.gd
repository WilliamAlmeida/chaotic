extends Node
## Evidência da frente H4 (Grota: paredes e interior): pontos de vista fixos da Grota Velha na câmera de jogo (atrás do
## Explorador), de fora (a boca) e de dentro, sempre de dia e com tempo limpo (a última vista é à noite), com o HUD
## escondido. Em cada vista mede, com o VSync desligado, a média do quadro (ms) em QUADROS_MEDIDOS quadros, as
## chamadas de desenho e as primitivas.
## Rodar sem --headless (Git Bash):
##   "$G" --path prototipo res://ferramentas/capturar_grota.tscn -- --sufixo=antes
## Opções: --sufixo=depois (arquivos v1-h4-<n>-<vista>-<sufixo>.webp em production/qa/evidence; os "antes", com as
## caixas lisas, foram gravados antes de a frente H4 tirar aquele código); --so=boca,entrada limita as vistas;
## --saida=C:/pasta; --folha monta, a partir dos arquivos já gravados, a folha lado a lado (antes | depois):
## v1-h4-folha.webp.

## Quadros descartados e medidos em cada vista.
const QUADROS_AQUECER := 90
const QUADROS_MEDIDOS := 180
const LARGURA_FOLHA := 640

var _pasta := ""
var _sufixo := "depois"
var _so: PackedStringArray = PackedStringArray()


## Vistas: [nome, de (x, z), para onde olha (x, z), pitch, período].
static func vistas() -> Array:
	var g := TravessiaTeralume.GROTA
	var r := TravessiaTeralume.GROTA_RAIO
	var ent := TravessiaTeralume.ANG_ENTRADA
	var fundo := TravessiaTeralume.ANG_FUNDO
	var mesa := TravessiaTeralume.ponto_boca(TravessiaTeralume.ANG_MESA, TravessiaTeralume.DIST_MESA)
	var lado := ent - 110.0
	return [
		["boca", TravessiaTeralume.ponto_boca(ent, r + 9.0), g, -0.1, &"dia"],
		["entrada", TravessiaTeralume.ponto_boca(ent, r - 3.0), g, -0.12, &"dia"],
		["mirante", TravessiaTeralume.ponto_boca(TravessiaTeralume.ANG_MESA + 180.0, 1.0), mesa, -0.05, &"dia"],
		["parede", TravessiaTeralume.ponto_boca(lado, 4.5), TravessiaTeralume.ponto_boca(lado, r), 0.1, &"dia"],
		["fundo", TravessiaTeralume.ponto_boca(fundo, 1.5), TravessiaTeralume.ponto_boca(fundo, r), -0.08, &"dia"],
		["noite", TravessiaTeralume.ponto_boca(lado, 4.5), TravessiaTeralume.ponto_boca(lado, r), 0.05, &"noite"],
		# De perto, a moldura da boca (sem "antes": vista criada depois de as caixas antigas saírem do código).
		["moldura", TravessiaTeralume.ponto_boca(ent, r + 3.2), g, 0.12, &"dia"],
	]


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	var folha := false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--sufixo="):
			_sufixo = arg.get_slice("=", 1)
		elif arg.begins_with("--so="):
			_so = arg.get_slice("=", 1).split(",")
		elif arg == "--folha":
			folha = true
	DirAccess.make_dir_recursive_absolute(_pasta)
	if folha:
		_folha()
		get_tree().quit()
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Preferencias.caminho = "user://captura_grota.cfg"
	Preferencias.recarregar()
	for id: StringName in [&"mover", &"camera", &"pular", &"correr", &"interagir", &"agachar", &"mirar"]:
		Preferencias.marcar_licao(id)
	get_tree().create_timer(300.0).timeout.connect(func() -> void: get_tree().quit(1))
	_rodar()


func _rodar() -> void:
	Jogo.novo_jogo(11)
	# Espinheiro da boca aberto (a vista de fora mostra o interior; a câmera de dentro não fica atrás dele).
	Jogo.abrir_bloqueio(TravessiaTeralume.ID_ESPINHEIRO)
	var mundo := (load("res://cenas/mundo/teralume.tscn") as PackedScene).instantiate() as MundoTeralume
	add_child(mundo)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	(mundo.get_node(^"HUD") as CanvasLayer).visible = false
	mundo.agendador.set_process(false)
	# Sem criaturas na frente da câmera (andam por conta própria e mudariam o quadro entre o antes e o depois).
	for cr: Criatura in mundo.lista_criaturas():
		cr.visible = false
		cr.process_mode = Node.PROCESS_MODE_DISABLED
	await _fisica(40)
	var visual := mundo.travessia.get_node_or_null(^"VisualGrota")
	if visual != null:
		print("visual da grota: ", visual.get(&"contagem"))
	var n := 1
	var soma_ms := 0.0
	var soma_draws := 0.0
	for v: Array in vistas():
		if not _so.is_empty() and not _so.has(String(v[0])):
			n += 1
			continue
		_momento(mundo, v[4])
		await _olhar(mundo, v[1], v[2], v[3])
		var m := await _medir()
		soma_ms += m.x
		soma_draws += m.y
		await _foto("v1-h4-%d-%s-%s.png" % [n, v[0], _sufixo], m)
		n += 1
	var medidas := maxi(1, (n - 1) if _so.is_empty() else _so.size())
	print("media %s: %.2f ms, %.0f chamadas" % [_sufixo, soma_ms / medidas, soma_draws / medidas])
	get_tree().quit()


func _momento(m: MundoTeralume, periodo: StringName) -> void:
	Jogo.estado.periodo = periodo
	Jogo.estado.tempo_no_periodo = 0.0
	for id: StringName in MapaTeralume.IDS:
		Jogo.estado.climas[id] = RegrasTempo.LIMPO
	m.clima.ajustar_agora()


func _olhar(m: MundoTeralume, de: Vector2, para: Vector2, pitch: float) -> void:
	var d := para - de
	var yaw := atan2(-d.x, -d.y)
	var p := Vector3(de.x, m.altura_chao(de.x, de.y) + 0.05, de.y)
	m.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), p))
	m.camera.yaw = yaw
	m.camera.pitch = pitch
	m.clima.ajustar_agora()
	await _fisica(45)
	m.clima.ajustar_agora()
	await _fisica(15)


## (ms médio do quadro, chamadas de desenho, primitivas) em QUADROS_MEDIDOS quadros.
func _medir() -> Vector3:
	for i in QUADROS_AQUECER:
		await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	var draws := 0.0
	var prims := 0.0
	for i in QUADROS_MEDIDOS:
		await get_tree().process_frame
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0 / QUADROS_MEDIDOS
	return Vector3(ms, draws / QUADROS_MEDIDOS, prims / QUADROS_MEDIDOS)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nome: String, m: Vector3) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var err := img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)
	print("foto %s: %s | %.2f ms/quadro, %.0f chamadas, %.0f primitivas" % [nome, error_string(err), m.x, m.y, m.z])


## Folha lado a lado: uma linha por vista, o antes à esquerda e o depois à direita.
func _folha() -> void:
	var lista := vistas()
	var alto := LARGURA_FOLHA * 9 / 16
	var folha := Image.create(LARGURA_FOLHA * 2 + 8, (alto + 8) * lista.size(), false, Image.FORMAT_RGB8)
	folha.fill(Color(0.08, 0.08, 0.1))
	var n := 1
	for v: Array in lista:
		for k: int in 2:
			var nome := "v1-h4-%d-%s-%s.webp" % [n, v[0], ["antes", "depois"][k]]
			var img := Image.load_from_file(_pasta.path_join(nome)) if FileAccess.file_exists(_pasta.path_join(nome)) else null
			if img == null or img.is_empty():
				print("falta ", nome)
				continue
			img.convert(Image.FORMAT_RGB8)
			img.resize(LARGURA_FOLHA, alto, Image.INTERPOLATE_LANCZOS)
			folha.blit_rect(img, Rect2i(0, 0, LARGURA_FOLHA, alto), Vector2i(k * (LARGURA_FOLHA + 8), (n - 1) * (alto + 8)))
		n += 1
	var saida := _pasta.path_join("v1-h4-folha.webp")
	print("folha ", saida, ": ", error_string(folha.save_webp(saida, true, Captura.QUALIDADE)))
