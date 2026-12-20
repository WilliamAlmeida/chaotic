extends Node
## Evidência do pedido de 2026-12-20: a criatura no auge na tela (sem a dica escrita, que saiu) e a
## pedra da provocação (seixo facetado, não mais a esfera clara) no voo e no chão.
## Grava pedra-auge-*.webp. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_pedra_auge.tscn -- --saida=C:/caminho/production/qa/evidence

const CENA := "res://cenas/mundo/teralume.tscn"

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
	Jogo.estado.periodo = &"dia"
	Jogo.estado.tempo_no_periodo = 0.0
	_mundo.clima.ajustar_agora()
	await _fisica(60)
	var perto := _criatura_perto()
	var p := perto.global_position
	# 1) Dica do auge: aparece uma vez, quando a criatura no auge entra na tela.
	await _olhar_de(Vector2(p.x + 2.5, p.z + 9.0), p + Vector3.UP)
	await _fisica(30)
	await _foto("pedra-auge-01-dica-auge.png")

	# 2) e 3) Pedra: de perto, jogada para o lado da câmera, no voo e depois no chão.
	var e := _mundo.explorador.global_position
	var alvo := e + _mundo.explorador.global_basis.x * 3.0 - _mundo.explorador.global_basis.z * 2.0
	alvo.y = _mundo.altura_chao(alvo.x, alvo.z)
	_mundo.camera.pitch = -0.35
	await _fisica(10)
	_mundo.provocacao.arremessar_para(alvo)
	await _fisica(14)
	await _foto("pedra-auge-02-pedra-no-ar.png")
	for i in 240:
		await get_tree().physics_frame
		if _mundo.provocacao.pedras_no_ar() == 0:
			break
	await _fisica(6)
	await _foto("pedra-auge-03-pedra-caindo.png")
	await _fisica(40)
	await _foto("pedra-auge-04-pedra-no-chao.png")
	get_tree().quit()


func _olhar_de(de: Vector2, alvo: Vector3) -> void:
	var p := Vector3(de.x, _mundo.altura_chao(de.x, de.y) + 0.05, de.y)
	var d := alvo - p
	var yaw := atan2(-d.x, -d.z)
	_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), p))
	_mundo.explorador.yaw_camera = yaw
	_mundo.camera.yaw = yaw
	_mundo.camera.pitch = -0.15
	_mundo.clima.ajustar_agora()
	await _fisica(20)


func _criatura_perto() -> Criatura:
	var perto: Criatura
	for c: Criatura in _mundo.lista_criaturas():
		if c.fora_de_cena or c.ancia:
			continue
		if perto == null or c.global_position.distance_to(_mundo.explorador.global_position) \
				< perto.global_position.distance_to(_mundo.explorador.global_position):
			perto = c
	return perto


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", error_string(img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)))
