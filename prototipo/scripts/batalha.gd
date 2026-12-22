class_name Batalha
extends Node3D
## Uma partida (cena batalha.tscn): instancia a arena da carta de Local e os dois lutadores,
## roda a introdução e a melhor de 3 (combate-na-rede.md R6, R15; ADR-0005, ADR-0007).
## Fim de round: KO e ring-out de um tick entram em _eventos_tick e são resolvidos juntos no começo do
## tick seguinte. Os dois lados no mesmo tick = empate: o round é refeito uma vez (R15); um 2º empate
## vai para o desempate único (PlacarLutador / Combate.desempatar).

signal terminou(vitoria_jogador: bool, detalhes: Dictionary)
## Um round (ou round refeito) começou; os lutadores já têm controle.
signal round_iniciado(numero: int, refeito: bool)
## Um round terminou. vencedor: LADO_A, LADO_B ou EMPATE (round refeito).
signal round_terminou(numero: int, vencedor: int, motivo: StringName)
## Sala de Treino: lutadores de volta ao começo (tecla R ou depois de um KO).
signal treino_reiniciado

const CENA_LUTADOR := preload("res://cenas/lutador.tscn")
const LADO_A := 0
const LADO_B := 1
const EMPATE := -1
## Altura (m) acima da qual só chega quem foi arremessado (o pulo normal sobe 1,7 m).
const ALTURA_ARREMESSO := 2.0

## Defina antes de adicionar à árvore.
var config: ConfigPartida
## Ajustes do combate (round, lava, vento, iniciativa e fórmulas). ADR-0003.
var ajustes: AjustesCombate

var arena: Arena
var jogador: Lutador
var inimigo: Lutador
## Tempo do round atual (s).
var tempo := 0.0
## Tempo total da luta (s).
var tempo_luta := 0.0
var em_andamento := false
## Número do round (1, 2, 3); o round refeito repete o número (R15).
var round_atual := 1
var placar_a := PlacarLutador.new()
var placar_b := PlacarLutador.new()

var _vento_t := 7.0
var _encerrada := false
var _refeito_neste_round := false
## Eventos de fim de round do tick: {"evento": StringName, "lado": int} (ADR-0007).
var _eventos_tick: Array[Dictionary] = []
var _inicio_a: Transform3D
var _inicio_b: Transform3D
## Um gerador por domínio, da semente da luta (ADR-0005). Lado A = jogador, lado B = inimigo.
var _rng_combate: RandomNumberGenerator
var _rng_arena: RandomNumberGenerator
## Apresentação (não entra na lógica): tremor de câmera, relógio do tremor e a pausa de impacto em curso.
var _tremor := 0.0
var _tremor_t := 0.0
## Direção do último golpe na tela (x à direita, y para cima; zero = tremor sem direção) e o soco de FOV (graus).
var _tremor_dir := Vector2.ZERO
var _soco_fov := 0.0
var _soco_fov_taxa := 0.0
## Números de game feel (AjustesJuice; só apresentação).
var juice: AjustesJuice
## Tremor e soco medem o tempo pelo relógio do sistema (RelogioReal); false = pelo delta (testes).
var usar_relogio_real := true
var _relogio := RelogioReal.new()
var _pausa_impacto := 0
## Sem pausa de impacto em simulação e em headless (os testes aceleram o relógio com Engine.time_scale).
var _com_pausa_impacto := false
## Escala do relógio fora das pausas de impacto (1; a câmera lenta do treino usa AjustesFluxo).
var _escala_base := 1.0
## Sala de Treino: zera as recargas a cada tick.
var _recargas_instantaneas := false
## Sessão do treino (log, painel, R/L); null fora do treino.
var treino: TreinoLuta
## Caminho do log do treino ("" = não grava; os testes injetam). Padrão: AjustesFluxo.caminho_log_treino.
var caminho_log_treino := "-"

@onready var camera: CameraOrbita = $Camera
@onready var hud: Hud = $Hud


