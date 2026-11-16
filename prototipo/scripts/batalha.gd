class_name Batalha
extends Node3D
## Uma partida (cena batalha.tscn): instancia a arena da carta de Local e os dois lutadores,
## roda a introdução (Local -> Iniciativa -> Equipamentos revelados) e o duelo 1x1.

signal terminou(vitoria_jogador: bool, detalhes: Dictionary)
signal pediu_revanche
signal pediu_menu

const CENA_LUTADOR := preload("res://cenas/lutador.tscn")

## Defina antes de adicionar à árvore.
var config: ConfigPartida
## Ajustes do combate (round, lava, vento, iniciativa e fórmulas). ADR-0003.
var ajustes: AjustesCombate

var arena: Arena
var jogador: Lutador
var inimigo: Lutador
var tempo := 0.0
var em_andamento := false

var _vento_t := 7.0
var _encerrada := false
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
	jogador.alvo = inimigo
	inimigo.alvo = jogador
	jogador.derrotado.connect(_on_derrotado)
	inimigo.derrotado.connect(_on_derrotado)
	camera.iniciar(jogador, inimigo)

	if config.simulacao:
		_criar_ia(jogador, Sorteio.gerador(config.semente, &"ia_a"))
	else:
		var controle := ControleJogador.new()
		controle.name = "Controle"
		controle.camera = camera
		jogador.add_child(controle)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_criar_ia(inimigo, Sorteio.gerador(config.semente, &"ia_b"))

	hud.configurar(jogador, inimigo, config.local)
	hud.tempo_restante = ajustes.duracao_round
	hud.revanche.connect(pediu_revanche.emit)
	hud.menu.connect(pediu_menu.emit)
	_intro()


## Contrato do Fluxo (ADR-0004): a config já foi definida antes do add_child.
func configurar(_contexto: Dictionary) -> void:
	pass


## Contrato do Fluxo: a luta não grava estado persistente.
func ao_sair() -> void:
	pass


func _physics_process(delta: float) -> void:
	if not em_andamento:
		return
	tempo += delta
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
		# Desempate único do R15 (fração de Energia, dano no round, dano na luta, sorteio da semente).
		var vence_jogador := Combate.vence_a_por_tempo(
			jogador.energia / jogador.energia_max, inimigo.energia / inimigo.energia_max,
			jogador.dano_causado_round, inimigo.dano_causado_round,
			jogador.dano_causado_luta, inimigo.dano_causado_luta,
			Sorteio.gerador(config.semente, &"desempate"))
		_finalizar(vence_jogador, "tempo")


func _unhandled_input(event: InputEvent) -> void:
	if config.simulacao:
		return
	if event is InputEventMouseButton and event.pressed and em_andamento \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# Este clique só recaptura o mouse (o ControleJogador já o ignorou como golpe).
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------------
# Fluxo da partida
# ---------------------------------------------------------------------

func _intro() -> void:
	var sorteado := " (sorteado)" if config.local_sorteado else ""
	hud.banner("%s%s" % [config.local.nome, sorteado], 2.2)
	await _esperar(2.2)

	# Iniciativa: definida pelo Local, como no card game. Empate favorece o jogador ativo.
	var attr := config.local.iniciativa
	var jogador_primeiro := jogador.atributo(attr) >= inimigo.atributo(attr)
	var quem := jogador.nome if jogador_primeiro else inimigo.nome
	hud.banner("Iniciativa (%s): %s" % [Regras.ATRIBUTOS[attr], quem], 2.0)
	jogador.iniciar_round(0.0 if jogador_primeiro else ajustes.atraso_iniciativa)
	inimigo.iniciar_round(ajustes.atraso_iniciativa if jogador_primeiro else 0.0)
	await _esperar(2.0)

	jogador.revelar_equipamento()
	inimigo.revelar_equipamento()
	hud.banner("Equipamentos revelados!", 1.6)
	await _esperar(1.6)

	hud.banner("LUTEM!", 1.0)
	jogador.controles_ativos = true
	inimigo.controles_ativos = true
	em_andamento = true


func _on_derrotado(derrotado: Lutador) -> void:
	_finalizar(derrotado != jogador, "derrota")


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
		"tempo": tempo,
		"motivo": motivo,
		"energia_restante": vencedor.energia,
	}
	if config.simulacao:
		terminou.emit(vitoria, detalhes)
		return
	hud.banner("VITÓRIA!" if vitoria else "DERROTA", 2.0)
	await _esperar(1.8)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.mostrar_resultado(vitoria, detalhes)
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


func _criar_ia(l: Lutador, rng: RandomNumberGenerator) -> void:
	var ia := ControleIA.new()
	ia.rng = rng
	ia.name = "Controle"
	ia.arena = arena
	l.add_child(ia)
