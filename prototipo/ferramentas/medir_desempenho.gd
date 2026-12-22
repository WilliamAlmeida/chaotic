extends Node
## Medição de desempenho (frente F5 do plano de finalização; orçamento: docs/architecture/adr-0008-orcamentos-de-desempenho.md).
##
## UM COMANDO (Git Bash; sem --headless, precisa de janela):
##   G="/c/Users/willi/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
##   "$G" --path prototipo res://ferramentas/medir_desempenho.tscn
## A ferramenta sobe um processo filho do Godot por cena e por repetição (1920x1080, VSync desligado, estado limpo),
## mede e, no fim, imprime a tabela e grava o CSV e o CSV de ablação em production/qa/.
## Cenas: salao, teralume, cinzas, mares, dunas e uma luta IA x IA em cada uma das 8 arenas (luta_<local>).
##
## Opções (depois de "--"):
##   --so=salao,cinzas,luta_caldeira_rubra   mede só essas cenas
##   --rep=2          repetições por cena (padrão 2; a ablação roda só na 1ª)
##   --duracao=20     segundos medidos por cena (padrão 20)
##   --aquecer=5      segundos descartados antes (compilação de shader; padrão 5)
##   --sem-ablacao    pula a fase que liga/desliga grupos de nós para achar o culpado
##   --saida=C:/pasta pasta do CSV (padrão: production/qa)
## Modo filho (uso interno): --cena=<id> --rep=<n> --json=<arquivo>.
##
## Trajeto: o Explorador anda (correndo) por uma poligonal fixa de pontos, repetida em laço; se travar, é levado ao
## próximo ponto. Semente do jogo 11. Nas lutas: IA x IA com semente 7. Nada do jogo é alterado: a ablação só mexe
## em propriedades (visible, shadow_enabled, process...) em memória e desfaz.

const LOCAIS: Array[String] = ["caldeira_rubra", "bosque_sussurrante", "dunas_vidro", "jardim_condutores",
	"patio_primeiro_eco", "pedreira_viva", "terraco_mares", "central_da_rede"]
const MUNDOS: Dictionary = {
	"teralume": "res://cenas/mundo/teralume.tscn",
	"cinzas": "res://cenas/mundo/cinzas.tscn",
	"mares": "res://cenas/mundo/mares.tscn",
	"dunas": "res://cenas/mundo/dunas.tscn",
}
## Trajetos (x, z) dos mundos; o primeiro ponto é onde o Explorador começa.
const TRAJETOS: Dictionary = {
	"teralume": [Vector2(0, 0), Vector2(30, -30), Vector2(60, -4), Vector2(50, 30), Vector2(10, 40), Vector2(-26, 20),
			Vector2(-30, -10)],
	"cinzas": [Vector2(-30, 10), Vector2(0, -30), Vector2(48, -10), Vector2(0, -66), Vector2(-20, -20)],
	"mares": [Vector2(0, -100), Vector2(-40, 20), Vector2(20, 55), Vector2(0, -40)],
	"dunas": [Vector2(-100, 0), Vector2(8, 8), Vector2(-10, 10), Vector2(-10, -10), Vector2(-20, -12)],
}
const ORCAMENTO_QUADRO_MS := 16.67
const ORCAMENTO_LOGICA_MS := 4.0
const ORCAMENTO_FISICA_MS := 2.5
const JANELA_ABLACAO := 30
const MAX_ABLACOES := 34

# ---- modo filho
var _id := ""
var _rep := 1
var _json := ""
var _duracao := 20.0
var _aquecer := 5.0
var _ablacao := true
var _cena: Node
var _explorador: Explorador
var _camera: CameraOrbita
var _pontos: Array[Vector3] = []
var _indice := 0
var _conduzindo := false
var _progresso_t := 0.0
var _progresso_pos := Vector3.ZERO
var _batalha: Batalha
## Custo de CPU do quadro entre o início do processamento (process_frame) e o começo do desenho (frame_pre_draw):
## todos os _process dos nós, sinais e HUD. Mais confiável que Performance.TIME_PROCESS neste projeto.
var _t_processo := 0
var _logica_ms := 0.0