func _ready() -> void:
	arena = config.local.carregar_arena().instantiate()
	# Arrumação da luta: gerador próprio, para não mudar o sorteio dos outros domínios (ADR-0005).
	if config.local.arrumacao != null:
		arena.arrumacao = config.local.arrumacao
		arena.arrumar(SorteioArrumacao.sortear(config.local.arrumacao, Sorteio.gerador(config.semente, &"arrumacao")))
	add_child(arena)
	move_child(arena, 0)

	if ajustes == null:
		ajustes = Dados.ajustes(&"combate") as AjustesCombate
	if juice == null:
		juice = AjustesJuice.padrao()
	arena.ajustes_armadilhas = ajustes
	_rng_combate = Sorteio.gerador(config.semente, &"combate")
	_rng_arena = Sorteio.gerador(config.semente, &"arena")
	# O lado A é instanciado antes do B (ordem de física estável).
	jogador = _criar_lutador(config.jogador, $InicioJogador, not config.simulacao, Sorteio.gerador(config.semente, &"mao_a"))
	inimigo = _criar_lutador(config.inimigo, $InicioInimigo, false, Sorteio.gerador(config.semente, &"mao_b"))
	_inicio_a = jogador.global_transform
	_inicio_b = inimigo.global_transform
	jogador.alvo = inimigo
	# O nome dos golpes do jogador aparece na HUD (rótulo sobre a mão).
	jogador.mostra_nome_golpe = false
	inimigo.alvo = jogador
	jogador.derrotado.connect(_on_derrotado)
	inimigo.derrotado.connect(_on_derrotado)
	jogador.atingido.connect(_on_atingido)
	inimigo.atingido.connect(_on_atingido)
	jogador.desviou.connect(_on_desviou)
	_com_pausa_impacto = not config.simulacao and DisplayServer.get_name() != "headless"
	camera.iniciar(jogador, inimigo)
	# Ring-out (R20): a ZonaQueda da arena, quando existe, e o altura_limite_queda valem juntos.
	var zona := arena.get_node_or_null(^"ZonaQueda") as Area3D
	if zona != null:
		zona.body_entered.connect(_on_zona_queda)

	if config.simulacao:
		_criar_ia(jogador, Sorteio.gerador(config.semente, &"ia_a"))
	else:
		var controle := ControleJogador.new()
		controle.name = "Controle"
		controle.camera = camera
		jogador.add_child(controle)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not config.modo_treino or (config.treino != null and config.treino.usa_ia()):
		_criar_ia(inimigo, Sorteio.gerador(config.semente, &"ia_b"), config.npc)

	hud.configurar(jogador, inimigo, config.local)
	hud.tempo_restante = ajustes.duracao_round
	hud.atualizar_placar(0, 0, round_atual, ajustes.rounds_para_vencer)
	if config.modo_treino:
		_preparar_treino()
	if not config.simulacao:
		# Som (ADR-0011): o nó só ouve os sinais dos lutadores e desta Batalha.
		var som_luta := SomLuta.new()
		som_luta.name = "SomLuta"
		som_luta.batalha = self
		add_child(som_luta)
		# Game feel (coração com Energia baixa, flash no fim do round): também só lê a luta.
		var juice_luta := JuiceLuta.new()
		juice_luta.name = "JuiceLuta"
		juice_luta.batalha = self
		add_child(juice_luta)
		# Abertura (H6): a pessoa de cada lado vira a criatura; cabe na espera do nome do Local.
		TransformacaoEntrada.criar(self)
	_comecar_round(true)


## Contrato do Fluxo (ADR-0004): a config já foi definida antes do add_child.
func configurar(_contexto: Dictionary) -> void:
	pass


## Contrato do Fluxo: a luta não grava estado persistente. Devolve o relógio se saiu no meio de uma pausa de impacto.
func ao_sair() -> void:
	_encerrar_pausa_impacto()
	_devolver_escala()


func _exit_tree() -> void:
	_encerrar_pausa_impacto()
	_devolver_escala()


