extends Node
## Evidência do Salão da Rede v2 (cenário do átrio e boneco do Explorador): a chegada pela câmera do jogador,
## um close de cada estação com o Explorador ao lado (anel aceso e aviso "[E]"), a vista aérea do átrio e o
## Explorador de frente, de costas, correndo e mirando. Grava salao-v2-*.webp. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_salao.tscn -- --saida=C:/caminho/production/qa/evidence
## Sem --saida, grava em production/qa/evidence do repositório. --so=chegada,estacoes,aerea,arena,extensoes,
## explorador,desempenho limita as capturas; --so=volta grava 12 quadros girando a câmera 360° no ponto de chegada. A parte
## `arena` grava salao-arena-*.webp: a ponte e o miradouro da Arena de Desafios pela câmera do jogador e de cima;
## `extensoes` grava salao-ext-*.webp: o mesmo para o Observatório, o Anexo de Treino e o Claustro, e o Salão de cima.

## Estação, sufixo do arquivo, distância à frente (m), desvio lateral (m), altura do chão ali (m),
## giro da câmera em relação ao rumo do Explorador (rad) e inclinação da câmera (rad).
const CLOSES: Array[Array] = [
	["pasta", "02-pasta", 2.0, 0.9, 0.0, -0.5, -0.12],
	["treino", "04-treino", 2.1, 1.0, 0.0, -0.5, -0.14],
	["saida", "05-saida", 2.45, -0.4, 3.0, 0.3, -0.3],
	["consulta", "03-consulta", 1.7, 0.6, 0.0, -0.4, -0.14],
]

## Extensões além da Arena: nó em Extensoes, sufixo dos arquivos (salao-ext-<sufixo>-*.webp) e altura do piso (m).
const EXTENSOES: Array[Array] = [
	["Observatorio", "observatorio", 3.0],
	["AnexoTreino", "anexo-treino", 0.0],
	["ClaustroAcervo", "claustro-acervo", 0.0],
]

var _pasta: String = ""
var _so: PackedStringArray = PackedStringArray()
var _salao: Salao
var _livre: Camera3D


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida=") or arg.begins_with("--pasta="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--so="):
			_so = arg.get_slice("=", 1).split(",")
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	_rodar()


