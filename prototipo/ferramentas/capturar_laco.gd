extends Node
## Evidência da story luta-com-carta/003 (laço do Marco A), lançada pelo jogo (main.tscn): Salão inicial, Região com
## a barra do scan, carta concluída, Nó de saída, painel de carta nova, Pasta, Pré-luta, Luta com a carta escaneada,
## Resultado e a volta ao Salão. Mede Região -> Salão e a entrada na Rede (com fades). Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_laco.tscn -- --pasta=C:/caminho/production/qa/evidence

const PASSO := 1.0 / 60.0
var _pasta := ""


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_pasta = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	Jogo.novo_jogo(11)
	add_child((load("res://main.tscn") as PackedScene).instantiate())
	await Fluxo.cena_trocada
	await _quadros(30)
	await _foto("laco-marco-a-01-salao-inicio.png")
	(Fluxo.cena() as Salao).sair()
	await Fluxo.cena_trocada
	await _quadros(40)
	var regiao := Fluxo.cena() as Regiao
	regiao.agendador.set_process(false)
	var c: Criatura = regiao.agendador.criaturas_ativas()[0]
	c.parar()
	c.set_physics_process(false)
	regiao.scan.usar_entrada = false
	regiao.camera.pitch = -0.08
	await _quadros(5)
	var r := regiao.camera.raio_visor()
	c.global_position = (r["origem"] as Vector3) + (r["direcao"] as Vector3) * 14.0 - Vector3.UP * 0.8
	for i in 40:
		regiao.scan.passo(PASSO, true, true)
		await get_tree().physics_frame
	await _foto("laco-marco-a-02-regiao-barra-scan.png")
	for i in 40:
		regiao.scan.passo(PASSO, true, true)
	c.poder_anunciado.emit(c.especie.poderes_assinatura[0], c)
	await _quadros(10)
	await _foto("laco-marco-a-03-regiao-marcada.png")
	for p in c.especie.poderes_assinatura:
		c.poder_anunciado.emit(p, c)
	await _quadros(20)
	await _foto("laco-marco-a-04-regiao-concluida.png")
	regiao.explorador.teleportar(regiao.saida.global_transform.translated(Vector3(0, 0, 1.5)))
	await _quadros(30)
	await _foto("laco-marco-a-05-regiao-no-saida.png")
	var t0 := Time.get_ticks_msec()
	regiao.voltar_ao_salao()
	await Fluxo.cena_trocada
	print("Tempo Região -> Salão: %d ms" % (Time.get_ticks_msec() - t0))
	await _quadros(40)
	await _foto("laco-marco-a-06-carta-nova.png")
	var salao := Fluxo.cena() as Salao
	salao.fechar_camada()
	var tela := salao.interagir(Salao.ESTACAO_PASTA) as TelaPasta
	await _quadros(40)
	await _foto("laco-marco-a-07-pasta.png")
	tela.fechar()
	await _quadros(5)
	var pre := salao.desafiar()
	await _quadros(40)
	await _foto("laco-marco-a-08-pre-luta.png")
	t0 = Time.get_ticks_msec()
	pre.lutar()
	await Fluxo.cena_trocada
	print("Tempo entrada na Rede: %d ms" % (Time.get_ticks_msec() - t0))
	var b := Fluxo.cena() as Batalha
	var f0 := Engine.get_process_frames()
	var m0 := Time.get_ticks_msec()
	await _quadros(420)
	print("Quadro médio na luta: %.2f ms" % (float(Time.get_ticks_msec() - m0) / (Engine.get_process_frames() - f0)))
	await _foto("laco-marco-a-09-luta-carta-escaneada.png")
	var fim := false
	Fluxo.luta_terminou.connect(func(_r: ResultadoLuta) -> void: fim = true)
	for i in 3000:
		if fim:
			break
		if is_instance_valid(b) and b.em_andamento and b.inimigo.vivo():
			b.inimigo.receber_dano(1.0e6)
		await get_tree().physics_frame
	await _quadros(60)
	await _foto("laco-marco-a-10-resultado.png")
	Fluxo.ir_para_salao()
	await Fluxo.cena_trocada
	await _quadros(30)
	await _foto("laco-marco-a-11-salao-volta.png")
	print("Coleção: %d carta(s) de monstro" % Jogo.estado.colecao.scans.size())
	get_tree().quit()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_webp(Captura.webp(_pasta.path_join(nome)), true, Captura.QUALIDADE)
	print("Captura: ", nome)
