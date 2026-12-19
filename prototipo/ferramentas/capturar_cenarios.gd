extends Node
## Evidência da frente G5 (cenários: detalhar e otimizar): pontos de vista fixos por região (chegada, um marco, vista
## aberta, chão de perto, uma passagem/bloqueio e a chegada à noite), sempre no mesmo período e clima, com o HUD
## escondido, para comparar antes e depois. Imprime as chamadas de desenho e as primitivas de cada vista.
## Rodar sem --headless (Git Bash):
##   "$G" --path prototipo res://ferramentas/capturar_cenarios.tscn -- --sufixo=antes --saida=C:/pasta
## Opções: --so=bosque,rocha,cinzas,mares,dunas limita as regiões; --sufixo=antes|depois (nome dos arquivos
## v1-g5-<regiao>-<n>-<vista>-<sufixo>.webp); --folha monta, a partir dos arquivos já gravados em --saida, a folha
## lado a lado (antes | depois) de cada região: v1-g5-folha-<regiao>.webp.

## Regiões: cena, e cada vista [nome, de (x, z), para onde olha (x, z), pitch, período].
const REGIOES: Dictionary = {
	"bosque": ["res://cenas/mundo/teralume.tscn", [
		["chegada", Vector2(0, 16), Vector2(0, -40), -0.1, &"dia"],
		["marco", Vector2(-10, 2), Vector2(-26, -20), -0.02, &"dia"],
		["vista", Vector2(2, 14), Vector2(18, 40), -0.1, &"dia"],
		["chao", Vector2(14, -12), Vector2(4, -30), -0.34, &"dia"],
		["grota", Vector2(-12, 13), Vector2(-26, 28), -0.06, &"dia"],
		["noite", Vector2(0, 16), Vector2(0, -40), -0.1, &"noite"],
	]],
	"rocha": ["res://cenas/mundo/teralume.tscn", [
		["chegada", Vector2(-80, 18), Vector2(-130, 10), -0.08, &"dia"],
		["marco", Vector2(-70, 2), Vector2(-214, -14), 0.02, &"dia"],
		["vista", Vector2(-96, 4), Vector2(-150, 0), -0.04, &"dia"],
		["chao", Vector2(-104, 36), Vector2(-120, 20), -0.34, &"dia"],
		["andaime", Vector2(-100, -2), Vector2(-120, -30), -0.04, &"dia"],
		["noite", Vector2(-80, 18), Vector2(-130, 10), -0.08, &"noite"],
	]],
	"cinzas": ["res://cenas/mundo/cinzas.tscn", [
		["chegada", Vector2(10, 92), Vector2(0, 0), -0.1, &"dia"],
		["lava", Vector2(48, -10), Vector2(90, -10), -0.2, &"dia"],
		["campo", Vector2(-30, 10), Vector2(-80, 10), -0.14, &"dia"],
		["chao", Vector2(-10, 30), Vector2(-20, 10), -0.34, &"dia"],
		["fenda", Vector2(0, -56), Vector2(0, -90), -0.1, &"dia"],
		["noite", Vector2(10, 92), Vector2(0, 0), -0.1, &"noite"],
	]],
	"mares": ["res://cenas/mundo/mares.tscn", [
		["chegada", Vector2(0, -100), Vector2(0, 0), -0.1, &"dia"],
		["ilhota", Vector2(-46, 68), Vector2(-60, 44), -0.1, &"dia"],
		["recife", Vector2(14, 60), Vector2(32, 72), -0.16, &"dia"],
		["chao", Vector2(-10, -20), Vector2(-20, 0), -0.34, &"dia"],
		["vista", Vector2(40, -40), Vector2(-20, 40), -0.08, &"dia"],
		["noite", Vector2(0, -100), Vector2(0, 0), -0.1, &"noite"],
	]],
	"dunas": ["res://cenas/mundo/dunas.tscn", [
		["chegada", Vector2(-100, 0), Vector2(0, 0), -0.1, &"dia"],
		["ruina", Vector2(8, 8), Vector2(30, -4), -0.12, &"dia"],
		["cristais", Vector2(-14, -6), Vector2(-14, -50), -0.1, &"dia"],
		["chao", Vector2(-40, 20), Vector2(-50, 0), -0.34, &"dia"],
		["arco", Vector2(-20, -12), Vector2(60, -12), 0.06, &"dia"],
		["noite", Vector2(-100, 0), Vector2(0, 0), -0.1, &"noite"],
	]],
}
const LARGURA_FOLHA := 640

