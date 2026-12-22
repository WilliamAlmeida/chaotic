class_name CriaturaHolograma
extends Control
## A criatura escaneada em 3D em cima de um projetor ciano (Carta nova): `mostrar` troca a espécie e refaz a revelação,
## em que uma linha de luz sobe transformando o holograma na criatura (shaders/holograma_revelar.gdshader). Em headless
## (testes) não monta o 3D: é só visual.

const CENA_RETRATO := preload("res://cenas/ui/retrato_monstro.tscn")
const SHADER := preload("res://shaders/holograma_revelar.gdshader")
const RESOLUCAO := 1000
const FOV := 20.0
## Parte da imagem que a criatura ocupa e quanto ela vira de lado (rad).
const FRACAO := Vector2(0.76, 0.84)
const VIRADA := -0.5
const ATRASO := 0.35
const DURACAO := 1.3
const CIANO := Color("#46d8ff")

var _retrato: RetratoMonstro
var _imagem := TextureRect.new()
var _particulas := CPUParticles2D.new()
var _modelo: ModeloMonstro
var _revelacao: Tween
## Altura (fração da imagem) em que a criatura pisa.
var _pes := 0.92
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	_imagem.material = mat
	_imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_imagem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_imagem)
	_montar_particulas()
	if not FundoTitulo.ligado():
		return
	_retrato = CENA_RETRATO.instantiate() as RetratoMonstro
	_retrato.forcar_modelo = true
	_retrato.balancar = false
	_retrato.size = Vector2i(RESOLUCAO, RESOLUCAO)
	add_child(_retrato)
	_imagem.texture = _retrato.get_texture()


## Mostra a espécie `m` e refaz a revelação.
func mostrar(m: MonstroDados) -> void:
	if _retrato == null or m == null:
		return
	_retrato.definir(m)
	var pivo := _retrato.get_node(^"Pivo") as Node3D
	_modelo = pivo.get_child(pivo.get_child_count() - 1) as ModeloMonstro
	pivo.rotation.y = VIRADA
	_enquadrar()
	if _revelacao != null:
		_revelacao.kill()
	_definir_revelar(0.0)
	_revelacao = create_tween()
	_revelacao.tween_method(_definir_revelar, 0.0, 1.0, DURACAO).set_delay(ATRASO).set_trans(Tween.TRANS_SINE)


func _definir_revelar(v: float) -> void:
	(_imagem.material as ShaderMaterial).set_shader_parameter(&"revelar", v)


func _enquadrar() -> void:
	var direcao := Vector3.FORWARD
	var e := EnquadreCriatura.medir(_modelo, direcao, &"parado")
	var d := e.distancia(FOV, FRACAO, 1.0)
	var camera := _retrato.get_node(^"Camera") as Camera3D
	camera.fov = FOV
	camera.position = e.centro + direcao * d + Vector3.UP * d * 0.14
	camera.look_at(e.centro, Vector3.UP)
	_pes = clampf(camera.unproject_position(_modelo.global_position).y / RESOLUCAO, 0.5, 0.97)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if _modelo != null:
		_modelo.animar_mundo(Vector3.ZERO, "")
	queue_redraw()


## Projetor: anéis no chão, o cone de luz que sobe deles e um traço que gira.
func _draw() -> void:
	var lado := minf(size.x, size.y)
	var base := Vector2(size.x * 0.5, (size.y - lado) * 0.5 + lado * _pes)
	var r := Vector2(lado * 0.46, lado * 0.12)
	var pulso := 0.85 + 0.15 * sin(_t * 2.2)
	_elipse(base, r * 1.02, Color(0.02, 0.07, 0.14, 0.7))
	var topo := base.y - lado * 0.72
	for lado_x: float in [-1.0, 1.0]:
		# Duas paredes de luz, claras na borda e sumindo para o meio e para cima.
		var x := base.x + r.x * lado_x
		draw_polygon(PackedVector2Array([Vector2(x, base.y), Vector2(base.x + r.x * 0.35 * lado_x, base.y),
				Vector2(base.x + r.x * 0.45 * lado_x, topo), Vector2(x + r.x * 0.1 * lado_x, topo)]),
				PackedColorArray([Color(CIANO, 0.42 * pulso), Color(CIANO, 0.04), Color(CIANO, 0.0), Color(CIANO, 0.0)]))
	_anel(base, r, 0.0, TAU, Color(CIANO, 0.95 * pulso), 4.0)
	_anel(base, r * 0.86, 0.0, TAU, Color(CIANO, 0.4), 2.0)
	for i in 3:
		_anel(base, r * 1.1, _t * 0.8 + TAU * i / 3.0, 1.1, Color(CIANO, 0.7), 5.0)


func _elipse(c: Vector2, r: Vector2, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 48:
		pts.append(c + Vector2.from_angle(TAU * i / 48.0) * r)
	draw_colored_polygon(pts, cor)


func _anel(c: Vector2, r: Vector2, inicio: float, arco: float, cor: Color, largura: float) -> void:
	var pts := PackedVector2Array()
	for i in 41:
		pts.append(c + Vector2.from_angle(inicio + arco * i / 40.0) * r)
	draw_polyline(pts, cor, largura, true)


func _montar_particulas() -> void:
	_particulas.amount = 26
	_particulas.lifetime = 2.4
	_particulas.preprocess = 2.4
	_particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_particulas.emission_rect_extents = Vector2(230.0, 12.0)
	_particulas.direction = Vector2.UP
	_particulas.spread = 4.0
	_particulas.gravity = Vector2.ZERO
	_particulas.initial_velocity_min = 90.0
	_particulas.initial_velocity_max = 220.0
	_particulas.scale_amount_min = 3.0
	_particulas.scale_amount_max = 8.0
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	g.colors = PackedColorArray([Color(CIANO, 0.0), Color(CIANO, 0.8), Color(CIANO, 0.0)])
	_particulas.color_ramp = g
	add_child(_particulas)
	resized.connect(func() -> void: _particulas.position = Vector2(size.x * 0.5, size.y * 0.88))
