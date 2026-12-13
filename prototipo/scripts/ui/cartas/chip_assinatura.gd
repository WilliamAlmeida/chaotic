class_name ChipAssinatura
extends Control
## Habilidade inata (E/F; LT/L3) ao lado da mão (cena cartas/chip_assinatura.tscn), como medalhão redondo (direção
## A + C do HUD da luta): ícone do arquétipo na cor do elemento, anel da recarga com os segundos, anel ciano quando
## pronta e o glifo do botão embaixo. Base 110x110 px.

const BASE := Vector2(110, 110)
const FONTE_NOME := 22
const FONTE_MINIMA := 21
const FONTE_DANO := 38
const FONTE_CHIP := 21
const FONTE_TECLA := 26
const FONTE_SEGUNDOS := 36

var poder: PoderDados
var tecla := "E"
## Ação do Input Map (rede_assinatura_1/2): o glifo embaixo do medalhão.
var acao: StringName = &"":
	set(v):
		acao = v
		if _glifo != null:
			_glifo.acao = v
var _glifo: GlifoBotao
var dono: Lutador
var alvo: Lutador
var pronta := true
var bloqueada := false
var restante := 0.0
var progresso := 1.0
var cantico := false

var _brilho := 0.0
var _t := 0.0
var _desenhado: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glifo = GlifoBotao.criar(acao if acao != &"" else &"rede_assinatura_1", 24.0)
	add_child(_glifo)


## Atualiza a assinatura; acende o brilho quando ela acabou de ficar pronta.
func atualizar(p: PoderDados, p_pronta: bool, p_bloqueada: bool, p_restante: float, p_progresso: float) -> void:
	if p_pronta and not pronta and poder == p:
		_brilho = 1.0
	poder = p
	pronta = p_pronta
	bloqueada = p_bloqueada
	restante = p_restante
	progresso = p_progresso
	var chave := [p, p_pronta, p_bloqueada, snappedf(p_restante, 0.1), tecla, LeituraCarta.condicao_ativa(p, dono, alvo, cantico)]
	if chave != _desenhado:
		_desenhado = chave
		queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if _glifo != null:
		_glifo.position = posicao_glifo(size, _glifo.size)
	if _brilho > 0.0 or (pronta and not bloqueada):
		_brilho = maxf(0.0, _brilho - delta * 1.6)
		queue_redraw()


func _draw() -> void:
	if poder == null:
		return
	var cs := DesenhoPoder.cores(poder)
	var cor: Color = cs[1]
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 6.0
	var tex := ArteHud.poder(poder)
	medalhao(self, c, r, cor, pronta, bloqueada, progresso, restante, _brilho, _t, tex)
	if tex == null:
		DesenhoPoder.arquetipo(self, c, r * 0.4, poder, not pronta)
	if not pronta:
		_segundos(self, c, restante)


## Medalhão redondo das habilidades da luta (inatas, equipamento, esquiva): disco de vidro, borda dourada, anel da
## recarga; pronto, anel ciano com brilho que pulsa logo que fica pronto. O ícone é desenhado por quem chama.
static func medalhao(ci: CanvasItem, c: Vector2, r: float, cor: Color, p_pronta: bool, p_bloqueada: bool, p_progresso: float,
		_p_restante: float, brilho: float, t: float, arte: Texture2D = null) -> void:
	var aro := ArteHud.kit("medalhao")
	if aro != null:
		ci.draw_texture_rect(aro, Rect2(c - Vector2(r, r) * 1.08, Vector2(r, r) * 2.16), false)
	else:
		ci.draw_circle(c, r + 3.0, Color(ConstrutorTema.CONTORNO, 0.7))
		ci.draw_circle(c, r, Color(ConstrutorTema.AZUL_NOITE, 0.82))
		ci.draw_circle(c, r * 0.78, Color(cor, 0.18 if p_pronta else 0.08))
	if arte != null:
		var tom := Color.WHITE if p_pronta else Color(0.5, 0.52, 0.58)
		ArteHud.circulo(ci, arte, c, r * 0.8, tom)
	if p_pronta and not p_bloqueada:
		var pulso: float = 0.5 + 0.5 * sin(t * 4.0)
		ci.draw_arc(c, r + 1.0, 0.0, TAU, 48, Color(ConstrutorTema.CIANO, 0.25 + 0.25 * pulso * brilho), 10.0, true)
		ci.draw_arc(c, r, 0.0, TAU, 48, ConstrutorTema.CIANO, 3.5, true)
	else:
		ci.draw_arc(c, r, 0.0, TAU, 48, Color(Tema.OURO, 0.35), 2.5, true)
		if not p_pronta:
			ci.draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(p_progresso, 0.0, 1.0), 48, Tema.OURO, 3.5, true)
		if p_bloqueada:
			ci.draw_arc(c, r, 0.0, TAU, 48, DesenhoPoder.COR_BLOQUEIO, 3.0, true)


static func _segundos(ci: CanvasItem, c: Vector2, restante_s: float) -> void:
	Tema.texto(ci, Tema.fonte("numero"), Vector2(c.x - 40.0, c.y + 34.0), LeituraCarta.segundos(restante_s) + "s", 20,
			DesenhoPoder.COR_RECARGA, 80.0, HORIZONTAL_ALIGNMENT_CENTER, 4)


## Posição do glifo do botão num medalhão: centrado na borda de baixo do aro (metade dentro, metade fora).
static func posicao_glifo(tamanho: Vector2, glifo: Vector2) -> Vector2:
	var r := minf(tamanho.x, tamanho.y) * 0.5 - 6.0
	return tamanho * 0.5 + Vector2(-glifo.x * 0.5, r - glifo.y * 0.5)
