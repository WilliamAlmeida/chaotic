extends Node
## Ferramenta de evidência do juice do mundo (etapa 3). Abre a Região cinza e salva em production/qa/evidence/:
## - juice-mundo-icone-pop.webp: o "?" no meio do pop (logo depois de a criatura ficar Desconfiada);
## - juice-mundo-icone-alerta.webp: o "!" no meio do pop;
## - juice-mundo-poeira.webp: poeira de passo correndo na grama e o anel de poeira de um pouso na areia;
## - juice-mundo-pedra.webp: uma pedra de verdade batendo no chão (lasquinhas e a poeira de sempre);
## - juice-mundo-folego.webp: Fôlego em 10%, a tela sem cor e com as bordas escuras (a barra continua vermelha).
## O SomMundo só existe nas cenas abertas pelo Fluxo, então os passos e o pouso são chamados direto no JuiceMundo.
## Rodar sem --headless: godot --path prototipo res://ferramentas/capturar_juice_mundo.tscn

var _regiao: Regiao
var _c: Criatura


func _ready() -> void:
	_regiao = (load("res://cenas/regiao_cinza.tscn") as PackedScene).instantiate() as Regiao
	add_child(_regiao)
	get_tree().create_timer(60.0).timeout.connect(func() -> void: get_tree().quit(1))
	await _quadros(60)
	_regiao.agendador.set_process(false)
	_c = _regiao.agendador.criaturas_ativas()[0]
	_c.parar()
	_c.set_physics_process(false)
	_regiao.scan.usar_entrada = false
	_regiao.camera.pitch = -0.12
	await _quadros(4)
	_posicionar(12.0)
	await _quadros(4)
	await _roteiro()
	get_tree().quit()


func _roteiro() -> void:
	var hud := _regiao.hud_exploracao
	var juice := _regiao.juice_mundo
	var exp := _regiao.explorador

	# "?": a criatura fica Desconfiada; foto no meio do pop.
	_c.percepcao.medidor.medidor = 45.0
	_c.percepcao.medidor.estado = RegrasPercepcao.DESCONFIADA
	await _ate(func() -> bool: return hud.escala_icone(_c) > 1.02)
	print("? escala: ", hud.escala_icone(_c))
	await _foto("juice-mundo-icone-pop.png")
	await _quadros(40)

	# "!": Alerta.
	_c.percepcao.medidor.medidor = 90.0
	_c.percepcao.medidor.estado = RegrasPercepcao.ALERTA
	await _ate(func() -> bool: return hud.icone_de(_c) == &"!" and hud.escala_icone(_c) > 1.02)
	print("! escala: ", hud.escala_icone(_c))
	await _foto("juice-mundo-icone-alerta.png")
	_c.percepcao.medidor.medidor = 0.0
	_c.percepcao.medidor.estado = RegrasPercepcao.CALMA
	await _quadros(30)

	# Poeira: três passos correndo na grama à frente e um pouso na areia ao lado.
	var frente := -_regiao.camera.global_transform.basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var lado := frente.cross(Vector3.UP)
	var pe := exp.global_position
	for k in 3:
		juice._ao_passo(pe + frente * (2.0 + k * 1.2), "grama", true)
		await _quadros(4)
	juice._ao_aterrissar(pe + frente * 4.0 + lado * 2.5, 12.0, "areia")
	await _quadros(6)
	await _foto("juice-mundo-poeira.png")
	await _quadros(60)

	# Pedra de verdade: arremessada no chão à frente; foto logo depois do impacto.
	var caiu := {"t": false}
	_regiao.provocacao.pedra_caiu.connect(func(_p: Vector3, _a: Criatura) -> void: caiu["t"] = true)
	print("arremessou: ", _regiao.provocacao.arremessar_para(pe + frente * 6.0))
	await _ate(func() -> bool: return bool(caiu["t"]), 240)
	await _quadros(4)
	await _foto("juice-mundo-pedra.png")
	await _quadros(60)

	# Fôlego em 10%.
	exp.folego.dano_continuo(exp.folego.ajustes.folego_max * 0.9)
	await _ate(func() -> bool: return juice.perigo_folego() > 0.7)
	print("perigo do fôlego: ", juice.perigo_folego())
	await _foto("juice-mundo-folego.png")


func _posicionar(dist: float) -> void:
	var r := _regiao.camera.raio_visor()
	var o: Vector3 = r["origem"]
	var d: Vector3 = r["direcao"]
	_c.global_position = o + d * dist - Vector3.UP * (Dados.ajustes(&"scan") as AjustesScan).altura_mira


func _quadros(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _ate(condicao: Callable, limite := 300) -> void:
	for k in limite:
		if condicao.call():
			return
		await get_tree().process_frame
	push_warning("condição não chegou em %d quadros" % limite)


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var caminho := ProjectSettings.globalize_path("res://").path_join("../production/qa/evidence/" + nome)
	print("foto ", nome, ": ", get_viewport().get_texture().get_image().save_webp(Captura.webp(caminho), true,
			Captura.QUALIDADE))