func _rodar() -> void:
	_salao = (load("res://cenas/salao.tscn") as PackedScene).instantiate() as Salao
	add_child(_salao)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	# A entrada vem daqui: o ControleExplorador não lê o teclado durante as capturas.
	(_salao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	_livre = Camera3D.new()
	_livre.fov = 55.0
	add_child(_livre)
	var inicio := (_salao.get_node(^"Spawns/Inicio") as Marker3D).global_transform
	await _fisica(70)
	if _quer("chegada"):
		await _foto("salao-v2-01-chegada.png")
	if _quer("desempenho"):
		await _medir_desempenho()
	# Volta de 360° no ponto de chegada, para caçar peça estourada ou sem material. Só com --so=volta.
	if _so.has("volta"):
		for i in 12:
			_salao.camera.yaw = TAU * float(i) / 12.0
			_salao.camera.pitch = -0.25 if i % 2 == 0 else 0.1
			await _fisica(40)
			await _foto("salao-v2-volta-%02d.png" % i)
		_salao.camera.yaw = 0.0
		_salao.camera.pitch = -0.25
		await _fisica(40)

	if _quer("estacoes"):
		for c in CLOSES:
			var estacao := _salao.estacao(StringName(c[0])) as Node3D
			var pos: Vector3 = estacao.global_position + estacao.global_basis.z * float(c[2]) \
					+ estacao.global_basis.x * float(c[3])
			pos.y = float(c[4])
			var d: Vector3 = estacao.global_position - pos
			var rumo: float = atan2(-d.x, -d.z)
			_salao.explorador.teleportar(Transform3D(Basis(Vector3.UP, rumo), pos))
			_salao.camera.yaw = rumo + float(c[5])
			_salao.camera.pitch = float(c[6])
			await _fisica(70)
			print(c[0], ": estacao_proxima = ", _salao.estacao_proxima)
			await _foto("salao-v2-%s.png" % c[1])

	if _quer("arena"):
		await _capturar_arena()
	if _quer("extensoes"):
		for ext: Array in EXTENSOES:
			await _capturar_extensao(ext[0], ext[1], ext[2])
		await _aerea_completa()

	_salao.explorador.teleportar(inicio)
	_salao.camera.yaw = 0.0
	_salao.camera.pitch = -0.25
	await _fisica(30)
	(_salao.get_node(^"HUD") as CanvasLayer).visible = false

	if _quer("aerea"):
		_livre.fov = 55.0
		await _de(Vector3(0.0, 26.0, 31.0), Vector3(0.0, 1.0, -2.0))
		await _foto("salao-v2-06-aerea.png")
		await _de(Vector3(-19.0, 9.0, 17.0), Vector3(1.0, 2.5, -3.0))
		await _foto("salao-v2-06b-vista-lateral.png")
		await _de(Vector3(0.0, 1.7, -3.0), Vector3(0.0, 2.2, 10.0))
		await _foto("salao-v2-06c-olhando-para-tras.png")

	if _quer("explorador"):
		var e: Explorador = _salao.explorador
		_livre.fov = 38.0
		var p: Vector3 = e.global_position
		await _de(p + Vector3(0.9, 1.25, -3.3), p + Vector3(0.0, 0.92, 0.0))
		await _foto("salao-v2-07-explorador-frente.png")
		await _de(p + Vector3(-0.9, 1.3, 3.3), p + Vector3(0.0, 0.92, 0.0))
		await _foto("salao-v2-08-explorador-costas.png")
		# Correndo (visto de lado) e andando.
		e.direcao = Vector2(0.0, -1.0)
		e.correr = true
		await _fisica(26)
		p = e.global_position
		await _de(p + Vector3(3.2, 1.1, -1.4), p + Vector3(0.0, 0.9, -0.3), 1)
		await _foto("salao-v2-09-explorador-correndo.png")
		e.zerar_comando()
		await _fisica(30)
		# Mirando: o braço do scanner sobe.
		e.mirando = true
		await _fisica(30)
		p = e.global_position
		await _de(p + Vector3(-2.2, 1.35, -2.4), p + Vector3(0.0, 1.0, 0.0), 1)
		await _foto("salao-v2-10-explorador-mirando.png")
		# Agachado (pose pronta para o Marco B).
		e.mirando = false
		(e.get_node(^"Malha") as ModeloExplorador).agachado = true
		await _fisica(40)
		p = e.global_position
		await _de(p + Vector3(2.4, 1.0, -2.2), p + Vector3(0.0, 0.7, 0.0), 1)
		await _foto("salao-v2-11-explorador-agachado.png")
	get_tree().quit()


## Arena de Desafios (greybox): pela câmera do jogador no portão do Desafiar, no meio da ponte e dentro do
## miradouro olhando as bases; depois de cima (sem HUD), o Salão inteiro e a Arena de perto.
func _capturar_arena() -> void:
	var arena := _salao.get_node(^"Extensoes/ArenaDesafios") as Node3D
	var centro := arena.global_position
	var para_arena := Vector3(centro.x, 0.0, centro.z).normalized()
	var rumo: float = atan2(-para_arena.x, -para_arena.z)
	_salao.camera.camera.make_current()
	for passo: Array in [[6.0, "01-portao"], [20.0, "02-ponte"], [centro.length() - 6.5, "03-miradouro"]]:
		var pos: Vector3 = para_arena * float(passo[0])
		_salao.explorador.teleportar(Transform3D(Basis(Vector3.UP, rumo), pos))
		_salao.camera.yaw = rumo
		_salao.camera.pitch = -0.18
		await _fisica(70)
		print("arena ", passo[1], ": explorador em ", _salao.explorador.global_position.snapped(Vector3.ONE * 0.01),
				", base perto = ", _salao.bases_rivais.base_proxima)
		await _foto("salao-arena-%s.png" % passo[1])
	# Com uma carta escaneada, o projetor liga: na frente do 1º rival, a criatura dele em holograma.
	Jogo.registrar_scan(ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel")))
	_salao._travar_estacoes()
	var base := _salao.bases_rivais.bases()[0]
	_salao.explorador.teleportar(Transform3D(Basis(Vector3.UP, rumo), base.ponto_frente()))
	_salao.camera.yaw = rumo - 0.5
	await _fisica(70)
	await _foto("salao-arena-06-holograma.png")
	(_salao.get_node(^"HUD") as CanvasLayer).visible = false
	_livre.fov = 55.0
	var lado := para_arena.cross(Vector3.UP)
	await _de(centro * 0.42 + lado * 44.0 + Vector3.UP * 34.0, centro * 0.42)
	await _foto("salao-arena-04-aerea.png")
	await _de(centro - para_arena * 14.0 - lado * 11.0 + Vector3.UP * 12.0, centro + para_arena * 1.0)
	await _foto("salao-arena-05-de-cima.png")
	(_salao.get_node(^"HUD") as CanvasLayer).visible = true


## Uma extensão (greybox): pela câmera do jogador no meio da ponte e já dentro da plataforma, olhando o fundo;
## depois de cima, sem HUD.
func _capturar_extensao(nome: String, sufixo: String, altura: float) -> void:
	var ext := _salao.get_node("Extensoes/" + nome) as Node3D
	var centro := ext.global_position
	var eixo := Vector3(centro.x, 0.0, centro.z).normalized()
	var rumo: float = atan2(-eixo.x, -eixo.z)
	var dist := Vector2(centro.x, centro.z).length()
	# Volta para a câmera do jogador (a vista aérea anterior deixou a câmera livre ativa).
	_salao.camera.camera.make_current()
	for passo: Array in [[15.6, 0.0, "01-ponte"], [dist - 5.0, altura, "02-dentro"]]:
		_salao.explorador.teleportar(Transform3D(Basis(Vector3.UP, rumo), eixo * float(passo[0])
				+ Vector3.UP * (float(passo[1]) + 0.1)))
		_salao.camera.yaw = rumo
		_salao.camera.pitch = -0.16
		await _fisica(70)
		print("ext ", nome, " ", passo[2], ": explorador em ", _salao.explorador.global_position.snapped(Vector3.ONE * 0.01),
				", estação perto = ", _salao.estacao_proxima)
		await _foto("salao-ext-%s-%s.png" % [sufixo, passo[2]])
	(_salao.get_node(^"HUD") as CanvasLayer).visible = false
	_livre.fov = 55.0
	var lado := eixo.cross(Vector3.UP)
	await _de(centro - eixo * 15.0 - lado * 11.0 + Vector3.UP * (13.0 + altura), centro + eixo * 1.0
			+ Vector3.UP * altura)
	await _foto("salao-ext-%s-03-de-cima.png" % sufixo)
	(_salao.get_node(^"HUD") as CanvasLayer).visible = true


## O Salão inteiro de cima: o átrio e as quatro extensões.
func _aerea_completa() -> void:
	(_salao.get_node(^"HUD") as CanvasLayer).visible = false
	_livre.fov = 60.0
	await _de(Vector3(0.0, 78.0, 52.0), Vector3(0.0, 0.0, -8.0))
	await _foto("salao-ext-00-aerea-completa.png")
	(_salao.get_node(^"HUD") as CanvasLayer).visible = true


## Observação de custo na vista da chegada: chamadas de desenho e tempo médio de quadro sem V-Sync.
func _medir_desempenho() -> void:
	var vsync: DisplayServer.VSyncMode = DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for i in 30:
		await get_tree().process_frame
	var quadros: int = 240
	var inicio: int = Time.get_ticks_usec()
	for i in quadros:
		await get_tree().process_frame
	var ms: float = float(Time.get_ticks_usec() - inicio) / 1000.0 / float(quadros)
	print("chegada: %d chamadas de desenho, %d objetos, %.2f ms por quadro (%.0f qps sem V-Sync)" % [
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)), ms, 1000.0 / ms])
	DisplayServer.window_set_vsync_mode(vsync)


func _quer(nome: String) -> bool:
	return _so.is_empty() or _so.has(nome)


## Põe a câmera livre em `de`, olhando para `para`, e espera a cena assentar.
func _de(de: Vector3, para: Vector3, quadros: int = 12) -> void:
	_livre.global_position = de
	_livre.look_at(para, Vector3.UP)
	_livre.make_current()
	await _fisica(quadros)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE))
