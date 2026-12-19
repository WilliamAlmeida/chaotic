class_name CartaVisual
extends Control
## Carta grande (cena carta.tscn): ponto de entrada único para monstro, equipamento, Cântico, Local e ataque.
## Guarda o estado (seleção, hover, foco, recarga) e a entrada; o desenho de cada tipo fica num script próprio
## em scripts/ui/cartas/ (DesenhoCartaMonstro, DesenhoCartaEquipamento, DesenhoCartaCantico, DesenhoCartaLocal,
## DesenhoCartaAtaque), com as peças comuns em PartesCarta. Se existir res://arte/cartas/<id>.png, ele
## substitui a arte procedural. A mão da luta usa CartaMao (cartas/carta_mao.tscn), mais compacta.

signal clicada(carta: CartaVisual)

const BASE_RETRATO := Vector2(280, 420)
const BASE_ATAQUE := Vector2(240, 300)
## Proporção da miniatura (só moldura e arte), usada nos slots compactos da Tela da pasta.
const BASE_MINIATURA := Vector2(280, 176)
const CENA_RETRATO := preload("res://cenas/ui/retrato_monstro.tscn")

@export_enum("monstro", "equipamento", "cantico", "local", "ataque") var tipo := "monstro"
## MonstroDados, EquipamentoDados, CanticoDados, LocalDados ou PoderDados.
## Local null = verso "Local sorteado"; Ataque null = espaço vazio.
var recurso: Resource
## Carta de monstro escaneada (opcional): mostra os números dela e o estado (normal, auge, ferida).
var scan: ScanDados:
	set(valor):
		scan = valor
		queue_redraw()
## Os estados redesenham a carta só quando mudam.
var selecionada := false:
	set(valor):
		if valor != selecionada:
			selecionada = valor
			queue_redraw()
var desabilitada := false:
	set(valor):
		if valor != desabilitada:
			desabilitada = valor
			queue_redraw()
## 0..1; abaixo de 1 mostra o estado "recarregando".
var progresso := 1.0:
	set(valor):
		if valor != progresso:
			progresso = valor
			queue_redraw()
## Contexto da luta (acende elementos e condições): o monstro que usa a carta e o alvo.
var dono: Lutador
var alvo: Lutador
## Contexto do loadout: elementos do monstro escolhido.
var elementos_dono: Array = []
## Carta clicável e focável (mouse, teclado e controle: A/Enter na carta focada vale o clique).
@export var interativa := false:
	set(valor):
		interativa = valor
		_aplicar_interativa()
## Miniatura: desenha só a moldura e a arte, sem os textos da carta (Equipamento e Local nos slots da pasta).
@export var miniatura := false

## Tamanho de desenho da carta (a carta é escalada para caber no Control).
var base := BASE_RETRATO
## Arte final (res://arte/cartas/<id>.png), resolvida em definir().
var arte: Texture2D

var _hover := false
## Juice (AjustesJuice, Interface): quanto a carta está em destaque (0 a 1; mouse ou foco) e o clique (1 → 0).
var _destaque := 0.0
var _clique := 0.0
var _pulso := 0.0
## Brilho de "carta pronta" (1 → 0), aceso por pulsar().
var _brilho_pronta := 0.0
var _retrato: RetratoMonstro


## Mostra o recurso `novo` como carta do tipo `novo_tipo`.
func definir(novo_tipo: String, novo: Resource) -> void:
	tipo = novo_tipo
	recurso = novo
	base = BASE_ATAQUE if tipo == "ataque" else BASE_RETRATO
	if miniatura:
		base = BASE_MINIATURA
	arte = null
	if recurso:
		var caminho := "res://arte/cartas/%s.png" % recurso.get("id")
		if ResourceLoader.exists(caminho):
			arte = load(caminho)
	if recurso is MonstroDados:
		if _retrato == null:
			_retrato = CENA_RETRATO.instantiate()
			add_child(_retrato)
		_retrato.definir(recurso)
	queue_redraw()


## Retrato 3D do monstro (ViewportTexture), ou null.
func retrato() -> RetratoMonstro:
	return _retrato


## Fase do pulso da seleção (radianos).
func pulso() -> float:
	return _pulso


## Mouse sobre a carta.
func em_hover() -> bool:
	return _hover


