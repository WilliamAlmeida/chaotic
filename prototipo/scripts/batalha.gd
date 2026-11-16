class_name Batalha
extends Node3D
## Uma partida (cena batalha.tscn): instancia a arena da carta de Local e os dois lutadores,
## roda a introdução e a melhor de 3 (combate-na-rede.md R6, R15; ADR-0005, ADR-0007).
## Fim de round: KO e ring-out de um tick entram em _eventos_tick e são resolvidos juntos no começo do
## tick seguinte. Os dois lados no mesmo tick = empate: o round é refeito uma vez (R15); um 2º empate
## vai para o desempate único (PlacarLutador / Combate.desempatar).

signal terminou(vitoria_jogador: bool, detalhes: Dictionary)
signal pediu_revanche
signal pediu_menu
## Um round (ou round refeito) começou; os lutadores já têm controle.
signal round_iniciado(numero: int, refeito: bool)
## Um round terminou. vencedor: LADO_A, LADO_B ou EMPATE (round refeito).
signal round_terminou(numero: int, vencedor: int, motivo: StringName)

const CENA_LUTADOR := preload("res://cenas/lutador.tscn")
const LADO_A := 0
const LADO_B := 1
const EMPATE := -1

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

@onready var camera: CameraOrbita = $Camera
@onready var hud: Hud = $Hud


func _ready() -> void:
	arena = config.local.carregar_arena().instantiate()
	add_child(arena)
	move_child(arena, 0)

	if ajustes == null:
		ajustes = Dados.ajustes(&"combate") as AjustesCombate
	_rng_combate = Sorteio.gerador(config.semente, &"combate")
	_rng_arena = Sorteio.gerador(config.semente, &"arena")
	# O lado A é instanciado antes do B (ordem de física estável).
	jogador = _criar_lutador(config.jogador, $InicioJogador, not config.simulacao, Sorteio.gerador(config.semente, &"mao_a"))
	inimigo = _criar_lutador(config.inimigo, $InicioInimigo, false, Sorteio.gerador(config.semente, &"mao_b"))
	_inicio_a = jogador.global_transform
	_inicio_b = inimigo.global_transform
	jogador.alvo = inimigo
	inimigo.alvo = jogador
	jogador.derrotado.connect(_on_derrotado)
	inimigo.derrotado.connect(_on_derrotado)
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
	_criar_ia(inimigo, Sorteio.gerador(config.semente, &"ia_b"), config.npc)

	hud.configurar(jogador, inimigo, config.local)
	hud.tempo_restante = ajustes.duracao_round
	hud.atualizar_placar(0, 0, round_atual, ajustes.rounds_para_vencer)
	hud.revanche.connect(pediu_revanche.emit)
	hud.menu.connect(pediu_menu.emit)
	_comecar_round(true)


## Contrato do Fluxo (ADR-0004): a config já foi definida antes do add_child.
func configurar(_contexto: Dictionary) -> void:
	pass


## Contrato do Fluxo: a luta não grava estado persistente.
func ao_sair() -> void:
	pass


func _physics_process(delta: float) -> void:
	if not em_andamento:
		return
	# Fins do tick anterior (posições já movidas e KOs) são resolvidos juntos aqui (ADR-0007).
	_detectar_queda()
	if not _eventos_tick.is_empty():
		_resolver_eventos()
		return
	tempo += delta
	tempo_luta += delta
	hud.tempo_restante = ajustes.duracao_round - tempo
	for l: Lutador in [jogador, inimigo]:
		if not l.vivo():
			continue
		var perigo := arena.perigo_em(l.global_position)
		# Quem voa passa por cima de lava e água.
		l.mult_velocidade_ambiente = 0.55 if perigo == "agua" and not l.dados.voa else 1.0
		if perigo == "lava" and l.is_on_floor() and not l.dados.voa:
			l.receber_dano_ambiente(ajustes.dano_lava_por_segundo * delta)
		# Capim alto e névoa escondem quem não está atacando.
		l.escondido = perigo in ["mato", "nevoa"] and l.acao_atual() == "" and not l.cantando() and not l.no_alto()
	if config.local.vento:
		_vento_t -= delta
		if _vento_t <= 0.0:
			_vento_t = _rng_arena.randf_range(ajustes.vento_intervalo_min, ajustes.vento_intervalo_max)
			var ang := _rng_arena.randf() * TAU
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			jogador.empurrar(dir * ajustes.vento_impulso)
			inimigo.empurrar(dir * ajustes.vento_impulso)
			hud.banner("Rajada de vento!", 1.0)
	if tempo >= ajustes.duracao_round:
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
		await _esperar(ajustes.intro_local)

	# Iniciativa: definida pelo Local, como no card game. Empate favorece o jogador ativo.
	var attr := config.local.iniciativa
	var jogador_primeiro := jogador.atributo(attr) >= inimigo.atributo(attr)
	var quem := jogador.nome if jogador_primeiro else inimigo.nome
	hud.banner("ROUND %d · Iniciativa (%s): %s" % [round_atual, Regras.ATRIBUTOS[attr], quem], ajustes.intro_iniciativa)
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
	em_andamento = false
	jogador.controles_ativos = false
	inimigo.controles_ativos = false
	_atualizar_placares()
	var desfecho := PlacarLutador.resolver_fim(placar_a, placar_b, perdeu_a, perdeu_b, _refeito_neste_round,
		Sorteio.gerador(config.semente, &"desempate"))
	if desfecho == PlacarLutador.Desfecho.REFAZER:
		_refeito_neste_round = true
		round_terminou.emit(round_atual, EMPATE, motivo)
		_entre_rounds("EMPATE — round refeito")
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
	_entre_rounds("FORA! %s vence o round" % vencedor.nome if motivo == &"ring_out" \
		else "%s vence o round!" % vencedor.nome)


## Intervalo entre rounds (3 s com o placar), depois lutadores de volta ao começo (R1).
func _entre_rounds(texto: String) -> void:
	hud.banner(texto, ajustes.intervalo_rounds)
	hud.atualizar_placar(placar_a.vitorias, placar_b.vitorias, round_atual, ajustes.rounds_para_vencer)
	await _esperar(ajustes.intervalo_rounds)
	if _encerrada:
		return
	jogador.preparar_round(_inicio_a)
	inimigo.preparar_round(_inicio_b)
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
			return "ring-out"
	return String(motivo)


func _on_derrotado(derrotado: Lutador) -> void:
	_registrar_fim(&"ko", LADO_A if derrotado == jogador else LADO_B)


func _on_zona_queda(corpo: Node3D) -> void:
	var l := corpo as Lutador
	if l == null or (l.dados.voa and l.no_alto()):
		return
	_registrar_fim(&"ring_out", LADO_A if l == jogador else LADO_B)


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
	# O Resultado é uma camada aberta pelo Fluxo (ADR-0004).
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
	l.add_child(ia)