## Só apresentação (ADR-0005): o tremor desloca a lente pelos offsets da Camera3D e decai sozinho.
## Usa senos em vez de sorteio para não tocar em gerador nenhum.
## O tremor vai sobretudo na direção do golpe (AjustesJuice.tremor_direcional); o soco de FOV do crítico abre a lente
## e volta.
func _process(delta: float) -> void:
	# Tremor e soco decaem em tempo real, mesmo durante a pausa de impacto.
	var real: float = _relogio.passo() if usar_relogio_real else delta
	if _soco_fov > 0.0 or camera.fov_extra != 0.0:
		_soco_fov = move_toward(_soco_fov, 0.0, _soco_fov_taxa * real)
		camera.fov_extra = _soco_fov
	if _tremor <= 0.0:
		return
	_tremor_t += real
	_tremor = maxf(0.0, _tremor - ajustes.tremor_decaimento * ajustes.tremor_max * real)
	var o := RegrasTremor.deslocamento(_tremor_t, _tremor, _tremor_dir, juice.tremor_direcional)
	camera.camera.h_offset = o.x
	camera.camera.v_offset = o.y


func _physics_process(delta: float) -> void:
	if not em_andamento:
		return
	if _recargas_instantaneas:
		_zerar_recargas(jogador)
		_zerar_recargas(inimigo)
	# Fins do tick anterior (posições já movidas e KOs) são resolvidos juntos aqui (ADR-0007).
	_detectar_queda()
	if not _eventos_tick.is_empty():
		_resolver_eventos()
		return
	tempo += delta
	tempo_luta += delta
	if not config.modo_treino:
		hud.tempo_restante = ajustes.duracao_round - tempo
	for l: Lutador in [jogador, inimigo]:
		if not l.vivo():
			continue
		var perigo := arena.perigo_em(l.global_position)
		# Arremessado para o alto (mais que o pulo normal): a água e o capim lá embaixo não contam.
		if not l.dados.voa and l.global_position.y > ALTURA_ARREMESSO:
			perigo = ""
		# Quem voa passa por cima de lava e água.
		l.mult_velocidade_ambiente = 0.55 if perigo == "agua" and not l.dados.voa else 1.0
		if perigo == "lava" and l.is_on_floor() and not l.dados.voa:
			l.receber_dano_ambiente(ajustes.dano_lava_por_segundo * delta)
		# Capim alto e névoa escondem quem não está atacando.
		l.escondido = perigo in ["mato", "nevoa"] and l.acao_atual() == "" and not l.cantando() and not l.no_alto()
	arena.processar_armadilhas(delta, [jogador, inimigo])
	var estado := arena.estado_rodada
	if config.local.vento or (estado != null and estado.vento):
		_vento_t -= delta
		if _vento_t <= 0.0:
			_vento_t = _rng_arena.randf_range(ajustes.vento_intervalo_min, ajustes.vento_intervalo_max) \
				* (estado.mult_intervalo_vento if estado != null else 1.0)
			var ang := _rng_arena.randf() * TAU
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			jogador.empurrar(dir * ajustes.vento_impulso)
			inimigo.empurrar(dir * ajustes.vento_impulso)
			hud.banner("Rajada de vento!", 1.0)
	if not config.modo_treino and tempo >= ajustes.duracao_round:
		# Fim por tempo: desempate único do R15.
		_encerrar_round(false, false, &"tempo")


func _unhandled_input(event: InputEvent) -> void:
	if config.simulacao:
		return
	if event is InputEventMouseButton and event.pressed and em_andamento \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# Este clique só recaptura o mouse (o ControleJogador já o ignorou como golpe).
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------
# Rounds (R6, R15)
# ---------------------------------------------------------------------

