class_name HubCriatura
extends Control
## Centro do hub da Formação (Acervo B): a criatura escolhida em pé sobre um pedestal de luz, girando devagar. É o
## modelo 3D (RetratoMonstro com forcar_modelo), não a imagem gerada, que ficava pixelada ampliada (playtest de
## 2026-12-19). Nome, estado e elementos já estão no cartão 1 (Criatura), então o centro não repete nada. Sem
## criatura, só o pedestal vazio.

const CENA_RETRATO := preload("res://cenas/ui/retrato_monstro.tscn")
## Tamanho (px) da textura onde o modelo é renderizado.
const RESOLUCAO := 640
## Fração da largura do centro que o modelo ocupa (menor que o espaço todo: a criatura fica "reduzida").
const ESCALA_MODELO := 0.62
## Velocidade do giro (rad/s).
const GIRO := 0.6

var _retrato: RetratoMonstro
var _pivo: Node3D
var _cor := Tema.OURO
var _t := 0.0


func _ready() -> void:
	_garantir_retrato()


func _garantir_retrato() -> void:
	if _retrato != null:
		return
	_retrato = CENA_RETRATO.instantiate() as RetratoMonstro
	_retrato.forcar_modelo = true
	_retrato.balancar = false
	_retrato.size = Vector2i(RESOLUCAO, RESOLUCAO)
	add_child(_retrato)
	_pivo = _retrato.get_node(^"Pivo") as Node3D


## Mostra a espécie `m` (null = pedestal vazio). `_info` fica por compatibilidade: o centro não escreve mais nada.
func mostrar(m: MonstroDados, _info := "") -> void:
	_garantir_retrato()
	if m != null:
		_cor = m.cor_detalhe if m.get(&"cor_detalhe") != null else Tema.OURO
		_retrato.definir(m)
	_retrato.render_target_update_mode = SubViewport.UPDATE_ALWAYS if m != null else SubViewport.UPDATE_DISABLED
	_retrato.set_meta(&"vazio", m == null)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if _pivo != null:
		_pivo.rotation.y += GIRO * delta
	queue_redraw()


func _draw() -> void:
	var base := Vector2(size.x * 0.5, size.y * 0.86)
	var luz := Color(_cor, 1.0).lightened(0.2)
	# Pedestal: elipses com brilho que respira devagar.
	var pulso := 0.85 + 0.15 * sin(_t * 1.6)
	Tema.brilho_radial(self, base + Vector2(0.0, -size.y * 0.34), size.x * 0.42, Color(luz, 0.22 * pulso), 14)
	_elipse(base + Vector2(0.0, 10.0), Vector2(250.0, 62.0), Color(0, 0, 0, 0.45))
	_elipse(base, Vector2(236.0, 54.0), Color("#1a2638"))
	_elipse(base + Vector2(0.0, -6.0), Vector2(222.0, 46.0), Color("#243552"))
	_anel(base + Vector2(0.0, -6.0), Vector2(222.0, 46.0), Color(Tema.OURO, 0.9), 3.0)
	_anel(base + Vector2(0.0, -6.0), Vector2(180.0, 36.0), Color(luz, 0.55 * pulso), 2.0)
	if _retrato != null and not bool(_retrato.get_meta(&"vazio", true)):
		# O modelo em pé com os pés perto do meio do pedestal.
		var lado := minf(size.x * ESCALA_MODELO, base.y)
		draw_texture_rect(_retrato.get_texture(), Rect2(base.x - lado * 0.5, base.y - lado * 0.92, lado, lado), false)


func _elipse(c: Vector2, r: Vector2, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * float(i) / 48.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, cor)


func _anel(c: Vector2, r: Vector2, cor: Color, largura: float) -> void:
	var pts := PackedVector2Array()
	for i in 49:
		var a := TAU * float(i) / 48.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_polyline(pts, cor, largura, true)