func _ready() -> void:
	var cenas := PackedStringArray()
	var rep := 2
	var pasta_saida := ""
	var so := PackedStringArray()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--cena="):
			_id = arg.get_slice("=", 1)
		elif arg.begins_with("--rep="):
			rep = int(arg.get_slice("=", 1))
		elif arg.begins_with("--json="):
			_json = arg.get_slice("=", 1)
		elif arg.begins_with("--duracao="):
			_duracao = float(arg.get_slice("=", 1))
		elif arg.begins_with("--aquecer="):
			_aquecer = float(arg.get_slice("=", 1))
		elif arg == "--sem-ablacao":
			_ablacao = false
		elif arg.begins_with("--so="):
			so = arg.get_slice("=", 1).split(",")
		elif arg.begins_with("--saida="):
			pasta_saida = arg.get_slice("=", 1)
	_rep = rep
	if _id != "":
		await _filho()
	else:
		cenas = _todas_as_cenas()
		if not so.is_empty():
			var filtradas := PackedStringArray()
			for c in cenas:
				if so.has(c):
					filtradas.append(c)
			cenas = filtradas
		await _orquestrar(cenas, rep, pasta_saida)
	get_tree().quit()


func _todas_as_cenas() -> PackedStringArray:
	var lista := PackedStringArray(["salao", "teralume", "cinzas", "mares", "dunas"])
	for l in LOCAIS:
		lista.append("luta_" + l)
	return lista


# =====================================================================================================
# Orquestrador
# =====================================================================================================

func _orquestrar(cenas: PackedStringArray, repeticoes: int, pasta_saida: String) -> void:
	if DisplayServer.get_name() == "headless":
		push_error("medir_desempenho: rode SEM --headless (a medição precisa de GPU e janela).")
		return
	var data := Time.get_date_string_from_system()
	if pasta_saida == "":
		pasta_saida = ProjectSettings.globalize_path("res://").path_join("../production/qa").simplify_path()
	DirAccess.make_dir_recursive_absolute(pasta_saida)
	var tmp := ProjectSettings.globalize_path("user://medicao")
	DirAccess.make_dir_recursive_absolute(tmp)
	var exe := OS.get_executable_path()
	var projeto := ProjectSettings.globalize_path("res://")
	var resultados: Dictionary = {}  # id -> Array[Dictionary]
	var erros: Dictionary = {}
	var t0 := Time.get_ticks_msec()
	print("=== medir_desempenho: %d cenas x %d repetições (%.0f s medidos + %.0f s de aquecimento cada) ===" % [
			cenas.size(), repeticoes, _duracao, _aquecer])
	for id in cenas:
		resultados[id] = []
		for r in range(1, repeticoes + 1):
			var arquivo := tmp.path_join("%s_r%d.json" % [id, r])
			if FileAccess.file_exists(arquivo):
				DirAccess.remove_absolute(arquivo)
			var args: Array = ["--path", projeto, "--resolution", "1920x1080", "--disable-vsync",
					"res://ferramentas/medir_desempenho.tscn", "--", "--cena=" + id, "--rep=%d" % r,
					"--json=" + arquivo, "--duracao=%s" % _duracao, "--aquecer=%s" % _aquecer]
			if not _ablacao or r > 1:
				args.append("--sem-ablacao")
			var saida: Array = []
			print("[%s] %s repetição %d/%d ..." % [Time.get_time_string_from_system(), id, r, repeticoes])
			OS.execute(exe, args, saida, true)
			var texto := "\n".join(PackedStringArray(saida))
			for linha in texto.split("\n"):
				if linha.contains("SCRIPT ERROR") or linha.contains("ERROR:") or linha.contains("Parse Error"):
					erros[id] = erros.get(id, []) + [linha.strip_edges()]
			if FileAccess.file_exists(arquivo):
				var dado: Variant = JSON.parse_string(FileAccess.get_file_as_string(arquivo))
				if dado is Dictionary:
					resultados[id].append(dado)
			else:
				print("   !! sem resultado para %s r%d" % [id, r])
	_imprimir_e_gravar(cenas, resultados, erros, pasta_saida, data)
	print("=== fim (%.1f min) ===" % [(Time.get_ticks_msec() - t0) / 60000.0])


func _media(reps: Array, chave: String) -> float:
	var s := 0.0
	for r: Dictionary in reps:
		s += float(r.get(chave, 0.0))
	return s / maxf(1.0, float(reps.size()))