## Introdução (só no 1º round), iniciativa e "LUTEM!".
func _comecar_round(primeiro: bool) -> void:
	if primeiro:
		var sorteado := " (sorteado)" if config.local_sorteado else ""
		hud.banner("%s%s" % [config.local.nome, sorteado], ajustes.intro_local)
		await TransformacaoEntrada.esperar_abertura(self, ajustes.intro_local)
	else:
		TransformacaoEntrada.reentrar(self)
		# A arena mudou (EstadoRodada): avisa antes da iniciativa, enquanto o cenário cresce.
		if arena.estado_rodada != null and arena.estado_rodada.titulo != "":
			hud.banner(arena.estado_rodada.titulo, ajustes.intro_mudanca_arena)
			await _esperar(ajustes.intro_mudanca_arena)

	# Iniciativa: definida pelo Local, como no card game. Empate favorece o jogador ativo.
	var attr := config.local.iniciativa
	var jogador_primeiro := jogador.atributo(attr) >= inimigo.atributo(attr)
	var quem := jogador.nome if jogador_primeiro else inimigo.nome
	hud.banner("RODADA %d · Iniciativa (%s): %s" % [round_atual, Regras.ATRIBUTOS[attr], quem], ajustes.intro_iniciativa)
	jogador.iniciar_round(0.0 if jogador_primeiro else ajustes.atraso_iniciativa)
	inimigo.iniciar_round(ajustes.atraso_iniciativa if jogador_primeiro else 0.0)
	await _esperar(ajustes.intro_iniciativa)

	if primeiro:
		jogador.revelar_equipamento()
		inimigo.revelar_equipamento()
		hud.banner("Equipamentos revelados!", ajustes.intro_equipamentos)
		await _esperar(ajustes.intro_equipamentos)

	if _encerrada:
		return
	# Primeira luta do jogador: o guia de controles aparece uma vez antes do "LUTEM!" (depois, só na Pausa).
	if primeiro and not config.simulacao and Preferencias.mostrar_guia_automatico(&"luta"):
		await _mostrar_guia_controles()
	hud.banner("LUTEM!", 1.0)
	jogador.controles_ativos = true
	inimigo.controles_ativos = true
	em_andamento = true
	round_iniciado.emit(round_atual, _refeito_neste_round)


## Registra um fim de round do tick (KO ou ring-out); resolvido no começo do tick seguinte.
func _registrar_fim(evento: StringName, lado: int) -> void:
	if not em_andamento:
		return
	for e in _eventos_tick:
		if e["lado"] == lado:
			return
	_eventos_tick.append({"evento": evento, "lado": lado})


func _detectar_queda() -> void:
	for lado: int in [LADO_A, LADO_B]:
		if _lutador(lado).global_position.y < ajustes.altura_limite_queda:
			_registrar_fim(&"ring_out", lado)


func _resolver_eventos() -> void:
	var perdeu_a := false
	var perdeu_b := false
	var motivo: StringName = &"ko"
	for e in _eventos_tick:
		if e["lado"] == LADO_A:
			perdeu_a = true
		else:
			perdeu_b = true
		motivo = e["evento"]
	_eventos_tick.clear()
	_encerrar_round(perdeu_a, perdeu_b, motivo)


func _encerrar_round(perdeu_a: bool, perdeu_b: bool, motivo: StringName) -> void:
	if config.modo_treino:
		_fim_round_treino(perdeu_a, perdeu_b, motivo)
		return
	em_andamento = false
	jogador.controles_ativos = false
	inimigo.controles_ativos = false
	_atualizar_placares()
	var desfecho := PlacarLutador.resolver_fim(placar_a, placar_b, perdeu_a, perdeu_b, _refeito_neste_round,
		Sorteio.gerador(config.semente, &"desempate"))
	if desfecho == PlacarLutador.Desfecho.REFAZER:
		_refeito_neste_round = true
		round_terminou.emit(round_atual, EMPATE, motivo)
		_entre_rounds("EMPATE — rodada refeita")
		return
	if perdeu_a and perdeu_b:
		motivo = &"desempate"
	var lado := LADO_A if desfecho == PlacarLutador.Desfecho.VENCE_A else LADO_B
	(placar_a if lado == LADO_A else placar_b).vitorias += 1
	round_terminou.emit(round_atual, lado, motivo)
	hud.atualizar_placar(placar_a.vitorias, placar_b.vitorias, round_atual, ajustes.rounds_para_vencer)
	if PlacarLutador.luta_acabou(placar_a, placar_b, ajustes.rounds_para_vencer):
		_finalizar(lado == LADO_A, _motivo_texto(motivo))
		return
	var vencedor := _lutador(lado)
	round_atual += 1
	_refeito_neste_round = false
	_entre_rounds("QUEDA! %s vence a rodada" % vencedor.nome if motivo == &"ring_out" \
		else "%s vence a rodada!" % vencedor.nome)


