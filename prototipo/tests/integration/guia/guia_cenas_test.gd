extends GdUnitTestSuite
## Guia de objetivos nas cenas reais: avança na Região conforme o jogador faz (encontrar → marcar → provocar →
## acompanhar → voltar ao Nó) e no Salão (saída → Pasta → desafiar). Playtest do Marco A, 2026-11-21.

const CENA_REGIAO := "res://cenas/regiao_cinza.tscn"
const CENA_SALAO := "res://cenas/salao.tscn"
const PASSO := 1.0 / 60.0

var _cena: Node
var _contexto_antes: Entrada.Contexto
var _dispositivo_antes: StringName
var _pasta_vista_antes: int


func before_test() -> void:
	_contexto_antes = Entrada.contexto
	_dispositivo_antes = Entrada.dispositivo
	_pasta_vista_antes = GuiaObjetivos.pasta_vista_cartas
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Entrada.dispositivo = Entrada.TECLADO_MOUSE
	GuiaObjetivos.pasta_vista_cartas = 0
	Jogo.novo_jogo(42)


func after_test() -> void:
	if is_instance_valid(_cena):
		_cena.free()
	GuiaObjetivos.pasta_vista_cartas = _pasta_vista_antes
	Entrada.dispositivo = _dispositivo_antes
	Entrada.definir_contexto(_contexto_antes)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _carta() -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = &"fumarel"
	s.estado = &"normal"
	s.agilidade = 60
	s.forca = 60
	s.mente = 60
	s.animo = 60
	s.energia = 250
	return s


func test_guia_avanca_na_regiao_de_encontrar_ate_voltar_ao_no() -> void:
	var regiao := (load(CENA_REGIAO) as PackedScene).instantiate() as Regiao
	_cena = regiao
	add_child(regiao)
	regiao.agendador.set_process(false)
	regiao.scan.usar_entrada = false
	regiao.provocacao.usar_entrada = false
	var guia := regiao.guia
	await get_tree().process_frame
	guia.atualizar()
	assert_str(guia.texto_objetivo()).is_equal("Encontre uma criatura")

	# A criatura aparece perto e na tela.
	var c := regiao.get_node(^"Criaturas/Craguil") as Criatura
	c.parar()
	c.set_physics_process(false)
	regiao.camera.pitch = -0.08
	regiao.camera.rotation = Vector3(regiao.camera.pitch, regiao.camera.yaw, 0.0)
	await get_tree().process_frame
	var r := regiao.camera.raio_visor()
	var p: Vector3 = (r["origem"] as Vector3) + (r["direcao"] as Vector3) * 11.0
	c.global_position = p - Vector3.UP * (Dados.ajustes(&"scan") as AjustesScan).altura_mira
	guia.atualizar()
	assert_str(guia.texto_objetivo()).is_equal("Mire com botão direito e segure botão esquerdo para MARCAR")

	for i in 90:
		regiao.scan.passo(PASSO, true, true)
	guia.atualizar()
	assert_str(guia.texto_objetivo()).is_equal("Jogue a pedra com F para provocar")

	assert_bool(regiao.provocacao.arremessar_para(c.global_position)).is_true()
	guia.atualizar()
	assert_str(guia.texto_objetivo()).is_equal("Mantenha na tela: habilidades 0/2")

	c.poder_anunciado.emit(c.especie.poderes_assinatura[0], c)
	guia.atualizar()
	assert_str(guia.texto_objetivo()).is_equal("Mantenha na tela: habilidades 1/2")

	c.poder_anunciado.emit(c.especie.poderes_assinatura[1], c)
	regiao.scan.concluir_pendente()
	guia.atualizar()
	assert_str(guia.texto_objetivo()).is_equal("Volte ao Portal azul")


func test_guia_no_controle_mostra_os_botoes_do_controle() -> void:
	var regiao := (load(CENA_REGIAO) as PackedScene).instantiate() as Regiao
	_cena = regiao
	add_child(regiao)
	Entrada.dispositivo = Entrada.CONTROLE
	regiao.guia.atualizar()
	assert_str(regiao.guia.texto_dica()).contains("L3")


func test_guia_no_salao_vai_da_saida_a_pasta_e_ao_desafio() -> void:
	var salao := (load(CENA_SALAO) as PackedScene).instantiate() as Salao
	_cena = salao
	add_child(salao)
	var guia := salao.get_node(^"HUD/GuiaObjetivos") as GuiaObjetivos
	assert_object(guia).is_not_null()
	guia.atualizar()
	assert_str(guia.texto_objetivo()).is_equal("Vá até o Portal")
	Jogo.registrar_scan(_carta())
	guia.atualizar()
	assert_str(guia.texto_objetivo()).is_equal("Abra o Acervo")
	# A Pasta foi aberta com essa carta.
	GuiaObjetivos.pasta_vista_cartas = 1
	guia.atualizar()
	assert_str(guia.texto_objetivo()).is_equal("Desafie o %s" % salao.oponente().nome)


func test_guia_no_salao_segue_a_escada_ate_o_jogo_livre() -> void:
	# Plano de finalização v1 (F1): depois do Novato, o guia aponta o próximo rival; com os seis vencidos, jogo livre.
	var salao := (load(CENA_SALAO) as PackedScene).instantiate() as Salao
	_cena = salao
	add_child(salao)
	var guia := salao.get_node(^"HUD/GuiaObjetivos") as GuiaObjetivos
	Jogo.registrar_scan(_carta())
	GuiaObjetivos.pasta_vista_cartas = 1
	var ordem := Dados.npcs_em_ordem()
	Jogo.registrar_vitoria(ordem[0])
	guia.atualizar()
	# H1: a Duelista ainda não foi encontrada: o guia manda procurá-la na região dela; depois da conversa, desafiar.
	assert_str(guia.texto_objetivo()).is_equal("Procure a %s na Colmeia de Rocha" % ordem[1].nome)
	assert_object(salao.ponto_objetivo()).is_same(salao.estacao(Salao.ESTACAO_SAIDA))
	Jogo.conhecer_rival(ordem[1])
	guia.atualizar()
	assert_str(guia.texto_objetivo()).is_equal("Desafie a %s" % ordem[1].nome)
	for i in range(1, ordem.size() - 1):
		Jogo.registrar_vitoria(ordem[i])
	Jogo.conhecer_rival(ordem[ordem.size() - 1])
	guia.atualizar()
	assert_str(guia.texto_objetivo()).is_equal("Desafie %s %s" % [ordem[ordem.size() - 1].artigo,
		ordem[ordem.size() - 1].nome])
	Jogo.registrar_vitoria(ordem[ordem.size() - 1])
	guia.atualizar()
	assert_str(String(guia.objetivo)).is_equal(String(RegrasGuia.LIVRE))
	assert_str(guia.texto_objetivo()).is_equal("Jogo livre: espécies 1/%d" % Dados.monstros.size())
	assert_object(salao.ponto_objetivo()).is_same(salao.estacao(Salao.ESTACAO_SAIDA))
