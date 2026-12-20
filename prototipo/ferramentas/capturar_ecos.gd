extends Node
## Evidência das chaves e da travessia no mundo de Teralume (travessia-e-bloqueios.md, revisão de 2026-12-20): o
## Espinheiro da Grota fechado com o verbo branco (só Soprar aprendida), o anúncio "Nova chave: Queimar" com o verbo
## verde e a chave ativa no canto (direção B), o espinheiro ardendo logo depois de Queimar pela mira, o caminho aberto
## para dentro da Grota, a pilastra do Mirante tombada em rampa e o explorador no topo. Grava chaves-*.webp.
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

	# 1) Só Soprar aprendida: o verbo "Queimar" sobre o espinheiro fica branco.
	Jogo.definir_chaves([&"tempestade"] as Array[StringName])
	_mundo.ecos.ativo = 0
	await _olhar_de(de, esp.centro())
	_mundo.hud_exploracao._detalhe_ecos_t = 4.0
	await _fisica(30)
	print("1) alvo=", _mundo.ecos.alvo, " cor=", _mundo.hud_exploracao.cor_icone_bloqueio())
	await _foto("chaves-01-fechado-verbo-branco.png")

	# 2) Scan do Fumarel concluído: "Nova chave: Queimar", ela vira a ativa e o verbo fica verde.
	var s := ScanDados.new()
	s.especie_id = &"fumarel"
	Jogo.registrar_scan(s)
	await _fisica(40)
	print("2) chaves=", Jogo.estado.colecao.chaves, " ativa=", _mundo.ecos.elemento_ativo(),
			" cor=", _mundo.hud_exploracao.cor_icone_bloqueio())
	await _foto("chaves-02-nova-chave-verbo-verde.png")

	# 3) Usa o eco pela mira: o espinheiro arde.
	var r := _mundo.ecos.usar()
	# O projétil fantasma no ar, saindo do aparelho (direção "1 + 3" do playtest de 2026-12-13).
	await _fisica(5)
	await _foto("chaves-03a-disparo.png")
	await _fisica(15)
	print("3) resultado=", r, " aberto=", esp.aberto)
	await _foto("chaves-03-espinheiro-ardendo.png")

	# 4) O caminho aberto para dentro da Grota (a malha liga os dois lados).
	await _fisica(120)
	var perto := TravessiaTeralume.ponto_boca(TravessiaTeralume.ANG_ENTRADA, TravessiaTeralume.GROTA_RAIO + 4.5)
	await _olhar_de(perto, Vector3(TravessiaTeralume.GROTA.x, _mundo.altura_chao(TravessiaTeralume.GROTA.x,
			TravessiaTeralume.GROTA.y) + 1.0, TravessiaTeralume.GROTA.y))
	print("4) abertos=", Jogo.estado.bloqueios_abertos)
	await _foto("chaves-04-caminho-aberto.png")

	# 5) Dentro, a pilastra do Mirante em pé (verbo Quebrar) e, com Quebrar, tombada em rampa até o topo.
	var s2 := ScanDados.new()
	s2.especie_id = &"craguil"
	Jogo.registrar_scan(s2)
	_mundo.ecos.recarga = 0.0
	var pe := t.pe_da_borda()
	var meio := t.centro_mesa()
	var fora := (TravessiaTeralume.GROTA - meio).normalized()
	var base := pe + fora * TravessiaTeralume.PILASTRA_RECUO
	var pilastra := t.bloqueio(TravessiaTeralume.ID_MIRANTE)
	await _olhar_de(base + fora * 4.5 + Vector2(fora.y, -fora.x) * 2.5, pilastra.centro())
	_mundo.camera.pitch = 0.1
	await _fisica(20)
	await _foto("chaves-05-pilastra-em-pe.png")
	var r2 := _mundo.ecos.usar_no_ponto(pilastra.centro(), pilastra)
	await _fisica(110)
	# De lado, para ver a rampa inteira do chão até a borda do mirante.
	var meio_rampa := (base + pe) * 0.5
	await _olhar_de(meio_rampa + Vector2(fora.y, -fora.x) * 6.5, Vector3(meio_rampa.x, t.topo_mesa() * 0.5, meio_rampa.y))
	_mundo.camera.pitch = -0.05
	await _fisica(20)
	await _foto("chaves-06-pilastra-rampa.png")
	await _olhar_de(base + fora * 1.2, Vector3(meio.x, t.topo_mesa(), meio.y))
	_mundo.explorador.direcao = Vector2(0, -1)
	await _fisica(210)
	_mundo.explorador.direcao = Vector2.ZERO
	await _fisica(30)
	_mundo.camera.yaw += PI * 0.75
	_mundo.camera.pitch = -0.2
	await _fisica(20)
	print("5) resultado=", r2, " y=", _mundo.explorador.global_position.y, " topo=", t.topo_mesa())
	await _foto("chaves-07-mirante.png")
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
