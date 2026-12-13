class_name Reticulo
extends Control
## Retículo do visor do scanner (camera-terceira-pessoa.md regra 9; HUD de exploração).
## Desenhado no mesmo ponto que CameraOrbita.raio_visor() usa: centro horizontal, visor_y da altura.
## Visor [ ]: fica verde quando uma criatura está enquadrada (dá para marcar); a barra de marcação aparece embaixo
## dele enquanto enche; ao lado, o anel da recarga da pedra (provocacao-e-estimulos.md, UI Requirements).

@export var cor := Color(1, 1, 1, 0.85)
@export var cor_enquadrada := Color(0.4, 1.0, 0.55, 1.0)
@export var cor_barra := Color(0.91, 0.72, 0.35, 1.0)
## Meia largura e meia altura do visor [ ] (px).
@export var meia_largura := 26.0
@export var meia_altura := 22.0
## Largura da barra de marcação sob o visor (px).
@export var largura_barra := 130.0

var _aj: AjustesExploracao
var _provocacao: Provocacao
var _enquadrada := false
var _progresso := 0.0
var _estado: StringName = &"livre"
## Uma anciã no visor longe demais para marcar: pede para chegar mais perto.
var _ancia_longe := false


func _ready() -> void:
	_aj = Dados.ajustes(&"exploracao") as AjustesExploracao
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(false)


## Liga o visor ao Scan (enquadramento e marcação) e à Provocação (recarga da pedra). A raiz chama.
func ligar(scan: Scan, provocacao: Provocacao) -> void:
	_provocacao = provocacao
	scan.enquadramento_mudou.connect(_ao_enquadrar)
	scan.marcacao_mudou.connect(_ao_mudar_marcacao)
	scan.ancia_longe_mudou.connect(_ao_ancia_longe)
	set_process(true)


## Ponto do visor na viewport.
func ponto() -> Vector2:
	return RegrasCamera.ponto_visor(get_viewport_rect().size, _aj.visor_y)


## true com uma criatura enquadrada (visor verde).
func enquadrada() -> bool:
	return _enquadrada


func _process(_delta: float) -> void:
	queue_redraw()


func _ao_enquadrar(c: Criatura) -> void:
	_enquadrada = c != null
	queue_redraw()


func _ao_ancia_longe(c: Criatura) -> void:
	_ancia_longe = c != null
	queue_redraw()


## true quando o visor está pedindo para chegar mais perto de uma anciã.
func pedindo_perto() -> bool:
	return _ancia_longe


func _ao_mudar_marcacao(progresso: float, estado: StringName, _c: Criatura) -> void:
	_progresso = progresso
	_estado = estado
	queue_redraw()


## Visor fino (direção F + H): quatro cantos curtos e um ponto; verde com criatura enquadrada; a marcação enche um
## arco em volta do visor (no lugar da barra); ao lado, o anel da recarga da pedra.
func _draw() -> void:
	var p: Vector2 = ponto() - global_position
	var c: Color = cor_enquadrada if _enquadrada else cor
	var esp: float = 2.5 if _enquadrada else 1.5
	var aba: float = 8.0
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var q := p + Vector2(sx * meia_largura, sy * meia_altura)
			draw_polyline(PackedVector2Array([q - Vector2(sx * aba, 0.0), q, q - Vector2(0.0, sy * aba)]), c, esp, true)
	draw_circle(p, 2.0, c)
	if _ancia_longe and not _enquadrada:
		# Anciã longe: só se deixa marcar de perto (scan-por-observacao.md, regra 2).
		var fonte := get_theme_default_font()
		var texto := "chegue mais perto"
		var tam := 18
		var largura := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var em := p + Vector2(-largura * 0.5, meia_altura + 30.0)
		draw_string_outline(fonte, em, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0, 0, 0, 0.7))
		draw_string(fonte, em, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor_barra)
	if _estado == Scan.MARCANDO and _progresso > 0.0:
		# Afastado dos cantos do visor (a quina fica a hypot(meia_largura, meia_altura) do centro).
		var r: float = Vector2(meia_largura, meia_altura).length() + 14.0
		draw_arc(p, r, 0.0, TAU, 40, Color(0, 0, 0, 0.35), 4.0, true)
		draw_arc(p, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(_progresso, 0.0, 1.0), 40, cor_barra, 3.0, true)
	if _provocacao != null:
		var f: float = _provocacao.recarga_fracao()
		if f < 1.0:
			var centro := Vector2(p.x + Vector2(meia_largura, meia_altura).length() + 30.0, p.y)
			draw_arc(centro, 8.0, 0.0, TAU, 24, Color(0, 0, 0, 0.45), 4.0, true)
			draw_arc(centro, 8.0, -PI * 0.5, -PI * 0.5 + TAU * f, 24, cor_barra, 2.5, true)
