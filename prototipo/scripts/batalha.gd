class_name Batalha
extends Node3D
## Uma partida (cena batalha.tscn): instancia a arena da carta de Local e os dois lutadores,
## roda a introdução (Local -> Iniciativa -> Equipamentos revelados) e o duelo 1x1.

signal terminou(vitoria_jogador: bool, detalhes: Dictionary)
signal pediu_revanche
signal pediu_menu

const DURACAO_MAXIMA := 180.0
const DANO_LAVA_POR_SEGUNDO := 9.0
const CENA_LUTADOR := preload("res://cenas/lutador.tscn")

## Defina antes de adicionar à árvore.
var config: ConfigPartida

var arena: Arena
var jogador: Lutador
var inimigo: Lutador
var tempo := 0.0
var em_andamento := false

var _vento_t := 7.0
var _encerrada := false

@onready var camera: CameraOrbita = $Camera
@onready var hud: Hud = $Hud


func _ready() -> void:
	arena = config.local.carregar_arena().instantiate()
	add_child(arena)
	move_child(arena, 0)

	jogador = _criar_lutador(config.jogador, $InicioJogador, not config.simulacao)
	inimigo = _criar_lutador(config.inimigo, $InicioInimigo, false)
	jogador.alvo = inimigo
	inimigo.alvo = jogador
	jogador.derrotado.connect(_on_derrotado)
	inimigo.derrotado.connect(_on_derrotado)
	camera.iniciar(jogador, inimigo)

	if config.simulacao:
		_criar_ia(jogador)
	else:
		var controle := ControleJogador.new()
		controle.name = "Controle"
		controle.camera = camera
		jogador.add_child(controle)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		# Provisório: quem troca o contexto é o Fluxo (story 003 do epic jogo-e-fluxo).
		Entrada.definir_contexto(Entrada.Contexto.REDE)
	_criar_ia(inimigo)

	hud.configurar(jogador, inimigo, config.local)
	hud.tempo_restante = DURACAO_MAXIMA
	hud.revanche.connect(pediu_revanche.emit)
	hud.menu.connect(pediu_menu.emit)
	_intro()


func _physics_process(delta: float) -> void:
	if not em_andamento:
		return
	tempo += delta
	hud.tempo_restante = DURACAO_MAXIMA - tempo
	for l: Lutador in [jogador, inimigo]:
		if not l.vivo():
			continue
		var perigo := arena.perigo_em(l.global_position)
		# Quem voa passa por cima de lava e água.
		l.mult_velocidade_ambiente = 0.55 if perigo == "agua" and not l.dados.voa else 1.0
		if perigo == "lava" and l.is_on_floor() and not l.dados.voa:
			l.receber_dano_ambiente(DANO_LAVA_POR_SEGUNDO * delta)
		# Capim alto e névoa escondem quem não está atacando.
		l.escondido = perigo in ["mato", "nevoa"] and l.acao_atual() == "" and not l.cantando() and not l.no_alto()
	if config.local.vento:
		_vento_t -= delta
		if _vento_t <= 0.0:
			_vento_t = randf_range(6.0, 9.0)
			var ang := randf() * TAU
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			jogador.empurrar(dir * 16.0)
			inimigo.empurrar(dir * 16.0)
			hud.banner("Rajada de vento!", 1.0)
	if tempo >= DURACAO_MAXIMA:
		_finalizar(jogador.energia / jogador.energia_max >= inimigo.energia / inimigo.energia_max, "tempo")


func _unhandled_input(event: InputEvent) -> void:
	if config.simulacao:
		return
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and em_andamento \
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
	jogador.mao.iniciar(jogador.deck, 0.0 if jogador_primeiro else 2.5)
	inimigo.mao.iniciar(inimigo.deck, 2.5 if jogador_primeiro else 0.0)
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
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	hud.mostrar_resultado(vitoria, detalhes)
	terminou.emit(vitoria, detalhes)


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


func _criar_lutador(cfg: ConfigLutador, inicio: Marker3D, do_jogador: bool) -> Lutador:
	var l: Lutador = CENA_LUTADOR.instantiate()
	l.config = cfg
	l.name = "Jogador" if inicio.name == "InicioJogador" else "Inimigo"
	l.e_jogador = do_jogador
	l.local = config.local
	l.arena = arena
	add_child(l)
	l.global_transform = inicio.global_transform
	l.reset_physics_interpolation()
	return l


func _criar_ia(l: Lutador) -> void:
	var ia := ControleIA.new()
	ia.name = "Controle"
	ia.arena = arena
	l.add_child(ia)