## Intervalo entre rounds (3 s com o placar), depois lutadores de volta ao começo (R1).
func _entre_rounds(texto: String) -> void:
	hud.banner(texto, ajustes.intervalo_rounds)
	hud.atualizar_placar(placar_a.vitorias, placar_b.vitorias, round_atual, ajustes.rounds_para_vencer)
	await _esperar(ajustes.intervalo_rounds)
	if _encerrada:
		return
	jogador.preparar_round(_inicio_a)
	inimigo.preparar_round(_inicio_b)
	arena.aplicar_rodada(round_atual)
	arena.reiniciar_armadilhas()
	tempo = 0.0
	hud.tempo_restante = ajustes.duracao_round
	_comecar_round(false)


func _atualizar_placares() -> void:
	for lado: int in [LADO_A, LADO_B]:
		var l := _lutador(lado)
		var p := placar_a if lado == LADO_A else placar_b
		p.fracao_energia = l.energia / l.energia_max
		p.dano_round = l.dano_causado_round
		p.dano_luta = l.dano_causado_luta


func _lutador(lado: int) -> Lutador:
	return jogador if lado == LADO_A else inimigo


func _motivo_texto(motivo: StringName) -> String:
	match motivo:
		&"ko":
			return "derrota"
		&"ring_out":
			return "queda"
	return String(motivo)


func _on_derrotado(derrotado: Lutador) -> void:
	_registrar_fim(&"ko", LADO_A if derrotado == jogador else LADO_B)
	_efeito_final(derrotado.centro(), derrotado.dados.cor_detalhe)


## Acerto: pausa de impacto (maior no crítico) e tremor proporcional ao dano.
## O tremor vai na direção do golpe (de quem bateu para quem levou) e o crítico dá um soco de FOV.
func _on_atingido(lutador_atingido: Lutador, dano: float, critico: bool) -> void:
	var atacante := lutador_atingido.alvo
	var dir := Vector3.ZERO
	if is_instance_valid(atacante):
		dir = lutador_atingido.global_position - atacante.global_position
	tremer(dano * ajustes.tremor_por_dano * (1.5 if critico else 1.0), dir)
	socar_fov(juice.fov_soco_critico if critico else juice.fov_soco_normal)
	pausar_impacto(ajustes.hitstop_critico if critico else ajustes.hitstop_normal, ajustes.hitstop_escala)


## Soco de FOV (graus): abre a lente e volta em AjustesJuice.fov_soco_volta_luta. Um soco menor não corta um maior.
func socar_fov(graus: float) -> void:
	graus *= Preferencias.intensidade_efeitos()
	if graus <= 0.0:
		return
	_soco_fov = maxf(_soco_fov, graus)
	_soco_fov_taxa = _soco_fov / maxf(juice.fov_soco_volta_luta, 0.01)


## O jogador desviou de um golpe: um instante de câmera lenta para ele sentir a esquiva.
func _on_desviou(_quem: Lutador) -> void:
	pausar_impacto(ajustes.hitstop_critico, ajustes.lento_ko_escala)


## Soma tremor de câmera (metros de deslocamento), até AjustesCombate.tremor_max. `direcao` (mundo) é a do golpe;
## zero = tremor sem direção (KO, queda, vento).
func tremer(intensidade: float, direcao := Vector3.ZERO) -> void:
	# Acessibilidade (Pausa > Tremor e flash): reduz ou desliga o tremor.
	intensidade *= Preferencias.intensidade_efeitos()
	_tremor = minf(ajustes.tremor_max, maxf(_tremor, 0.0) + intensidade)
	_tremor_dir = RegrasTremor.direcao_na_tela(direcao, camera.camera.global_basis) if camera != null else Vector2.ZERO


## Pausa de impacto ("hit-stop"): o jogo roda em `escala` por `segundos` reais. Não muda quantos ticks de
## física a luta tem, só o ritmo deles; desligada em simulação e em headless.
func pausar_impacto(segundos: float, escala: float) -> void:
	if not _com_pausa_impacto or segundos <= 0.0:
		return
	_pausa_impacto += 1
	var esta := _pausa_impacto
	Engine.time_scale = escala * _escala_base
	# Timer em tempo real (ignora a escala) e que roda mesmo com a árvore pausada.
	await get_tree().create_timer(segundos, true, false, true).timeout
	if esta == _pausa_impacto:
		_encerrar_pausa_impacto()