func _imprimir_e_gravar(cenas: PackedStringArray, resultados: Dictionary, erros: Dictionary, pasta: String,
		data: String) -> void:
	var cab: Dictionary = {}
	for id in cenas:
		if not (resultados[id] as Array).is_empty():
			cab = (resultados[id] as Array)[0]
			break
	if not cab.is_empty():
		print("\nMáquina: %s | GPU: %s | Resolução da janela: %s | renderer: %s | Godot %s" % [cab.get("cpu"),
				cab.get("gpu"), cab.get("janela"), cab.get("renderer"), cab.get("versao")])
	var colunas := ["cena", "reps", "ms_medio", "ms_p95", "ms_p99", "ms_max", "fps_medio", "ms_logica", "ms_logica_p95", "ms_processo", "ms_fisica",
			"draw_calls", "primitivas", "objetos", "nos", "mem_estatica_mb", "vram_mb", "variacao_ms_entre_reps",
			"p95_dentro_orcamento"]
	var csv := PackedStringArray([",".join(colunas)])
	print("\n%-28s %3s %7s %7s %7s %7s %6s %6s %6s %6s %6s %9s %7s %6s %7s %7s %7s" % ["cena", "rep", "ms med", "p95",
			"p99", "ms max", "fps", "lóg.", "proc", "fis", "draws", "primit.", "objet.", "nós", "memMB", "vramMB", "±ms"])
	for id in cenas:
		var reps: Array = resultados[id]
		if reps.is_empty():
			print("%-28s sem resultado" % id)
			continue
		var ms_a: Array = reps.map(func(d: Dictionary) -> float: return float(d.get("ms_medio", 0.0)))
		var variacao: float = (ms_a.max() as float) - (ms_a.min() as float)
		var linha := {
			"cena": id, "reps": reps.size(), "ms_medio": _media(reps, "ms_medio"), "ms_p95": _media(reps, "ms_p95"),
			"ms_p99": _media(reps, "ms_p99"), "ms_max": _media(reps, "ms_max"), "fps_medio": _media(reps, "fps_medio"),
			"ms_logica": _media(reps, "ms_logica"), "ms_logica_p95": _media(reps, "ms_logica_p95"),
			"ms_processo": _media(reps, "ms_processo"), "ms_fisica": _media(reps, "ms_fisica"),
			"draw_calls": _media(reps, "draw_calls"), "primitivas": _media(reps, "primitivas"),
			"objetos": _media(reps, "objetos"), "nos": _media(reps, "nos"),
			"mem_estatica_mb": _media(reps, "mem_estatica_mb"), "vram_mb": _media(reps, "vram_mb"),
		}
		var dentro: bool = float(linha["ms_p95"]) <= ORCAMENTO_QUADRO_MS
		csv.append("%s,%d,%.2f,%.2f,%.2f,%.2f,%.1f,%.2f,%.2f,%.2f,%.2f,%.0f,%.0f,%.0f,%.0f,%.1f,%.1f,%.2f,%s" % [id, reps.size(),
				linha["ms_medio"], linha["ms_p95"], linha["ms_p99"], linha["ms_max"], linha["fps_medio"],
				linha["ms_logica"], linha["ms_logica_p95"], linha["ms_processo"], linha["ms_fisica"], linha["draw_calls"], linha["primitivas"], linha["objetos"],
				linha["nos"], linha["mem_estatica_mb"], linha["vram_mb"], variacao, "sim" if dentro else "NAO"])
		print("%-28s %3d %7.2f %7.2f %7.2f %7.2f %6.0f %6.2f %6.2f %6.2f %6.0f %9.0f %7.0f %6.0f %7.1f %7.1f %7.2f %s" % [
				id, reps.size(), linha["ms_medio"], linha["ms_p95"], linha["ms_p99"], linha["ms_max"],
				linha["fps_medio"], linha["ms_logica"], linha["ms_processo"], linha["ms_fisica"], linha["draw_calls"],
				linha["primitivas"], linha["objetos"], linha["nos"], linha["mem_estatica_mb"], linha["vram_mb"],
				variacao, "" if dentro else "<- p95 > %.2f ms" % ORCAMENTO_QUADRO_MS])
	var arq := FileAccess.open(pasta.path_join("desempenho-%s.csv" % data), FileAccess.WRITE)
	if arq != null:
		arq.store_string("\n".join(csv) + "\n")
		arq.close()
		print("\nCSV: ", pasta.path_join("desempenho-%s.csv" % data))
	# Ablação: o que custa cada grupo (Δ = com o grupo ligado menos desligado; positivo = o grupo custa).
	var abl := PackedStringArray(["cena,grupo,nos_ou_malhas,custo_ms,custo_draw_calls,custo_primitivas,custo_objetos,custo_processo_ms"])
	for id in cenas:
		var reps: Array = resultados[id]
		if reps.is_empty():
			continue
		var lista: Array = (reps[0] as Dictionary).get("ablacao", [])
		if lista.is_empty():
			continue
		lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a["d_draw"]) * 0.01 + float(a["d_ms"]) > float(b["d_draw"]) * 0.01 + float(b["d_ms"]))
		print("\n--- ablação %s (custo do grupo; draws/primitivas são determinísticas, ms têm ruído) ---" % id)
		var n := 0
		for a: Dictionary in lista:
			abl.append("%s,\"%s\",%d,%.3f,%.0f,%.0f,%.0f,%.3f" % [id, a["nome"], int(a["n"]), a["d_ms"], a["d_draw"],
					a["d_prim"], a["d_obj"], a["d_proc"]])
			if n < 8:
				print("  %-58s n=%-5d %+7.2f ms  %+6.0f draws  %+9.0f prim  %+6.0f obj  proc %+6.2f ms" % [a["nome"],
						int(a["n"]), a["d_ms"], a["d_draw"], a["d_prim"], a["d_obj"], a["d_proc"]])
			n += 1
		var inv: Dictionary = (reps[0] as Dictionary).get("inventario", {})
		print("  inventário: ", JSON.stringify(inv))
	var arq2 := FileAccess.open(pasta.path_join("desempenho-%s-ablacao.csv" % data), FileAccess.WRITE)
	if arq2 != null:
		arq2.store_string("\n".join(abl) + "\n")
		arq2.close()
		print("\nCSV de ablação: ", pasta.path_join("desempenho-%s-ablacao.csv" % data))
	for id in erros:
		print("\nErros/avisos do Godot em %s (primeiros 3):" % id)
		for e: String in (erros[id] as Array).slice(0, 3):
			print("   ", e)
	print("\nOrçamento (ADR-0008, PC): quadro p95 <= %.2f ms; lógica <= %.1f ms; física <= %.1f ms; draw calls/memória: NOT ASSESSED." % [
			ORCAMENTO_QUADRO_MS, ORCAMENTO_LOGICA_MS, ORCAMENTO_FISICA_MS])


