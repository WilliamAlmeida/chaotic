extends GdUnitTestSuite
## Do começo ao fim (plano de finalização v1, F1): jogo novo -> carta -> Acervo -> vencer os seis rivais da escada em
## ordem pelo Salão (rival na Arena, Pré-luta, luta de verdade com o rival nocauteado a cada round, Resultado,
## Voltar ao Salão) -> a tela "Campeão da Rede" aparece uma vez, com as estatísticas certas -> o save e o load
## preservam o final visto e o progresso. Usa um caminho de teste em user:// (nunca o save real).

const CAMINHO := "user://teste_campanha_completa.json"

var _raiz: Node
var _interface: CanvasLayer
var _intros: Array = []
var _pasta_vista_antes := 0


func before_test() -> void:
	Jogo.novo_jogo(42)
	_pasta_vista_antes = GuiaObjetivos.pasta_vista_cartas
	GuiaObjetivos.pasta_vista_cartas = 0
	Jogo.ativar_salvamento(CAMINHO).apagar()
	_raiz = Node.new()
	var cena_atual := Node.new()
	_interface = CanvasLayer.new()
	var pausa := CanvasLayer.new()
	pausa.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	var transicao := CanvasLayer.new()
	transicao.process_mode = Node.PROCESS_MODE_ALWAYS
	for n: Node in [cena_atual, _interface, pausa, transicao]:
		_raiz.add_child(n)
	add_child(_raiz)
	Fluxo.registrar_moldura(cena_atual, _interface, pausa, transicao)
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
	if Jogo.salvamento != null:
		Jogo.salvamento.apagar()
	Jogo.salvamento = null
	GuiaObjetivos.pasta_vista_cartas = _pasta_vista_antes
	Jogo.novo_jogo(0)


func _esperar_ocioso() -> void:
	for i in 900:
		await get_tree().process_frame
		if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
			break
	await get_tree().process_frame


## Fecha o que abriu sozinho ao chegar (guia de controles, carta nova), menos a tela final.
func _limpar_camadas(salao: Salao) -> void:
	for i in 5:
		var c := salao.camada_aberta()
		if c == null or c is TelaFinal:
			return
		salao.fechar_camada()


## Do Salão: fala com o rival na Arena, luta contra `npc` e volta ao Salão vencedor.
func _vencer(salao: Salao, npc: NpcDados) -> ResultadoLuta:
	var base := salao.bases_rivais.base(npc)
	assert_int(base.estado).override_failure_message(npc.id).is_equal(MiniaturaRival.Estado.DISPONIVEL)
	salao.bases_rivais.interagir(base)
	var pre := salao.camada_aberta() as PreLuta
	assert_object(pre).override_failure_message("sem Pré-luta contra " + npc.id).is_not_null()
	assert_object(pre.estado.npc).is_same(npc)
	assert_bool(pre.lutar_habilitado()).is_true()
	var resultados: Array[ResultadoLuta] = []
	var ao_terminar := func(r: ResultadoLuta) -> void: resultados.append(r)
	Fluxo.luta_terminou.connect(ao_terminar)
	pre.lutar()
	await _esperar_ocioso()
	var batalha := Fluxo.cena() as Batalha
	assert_object(batalha).override_failure_message("luta não abriu: " + npc.id).is_not_null()
	assert_object(batalha.config.npc).is_same(npc)
	for i in 6000:
		if not resultados.is_empty():
			break
		if is_instance_valid(batalha) and batalha.em_andamento and batalha.inimigo.vivo():
			batalha.inimigo.receber_dano(1.0e6)
		await get_tree().physics_frame
	Fluxo.luta_terminou.disconnect(ao_terminar)
	assert_int(resultados.size()).override_failure_message("luta sem fim: " + npc.id).is_equal(1)
	await get_tree().process_frame
	var tela := _interface.get_child(_interface.get_child_count() - 1) as TelaResultado
	assert_object(tela).is_not_null()
	tela.voltar_pedido.emit()
	await _esperar_ocioso()
	# Volta na frente do rival, na Arena, e não no átrio.
	var volta := Fluxo.cena() as Salao
	var frente := volta.bases_rivais.base(npc).ponto_frente()
	assert_float(Vector2(volta.explorador.global_position.x - frente.x, volta.explorador.global_position.z - frente.z)
			.length()).override_failure_message("não voltou para " + npc.id).is_less(0.5)
	return resultados[0]


