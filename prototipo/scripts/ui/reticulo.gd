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
@export var meia_largura := 30.0
@export var meia_altura := 22.0
## Largura da barra de marcação sob o visor (px).
@export var largura_barra := 130.0

var _aj: AjustesExploracao
var _provocacao: Provocacao
var _enquadrada := false
var _progresso := 0.0
var _estado: StringName = &"livre"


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


func _ao_mudar_marcacao(progresso: float, estado: StringName, _c: Criatura) -> void:
	_progresso = progresso
	_estado = estado
	queue_redraw()


func _draw() -> void:
	var p: Vector2 = ponto() - global_position
	var c: Color = cor_enquadrada if _enquadrada else cor
	var esp: float = 4.0 if _enquadrada else 2.5
	var aba: float = 9.0
	for lado: float in [-1.0, 1.0]:
		var x: float = p.x + lado * meia_largura
		draw_polyline(PackedVector2Array([
			Vector2(x - lado * aba, p.y - meia_altura), Vector2(x, p.y - meia_altura),
			Vector2(x, p.y + meia_altura), Vector2(x - lado * aba, p.y + meia_altura),
		]), c, esp, true)
	draw_circle(p, 2.5, c)
	if _estado == Scan.MARCANDO and _progresso > 0.0:
		var r := Rect2(p.x - largura_barra * 0.5, p.y + meia_altura + 12.0, largura_barra, 10.0)
		draw_rect(r.grow(2.0), Color(0, 0, 0, 0.65))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(_progresso, 0.0, 1.0), r.size.y)), cor_barra)
	if _provocacao != null:
		var f: float = _provocacao.recarga_fracao()
		if f < 1.0:
			var centro := Vector2(p.x + meia_largura + 26.0, p.y)
			draw_arc(centro, 10.0, 0.0, TAU, 24, Color(0, 0, 0, 0.55), 5.0, true)
			draw_arc(centro, 10.0, -PI * 0.5, -PI * 0.5 + TAU * f, 24, cor_barra, 3.0, true)