# =====================================================================================================
# Filho: sobe a cena, mede, faz a ablação e grava o JSON
# =====================================================================================================

func _filho() -> void:
	get_tree().create_timer(_aquecer + _duracao + 420.0).timeout.connect(func() -> void: get_tree().quit(1))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	get_tree().process_frame.connect(func() -> void: _t_processo = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: _logica_ms = float(Time.get_ticks_usec() - _t_processo) / 1000.0)
	# 1920x1080 exatos: sem borda a barra de título não rouba altura da janela.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	Preferencias.caminho = "user://medicao.cfg"
	Preferencias.recarregar()
	for lic: StringName in [&"mover", &"camera", &"pular", &"correr", &"interagir", &"agachar"]:
		Preferencias.marcar_licao(lic)
	Jogo.novo_jogo(11)
	var t0 := Time.get_ticks_msec()
	await _montar_cena()
	var t_carga := Time.get_ticks_msec() - t0
	# Aquecimento (compilação de shaders, assentar física/IA), já andando no trajeto.
	await _amostrar_tempo(_aquecer, false)
	var amostras: Dictionary = await _amostrar_tempo(_duracao, true)
	var resultado := _resumir(amostras)
	resultado["carga_ms"] = t_carga
	resultado["cena"] = _id
	resultado["rep"] = _rep
	resultado["cpu"] = OS.get_processor_name()
	resultado["gpu"] = "%s (%s)" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor()]
	resultado["janela"] = str(DisplayServer.window_get_size())
	resultado["renderer"] = str(ProjectSettings.get_setting("rendering/renderer/rendering_method"))
	resultado["versao"] = Engine.get_version_info().get("string", "?")
	resultado["inventario"] = _inventario()
	resultado["ablacao"] = []
	if _ablacao:
		resultado["ablacao"] = await _fazer_ablacao()
	var f := FileAccess.open(_json, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(resultado))
		f.close()
	print("medido %s r%d: %.2f ms (p95 %.2f), %d draws" % [_id, _rep, resultado["ms_medio"], resultado["ms_p95"],
			int(resultado["draw_calls"])])


