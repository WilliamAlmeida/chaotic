extends Node
## Evidência do capim alto novo (shaders/capim.gdshader: lâmina que afina, gradiente, cor por lâmina, vento e
## afastamento do Explorador) e do Explorador transparente quando agachado e escondido no capim. De dia, céu limpo,
## na moita ao lado do Bosque (CenarioTeralume.MOITAS[0] = (9, -9), raio 2,8). Grava capim-novo.webp e
## escondido-no-capim.webp.
## Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_capim.tscn -- --saida=C:/caminho/production/qa/evidence

const CENA := "res://cenas/mundo/teralume.tscn"
const CAPIM := Vector2(9, -9)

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
	_momento(&"dia", &"limpo")
	await _fisica(60)
	var expl := _mundo.explorador

	# 1) Em pé na borda da moita, olhando para dentro dela: lâminas que afinam, gradiente e o afastamento perto dele.
	await _olhar_de(CAPIM + Vector2(1.6, 1.6), Vector3(CAPIM.x - 2.0, 0.0, CAPIM.y - 2.0), -0.42)
	await _fisica(30)
	print("1) no_capim=", expl.no_capim(), " transparencia=", expl.transparencia_atual())
	await _foto("capim-novo.png")

	# 2) Agachado no meio da moita: escondido e o corpo ~35% transparente.
	await _olhar_de(CAPIM + Vector2(0.6, 0.6), Vector3(CAPIM.x - 3.0, 0.0, CAPIM.y - 3.0), -0.2)
	expl.agachado = true
	await _fisica(60)
	print("2) escondido=", expl.escondido(), " transparencia=", expl.transparencia_atual())
	await _foto("escondido-no-capim.png")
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


## Põe o Explorador em `de` (x, z) virado para `alvo` e a câmera atrás dele com a inclinação `pitch`.
func _olhar_de(de: Vector2, alvo: Vector3, pitch: float) -> void:
	var p := Vector3(de.x, _mundo.altura_chao(de.x, de.y) + 0.05, de.y)
	var d := alvo - p
	var yaw := atan2(-d.x, -d.z)
	_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), p))
	_mundo.camera.yaw = yaw
	_mundo.camera.pitch = pitch
	_mundo.clima.ajustar_agora()
	await _fisica(20)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", error_string(img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)))
