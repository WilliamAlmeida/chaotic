extends Node
## Autoload "Fluxo": troca de cena com fade e carregamento em thread, camadas, Pausa, contexto de entrada
## e o laço de simulação (--autoteste / --simular=N). ADR-0004. Só o Fluxo troca o filho de CenaAtual
## e só ele chama Entrada.definir_contexto (ADR-0006).
##
## Argumentos de linha de comando (depois de "--"):
##   --autoteste     uma partida IA x IA, imprime o resultado e fecha
##   --simular=N     N partidas IA x IA com loadouts aleatórios e tabela de vitórias
##   --simular-novato=N   N partidas do Fumarel com o kit da Rede (IA no lado do jogador) contra o Novato

enum Etapa { OCIOSO, SAINDO, TROCANDO, ENTRANDO }

const REGIAO: StringName = &"regiao"
const SALAO: StringName = &"salao"
const LUTA: StringName = &"luta"
## Grupo das telas que sabem para onde vai o foco (método foco_inicial()). Com o controle e sem ninguém com foco
## (uma camada fechou e levou o foco junto), a primeira entrada do controle chama o foco_inicial() da tela visível
## mais recente desse grupo (auditoria de controle de 2026-12-13).
const GRUPO_FOCO: StringName = &"telas_com_foco"

## Emitido quando a cena nova terminou de entrar (etapa já é OCIOSO).
signal cena_trocada(tipo: StringName)
## Emitido quando a luta acaba.
signal luta_terminou(resultado: ResultadoLuta)
## Emitido ao abrir (true) ou fechar (false) a Pausa.
signal pausa_mudou(pausado: bool)
## Emitido depois de cada gravação automática ou pedida (salvar-e-carregar.md): motivo &"salao", &"luta" ou
## &"pausa"; erro OK quando gravou.
signal jogo_salvo(motivo: StringName, erro: Error)

## Etapa da troca de cena; leitura livre.
var etapa: Etapa = Etapa.OCIOSO
## A cena atual é da Sala de Treino (luta de treino ou bestiário): a Pausa mostra "Voltar à configuração".
var em_treino := false
## Tipo da cena atual (&"regiao", &"salao", &"luta" ou &"" antes da primeira).
var tipo_atual: StringName = &""
## Fades de 0 s (simulação e testes).
var fades_zero := false
## Injeção da Pasta: Callable(anterior: ConfigPartida) -> ConfigPartida usado pela Revanche.
## Vazio = padrão do protótipo (novo oponente e, se o Local foi sorteado, novo sorteio).
var preparar_partida: Callable = Callable()
## Atalhos globais (F2 da Sala de Treino) desligados; a tela inicial liga enquanto está aberta.
var atalhos_bloqueados := false
## Encerra o jogo depois de "Salvar e sair" (vazio = get_tree().quit; os testes injetam outro).
var encerrar: Callable = Callable()

var _cena_atual: Node
var _interface: CanvasLayer
var _camada_pausa: CanvasLayer
var _camada_transicao: CanvasLayer
var _fade: ColorRect
var _menu_pausa: MenuPausa

var _pilha_contexto: Array[Entrada.Contexto] = []
var _pausa_aberta := false
var _pausa_pendente := false
var _resultado_ativo := false
var _mouse_antes: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
## Quem tinha o foco quando a Pausa abriu: volta para ele ao retomar.
var _foco_antes: Control
var _ultima_config: ConfigPartida

var _prototipo := false
var _simulacoes_restantes := 0
var _em_simulacao := false
## --simular-novato: mede a luta do Marco A (Fumarel + kit da Rede contra o Novato).
var _contra_novato := false
var _vitorias_jogador := 0
var _total_novato := 0
var _vitorias: Dictionary = {}
var _partidas: Dictionary = {}
var _tempos: Array[float] = []
var _ultimo_jogador: ConfigLutador
var _ultimo_local: LocalDados
var _rng_fluxo: RandomNumberGenerator


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Tooltip flutuante no foco do controle (melhorias P3): um só para o jogo todo.
	var dica := DicaFoco.new()
	dica.name = "DicaFoco"
	add_child.call_deferred(dica)
	for arg in OS.get_cmdline_user_args():
		if arg == "--autoteste":
			_simulacoes_restantes = 1
		elif arg.begins_with("--simular="):
			_simulacoes_restantes = int(arg.get_slice("=", 1))
		elif arg.begins_with("--simular-novato="):
			_simulacoes_restantes = int(arg.get_slice("=", 1))
			_contra_novato = true
	if _simulacoes_restantes > 0:
		_em_simulacao = true
		fades_zero = true
	cena_trocada.connect(_on_cena_trocada)
	Entrada.controle_desconectado.connect(_on_controle_desconectado)