func _montar_cena() -> void:
	_conduzindo = false
	if _id == "salao":
		var salao := (load("res://cenas/salao.tscn") as PackedScene).instantiate() as Salao
		add_child(salao)
		_cena = salao
		Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
		_explorador = salao.explorador
		_camera = salao.camera
		(salao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
		_pontos.clear()
		_pontos.append((salao.get_node(^"Spawns/Inicio") as Marker3D).global_position)
		for nome in ["Acervo", "Desafiar", "Treino", "Portal"]:
			var e := salao.get_node("Portoes/" + nome) as Node3D
			var p: Vector3 = e.global_position + e.global_basis.z * 2.6
			p.y = _pontos[0].y
			_pontos.append(p)
		await _fisica(30)
		_explorador.teleportar(Transform3D(Basis.IDENTITY, _pontos[0]))
	elif MUNDOS.has(_id):
		var mundo := (load(MUNDOS[_id] as String) as PackedScene).instantiate() as MundoTeralume
		add_child(mundo)
		_cena = mundo
		Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
		_explorador = mundo.explorador
		_camera = mundo.camera
		(mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
		if mundo.ecos != null:
			mundo.ecos.usar_entrada = false
		Jogo.estado.periodo = &"dia"
		Jogo.estado.tempo_no_periodo = 0.0
		mundo.clima.ajustar_agora()
		await _fisica(40)
		_pontos.clear()
		for xz: Vector2 in TRAJETOS[_id]:
			_pontos.append(Vector3(xz.x, mundo.altura_chao(xz.x, xz.y) + 0.1, xz.y))
		_explorador.teleportar(Transform3D(Basis.IDENTITY, _pontos[0]))
	elif _id.begins_with("luta_"):
		var rng := Sorteio.gerador(7, &"captura")
		var cfg := ConfigPartida.new()
		cfg.jogador = Dados.gerar_loadout_ia(null, rng)
		cfg.inimigo = Dados.gerar_loadout_ia(cfg.jogador.monstro, rng)
		cfg.local = Dados.local(StringName(_id.substr(5)))
		cfg.semente = 7
		cfg.simulacao = true
		var batalha := (load("res://cenas/batalha.tscn") as PackedScene).instantiate() as Batalha
		batalha.config = cfg
		add_child(batalha)
		_cena = batalha
		_batalha = batalha
		await batalha.round_iniciado
		return
	else:
		push_error("cena desconhecida: " + _id)
		get_tree().quit(2)
		return
	_indice = 1
	_progresso_t = 0.0
	_progresso_pos = _explorador.global_position
	_conduzindo = true
	await _fisica(10)


func _physics_process(delta: float) -> void:
	if not _conduzindo or _explorador == null or _pontos.is_empty():
		return
	var alvo := _pontos[_indice % _pontos.size()]
	var d := alvo - _explorador.global_position
	d.y = 0.0
	if d.length() < 3.5:
		_indice += 1
		return
	var yaw := atan2(-d.x, -d.z)
	_camera.yaw = yaw
	_camera.pitch = -0.12
	_explorador.yaw_camera = yaw
	_explorador.direcao = Vector2(0.0, -1.0)
	_explorador.correr = true
	# Travou (parede, água, rocha)? 2 s sem andar 1 m: leva ao próximo ponto.
	_progresso_t += delta
	if _progresso_t >= 2.0:
		if _explorador.global_position.distance_to(_progresso_pos) < 1.0:
			_explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), alvo))
			_indice += 1
		_progresso_t = 0.0
		_progresso_pos = _explorador.global_position


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Anda/roda por `segundos` e devolve as amostras por quadro (se `gravar`).
func _amostrar_tempo(segundos: float, gravar: bool) -> Dictionary:
	var a := _vazio()
	var fim := Time.get_ticks_usec() + int(segundos * 1.0e6)
	var anterior := Time.get_ticks_usec()
	while Time.get_ticks_usec() < fim:
		await get_tree().process_frame
		var agora := Time.get_ticks_usec()
		if gravar:
			_registrar(a, float(agora - anterior) / 1000.0)
		anterior = agora
	return a


func _vazio() -> Dictionary:
	return {"ms": [], "log": [], "proc": [], "fis": [], "draw": [], "prim": [], "obj": [], "nos": [], "mem": [], "vram": []}


func _registrar(a: Dictionary, ms: float) -> void:
	(a["ms"] as Array).append(ms)
	(a["log"] as Array).append(_logica_ms)
	(a["proc"] as Array).append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	(a["fis"] as Array).append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	(a["draw"] as Array).append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	(a["prim"] as Array).append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	(a["obj"] as Array).append(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	(a["nos"] as Array).append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	(a["mem"] as Array).append(Performance.get_monitor(Performance.MEMORY_STATIC))
	(a["vram"] as Array).append(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))


