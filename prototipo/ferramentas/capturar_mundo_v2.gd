extends Node
## Ferramenta de evidência da exploração e do scan v2 (playtest do Marco A, 2026-11-21): abre a Região cinza e
## grava production/qa/evidence/mundo-v2-*.webp: o guia, o visor verde com a barra, a marcação, o arco da pedra, a
## criatura reagindo, os textos flutuantes, o "fora da tela", a carta nova, o Nó de longe e o guia no Salão.
## Rodar sem --headless: godot --path prototipo res://ferramentas/capturar_mundo_v2.tscn

const PASSO := 1.0 / 60.0

var _pasta := ""
var _regiao: Regiao
var _c: Criatura
var _preparando := false
var _anuncios := 0


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence")
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(90.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	GuiaObjetivos.pasta_vista_cartas = 0
	_rodar()


func _rodar() -> void:
	_regiao = (load("res://cenas/regiao_cinza.tscn") as PackedScene).instantiate() as Regiao
	add_child(_regiao)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	await _quadros(40)
	await _foto("mundo-v2-01-guia-encontre.png")

	# Criatura parada (sem passeio) para a sequência ser estável; o cérebro continua reagindo.
	(Dados.ajustes(&"criatura") as AjustesCriatura).velocidade_rotina = 0.0
	(_regiao.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	_regiao.scan.usar_entrada = false
	_regiao.provocacao.usar_entrada = false
	_c = _regiao.get_node(^"Criaturas/Craguil") as Criatura
	_c.preparando_poder.connect(func(_cr: Criatura, _s: float) -> void: _preparando = true)
	_c.poder_anunciado.connect(func(_p: PoderDados, _cr: Criatura) -> void: _anuncios += 1)
	_regiao.explorador.teleportar(Transform3D(Basis.IDENTITY, _c.global_position + Vector3(1.2, 0, 11.0)))
	_regiao.camera.yaw = 0.0
	_regiao.camera.pitch = -0.1
	await _quadros(40)

	# Mirar e marcar: visor verde e barra sob o visor.
	_regiao.camera.definir_modo(CameraOrbita.Modo.MIRAR)
	for i in 40:
		_regiao.scan.passo(PASSO, true, true)
		await get_tree().physics_frame
	await _foto("mundo-v2-02-visor-verde-marcando.png")
	for i in 60:
		_regiao.scan.passo(PASSO, true, true)
		await get_tree().physics_frame
	print("marcada: ", _regiao.scan.marcada)
	await _quadros(10)
	await _foto("mundo-v2-03-marcada.png")

	# Arco da pedra.
	_regiao.camera.definir_modo(CameraOrbita.Modo.EXPLORAR)
	for i in 30:
		_regiao.scan.passo(PASSO, false, false)
		_regiao.provocacao.passo(PASSO, true, false)
		await get_tree().physics_frame
	await _foto("mundo-v2-04-arco-pedra.png")

	# Soltar: a criatura prepara ("!") e anuncia o poder; o scan registra.
	_preparando = false
	await _ate(func() -> bool: return _preparando, 120)
	await _com_passos(8)
	await _foto("mundo-v2-05-criatura-vai-reagir.png")
	await _ate(func() -> bool: return _anuncios >= 1, 120)
	await _com_passos(14)
	await _foto("mundo-v2-06-reagindo-registrado.png")

	# Fora da tela: o anúncio não conta (anúncio injetado, com a câmera virada).
	await _com_passos(60)
	var yaw_antes: float = _regiao.camera.yaw
	_regiao.camera.yaw = yaw_antes + 2.3
	await _com_passos(30)
	_c.preparando_poder.emit(_c, 0.4)
	var falta: PoderDados = _c.especie.poderes_assinatura[0]
	if _regiao.scan.registrados().has(falta):
		falta = _c.especie.poderes_assinatura[1]
	_c.poder_anunciado.emit(falta, _c)
	await _com_passos(18)
	await _foto("mundo-v2-07-fora-da-tela.png")
	_regiao.camera.yaw = yaw_antes
	await _com_passos(70)

	# Segunda pedra: o outro poder, carta nova e o guia manda voltar ao Nó.
	var antes: int = _anuncios
	print("arremesso 2: ", _regiao.provocacao.arremessar_para(_c.global_position + Vector3.UP * 0.7))
	await _ate(func() -> bool: return _anuncios > antes, 180)
	await _com_passos(30)
	print("cartas: ", Jogo.estado.colecao.scans.size(), " poderes: ", Jogo.estado.colecao.poderes_registrados)
	await _foto("mundo-v2-08-carta-nova.png")

	# O Nó visto de longe, com a corrida ligada.
	var saida: Vector3 = _regiao.saida.global_position
	var de := Vector3(2, 0, -11)
	var d: Vector3 = saida - de
	var yaw: float = atan2(-d.x, -d.z)
	_regiao.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), de))
	_regiao.explorador.corrida_ligada = true
	_regiao.camera.yaw = yaw
	_regiao.camera.pitch = -0.06
	await _com_passos(120)
	await _foto("mundo-v2-09-no-de-longe-correndo.png")

	# Salão: o guia continua (carta nova → Pasta).
	_regiao.queue_free()
	await _quadros(5)
	var salao := (load("res://cenas/salao.tscn") as PackedScene).instantiate() as Salao
	add_child(salao)
	await _quadros(40)
	await _foto("mundo-v2-10-salao-guia.png")
	get_tree().quit()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Quadros de física mantendo o Scan e a Provocação andando (a entrada vem daqui).
func _com_passos(n: int) -> void:
	for i in n:
		_regiao.scan.passo(PASSO, false, false)
		_regiao.provocacao.passo(PASSO, false, false)
		await get_tree().physics_frame


func _ate(cond: Callable, max_quadros: int) -> void:
	var i := 0
	while not bool(cond.call()) and i < max_quadros:
		await _com_passos(1)
		i += 1
	if i >= max_quadros:
		print("AVISO: condição não chegou em ", max_quadros, " quadros")


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE))