func _input(event: InputEvent) -> void:
	if not _navega_no_controle(event) or get_viewport().gui_get_focus_owner() != null:
		return
	var tela := tela_com_foco()
	if tela == null:
		return
	tela.call(&"foco_inicial")
	get_viewport().set_input_as_handled()


## true para o que o controle usa para andar e confirmar num menu: D-pad, A e o analógico esquerdo.
func _navega_no_controle(event: InputEvent) -> bool:
	if event is InputEventJoypadButton:
		var b := event as InputEventJoypadButton
		return b.pressed and b.button_index in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT,
				JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_A]
	if event is InputEventJoypadMotion:
		var m := event as InputEventJoypadMotion
		return m.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] and absf(m.axis_value) > 0.5
	return false


## A tela visível mais recente do grupo GRUPO_FOCO (ou null): a de cima, se houver uma sobre a outra.
func tela_com_foco() -> Node:
	var r: Node = null
	for n: Node in get_tree().get_nodes_in_group(GRUPO_FOCO):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree() and n.has_method(&"foco_inicial"):
			r = n
	return r


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pausa"):
		if _pausa_aberta:
			retomar()
		else:
			pausar()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"abrir_treino") and not atalhos_bloqueados:
		get_viewport().set_input_as_handled()
		abrir_treino()


## Guarda os nós da moldura (chamado por main.gd).
func registrar_moldura(cena_atual: Node, interface: CanvasLayer, pausa: CanvasLayer, transicao: CanvasLayer) -> void:
	_cena_atual = cena_atual
	_interface = interface
	_camada_pausa = pausa
	_camada_transicao = transicao
	_fade = ColorRect.new()
	_fade.name = "Fade"
	_fade.color = Color.BLACK
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	transicao.add_child(_fade)


## Esquece a moldura e zera o estado (testes e encerramento).
func limpar_moldura() -> void:
	if _pausa_aberta:
		retomar()
	get_tree().paused = false
	_cena_atual = null
	_interface = null
	_camada_pausa = null
	_camada_transicao = null
	_fade = null
	_menu_pausa = null
	etapa = Etapa.OCIOSO
	tipo_atual = &""
	_pilha_contexto.clear()
	_pausa_pendente = false
	_resultado_ativo = false
	em_treino = false
	preparar_partida = Callable()
	atalhos_bloqueados = false
	encerrar = Callable()


## Começa o jogo: simulação IA x IA direto, ou o Salão com a Pré-luta (Pasta) do protótipo.
func iniciar() -> void:
	if _simulacoes_restantes > 0:
		_proxima_simulacao()
	else:
		_prototipo = true
		ir_para_salao()


## true em --autoteste / --simular (a tela inicial não aparece e nada é salvo).
func em_simulacao() -> bool:
	return _em_simulacao


func ir_para_regiao(id: StringName, no: StringName = &"") -> void:
	_transitar(REGIAO, _ajustes().cena_da_regiao(id), {"id": id, "no": no})


## ctx {"abrir_treino": true} chega no Anexo de Treino com a tela da Sala de Treino aberta; {"rival": id do NPC} chega na
## frente dele, na Arena; {} chega no átrio.
func ir_para_salao(ctx: Dictionary = {}) -> void:
	_transitar(SALAO, _ajustes().cena_salao, ctx)


## Volta de uma luta para o Salão, no lugar de onde se saiu: na frente do rival, ou no painel do treino (pedido do
## William de 2026-12-22: sem andar tudo de novo até a Arena).
func voltar_da_luta() -> void:
	var ctx := {}
	if tipo_atual == LUTA and _ultima_config != null:
		if _ultima_config.modo_treino:
			ctx = {"abrir_treino": true}
		elif _ultima_config.npc != null:
			ctx = {"rival": StringName(_ultima_config.npc.id)}
	ir_para_salao(ctx)


## Atalho global (F2, ação abrir_treino): a tela da Sala de Treino no Salão (vai até lá se preciso).
func abrir_treino() -> void:
	if _cena_atual == null or etapa != Etapa.OCIOSO:
		return
	if _pausa_aberta:
		retomar()
	var salao := cena() as Salao
	if tipo_atual == SALAO and salao != null:
		salao.abrir_treino()
	else:
		ir_para_salao({"abrir_treino": true})