static func _media_arr(v: Array) -> float:
	if v.is_empty():
		return 0.0
	var s := 0.0
	for x: float in v:
		s += x
	return s / float(v.size())


static func _percentil(v: Array, p: float) -> float:
	if v.is_empty():
		return 0.0
	var o := v.duplicate()
	o.sort()
	return float(o[clampi(int(ceil(p * float(o.size()))) - 1, 0, o.size() - 1)])


func _resumir(a: Dictionary) -> Dictionary:
	var ms: Array = a["ms"]
	var med := _media_arr(ms)
	return {
		"quadros": ms.size(), "ms_medio": med, "ms_p50": _percentil(ms, 0.5), "ms_p95": _percentil(ms, 0.95),
		"ms_p99": _percentil(ms, 0.99), "ms_max": _percentil(ms, 1.0), "fps_medio": 1000.0 / maxf(med, 0.001),
		"ms_logica": _media_arr(a["log"]), "ms_logica_p95": _percentil(a["log"], 0.95), "ms_processo": _media_arr(a["proc"]), "ms_fisica": _media_arr(a["fis"]),
		"ms_processo_p95": _percentil(a["proc"], 0.95), "ms_fisica_p95": _percentil(a["fis"], 0.95),
		"draw_calls": _media_arr(a["draw"]), "draw_calls_max": _percentil(a["draw"], 1.0),
		"primitivas": _media_arr(a["prim"]), "objetos": _media_arr(a["obj"]), "nos": _media_arr(a["nos"]),
		"mem_estatica_mb": _percentil(a["mem"], 1.0) / 1048576.0, "vram_mb": _percentil(a["vram"], 1.0) / 1048576.0,
	}


## Contagens da cena (o que existe), para ligar o custo ao conteúdo.
func _inventario() -> Dictionary:
	var c := {"MeshInstance3D": 0, "MultiMeshInstance3D": 0, "multimesh_instancias": 0, "GPUParticles3D": 0,
			"CPUParticles3D": 0, "luzes_omni_spot": 0, "luzes_com_sombra": 0, "SubViewport": 0, "CanvasLayer": 0,
			"Control": 0, "CollisionObject3D": 0, "AnimationPlayer": 0, "AnimationTree": 0, "Skeleton3D": 0,
			"Label3D": 0, "nos_com_process": 0, "nos_com_physics_process": 0, "nos_total": 0}
	for n in _cena.find_children("*", "", true, false):
		c["nos_total"] += 1
		if n is MeshInstance3D:
			c["MeshInstance3D"] += 1
		elif n is MultiMeshInstance3D:
			c["MultiMeshInstance3D"] += 1
			var mm := (n as MultiMeshInstance3D).multimesh
			if mm != null:
				c["multimesh_instancias"] += mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		elif n is GPUParticles3D:
			c["GPUParticles3D"] += 1
		elif n is CPUParticles3D:
			c["CPUParticles3D"] += 1
		elif n is OmniLight3D or n is SpotLight3D:
			c["luzes_omni_spot"] += 1
		elif n is SubViewport:
			c["SubViewport"] += 1
		elif n is CanvasLayer:
			c["CanvasLayer"] += 1
		elif n is Control:
			c["Control"] += 1
		elif n is AnimationPlayer:
			c["AnimationPlayer"] += 1
		elif n is AnimationTree:
			c["AnimationTree"] += 1
		elif n is Skeleton3D:
			c["Skeleton3D"] += 1
		elif n is Label3D:
			c["Label3D"] += 1
		if n is CollisionObject3D:
			c["CollisionObject3D"] += 1
		if n is Light3D and (n as Light3D).shadow_enabled:
			c["luzes_com_sombra"] += 1
		if n.is_processing():
			c["nos_com_process"] += 1
		if n.is_physics_processing():
			c["nos_com_physics_process"] += 1
	return c


# =====================================================================================================
# Ablação: liga/desliga grupos e mede a diferença (A/B/A)
# =====================================================================================================

func _malhas(no: Node) -> int:
	var n := 0
	for f in no.find_children("*", "VisualInstance3D", true, false):
		if f is MeshInstance3D or f is MultiMeshInstance3D or f is GPUParticles3D or f is CPUParticles3D:
			n += 1
	if no is MeshInstance3D or no is MultiMeshInstance3D:
		n += 1
	return n


