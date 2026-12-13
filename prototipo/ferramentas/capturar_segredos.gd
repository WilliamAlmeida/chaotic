extends Node
## Evidência dos segredos de Teralume (design/conteudo/mundo-de-teralume.md, "Segredos"): cada um de fora e depois
## de aberto. Grava segredo-*.webp. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_segredos.tscn -- --saida=C:/caminho/production/qa/evidence

const CENA := "res://cenas/mundo/teralume.tscn"

var _pasta := ""
var _mundo: MundoTeralume


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	Preferencias.caminho = "user://captura_segredos.cfg"
	Preferencias.recarregar()
	for id: StringName in [&"mover", &"camera", &"pular", &"correr", &"interagir", &"agachar", &"mirar"]:
		Preferencias.marcar_licao(id)
	get_tree().create_timer(200.0).timeout.connect(func() -> void: get_tree().quit(1))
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
	await _fisica(30)
	var t := _mundo.travessia as TravessiaTeralume
	var p: Dictionary = t.pontos_segredos
	print("pontos: ", p)

	# 0) Grota: as duas bocas com o arco de pedra por cima do bloqueio (o salto alto não passa).
	for par: Array in [[TravessiaTeralume.ANG_ENTRADA, "segredo-0-grota-espinheiro.png"],
			[TravessiaTeralume.ANG_FUNDO, "segredo-0-grota-rocha.png"]]:
		var fora := TravessiaTeralume.ponto_boca(par[0], TravessiaTeralume.GROTA_RAIO + 9.0)
		var boca := TravessiaTeralume.ponto_boca(par[0], TravessiaTeralume.GROTA_RAIO)
		await _olhar_de(fora, Vector3(boca.x, _mundo.altura_chao(boca.x, boca.y) + 2.6, boca.y), -0.08)
		await _foto(par[1])

	# 1) Mirante da Grota com o marco do Bosque Sussurrante.
	var mesa := t.centro_mesa()
	var g := TravessiaTeralume.GROTA
	var de := g + (g - mesa).normalized() * 5.0
	await _olhar_de(de, Vector3(mesa.x, t.topo_mesa(), mesa.y), -0.05)
	await _foto("segredo-1-mirante.png")

	# 2) Costa: píer e ilhota com a Abissarca anciã.
	var ilhota: Vector3 = p["ilhota"]
	await _olhar_de(Vector2(ilhota.x + 9.0, ilhota.z + 22.0), ilhota, -0.25)
	await _foto("segredo-2-ilhota.png")

	# 3) Encostas: a entrada da fenda com a névoa; depois aberta, a câmara com o Braseonte ancião.
	var fenda: Vector3 = p["fenda"]
	await _olhar_de(Vector2(fenda.x + 4.0, fenda.z + 12.0), fenda + Vector3.UP * 2.0, -0.18)
	await _foto("segredo-3-fenda.png")
	var nevoa := t.get_node(^"NevoaFenda") as Bloqueio
	print("névoa: ", nevoa.receber_efeito(&"soprar"))
	await _olhar_de(Vector2(fenda.x, fenda.z - 6.0), p["camara"], -0.15)
	await _fisica(60)
	await _foto("segredo-3-camara.png")

	# 4) Dunas: a porta da ruína com o vento; aberta, o marco do Pátio no segundo cômodo.
	var porta: Vector3 = p["ruina_porta"]
	await _olhar_de(Vector2(porta.x - 10.0, porta.z - 4.0), porta + Vector3(4, 1.5, 0), -0.15)
	await _foto("segredo-4-ruina.png")
	print("vento: ", (t.get_node(^"VentoRuina") as Bloqueio).receber_efeito(&"soprar"))
	var marco_p: Vector3 = p["marco_patio"]
	await _olhar_de(Vector2(porta.x + 7.0, porta.z - 3.2), marco_p + Vector3.UP * 1.5, -0.32)
	await _fisica(40)
	await _foto("segredo-4-patio.png")

	# 5) Colmeia: rampa, vão, plataforma e mirante; depois o poço cheio com a plataforma flutuante.
	var plat: Vector3 = p["plataforma"]
	var rampa: Vector3 = p["andaime_rampa"]
	await _olhar_de(Vector2(rampa.x + 6.0, rampa.z + 6.0), plat + Vector3.UP * 2.0, -0.12)
	await _foto("segredo-5-andaime.png")
	print("poço: ", (t.get_node(^"PocoAndaime") as Bloqueio).receber_efeito(&"encharcar"))
	var pat: Vector3 = p["patamar"]
	_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, 0.0), pat + Vector3.UP * 0.1))
	_mundo.camera.yaw = 0.35
	_mundo.camera.pitch = -0.2
	await _fisica(100)
	await _foto("segredo-5-poco-cheio.png")
	get_tree().quit()


func _olhar_de(de: Vector2, alvo: Vector3, pitch: float) -> void:
	var p := Vector3(de.x, _mundo.altura_chao(de.x, de.y) + 0.05, de.y)
	var d := alvo - p
	var yaw := atan2(-d.x, -d.z)
	_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), p))
	_mundo.camera.yaw = yaw
	_mundo.camera.pitch = pitch
	_mundo.clima.ajustar_agora()
	await _fisica(45)


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE))