## Só teste (ferramentas/sala_criatura.tscn): sala cinza com a criatura da espécie solta (contexto Exploração; não registra
## scan). Nenhuma tela do jogador leva até aqui.
func ir_para_treino_mundo(especie_id: StringName) -> void:
	_transitar(REGIAO, _ajustes().cena_treino_mundo, {"treino": true, "especie": especie_id})


## config: validada pela Pasta, Local já sorteado (R7).
func iniciar_luta(config: ConfigPartida) -> void:
	_ultima_config = config
	_transitar(LUTA, _ajustes().cena_luta, {"config": config})


## Nova luta com o Local sorteado de novo (R7), via a Pasta (callable injetado) ou o padrão do protótipo.
func revanche() -> void:
	if _ultima_config == null:
		push_warning("Fluxo.revanche sem luta anterior.")
		return
	var nova: ConfigPartida
	if preparar_partida.is_valid():
		nova = preparar_partida.call(_ultima_config)
	elif not _ultima_config.locais_candidatos.is_empty():
		# Pasta + NPC: mesma pasta, mesmo oponente, Local sorteado de novo (fluxo AC 6).
		nova = _ultima_config.revanche(_gerador())
	else:
		nova = _partida_padrao(_ultima_config.jogador, null if _ultima_config.local_sorteado else _ultima_config.local)
	iniciar_luta(nova)


## Abre uma camada na CamadaInterface e empilha o contexto INTERFACE.
func abrir_camada(cena: PackedScene) -> Node:
	return _adicionar_camada(cena.instantiate())


## Abre um nó já criado como camada (contexto INTERFACE). Devolve false sem moldura (cena rodando sozinha, testes):
## aí quem chamou põe o nó onde quiser e o contexto não muda.
func abrir_camada_no(no: Node) -> bool:
	if _interface == null or not is_instance_valid(_interface):
		return false
	_adicionar_camada(no)
	return true


## Fecha a camada e restaura o contexto anterior.
func fechar_camada(no: Node) -> void:
	if not is_instance_valid(no) or no.get_parent() != _interface:
		return
	_interface.remove_child(no)
	no.queue_free()
	_desempilhar_contexto()


## Abre a Pausa (guardada se houver transição; ignorada sobre o Resultado e em simulação).
func pausar() -> void:
	if _pausa_aberta or _em_simulacao or _camada_pausa == null:
		return
	if etapa != Etapa.OCIOSO:
		_pausa_pendente = true
		return
	if tipo_atual == &"" or _resultado_ativo:
		return
	_pausa_aberta = true
	_foco_antes = get_viewport().gui_get_focus_owner()
	_mouse_antes = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_empilhar_contexto()
	get_tree().paused = true
	var ps := load(_ajustes().cena_menu_pausa) as PackedScene
	_menu_pausa = ps.instantiate() as MenuPausa
	_menu_pausa.continuar_pedido.connect(retomar)
	_menu_pausa.voltar_salao_pedido.connect(_on_voltar_salao)
	_menu_pausa.sair_pedido.connect(get_tree().quit)
	_menu_pausa.voltar_treino_pedido.connect(_on_voltar_treino)
	_menu_pausa.salvar_sair_pedido.connect(salvar_e_sair)
	_menu_pausa.reiniciar_treino_pedido.connect(_on_reiniciar_treino)
	_menu_pausa.log_treino_pedido.connect(_on_log_treino)
	_camada_pausa.add_child(_menu_pausa)
	_menu_pausa.abrir(tipo_atual, em_treino)
	_menu_pausa.mostrar_salvar(Jogo.salvamento != null)
	pausa_mudou.emit(true)


func retomar() -> void:
	_pausa_pendente = false
	if not _pausa_aberta:
		return
	_pausa_aberta = false
	if is_instance_valid(_menu_pausa):
		_camada_pausa.remove_child(_menu_pausa)
		_menu_pausa.queue_free()
	_menu_pausa = null
	get_tree().paused = false
	_desempilhar_contexto()
	Input.mouse_mode = _mouse_antes
	# O foco volta para quem o tinha antes (o menu de baixo ficava sem foco, e o controle sem ação).
	if is_instance_valid(_foco_antes) and _foco_antes.is_visible_in_tree():
		_foco_antes.grab_focus()
	_foco_antes = null
	pausa_mudou.emit(false)


## true com a Pausa aberta.
func pausa_aberta() -> bool:
	return _pausa_aberta


## Menu da Pausa aberto (ou null).
func menu_pausa() -> MenuPausa:
	return _menu_pausa


