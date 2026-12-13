extends Node
## Evidência do playtest de 2026-12-12 (ecos trocados no jogo e lições "faça para aprender"): a roda de ecos aberta
## (teclado e controle) e uma lição na tela perto de uma criatura. Grava ecos-roda-*.webp e licao-agachar.webp.
## Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_ecos_licoes.tscn -- --saida=C:/caminho/production/qa/evidence
## Usa um arquivo de preferências próprio (não mexe no do jogador).

const CENA := "res://cenas/mundo/teralume.tscn"
const ECOS: Array[StringName] = [&"garra_cinzenta", &"abalo_de_placas", &"rasante", &"pilar_erguido"]

var _pasta := ""
var _mundo: MundoTeralume


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence").simplify_path()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	Preferencias.caminho = "user://captura_ecos_licoes.cfg"
	Preferencias.recarregar()
	Preferencias.esquecer_licoes()
	for id: StringName in [&"mover", &"camera", &"pular", &"correr", &"interagir"]:
		Preferencias.marcar_licao(id)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: get_tree().quit(1))
	Jogo.novo_jogo(11)
	for id: StringName in ECOS:
		Jogo.estado.colecao.poderes_registrados.append(id)
	# Playtest de 2026-12-13: a roda com ~20 ecos registrados ficava ilegível. Registra todos os que servem de eco.
	for id: String in Dados.poderes:
		var pd: PoderDados = Dados.poderes[id]
		if RegrasEcos.serve_de_eco(pd) and not Jogo.estado.colecao.poderes_registrados.has(StringName(id)):
			Jogo.estado.colecao.poderes_registrados.append(StringName(id))
	Jogo.definir_ecos(ECOS.slice(0, 3))
	_rodar()


func _rodar() -> void:
	_mundo = (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	(_mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	_mundo.ecos.usar_entrada = false
	await _fisica(60)

	# 1) Lição perto de uma criatura (a uns 18 m: vista, ainda não perto).
	var c: Criatura = _mundo.lista_criaturas()[0]
	var alvo := c.global_position
	var de := Vector2(alvo.x + 18.0, alvo.z + 4.0)
	var p := Vector3(de.x, _mundo.altura_chao(de.x, de.y) + 0.05, de.y)
	var d := alvo - p
	var yaw := atan2(-d.x, -d.z)
	_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), p))
	_mundo.camera.yaw = yaw
	_mundo.camera.pitch = -0.25
	await _fisica(150)
	print("lição: ", _mundo.tutor.atual.id if _mundo.tutor.atual else &"(nenhuma)", " estado=", _mundo.estado_licoes())
	await _foto("licao-agachar.png")

	# 2) Roda de ecos no teclado: apontando a 4ª (fora dos equipados).
	var roda := _mundo.abrir_roda_ecos()
	roda.usar_entrada = false
	roda.apontar(RodaEcos.direcao_do_uso(&"incendiar"))
	roda.passar(1)
	await _fisica(10)
	print("roda: ", RodaEcos.USOS.size(), " usos, ", roda.opcoes.size(), " ecos")
	await _foto("ecos-roda-teclado.png")
	# 3) No controle: a dica muda para o analógico e o B.
	Entrada.dispositivo = Entrada.CONTROLE
	roda.apontar(RodaEcos.direcao_do_uso(&"saltar_alto"))
	roda.queue_redraw()
	_mundo.hud_exploracao.queue_redraw()
	await _fisica(10)
	await _foto("ecos-roda-controle.png")
	# 4) Melhorias P1: mirando no espinheiro, a roda abre em Incendiar com a faixa verde.
	for b: Bloqueio in _mundo.find_children("*", "Bloqueio", true, false):
		if b.dados != null and b.dados.efeito_principal == &"incendiar" and not b.aberto:
			roda.sugerir_para(b)
			break
	roda.queue_redraw()
	await _fisica(10)
	await _foto("ecos-roda-sugestao.png")
	roda.confirmar()
	await _fisica(20)
	print("ecos=", Jogo.estado.colecao.ecos, " ativo=", _mundo.ecos.ativo)
	await _foto("ecos-depois-da-roda.png")
	get_tree().quit()


func _fisica(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	print("foto ", nome, ": ", img.save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE))
