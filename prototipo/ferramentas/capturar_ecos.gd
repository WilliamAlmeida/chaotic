extends Node
## Evidência dos ecos e da travessia no mundo de Teralume (travessia-e-bloqueios.md, hud-exploracao.md): o
## Espinheiro da Grota fechado com o ícone branco (nenhum eco equipado serve), o mesmo com o ícone verde (o eco do
## Fumarel equipado), o espinheiro ardendo logo depois do eco de incendiar pela mira, o caminho aberto para dentro da
## Grota e o explorador no Mirante depois do saltar_alto. Grava ecos-*.webp.
## Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_ecos.tscn -- --saida=C:/caminho/production/qa/evidence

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
	_mundo.ecos.usar_entrada = false
	_momento(&"dia", &"limpo")
	await _fisica(60)
	var t := _mundo.travessia as TravessiaTeralume
	var esp := t.bloqueio(TravessiaTeralume.ID_ESPINHEIRO)
	var de := TravessiaTeralume.ponto_boca(TravessiaTeralume.ANG_ENTRADA, TravessiaTeralume.GROTA_RAIO + 7.0)

	# 1) Ecos que não servem (Rasante: soprar/planar; Abalo de Placas fica de fora): ícone branco.
	_equipar([&"rasante", &"concha_ecoante"] as Array[StringName])
	await _olhar_de(de, esp.centro())
	print("1) alvo=", _mundo.ecos.alvo, " cor=", _mundo.hud_exploracao.cor_icone_bloqueio())
	await _foto("ecos-01-fechado-icone-branco.png")

	# 2) O eco do Fumarel (Garra Cinzenta: incendiar) equipado e ativo: ícone verde.
	_equipar([&"garra_cinzenta", &"bote_na_fumaca", &"rasante"] as Array[StringName])
	await _fisica(10)
	print("2) ativo=", _mundo.ecos.poder_ativo().nome, " cor=", _mundo.hud_exploracao.cor_icone_bloqueio())
	await _foto("ecos-02-icone-verde.png")

	# 3) Usa o eco pela mira: o espinheiro arde.
	var r := _mundo.ecos.usar()
	# O projétil fantasma no ar, saindo do aparelho (direção "1 + 3" do playtest de 2026-12-13).
	await _fisica(5)
	await _foto("ecos-03a-disparo.png")
	await _fisica(15)
	print("3) resultado=", r, " aberto=", esp.aberto)
	await _foto("ecos-03-espinheiro-ardendo.png")

	# 4) O caminho aberto para dentro da Grota (a malha liga os dois lados).
	await _fisica(120)
	var perto := TravessiaTeralume.ponto_boca(TravessiaTeralume.ANG_ENTRADA, TravessiaTeralume.GROTA_RAIO + 4.5)
	await _olhar_de(perto, Vector3(TravessiaTeralume.GROTA.x, _mundo.altura_chao(TravessiaTeralume.GROTA.x,
			TravessiaTeralume.GROTA.y) + 1.0, TravessiaTeralume.GROTA.y))
	print("4) abertos=", Jogo.estado.bloqueios_abertos)
	await _foto("ecos-04-caminho-aberto.png")

	# 5) Dentro, o Bote na Fumaça (saltar_alto) leva ao Mirante.
	_mundo.ecos.trocar_para(1)
	_mundo.ecos.recarga = 0.0
	var pe := t.pe_da_borda()
	var meio := t.centro_mesa()
	await _olhar_de(pe + (pe - meio).normalized() * 1.0, Vector3(meio.x, t.topo_mesa(), meio.y))
	var r2 := _mundo.ecos.usar_no_ponto(Vector3(meio.x, t.topo_mesa(), meio.y), t.bloqueio(TravessiaTeralume.ID_MIRANTE))
	_mundo.explorador.direcao = Vector2(0, -1)
	await _fisica(70)
	_mundo.explorador.direcao = Vector2.ZERO
	await _fisica(30)
	_mundo.camera.yaw += PI * 0.75
	_mundo.camera.pitch = -0.2
	await _fisica(20)
	print("5) resultado=", r2, " y=", _mundo.explorador.global_position.y, " topo=", t.topo_mesa())
	await _foto("ecos-05-mirante.png")
	get_tree().quit()


func _equipar(ids: Array[StringName]) -> void:
	for id: StringName in ids:
		if not Jogo.estado.colecao.poderes_registrados.has(id):
			Jogo.estado.colecao.poderes_registrados.append(id)
	Jogo.definir_ecos(ids)
	_mundo.ecos.ativo = 0


## Período e clima do relógio (sem esperar o ciclo) e a luz sem a transição.
func _momento(periodo: StringName, clima: StringName) -> void:
	Jogo.estado.periodo = periodo
	Jogo.estado.tempo_no_periodo = 0.0
	for r: StringName in MapaTeralume.IDS:
		Jogo.estado.climas[r] = clima
	for cr: Criatura in _mundo.lista_criaturas():
		cr.recalcular_estado()
	_mundo.clima.ajustar_agora()


## Põe o Explorador em `de` (x, z) virado para `alvo` e a câmera mirando nele.
func _olhar_de(de: Vector2, alvo: Vector3) -> void:
	var p := Vector3(de.x, _mundo.altura_chao(de.x, de.y) + 0.05, de.y)
	var d := alvo - p
	var yaw := atan2(-d.x, -d.z)
	_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), p))
	_mundo.explorador.yaw_camera = yaw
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