## Filho atual de CenaAtual (ou null).
func cena() -> Node:
	if _cena_atual != null and _cena_atual.get_child_count() > 0:
		return _cena_atual.get_child(0)
	return null


# ---------------------------------------------------------------------
# Troca de cena
# ---------------------------------------------------------------------

func _transitar(tipo: StringName, caminho: String, contexto: Dictionary) -> void:
	if _cena_atual == null:
		push_error("Fluxo: moldura não registrada.")
		return
	if etapa != Etapa.OCIOSO:
		push_warning("Fluxo: transição em curso; pedido para '%s' recusado." % tipo)
		return
	etapa = Etapa.SAINDO
	_resultado_ativo = false
	if not _em_simulacao:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	var pedido := ResourceLoader.load_threaded_request(caminho, "PackedScene")
	var antiga := cena()
	if antiga != null and antiga.has_method(&"ao_sair"):
		antiga.call(&"ao_sair")
	await _animar_fade(1.0)
	var status := ResourceLoader.THREAD_LOAD_FAILED
	if pedido == OK:
		while true:
			status = ResourceLoader.load_threaded_get_status(caminho)
			if status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				break
			await get_tree().process_frame

	etapa = Etapa.TROCANDO
	_limpar_camadas()
	if antiga != null:
		_cena_atual.remove_child(antiga)
		antiga.queue_free()
	var nova: Node = null
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		var ps := ResourceLoader.load_threaded_get(caminho) as PackedScene
		if ps != null:
			nova = ps.instantiate()
	if nova == null:
		push_error("Fluxo: falha ao carregar '%s'; voltando ao Salão." % caminho)
		tipo = SALAO
		contexto = {}
		nova = (load(_ajustes().cena_salao) as PackedScene).instantiate()
	if tipo == LUTA:
		_preparar_batalha(nova as Batalha, contexto["config"])
	em_treino = bool(contexto.get("treino", false)) \
		or (tipo == LUTA and (contexto["config"] as ConfigPartida).modo_treino)
	if nova.has_method(&"preparar"):
		nova.call(&"preparar", contexto)
	_cena_atual.add_child(nova)
	if nova.has_method(&"configurar"):
		nova.call(&"configurar", contexto)
	tipo_atual = tipo
	_aplicar_contexto_e_relogio(tipo)

	etapa = Etapa.ENTRANDO
	await _animar_fade(0.0)
	etapa = Etapa.OCIOSO
	cena_trocada.emit(tipo)
	# Chegar ao Salão (pelo Portal/Nó, pelo Resultado ou pelo jogo novo) salva (salvar-e-carregar.md, regra 4).
	# Depois do sinal: o Salão já tirou as cartas novas pendentes para o painel, e o save fica igual à memória.
	if tipo == SALAO:
		autosalvar(&"salao")
	if _pausa_pendente:
		_pausa_pendente = false
		pausar()


func _preparar_batalha(batalha: Batalha, partida: ConfigPartida) -> void:
	batalha.config = partida
	batalha.terminou.connect(_on_batalha_terminou.bind(partida))


func _aplicar_contexto_e_relogio(tipo: StringName) -> void:
	_pilha_contexto.clear()
	var ctx := Entrada.Contexto.REDE if tipo == LUTA else Entrada.Contexto.EXPLORACAO
	Entrada.definir_contexto(ctx)
	# O RelogioMundo só existe no Marco B; quando existir, para no Salão e na Luta (TR-tempo-001).
	var relogio: Variant = Jogo.get(&"relogio")
	if relogio != null and relogio.has_method(&"pausar") and relogio.has_method(&"retomar"):
		if tipo == REGIAO:
			relogio.call(&"retomar")
		else:
			relogio.call(&"pausar")


func _animar_fade(alvo: float) -> void:
	if _fade == null:
		return
	var duracao: float = 0.0 if fades_zero else _ajustes().duracao_fade
	if duracao <= 0.0:
		_fade.modulate.a = alvo
		await get_tree().process_frame
		return
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", alvo, duracao)
	await tween.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP if alvo > 0.0 else Control.MOUSE_FILTER_IGNORE


# ---------------------------------------------------------------------
# Camadas e contexto
# ---------------------------------------------------------------------

func _adicionar_camada(no: Node) -> Node:
	_empilhar_contexto()
	_interface.add_child(no)
	return no


func _empilhar_contexto() -> void:
	_pilha_contexto.push_back(Entrada.contexto)
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)