func _janela_media() -> Dictionary:
	var a := _vazio()
	var anterior := Time.get_ticks_usec()
	for i in 6:
		await get_tree().process_frame
	anterior = Time.get_ticks_usec()
	for i in JANELA_ABLACAO:
		await get_tree().process_frame
		var agora := Time.get_ticks_usec()
		_registrar(a, float(agora - anterior) / 1000.0)
		anterior = agora
	return {"ms": _media_arr(a["ms"]), "draw": _media_arr(a["draw"]), "prim": _media_arr(a["prim"]),
			"obj": _media_arr(a["obj"]), "proc": _media_arr(a["proc"]) + _media_arr(a["fis"])}


func _alternativas() -> Array[Dictionary]:
	## Cada item: {nome, n, ligar: Callable, desligar: Callable}. "desligar" tira o grupo; "ligar" desfaz.
	var lista: Array[Dictionary] = []
	var todos := _cena.find_children("*", "", true, false)

	# 1) Subárvores 3D e camadas de interface grandes (ocultar).
	var candidatos: Array[Dictionary] = []
	for filho in _cena.get_children():
		_candidatos(filho, 1, candidatos)
	candidatos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["n"]) > int(b["n"]))
	for c in candidatos.slice(0, 20):
		var no: Node = c["no"]
		lista.append({"nome": "ocultar %s" % _cena.get_path_to(no), "n": c["n"], "refs": [no],
				"desligar": func() -> void:
					if is_instance_valid(no): no.set("visible", false),
				"ligar": func() -> void:
					if is_instance_valid(no): no.set("visible", true)})

	# 2) Camadas de interface (todas as CanvasLayer juntas) e cada uma.
	var layers: Array[Node] = []
	for n in todos:
		if n is CanvasLayer:
			layers.append(n)
	if not layers.is_empty():
		lista.append({"nome": "ocultar TODAS as CanvasLayer (HUDs)", "n": layers.size(),
				"desligar": func() -> void:
					for l in layers:
						if is_instance_valid(l): (l as CanvasLayer).visible = false,
				"ligar": func() -> void:
					for l in layers:
						if is_instance_valid(l): (l as CanvasLayer).visible = true})

	# 3) Sombras.
	var luzes: Array[Light3D] = []
	for n in todos:
		if n is Light3D and (n as Light3D).shadow_enabled:
			luzes.append(n)
	if not luzes.is_empty():
		lista.append({"nome": "sombras das luzes (shadow_enabled=false)", "n": luzes.size(),
				"desligar": func() -> void:
					for l in luzes:
						if is_instance_valid(l): l.shadow_enabled = false,
				"ligar": func() -> void:
					for l in luzes:
						if is_instance_valid(l): l.shadow_enabled = true})
	var omnis: Array[Light3D] = []
	for n in todos:
		if n is OmniLight3D or n is SpotLight3D:
			omnis.append(n)
	if not omnis.is_empty():
		lista.append({"nome": "luzes omni/spot (ocultas)", "n": omnis.size(),
				"desligar": func() -> void:
					for l in omnis:
						if is_instance_valid(l): l.visible = false,
				"ligar": func() -> void:
					for l in omnis:
						if is_instance_valid(l): l.visible = true})

	# 4) SubViewports (retratos etc.).
	var vps: Array[SubViewport] = []
	var modos: Dictionary = {}
	for n in todos:
		if n is SubViewport:
			vps.append(n)
			modos[n] = (n as SubViewport).render_target_update_mode
	if not vps.is_empty():
		lista.append({"nome": "SubViewports (atualização desligada)", "n": vps.size(),
				"desligar": func() -> void:
					for v in vps:
						if is_instance_valid(v): v.render_target_update_mode = SubViewport.UPDATE_DISABLED,
				"ligar": func() -> void:
					for v in vps:
						if is_instance_valid(v): v.render_target_update_mode = modos[v]})

	# 5) Partículas.
	var parts: Array[Node] = []
	for n in todos:
		if n is GPUParticles3D or n is CPUParticles3D:
			parts.append(n)
	if not parts.is_empty():
		var ant: Dictionary = {}
		for p in parts:
			ant[p] = p.get("emitting")
		lista.append({"nome": "partículas (emitting=false)", "n": parts.size(),
				"desligar": func() -> void:
					for p in parts:
						if is_instance_valid(p): p.set("emitting", false),
				"ligar": func() -> void:
					for p in parts:
						if is_instance_valid(p): p.set("emitting", ant[p])})

	# 6) Animação.
	var anims: Array[Node] = []
	for n in todos:
		if n is AnimationPlayer or n is AnimationTree:
			anims.append(n)
	if not anims.is_empty():
		var ant2: Dictionary = {}
		for a in anims:
			ant2[a] = a.get("active") if a is AnimationTree else (a as AnimationPlayer).callback_mode_process
		lista.append({"nome": "AnimationPlayer/AnimationTree (parados)", "n": anims.size(),
				"desligar": func() -> void:
					for a in anims:
						if a is AnimationTree: (a as AnimationTree).active = false
						else: (a as AnimationPlayer).callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL,
				"ligar": func() -> void:
					for a in anims:
						if a is AnimationTree: (a as AnimationTree).active = ant2[a]
						else: (a as AnimationPlayer).callback_mode_process = ant2[a]})

	# 7) Ambiente.
	var ambs: Array[WorldEnvironment] = []
	var envs: Dictionary = {}
	for n in todos:
		if n is WorldEnvironment:
			ambs.append(n)
			envs[n] = (n as WorldEnvironment).environment
	if not ambs.is_empty():
		lista.append({"nome": "WorldEnvironment sem Environment", "n": ambs.size(),
				"desligar": func() -> void:
					for w in ambs:
						if is_instance_valid(w): w.environment = null,
				"ligar": func() -> void:
					for w in ambs:
						if is_instance_valid(w): w.environment = envs[w]})

	# 8) Física inteira.
	lista.append({"nome": "física 3D (PhysicsServer3D.set_active(false))", "n": 1,
			"desligar": func() -> void: PhysicsServer3D.set_active(false),
			"ligar": func() -> void: PhysicsServer3D.set_active(true)})

	# 9) Scripts com _process/_physics_process, por arquivo de script.
	var grupos: Dictionary = {}
	for n in todos:
		var s: Script = n.get_script()
		if s == null or n == self or n is Explorador or n is CameraOrbita or n is Lutador:
			continue
		if n.is_processing() or n.is_physics_processing():
			var chave := s.resource_path.get_file()
			if not grupos.has(chave):
				grupos[chave] = []
			(grupos[chave] as Array).append(n)
	var chaves: Array = grupos.keys()
	chaves.sort_custom(func(a: String, b: String) -> bool: return (grupos[a] as Array).size() > (grupos[b] as Array).size())
	for chave: String in chaves.slice(0, 14):
		var nos: Array = grupos[chave]
		var flags: Dictionary = {}
		for n in nos:
			flags[n] = [n.is_processing(), n.is_physics_processing()]
		lista.append({"nome": "script desligado (process/physics): %s" % chave, "n": nos.size(),
				"desligar": func() -> void:
					for n in nos:
						if is_instance_valid(n):
							n.set_process(false)
							n.set_physics_process(false),
				"ligar": func() -> void:
					for n in nos:
						if is_instance_valid(n):
							n.set_process(flags[n][0])
							n.set_physics_process(flags[n][1])})
	return lista.slice(0, MAX_ABLACOES)