## O Vigia manda voltar ao Bosque; lá, a criatura que esqueceu é lida de novo. Devolve o Salão da volta.
func _curar_recaida(salao: Salao, vigia: NpcDados) -> Salao:
	salao.bases_rivais.interagir(salao.bases_rivais.base(vigia))
	assert_object(salao.camada_aberta() as PreLuta).is_null()
	(salao.camada_aberta() as ConversaRival).encerrar(false)
	Fluxo.ir_para_regiao(&"teralume", &"central")
	await _esperar_ocioso()
	var mundo := Fluxo.cena() as MundoTeralume
	mundo.scan.ultima_escaneada = mundo.recaida.criatura
	mundo.scan.carta_concluida.emit(ConfigLutador.scan_da_especie(mundo.recaida.criatura.especie))
	assert_bool(RegrasRecaida.pendente_estado(Jogo.estado)).is_false()
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	var volta := Fluxo.cena() as Salao
	_limpar_camadas(volta)
	return volta


func test_jogo_novo_ate_o_final_e_save(timeout := 600000) -> void:
	# Jogo novo com uma carta escaneada; o Acervo monta o deck sugerido.
	var carta := ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	carta.data_scan = 10
	Jogo.registrar_scan(carta)
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	var salao := Fluxo.cena() as Salao
	_limpar_camadas(salao)
	var acervo := salao.interagir(Salao.ESTACAO_PASTA) as TelaPasta
	assert_object(acervo).is_not_null()
	await get_tree().process_frame
	acervo.fechar()
	_limpar_camadas(salao)
	assert_bool(Pasta.validar(Jogo.montagem_atual(), Jogo.estado.colecao, Dados.para_pasta()).ok()).is_true()

	# Os seis rivais, em ordem. O final não aparece antes do último.
	var ordem := Dados.npcs_em_ordem()
	assert_int(ordem.size()).is_equal(6)
	for i in ordem.size():
		# H1: antes de desafiar, o jogador encontra o rival na região dele e conversa (aqui, direto no estado).
		EscadaNpcs.marcar_conhecido(Jogo.estado.npcs_conhecidos, ordem[i])
		salao.bases_rivais.mostrar(ordem, Jogo.estado.npcs_vencidos)
		if StringName(ordem[i].id) == RegrasRecaida.ANTES_DE:
			salao = await _curar_recaida(salao, ordem[i])
		var r: ResultadoLuta = await _vencer(salao, ordem[i])
		assert_bool(r.vitoria_jogador).is_true()
		assert_bool(r.primeira_vitoria).is_true()
		salao = Fluxo.cena() as Salao
		assert_object(salao).is_not_null()
		var final_aberto := salao.camada_aberta() is TelaFinal
		assert_bool(final_aberto).override_failure_message("final depois de %s" % ordem[i].id) \
				.is_equal(i == ordem.size() - 1)
		_limpar_camadas(salao)

	# A tela final, com as estatísticas do jogo.
	var tela := salao.camada_aberta() as TelaFinal
	var linhas := tela.texto_estatisticas()
	assert_str(linhas[0]).contains("6 de 6")
	assert_str(linhas[1]).contains("1 de %d" % Dados.monstros.size())
	assert_str(linhas[2]).contains(str(RegrasFinal.contar_cartas(Jogo.estado.colecao)))
	assert_float(Jogo.estado.tempo_jogo).is_greater(0.0)
	assert_bool(Jogo.estado.final_visto).is_false()
	tela.fechar()
	await get_tree().process_frame
	assert_bool(Jogo.estado.final_visto).is_true()
	assert_object(salao.camada_aberta()).is_null()
	# Todos os Cenários dos rivais entraram no Acervo.
	for npc in ordem:
		if npc.local != null:
			assert_bool(Jogo.estado.colecao.locais.has(StringName(npc.local.id))).is_true()

	# O fechamento do final gravou: o load devolve o final visto, os seis rivais e o tempo.
	var tempo_salvo := float(Salvamento.new(CAMINHO).carregar().tempo_jogo)
	Jogo.novo_jogo(1)
	assert_bool(Jogo.carregar_jogo()).is_true()
	assert_bool(Jogo.estado.final_visto).is_true()
	assert_int(EscadaNpcs.quantos_vencidos(ordem, Jogo.estado.npcs_vencidos)).is_equal(6)
	assert_float(Jogo.estado.tempo_jogo).is_equal(tempo_salvo)

	# De volta ao Salão depois do load: o final não aparece de novo; o guia está no jogo livre.
	Fluxo.ir_para_salao()
	await _esperar_ocioso()
	salao = Fluxo.cena() as Salao
	assert_bool(salao.camada_aberta() is TelaFinal).is_false()
	_limpar_camadas(salao)
	salao.guia.atualizar()
	assert_str(String(salao.guia.objetivo)).is_equal(String(RegrasGuia.LIVRE))