func _desempilhar_contexto() -> void:
	if _pilha_contexto.is_empty():
		return
	Entrada.definir_contexto(_pilha_contexto.pop_back())


func _limpar_camadas() -> void:
	if _interface == null:
		return
	for filho in _interface.get_children():
		_interface.remove_child(filho)
		filho.queue_free()
	_pilha_contexto.clear()


func _on_voltar_salao() -> void:
	retomar()
	voltar_da_luta()


func _on_voltar_treino() -> void:
	retomar()
	ir_para_salao({"abrir_treino": true})


## Luta de treino pela Pausa (o controle não tem R nem L): retoma e reinicia a luta.
func _on_reiniciar_treino() -> void:
	retomar()
	var b := cena() as Batalha
	if b != null:
		b.reiniciar_treino()


## Luta de treino pela Pausa: retoma e mostra (ou esconde) o log do combate.
func _on_log_treino() -> void:
	retomar()
	var b := cena() as Batalha
	if b != null and b.treino != null and b.treino.painel != null:
		b.treino.painel.alternar()


## Grava o jogo se a gravação estiver ligada (Jogo.salvamento) e não for simulação. Devolve o erro (OK = gravou;
## ERR_UNAVAILABLE = gravação desligada). Falha de disco não interrompe o jogo: só avisa.
func autosalvar(motivo: StringName) -> Error:
	if _em_simulacao or Jogo.salvamento == null:
		return ERR_UNAVAILABLE
	var erro := Jogo.salvar_jogo()
	if erro != OK:
		push_warning("Fluxo: não foi possível salvar (%s): %s" % [motivo, error_string(erro)])
	jogo_salvo.emit(motivo, erro)
	return erro


## "Salvar e sair" da Pausa: grava e encerra. Se a gravação falhar, a Pausa mostra o aviso e o jogo continua.
func salvar_e_sair() -> Error:
	var erro := autosalvar(&"pausa")
	if erro != OK:
		if is_instance_valid(_menu_pausa):
			_menu_pausa.mostrar_aviso("Não foi possível salvar (%s). O jogo continua aberto." % error_string(erro))
		return erro
	if encerrar.is_valid():
		encerrar.call()
	else:
		get_tree().quit()
	return OK


func _on_controle_desconectado() -> void:
	push_warning("Fluxo: controle desconectado; abrindo a Pausa.")
	pausar()


func _on_cena_trocada(_tipo: StringName) -> void:
	# O Salão abre as próprias camadas (estações e painel de carta nova; story pasta-e-salao/002).
	pass


# ---------------------------------------------------------------------
# Partidas do protótipo
# ---------------------------------------------------------------------


## Sorteia o Local (se local == null) e gera o oponente.
func _partida_padrao(jogador: ConfigLutador, local: LocalDados) -> ConfigPartida:
	var partida := ConfigPartida.new()
	partida.jogador = jogador
	partida.inimigo = Dados.gerar_loadout_ia(jogador.monstro, _gerador())
	partida.local = local if local else Sorteio.escolher(Dados.catalogo.locais, _gerador()) as LocalDados
	partida.semente = _gerador().randi()
	partida.local_sorteado = local == null
	return partida


func _on_batalha_terminou(vitoria: bool, detalhes: Dictionary, partida: ConfigPartida) -> void:
	# Sala de Treino: nada é registrado (nem vitória, nem coleção).
	if partida.modo_treino:
		return
	var resultado := ResultadoLuta.de_detalhes(vitoria, detalhes, partida)
	if not partida.simulacao:
		_resultado_ativo = true
		_pausa_pendente = false
		Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
		registrar_desfecho(resultado)
		autosalvar(&"luta")
		luta_terminou.emit(resultado)
		_abrir_resultado(resultado)
		return
	if not _em_simulacao:
		luta_terminou.emit(resultado)
		return
	var vencedor: String = detalhes["vencedor"]
	var perdedor: String = detalhes["perdedor"]
	_vitorias[vencedor] = int(_vitorias.get(vencedor, 0)) + 1
	_partidas[vencedor] = int(_partidas.get(vencedor, 0)) + 1
	_partidas[perdedor] = int(_partidas.get(perdedor, 0)) + 1
	_tempos.append(float(detalhes["tempo"]))
	if _contra_novato:
		_total_novato += 1
		if vitoria:
			_vitorias_jogador += 1
	print("Partida: %s venceu %s em %s (%.1fs, %s, energia restante %.0f, rounds %s, cânticos %d)" % [
		vencedor, perdedor, detalhes["local"], detalhes["tempo"], detalhes["motivo"], detalhes["energia_restante"],
		detalhes.get("rounds", ""), int(detalhes.get("canticos", 0))])
	luta_terminou.emit(resultado)
	_proxima_simulacao.call_deferred()