func _candidatos(no: Node, nivel: int, saida: Array[Dictionary]) -> void:
	if not (no is Node3D or no is CanvasLayer or no is CanvasItem) or String(no.name).begins_with("@"):
		return
	var n := _malhas(no)
	if no is CanvasLayer or no is Control:
		n = maxi(n, no.find_children("*", "Control", true, false).size())
	if n < 3 and nivel > 1:
		return
	if n == 0:
		return
	saida.append({"no": no, "n": n})
	if n >= 40 and nivel < 3:
		for f in no.get_children():
			_candidatos(f, nivel + 1, saida)


func _fazer_ablacao() -> Array:
	var resultado: Array = []
	var itens := _alternativas()
	print("ablação: %d grupos" % itens.size())
	for it: Dictionary in itens:
		var valido := true
		for r: Variant in it.get("refs", []):
			if not is_instance_valid(r):
				valido = false
		if not valido:
			continue  # nó temporário (efeito) que já foi liberado
		var a1: Dictionary = await _janela_media()
		(it["desligar"] as Callable).call()
		var b: Dictionary = await _janela_media()
		(it["ligar"] as Callable).call()
		var a2: Dictionary = await _janela_media()
		var base := func(k: String) -> float: return (float(a1[k]) + float(a2[k])) * 0.5
		resultado.append({"nome": it["nome"], "n": it["n"],
				"d_ms": float(base.call("ms")) - float(b["ms"]), "d_draw": float(base.call("draw")) - float(b["draw"]),
				"d_prim": float(base.call("prim")) - float(b["prim"]), "d_obj": float(base.call("obj")) - float(b["obj"]),
				"d_proc": float(base.call("proc")) - float(b["proc"])})
	return resultado
