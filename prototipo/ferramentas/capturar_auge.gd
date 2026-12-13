extends Node
## Evidência da aura do auge (aura_auge.gd; tempo-e-clima.md, regra 10): no mundo de Teralume, põe uma criatura no
## período e no clima favoritos dela e salva auge-perto.webp (a ~9 m: coluna larga envolvendo a criatura, anel no
## chão, faíscas e a dica do HUD na 1ª vez) e auge-longe.webp (a ~75 m: só o feixe alto e fino para achá-la).
## Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_auge.tscn -- --saida=C:/caminho/production/qa/evidence

const CENA := "res://cenas/mundo/teralume.tscn"
const CRIATURA := "Bosque_Velamar"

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
	HudExploracao.zerar_dica_auge()
	_rodar()


func _rodar() -> void:
	_mundo = (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	(_mundo.get_node(^"Explorador/Controle") as Node).set_physics_process(false)
	var c := _mundo.get_node(NodePath("Criaturas/" + CRIATURA)) as Criatura
	_momento(c.especie.periodos_favoritos[0], c.especie.climas_favoritos[0])
	await _fisica(60)
	_mundo.agendador.set_process(false)
	for cr: Criatura in _mundo.lista_criaturas():
		cr.percepcao.medidor.zerar()
	c.parar()
	c.set_physics_process(false)
	c.global_position = c.origem
	print("estado=", c.estado_atual, " periodo=", Jogo.estado.periodo, " clima=", Jogo.estado.climas[c.regiao_clima])
	var aura := c.get_node_or_null(^"AuraAuge") as AuraAuge
	if aura:
		print("aura tamanho=%.2f raio_coluna=%.2f raio_anel=%.2f altura_criatura=%.2f" % [aura.tamanho,
				aura.raio_coluna(), aura.raio_anel(), aura.altura_criatura])

	# 1) Perto (~9 m): a coluna envolve a criatura, anel e faíscas; a dica do HUD aparece.
	await _olhar_de(c, 9.0, 0.02)
	await _fisica(90)
	print("1) dica_auge=", HudExploracao.dica_auge_dada(), " textos=", _mundo.hud_exploracao.textos_visiveis())
	await _foto("auge-perto.png")

	# 2) Longe (~75 m): o modelo some, fica o feixe alto e fino.
	await _olhar_de(c, 75.0, -0.02, 0.0)
	await _fisica(30)
	await _foto("auge-longe.png")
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


## Põe o Explorador a `distancia` m da criatura, na primeira de 24 direções com a vista livre até ela (raio de física
## de 5 m atrás dele, na altura da câmera, até 2 m acima da criatura), com a câmera mirando nela `desvio` rad ao lado (o Explorador não a
## cobre).
func _olhar_de(c: Criatura, distancia: float, pitch: float, desvio := 0.15) -> void:
	var espaco := _mundo.get_world_3d().direct_space_state
	var alvo := c.global_position + Vector3.UP * 2.0
	var de := Vector2.ZERO
	for i in 24:
		var ang := TAU * float(i) / 24.0
		var tenta := Vector2(c.origem.x, c.origem.z) + Vector2(cos(ang), sin(ang)) * distancia
		var atras := Vector2(c.origem.x, c.origem.z) + Vector2(cos(ang), sin(ang)) * (distancia + 5.0)
		var olho := Vector3(atras.x, _mundo.altura_chao(atras.x, atras.y) + 3.0, atras.y)
		var q := PhysicsRayQueryParameters3D.create(olho, alvo)
		q.exclude = [c.get_rid()] if c is CollisionObject3D else []
		if espaco.intersect_ray(q).is_empty():
			de = tenta
			print("direção livre %d a %.0f m" % [i, distancia])
			break
		if i == 23:
			de = Vector2(c.origem.x, c.origem.z) + Vector2(0, 1) * distancia
	var p := Vector3(de.x, _mundo.altura_chao(de.x, de.y) + 0.05, de.y)
	var d := c.global_position - p
	var yaw := atan2(-d.x, -d.z) + desvio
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