## Registra a vitória sobre o NPC (fluxo R9, AC 15): a 1ª dá a carta de Local dele; a 2ª não muda a
## coleção; derrota não muda nada. jogo: injetável nos testes (padrão: o autoload Jogo).
func registrar_desfecho(resultado: ResultadoLuta, jogo: Node = null) -> void:
	var npc: NpcDados = resultado.config.npc if resultado.config != null else null
	if not resultado.vitoria_jogador or npc == null or resultado.config.modo_treino:
		return
	var alvo: Node = jogo
	if alvo == null:
		alvo = Jogo
	resultado.primeira_vitoria = bool(alvo.call(&"registrar_vitoria", npc))
	if resultado.primeira_vitoria:
		resultado.local_ganho = npc.local


## Abre a camada de Resultado (ADR-0004): Revanche e Voltar ao Salão.
func _abrir_resultado(resultado: ResultadoLuta) -> void:
	if _interface == null:
		return
	var tela := abrir_camada(load(_ajustes().cena_resultado) as PackedScene) as TelaResultado
	tela.revanche_pedida.connect(revanche)
	tela.voltar_pedido.connect(voltar_da_luta)
	tela.mostrar(resultado)


func _proxima_simulacao() -> void:
	if _simulacoes_restantes <= 0:
		_imprimir_resumo()
		get_tree().quit()
		return
	_simulacoes_restantes -= 1
	if _contra_novato:
		iniciar_luta(_partida_contra_novato())
		return
	var partida := ConfigPartida.new()
	partida.jogador = Dados.gerar_loadout_ia(null, _gerador())
	partida.inimigo = Dados.gerar_loadout_ia(partida.jogador.monstro, _gerador())
	partida.local = Sorteio.escolher(Dados.catalogo.locais, _gerador()) as LocalDados
	partida.semente = _gerador().randi()
	partida.simulacao = true
	iniciar_luta(partida)


## A luta do Marco A como o jogador a encontra: Fumarel escaneado no estado normal, o kit inicial da Rede
## (poderes e 1º equipamento), Local sorteado entre a Central e o do Novato. IA nos dois lados.
func _partida_contra_novato() -> ConfigPartida:
	var cat := Dados.para_pasta()
	var colecao := Colecao.new()
	Pasta.aplicar_kit_inicial(colecao, cat)
	var montagem := Montagem.new()
	montagem.scan = ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	montagem.poderes.assign(colecao.poderes_registrados)
	if not colecao.equipamentos.is_empty():
		montagem.equipamento_id = colecao.equipamentos[0]
	montagem.local_id = &"central_da_rede"
	var partida := Pasta.montar_config(montagem, Dados.npc(&"novato"), _gerador(), cat)
	partida.simulacao = true
	return partida


func _imprimir_resumo() -> void:
	print("=== Resumo das simulações ===")
	for id in _partidas:
		var v := int(_vitorias.get(id, 0))
		var p := int(_partidas[id])
		print("%-10s %2d vitórias em %2d partidas (%.0f%%)" % [id, v, p, 100.0 * v / maxf(1.0, p)])
	if _contra_novato:
		print("Contra o Novato: %d vitórias do jogador em %d partidas (%.0f%%)" % [
			_vitorias_jogador, _total_novato, 100.0 * _vitorias_jogador / maxf(1.0, _total_novato)])
	if not _tempos.is_empty():
		var soma := 0.0
		for t in _tempos:
			soma += t
		print("Duração média: %.1fs" % (soma / _tempos.size()))


## Gerador do Fluxo (loadouts, Local e semente de cada luta). Semente de --semente=N; sem ela,
## do relógio, impressa para reproduzir a sessão (ADR-0005).
func _gerador() -> RandomNumberGenerator:
	if _rng_fluxo == null:
		var semente := int(Time.get_unix_time_from_system() * 1000.0) ^ Time.get_ticks_usec()
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--semente="):
				semente = int(arg.get_slice("=", 1))
		if _em_simulacao:
			print("Semente: %d" % semente)
		_rng_fluxo = Sorteio.gerador(semente, &"fluxo")
	return _rng_fluxo


func _ajustes() -> AjustesFluxo:
	return Dados.ajustes(&"fluxo") as AjustesFluxo
