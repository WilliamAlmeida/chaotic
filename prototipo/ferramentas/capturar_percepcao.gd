extends Node
## Evidência da Percepção e do risco no mundo de Teralume (percepcao-e-furtividade.md, hud-exploracao.md): a
## criatura nota o explorador parado à vista ("?" amarelo enchendo), fica Alerta ("!" vermelho) e a Territorial
## ataca (barra de Fôlego); o explorador agachado no capim alto (postura "escondido"); e a seta na borda para uma
## criatura em Alerta fora da tela. O medidor enche pela Percepção de verdade (sem pôr o valor à mão), de dia e com
## céu limpo. Grava percepcao-*.webp.
## Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_percepcao.tscn -- --saida=C:/caminho/production/qa/evidence

const CENA := "res://cenas/mundo/teralume.tscn"
## Territorial do Bosque e a moita de capim alto ao lado (CenarioTeralume.MOITAS[0] = (9, -9), raio 2,8).
const CRIATURA := "Bosque_Fumarel"
const CAPIM := Vector2(9, -9)

var _pasta := ""
var _mundo: MundoTeralume


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_tree().create_timer(180.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	_rodar()


func _rodar() -> void:
	_mundo = (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	(_mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	_momento(&"dia", &"limpo")
	await _fisica(60)
	var c := _mundo.get_node(NodePath("Criaturas/" + CRIATURA)) as Criatura
	var expl := _mundo.explorador

	# 1) Parado em pé a 12 m, no cone da criatura: o "?" enche (Desconfiada).
	_mundo.agendador.set_process(false)
	c.parar()
	c.global_position = c.origem
	var de := Vector2(c.origem.x - 12.0, c.origem.z)
	c.rotation.y = atan2(12.0, 0.0) # -Z da criatura aponta para -X (o explorador)
	await _olhar_de(de, c.global_position + Vector3.UP * 0.8)
	c.rotation.y = atan2(12.0, 0.0)
	c.olhar_para(expl.global_position)
	_mundo.agendador.set_process(true)
	await _ate(func() -> bool: return c.percepcao.medidor.medidor >= 65.0, 4.0)
	await _fisica(2)
	print("1) estado=", c.estado_percepcao(), " medidor=", c.percepcao.medidor.medidor)
	await _foto("percepcao-01-desconfiada.png")

	# 2) Continua à vista: Alerta e a Territorial avança e golpeia (Fôlego cai).
	await _ate(func() -> bool: return expl.folego.valor < expl.folego.ajustes.folego_max, 8.0)
	await _fisica(8)
	print("2) estado=", c.estado_percepcao(), " comportamento=", c.cerebro.comportamento_atual(), " fôlego=",
			expl.folego.valor)
	await _foto("percepcao-02-alerta-golpe.png")

	# 3) Agachado no capim alto, outra criatura calma por perto: postura "escondido".
	for cr: Criatura in _mundo.lista_criaturas():
		cr.percepcao.medidor.zerar()
		cr.cerebro.voltar_a_rotina()
	expl.folego.restaurar()
	c.parar()
	c.global_position = c.origem
	await _olhar_de(CAPIM + Vector2(0.6, 0.6), c.global_position + Vector3.UP * 0.8)
	expl.agachado = true
	await _fisica(160) # o aviso "Ela te viu!" da cena anterior some
	print("3) escondido=", expl.escondido(), " postura=", _mundo.hud_exploracao.texto_postura())
	await _foto("percepcao-03-escondido-no-capim.png")

	# 4) A criatura em Alerta atrás do explorador: seta vermelha na borda da tela.
	expl.agachado = false
	c.percepcao.medidor.definir(100.0, expl.global_position)
	_mundo.camera.yaw += PI
	await _fisica(10)
	print("4) icone=", _mundo.hud_exploracao.icone_de(c))
	await _foto("percepcao-04-seta-alerta-fora-da-tela.png")
	get_tree().quit()


## Período e clima do relógio (sem esperar o ciclo) e a luz sem a transição.
func _momento(periodo: StringName, clima: StringName) -> void:
	Jogo.estado.periodo = periodo
	Jogo.estado.tempo_no_periodo = 0.0
	for r: StringName in MapaTeralume.IDS:
		Jogo.estado.climas[r] = clima
	for cr: Criatura in _mundo.lista_criaturas():
		cr.recalcular_estado()
	_mundo.clima.ajustar_agora()


## Avança a física até `cond` ou `limite` s.
func _ate(cond: Callable, limite: float) -> void:
	var t := 0.0
	while t < limite and not bool(cond.call()):
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second


## Põe o Explorador em `de` (x, z) virado para `alvo` e a câmera mirando nele.
func _olhar_de(de: Vector2, alvo: Vector3) -> void:
	var p := Vector3(de.x, _mundo.altura_chao(de.x, de.y) + 0.05, de.y)
	var d := alvo - p
	var yaw := atan2(-d.x, -d.z)
	_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), p))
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