func _encerrar_pausa_impacto() -> void:
	if _pausa_impacto == 0:
		return
	_pausa_impacto = 0
	Engine.time_scale = _escala_base


## KO e ring-out: estouro grande, chuva de faíscas, tremor no teto e um instante de câmera lenta.
func _efeito_final(pos: Vector3, cor: Color) -> void:
	if not em_andamento:
		return
	Efeitos.explosao(self, pos, cor, 4.5, 0.7)
	Efeitos.explosao(self, pos, Color(1, 1, 1), 2.6, 0.45)
	Efeitos.faiscas(self, pos, cor, 48, 14.0, 0.9)
	Efeitos.faiscas(self, pos, Color(1, 0.95, 0.8), 24, 9.0, 0.7)
	tremer(ajustes.tremor_max)
	_congelar_e_lento()


## Fim de round por KO ou queda (juice): o jogo congela um instante (AjustesJuice.congelar_fim_round) e então entra a
## câmera lenta de sempre. Sem pausa de impacto (simulação, headless), não espera nada.
func _congelar_e_lento() -> void:
	if _com_pausa_impacto and juice.congelar_fim_round > 0.0:
		pausar_impacto(juice.congelar_fim_round, juice.congelar_escala)
		await get_tree().create_timer(juice.congelar_fim_round, true, false, true).timeout
		if not is_inside_tree():
			return
	pausar_impacto(ajustes.lento_ko_duracao, ajustes.lento_ko_escala)


func _on_zona_queda(corpo: Node3D) -> void:
	var l := corpo as Lutador
	if l == null or (l.dados.voa and l.no_alto()):
		return
	_registrar_fim(&"ring_out", LADO_A if l == jogador else LADO_B)
	_efeito_final(l.global_position + Vector3(0, 1.5, 0), l.dados.cor_detalhe)


# ---------------------------------------------------------------------
# Fim da luta
# ---------------------------------------------------------------------

func _finalizar(vitoria: bool, motivo: String) -> void:
	if _encerrada:
		return
	_encerrada = true
	em_andamento = false
	jogador.controles_ativos = false
	inimigo.controles_ativos = false
	var vencedor := jogador if vitoria else inimigo
	var perdedor := inimigo if vitoria else jogador
	var detalhes := {
		"vencedor": vencedor.id_monstro,
		"perdedor": perdedor.id_monstro,
		"local": config.local.id,
		"tempo": tempo_luta,
		"motivo": motivo,
		"energia_restante": vencedor.energia,
		"rounds": "%d-%d" % [placar_a.vitorias, placar_b.vitorias],
		"canticos": jogador.canticos_iniciados + inimigo.canticos_iniciados,
	}
	if config.simulacao:
		terminou.emit(vitoria, detalhes)
		return
	hud.banner("VITÓRIA!" if vitoria else "DERROTA", 2.0)
	await _esperar(1.8)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# A arena vira o fundo do Resultado, que é uma camada aberta pelo Fluxo (ADR-0004).
	PalcoResultado.criar(self, vitoria)
	terminou.emit(vitoria, detalhes)


func _esperar(segundos: float) -> void:
	# Timer no passo de física: a intro dura o mesmo número de ticks em toda execução (determinismo).
	await get_tree().create_timer(segundos, false, true).timeout


func _criar_lutador(cfg: ConfigLutador, inicio: Marker3D, do_jogador: bool, rng_mao: RandomNumberGenerator) -> Lutador:
	var l: Lutador = CENA_LUTADOR.instantiate()
	l.configurar(cfg, ajustes, _rng_combate, rng_mao)
	l.name = "Jogador" if inicio.name == "InicioJogador" else "Inimigo"
	l.e_jogador = do_jogador
	l.local = config.local
	l.arena = arena
	add_child(l)
	l.global_transform = inicio.global_transform
	l.reset_physics_interpolation()
	return l


