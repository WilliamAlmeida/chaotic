extends Node
## Evidência do sono das criaturas (ia-de-criatura.md, regra 4): de dia, uma noturna dormindo (deitada, respirando,
## "Z z z") e a mesma acordando com uma pedra. Grava sono-01-dormindo.webp e sono-02-acordou.webp.
## Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_sono.tscn -- --saida=C:/caminho/production/qa/evidence

const CENA := "res://cenas/mundo/teralume.tscn"

var _pasta := ""
var _mundo: MundoTeralume


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	_rodar()


func _rodar() -> void:
	_mundo = (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	(_mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	Jogo.estado.periodo = &"dia"
	Jogo.estado.tempo_no_periodo = 0.0
	for cr: Criatura in _mundo.lista_criaturas():
		cr.recalcular_estado()
	_mundo.clima.ajustar_agora()
	await _fisica(30)
	var alvo: Criatura = null
	for cr: Criatura in _mundo.lista_criaturas():
		if cr.cerebro.periodo_de_sono and not cr.especie.voa:
			alvo = cr
			break
	if alvo == null:
		print("nenhuma criatura com sono de dia")
		get_tree().quit(1)
		return
	print("alvo: ", alvo.especie.nome)
	# Explorador a ~7 m, de lado, para a criatura aparecer inteira.
	var c := alvo.global_position
	var de := Vector2(c.x + 6.0, c.z + 3.5)
	var p := Vector3(de.x, _mundo.altura_chao(de.x, de.y) + 0.05, de.y)
	var d := c - p
	var yaw := atan2(-d.x, -d.z)
	_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), p))
	_mundo.explorador.agachado = true
	_mundo.camera.yaw = yaw + 0.35
	_mundo.camera.pitch = -0.3
	await _fisica(240)
	print("1) ", alvo.cerebro.comportamento_atual())
	await _foto("sono-01-dormindo.png")
	alvo.receber_estimulo(Estimulo.criar(Estimulo.IMPACTO_DIRETO, c, 1.0, 0.0, true, p))
	await _fisica(150)
	print("2) ", alvo.cerebro.comportamento_atual(), " levantando=", alvo.cerebro.levantando)
	await _foto("sono-02-acordou.png")
	get_tree().quit()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE))
