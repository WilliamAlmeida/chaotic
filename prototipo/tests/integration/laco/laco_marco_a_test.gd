extends GdUnitTestSuite
## Laço do Marco A pela API pública (story luta-com-carta/003, AC 1): jogo novo sem carta -> Região -> scan com os
## anúncios de poder injetados -> Jogo.registrar_scan -> Nó de saída -> Salão com o painel de carta nova -> Pasta e
## Pré-luta montam a ConfigPartida com essa carta -> Fluxo.iniciar_luta -> Batalha termina -> Resultado -> Voltar ao
## Salão com a coleção intacta.

const PASSO := 1.0 / 60.0

var _raiz: Node
var _cena_atual: Node
var _interface: CanvasLayer
var _intros: Array = []


func before_test() -> void:
	Jogo.novo_jogo(42)
	_raiz = Node.new()
	_cena_atual = Node.new()
	_interface = CanvasLayer.new()
	var pausa := CanvasLayer.new()
	pausa.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	var transicao := CanvasLayer.new()
	transicao.process_mode = Node.PROCESS_MODE_ALWAYS
	for n: Node in [_cena_atual, _interface, pausa, transicao]:
		_raiz.add_child(n)
	add_child(_raiz)
	Fluxo.registrar_moldura(_cena_atual, _interface, pausa, transicao)
	Fluxo.fades_zero = true
	# Intros curtas só neste teste (o recurso é compartilhado: restaurado no after_test).
	var aj := Dados.ajustes(&"combate") as AjustesCombate
	_intros = [aj.intro_local, aj.intro_iniciativa, aj.intro_equipamentos, aj.intervalo_rounds]
	aj.intro_local = 0.05
	aj.intro_iniciativa = 0.05
	aj.intro_equipamentos = 0.05
	aj.intervalo_rounds = 0.05


func after_test() -> void:
	var aj := Dados.ajustes(&"combate") as AjustesCombate
	aj.intro_local = _intros[0]
	aj.intro_iniciativa = _intros[1]
	aj.intro_equipamentos = _intros[2]
	aj.intervalo_rounds = _intros[3]
	Fluxo.limpar_moldura()
	Fluxo.fades_zero = false
	_raiz.free()
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func _esperar_ocioso() -> void:
	for i in 600:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			break
	await get_tree().process_frame


## Põe o ponto mirado da criatura no raio do visor, a `dist` m da câmera.
func _posicionar(regiao: Regiao, c: Criatura, dist: float) -> void:
	var r := regiao.camera.raio_visor()
	var p: Vector3 = (r["origem"] as Vector3) + (r["direcao"] as Vector3) * dist
	c.global_position = p - Vector3.UP * (Dados.ajustes(&"scan") as AjustesScan).altura_mira


func test_laco_completo_com_a_carta_escaneada(timeout := 180000) -> void:
	# Jogo novo: sem carta de monstro, o Desafiar fica bloqueado (fluxo AC 18).
	assert_array(Jogo.estado.colecao.scans).is_empty()
	assert_bool(EstadoTelaPasta.pode_desafiar(Jogo.estado.colecao)).is_false()

	# Região: marcar mirando e acompanhar os poderes-assinatura (anúncios injetados).
	Fluxo.ir_para_regiao(&"regiao_cinza", Jogo.estado.ultimo_no)
	await _esperar_ocioso()
	var regiao := Fluxo.cena() as Regiao
	assert_object(regiao).is_not_null()
	assert_int(Entrada.contexto).is_equal(Entrada.Contexto.EXPLORACAO)
	regiao.agendador.set_process(false)
	var c: Criatura = regiao.agendador.criaturas_ativas()[0]
	c.parar()
	c.set_physics_process(false)
	var scan := regiao.scan
	scan.usar_entrada = false
	regiao.camera.pitch = -0.08
	regiao.camera.rotation = Vector3(regiao.camera.pitch, regiao.camera.yaw, 0.0)
	_posicionar(regiao, c, 16.0)
	for i in 90:
		scan.passo(PASSO, true, true)
	assert_object(scan.marcada).is_same(c)
	for p in c.especie.poderes_assinatura:
		c.poder_anunciado.emit(p, c)
	scan.concluir_pendente()
	assert_int(Jogo.estado.colecao.scans.size()).is_equal(1)
	var carta: ScanDados = Jogo.estado.colecao.scans[0]
	assert_str(String(carta.especie_id)).is_equal(String(c.especie.id))
	var copia: ScanDados = carta.duplicate_deep()

	# Nó de saída: perto dele aparece o aviso; interagir volta ao Salão.
	regiao.explorador.teleportar(regiao.saida.global_transform)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_bool(regiao.perto_saida).is_true()
	assert_str(regiao.texto_aviso()).contains("Voltar ao Salão")
	regiao.voltar_ao_salao()
	await _esperar_ocioso()
	var salao := Fluxo.cena() as Salao
	assert_object(salao).is_not_null()

	# Painel de carta nova com a carta escaneada.
	var painel := salao.camada_aberta() as PainelCartaNova
	assert_object(painel).is_not_null()
	assert_bool(Pasta.mesma_carta(painel.carta_atual(), carta)).is_true()
	painel.avancar()

	# Pasta (montagem sugerida) e Pré-luta: Lutar com a carta escaneada.
	var tela := salao.interagir(Salao.ESTACAO_PASTA) as TelaPasta
	assert_object(tela).is_not_null()
	tela.fechar()
	assert_bool(Pasta.validar(Jogo.montagem_atual(), Jogo.estado.colecao, Dados.para_pasta()).ok()).is_true()
	var pre := salao.desafiar()
	assert_object(pre).is_not_null()
	assert_bool(pre.lutar_habilitado()).is_true()
	var npc := salao.oponente()
	var resultados: Array[ResultadoLuta] = []
	var ao_terminar := func(r: ResultadoLuta) -> void: resultados.append(r)
	Fluxo.luta_terminou.connect(ao_terminar)
	pre.lutar()
	await _esperar_ocioso()
	var batalha := Fluxo.cena() as Batalha
	assert_object(batalha).is_not_null()
	assert_bool(Pasta.mesma_carta(batalha.config.jogador.scan, carta)).is_true()
	assert_object(batalha.config.npc).is_same(npc)

	# A luta termina (KO do Novato a cada round) e o Resultado abre.
	for i in 4000:
		if not resultados.is_empty():
			break
		if is_instance_valid(batalha) and batalha.em_andamento and batalha.inimigo.vivo():
			batalha.inimigo.receber_dano(1.0e6)
		await get_tree().physics_frame
	Fluxo.luta_terminou.disconnect(ao_terminar)
	assert_int(resultados.size()).is_equal(1)
	assert_bool(resultados[0].vitoria_jogador).is_true()
	assert_bool(Jogo.estado.npcs_vencidos.has(StringName(npc.id))).is_true()
	await get_tree().process_frame
	var resultado := _interface.get_child(_interface.get_child_count() - 1) as TelaResultado
	assert_object(resultado).is_not_null()

	# Voltar ao Salão: coleção intacta (a mesma carta, sem cópia nova).
	resultado.voltar_pedido.emit()
	await _esperar_ocioso()
	assert_str(String(Fluxo.tipo_atual)).is_equal(String(Fluxo.SALAO))
	assert_int(Jogo.estado.colecao.scans.size()).is_equal(1)
	assert_bool(Pasta.mesma_carta(Jogo.estado.colecao.scans[0], copia)).is_true()
	assert_object((Fluxo.cena() as Salao).camada_aberta()).is_null()