var _pasta := ""
var _sufixo := "antes"
var _so: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	var folha := false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--so="):
			_so = arg.get_slice("=", 1).split(",")
		elif arg.begins_with("--sufixo="):
			_sufixo = arg.get_slice("=", 1)
		elif arg == "--folha":
			folha = true
	DirAccess.make_dir_recursive_absolute(_pasta)
	if folha:
		_folhas()
		get_tree().quit()
		return
	Preferencias.caminho = "user://captura_cenarios.cfg"
	Preferencias.recarregar()
	for id: StringName in [&"mover", &"camera", &"pular", &"correr", &"interagir", &"agachar", &"mirar"]:
		Preferencias.marcar_licao(id)
	get_tree().create_timer(600.0).timeout.connect(func() -> void: get_tree().quit(1))
	_rodar()


func _rodar() -> void:
	for regiao: String in REGIOES:
		if not _so.is_empty() and not _so.has(regiao):
			continue
		Jogo.novo_jogo(11)
		var r: Array = REGIOES[regiao]
		var mundo := (load(String(r[0])) as PackedScene).instantiate() as MundoTeralume
		add_child(mundo)
		Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
		(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
		(mundo.get_node(^"HUD") as CanvasLayer).visible = false
		mundo.agendador.set_process(false)
		await _fisica(40)
		var n := 1
		for v: Array in r[1]:
			_momento(mundo, v[4])
			await _olhar(mundo, v[1], v[2], v[3])
			await _foto(mundo, "v1-g5-%s-%d-%s-%s.png" % [regiao, n, v[0], _sufixo])
			n += 1
		mundo.queue_free()
		await _fisica(5)
	get_tree().quit()


## Período `periodo` e clima limpo em todas as regiões; pula as transições.
func _momento(m: MundoTeralume, periodo: StringName) -> void:
	Jogo.estado.periodo = periodo
	Jogo.estado.tempo_no_periodo = 0.0
	for id: StringName in MapaTeralume.IDS:
		Jogo.estado.climas[id] = RegrasTempo.LIMPO
	for cr: Criatura in m.lista_criaturas():
		cr.recalcular_estado()
	m.clima.ajustar_agora()


## Explorador em `de` virado para `para` (x, z) e a câmera atrás dele com o pitch dado.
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


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(m: MundoTeralume, nome: String) -> void:
	await RenderingServer.frame_post_draw
	var chamadas := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var img: Image = get_viewport().get_texture().get_image()
	var err := img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)
	print("foto %s: %s | %d chamadas, %d primitivas, região %s" % [nome, error_string(err), chamadas, prims,
			m.clima.regiao_atual()])


## Folhas lado a lado: para cada região, uma linha por vista com o antes à esquerda e o depois à direita.
func _folhas() -> void:
	for regiao: String in REGIOES:
		if not _so.is_empty() and not _so.has(regiao):
			continue
		var vistas: Array = (REGIOES[regiao] as Array)[1]
		var alto := LARGURA_FOLHA * 9 / 16
		var folha := Image.create(LARGURA_FOLHA * 2 + 8, (alto + 8) * vistas.size(), false, Image.FORMAT_RGB8)
		folha.fill(Color(0.08, 0.08, 0.1))
		var n := 1
		for v: Array in vistas:
			for k: int in 2:
				var nome := "v1-g5-%s-%d-%s-%s.webp" % [regiao, n, v[0], ["antes", "depois"][k]]
				var img := Image.load_from_file(_pasta.path_join(nome))
				if img == null or img.is_empty():
					print("falta ", nome)
					continue
				img.convert(Image.FORMAT_RGB8)
				img.resize(LARGURA_FOLHA, alto, Image.INTERPOLATE_LANCZOS)
				folha.blit_rect(img, Rect2i(0, 0, LARGURA_FOLHA, alto), Vector2i(k * (LARGURA_FOLHA + 8), (n - 1) * (alto + 8)))
			n += 1
		var saida := _pasta.path_join("v1-g5-folha-%s.webp" % regiao)
		print("folha ", saida, ": ", error_string(folha.save_webp(saida, true, Captura.QUALIDADE)))