func _ready() -> void:
	_aplicar_interativa()
	mouse_entered.connect(func(): _hover = true; queue_redraw())
	mouse_exited.connect(func(): _hover = false; queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## Só a carta interativa recebe mouse e foco (o foco do controle anda por ela com setas/D-pad).
func _aplicar_interativa() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP if interativa else Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_ALL if interativa else Control.FOCUS_NONE
	if not interativa and has_focus():
		release_focus()


func _gui_input(event: InputEvent) -> void:
	var botao := event as InputEventMouseButton
	if interativa and botao and botao.pressed and botao.button_index == MOUSE_BUTTON_LEFT:
		_clique = 1.0
		clicada.emit(self)
		accept_event()
	elif interativa and has_focus() and event.is_action_pressed(&"ui_accept"):
		# Controle/teclado (ADR-0006): A/Enter na carta focada vale o clique.
		_clique = 1.0
		clicada.emit(self)
		accept_event()


## Só a carta selecionada anima (brilho pulsante). O retrato 3D é uma ViewportTexture:
## ela se atualiza sozinha, sem redesenhar a carta.
func _process(delta: float) -> void:
	var aj := AjustesJuice.padrao()
	var alvo := 1.0 if interativa and not desabilitada and (_hover or has_focus()) else 0.0
	if not is_equal_approx(_destaque, alvo):
		_destaque = aproximar(_destaque, alvo, aj.carta_k, delta)
		queue_redraw()
	if _clique > 0.0:
		_clique = maxf(0.0, _clique - delta / maxf(aj.clique_duracao, 0.01))
		queue_redraw()
	if selecionada:
		_pulso += delta * 3.0
		queue_redraw()
	if _brilho_pronta > 0.0:
		_brilho_pronta = maxf(0.0, _brilho_pronta - delta * 1.8)
		queue_redraw()


## Quanto a carta está em destaque agora (0 a 1; testes e capturas).
func destaque() -> float:
	return _destaque


## Aproxima `de` de `ate` com velocidade `k` (1/s), e encosta quando falta menos de 0,001.
static func aproximar(de: float, ate: float, k: float, delta: float) -> float:
	var v := lerpf(de, ate, 1.0 - exp(-k * delta))
	return ate if absf(v - ate) < 0.001 else v


## Escala (fator), inclinação (rad) e subida (px, negativa = para cima) da carta para um destaque e um clique.
static func pose(destaque_: float, clique: float, aj: AjustesJuice) -> Vector3:
	var escala := 1.0 + aj.carta_crescer * destaque_ - aj.clique_afundar * sin(clampf(clique, 0.0, 1.0) * PI)
	return Vector3(escala, -deg_to_rad(aj.carta_inclinar) * destaque_, -aj.carta_subir * destaque_)


## Pulso de "carta pronta": a carta salta um pouco e acende um contorno dourado que some.
func pulsar() -> void:
	_brilho_pronta = 1.0
	queue_redraw()


func _draw() -> void:
	var s := minf(size.x / base.x, size.y / base.y)
	# Destaque e clique (juice): a carta sobe, inclina e cresce em volta do centro; o clique a afunda um instante.
	var p := pose(_destaque, _clique, AjustesJuice.padrao())
	s *= p.x * (1.0 + 0.08 * _brilho_pronta)
	var centro := size / 2.0 + Vector2(0.0, p.z)
	draw_set_transform(centro - (base * s / 2.0).rotated(p.y), p.y, Vector2(s, s))
	if miniatura:
		if recurso is EquipamentoDados:
			DesenhoCartaEquipamento.miniatura(self)
		elif recurso is LocalDados:
			DesenhoCartaLocal.miniatura(self)
		else:
			DesenhoCartaAtaque.vazia(self)
	else:
		match tipo:
			"monstro":
				DesenhoCartaMonstro.desenhar(self)
			"equipamento":
				DesenhoCartaEquipamento.desenhar(self)
			"cantico":
				DesenhoCartaCantico.desenhar(self)
			"local":
				DesenhoCartaLocal.desenhar(self)
			"ataque":
				DesenhoCartaAtaque.desenhar(self)
	if desabilitada:
		draw_style_box(Tema.caixa(Color(0.07, 0.09, 0.13, 0.62), Color(0, 0, 0, 0), 0, 16), Rect2(Vector2.ZERO, base))
	if progresso < 1.0:
		_sobreposicao_recarga()
	if _brilho_pronta > 0.0:
		# Em degraus: Tema.caixa guarda cada combinação de cores em cache.
		var b := snappedf(_brilho_pronta, 0.1)
		draw_style_box(Tema.caixa(Color(1, 1, 1, 0.22 * b), Color(Tema.OURO_CLARO, b), 5, 18,
			Color(Tema.OURO, 0.75 * b), 16), Rect2(Vector2(-4, -4), base + Vector2(8, 8)))
	if has_focus():
		# Foco do controle (tela-da-pasta regra 3): contorno dourado.
		draw_style_box(Tema.caixa(Color(0, 0, 0, 0), Tema.OURO_CLARO, 5, 18), Rect2(Vector2(-5, -5), base + Vector2(10, 10)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Cântico ligado nos AjustesCombate (false no MVP, A4): esconde o texto das condições que dependem dele.
static func cantico_habilitado() -> bool:
	var aj := Dados.ajustes(&"combate") as AjustesCombate
	return aj != null and aj.cantico_habilitado


func _sobreposicao_recarga() -> void:
	draw_style_box(Tema.caixa(Color(0.03, 0.04, 0.07, 0.62), Color(0, 0, 0, 0), 0, 16), Rect2(Vector2.ZERO, base))
	var c := Vector2(base.x / 2.0, base.y * 0.4)
	var r := minf(base.x, base.y) * 0.2
	DesenhoPoder.relogio_radial(self, c, r, progresso, r * 0.22)
	Tema.texto(self, Tema.fonte("numero"), Vector2(0, c.y + r * 0.35), "%d%%" % int(progresso * 100.0), int(r * 0.8), Tema.TEXTO,
		base.x, HORIZONTAL_ALIGNMENT_CENTER, 4)
