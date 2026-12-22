class_name HubCriatura
extends Control
## Centro do hub da Formação (Acervo B): a criatura escolhida em pé sobre um pedestal, parada e virada um pouco de
## lado (pedido de 2026-12-20: sem girar e sem a luz de fundo). É o
## modelo 3D (RetratoMonstro com forcar_modelo), não a imagem gerada, que ficava pixelada ampliada (playtest de
## 2026-12-19). Nome, estado e elementos já estão no cartão 1 (Criatura), então o centro não repete nada. Sem
## criatura, só o pedestal vazio.

const CENA_RETRATO := preload("res://cenas/ui/retrato_monstro.tscn")
## Tamanho (px) da textura onde o modelo é renderizado.
const RESOLUCAO := 640
## Fração da largura do centro que o modelo ocupa (menor que o espaço todo: a criatura fica "reduzida").
const ESCALA_MODELO := 0.62
## Quanto a criatura fica virada para o lado (rad; 0 = de frente).
const VIRADA := 0.5
## Folga (fração da imagem) embaixo dos pés, para a sola não cortar na borda da textura.
const FOLGA_PES := 0.04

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
		_enquadrar.call_deferred()
	_retrato.render_target_update_mode = SubViewport.UPDATE_ALWAYS if m != null else SubViewport.UPDATE_DISABLED
	_retrato.set_meta(&"vazio", m == null)
	queue_redraw()


## Põe o modelo de pé sobre o eixo do giro e enquadra igual para toda espécie (pedido de 2026-12-20: algumas
## criaturas ficavam fora da base). Mede a caixa das malhas, centra o modelo em X/Z com os pés em Y = 0 e usa
## câmera ortográfica de frente, com os pés a FOLGA_PES da borda de baixo; o _draw põe essa borda na base.
func _enquadrar() -> void:
	if _pivo == null or _pivo.get_child_count() == 0:
		return
	var modelo := _pivo.get_child(0) as Node3D
	if modelo == null:
		return
	_pivo.rotation.y = 0.0
	modelo.position = Vector3.ZERO
	var caixa := caixa_das_malhas(modelo, _pivo)
	if caixa.size == Vector3.ZERO:
		_pivo.rotation.y = VIRADA
		return
	var centro := caixa.get_center()
	modelo.position = Vector3(-centro.x, -caixa.position.y, -centro.z)
	_pivo.rotation.y = VIRADA
	# Virada, a largura pode chegar à diagonal da base; a altura é a da caixa.
	var largura := Vector2(caixa.size.x, caixa.size.z).length()
	var lado := maxf(caixa.size.y, largura) / (1.0 - 2.0 * FOLGA_PES)
	var camera := _retrato.get_node(^"Camera") as Camera3D
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = lado
	camera.position = Vector3(0.0, lado * (0.5 - FOLGA_PES), -lado * 3.0)
	camera.look_at(Vector3(0.0, lado * (0.5 - FOLGA_PES), 0.0), Vector3.UP)
	camera.far = lado * 10.0


## Caixa (AABB) de todas as malhas debaixo de `no`, no espaço de `referencia`.
static func caixa_das_malhas(no: Node, referencia: Node3D) -> AABB:
	var total := AABB()
	var primeira := true
	var inversa := referencia.global_transform.affine_inverse()
	for mi: Node in no.find_children("*", "MeshInstance3D", true, false):
		var malha := mi as MeshInstance3D
		if malha.mesh == null or not malha.visible:
			continue
		var c := (inversa * malha.global_transform) * malha.get_aabb()
		total = c if primeira else total.merge(c)
		primeira = false
	return total


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var base := Vector2(size.x * 0.5, size.y * 0.86)
	var luz := Color(_cor, 1.0).lightened(0.2)
	# Pedestal: elipses com brilho que respira devagar.
	var pulso := 0.85 + 0.15 * sin(_t * 1.6)
	_elipse(base + Vector2(0.0, 10.0), Vector2(250.0, 62.0), Color(0, 0, 0, 0.45))
	_elipse(base, Vector2(236.0, 54.0), Color("#1a2638"))
	_elipse(base + Vector2(0.0, -6.0), Vector2(222.0, 46.0), Color("#243552"))
	_anel(base + Vector2(0.0, -6.0), Vector2(222.0, 46.0), Color(Tema.OURO, 0.9), 3.0)
	_anel(base + Vector2(0.0, -6.0), Vector2(180.0, 36.0), Color(luz, 0.55 * pulso), 2.0)
	if _retrato != null and not bool(_retrato.get_meta(&"vazio", true)):
		# Os pés (a FOLGA_PES da borda de baixo da imagem) no meio do topo do pedestal.
		var lado := minf(size.x * ESCALA_MODELO, base.y)
		var pes := base.y - 6.0
		draw_texture_rect(_retrato.get_texture(), Rect2(base.x - lado * 0.5, pes - lado * (1.0 - FOLGA_PES), lado,
				lado), false)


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