func _criar_ia(l: Lutador, rng: RandomNumberGenerator, npc: NpcDados = null) -> void:
	var ia := ControleIA.new()
	ia.rng = rng
	ia.name = "Controle"
	ia.arena = arena
	if npc != null:
		ia.configurar_npc(npc)
		l.mult_preparo = npc.mult_preparo
		# No treino a IA usa as assinaturas do monstro escolhido, para dar para testar todas.
		if not config.modo_treino:
			l.limitar_assinaturas(npc.assinaturas_max)
	l.add_child(ia)


# ---------------------------------------------------------------------
# Sala de Treino (config.modo_treino): sem rounds nem tempo, nada é registrado
# ---------------------------------------------------------------------

func _preparar_treino() -> void:
	var t: ConfigTreino = config.treino if config.treino else ConfigTreino.new()
	var aj_fluxo := Dados.ajustes(&"fluxo") as AjustesFluxo
	hud.titulo_relogio = "TREINO"
	hud.sem_tempo = true
	jogador.definir_energia_infinita(t.energia_infinita)
	inimigo.definir_energia_infinita(t.energia_infinita)
	_recargas_instantaneas = t.recargas_instantaneas
	if t.comportamento == ConfigTreino.Comportamento.ESQUIVA:
		var boneco := ControleBoneco.new()
		boneco.name = "Controle"
		boneco.raio_reacao = aj_fluxo.raio_reacao_boneco
		inimigo.add_child(boneco)
	if t.camera_lenta:
		_escala_base = aj_fluxo.escala_camera_lenta_treino
		Engine.time_scale = _escala_base
	treino = TreinoLuta.new()
	treino.name = "Treino"
	treino.configurar(self, aj_fluxo, aj_fluxo.caminho_log_treino if caminho_log_treino == "-" else caminho_log_treino)
	add_child(treino)


## Sala de Treino (tecla R, botão Reiniciar e depois de um KO): os dois de volta ao começo com Energia cheia,
## mão e assinaturas reiniciadas; projéteis e fins de round pendentes somem. Fora do treino não faz nada.
func reiniciar_treino() -> void:
	if not config.modo_treino or _encerrada:
		return
	_eventos_tick.clear()
	for p: Node in get_tree().get_nodes_in_group(&"projeteis"):
		p.queue_free()
	jogador.preparar_round(_inicio_a)
	inimigo.preparar_round(_inicio_b)
	arena.reiniciar_armadilhas()
	jogador.iniciar_round(0.0)
	inimigo.iniciar_round(0.0)
	tempo = 0.0
	jogador.controles_ativos = true
	inimigo.controles_ativos = true
	em_andamento = true
	hud.banner("Reiniciado", 0.8)
	treino_reiniciado.emit()


func _fim_round_treino(perdeu_a: bool, perdeu_b: bool, motivo: StringName) -> void:
	em_andamento = false
	jogador.controles_ativos = false
	inimigo.controles_ativos = false
	var vencedor := EMPATE if perdeu_a == perdeu_b else (LADO_B if perdeu_a else LADO_A)
	round_terminou.emit(round_atual, vencedor, motivo)
	var aj_fluxo := Dados.ajustes(&"fluxo") as AjustesFluxo
	hud.banner("%s — reiniciando" % ("QUEDA!" if motivo == &"ring_out" else "KO"), aj_fluxo.atraso_reinicio_treino)
	await _esperar(aj_fluxo.atraso_reinicio_treino)
	if _encerrada or em_andamento or not is_inside_tree():
		return
	reiniciar_treino()


func _zerar_recargas(l: Lutador) -> void:
	l.esquiva_recarga = 0.0
	l.basico_recarga = 0.0
	for i in l.recarga_assinatura.size():
		l.recarga_assinatura[i] = 0.0
	for i in MaoCartas.TAMANHO:
		if l.mao.slots[i] == null:
			l.mao.recarga[i] = 0.0


func _devolver_escala() -> void:
	if _escala_base != 1.0:
		_escala_base = 1.0
		Engine.time_scale = 1.0


## Guia de controles da luta sobre o HUD (só na primeira luta); espera o jogador fechar.
func _mostrar_guia_controles() -> void:
	var guia := GuiaControles.criar(&"luta")
	Preferencias.marcar_guia_visto(&"luta")
	var modo := Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.add_child(guia)
	await guia.fechado
	guia.queue_free()
	Input.mouse_mode = modo
