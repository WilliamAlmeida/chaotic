class_name ParticulasPoca
extends RefCounted
## Vida das poças de perigo da arena (Perigo "lava" e "agua"), só visual. CPUParticles3D: o renderer é GL
## Compatibility. As quantidades crescem com o raio da poça.
## - Lava: bolhas que incham e estouram na superfície, fagulhas finas subindo e um fio de fumaça.
## - Água: parada, só com anéis de ondulação leves. Gota só salta quando alguém pisa nela (Respingos): água calma
##   jogando gotas sozinha não faz sentido.

## Altura (m) da superfície da poça, onde nascem as bolhas e os anéis.
const SUPERFICIE := 0.07
## Fração do raio usada como área de emissão, para nada passar da moldura de pedras.
const AREA := 0.72

const LAVA_ESCURA := Color(0.95, 0.3, 0.04)
const LAVA_CLARA := Color(1.0, 0.72, 0.16)
const FUMACA := Color(0.46, 0.29, 0.25)
const AGUA_CLARA := Color(0.9, 0.98, 1.0)
const AGUA_GOTA := Color(0.55, 0.86, 1.0)

## Malhas comuns a todas as poças.
static var _bolha: ArrayMesh
static var _anel: ArrayMesh


## Cria as partículas da poça de `tipo` ("lava" ou "agua") e `raio` (m) como filhas de `pai`.
static func montar(pai: Node3D, tipo: String, raio: float) -> void:
	if tipo == "lava":
		_bolhas(pai, raio)
		_fagulhas(pai, raio)
		_fumaca(pai, raio)
	else:
		_ondulacoes(pai, raio)
		var respingos := Respingos.new()
		respingos.name = "Respingos"
		respingos.raio = raio
		pai.add_child(respingos)


## Domos de lava que incham devagar, tremem no limite e estouram.
static func _bolhas(pai: Node3D, raio: float) -> void:
	if _bolha == null:
		var c := ConstrutorMalha.new()
		c.esfera(Transform3D.IDENTITY, Vector3(1.0, 0.8, 1.0), LAVA_ESCURA, 12, 8, 0.0, null, false, LAVA_CLARA, 0.35)
		_bolha = c.malha()
	var p := _nova(pai, "Bolhas", _bolha, FormasCenario.material(true), raio, 2.5, 1.7)
	p.initial_velocity_max = 0.0
	p.gravity = Vector3.ZERO
	_curva(p, [Vector2(0.0, 0.0), Vector2(0.55, 0.75), Vector2(0.8, 0.9), Vector2(0.92, 1.15), Vector2(1.0, 0.0)])
	p.scale_amount_min = 0.1
	p.scale_amount_max = 0.24


## Riscos finos de brasa que sobem se desviando e se apagam.
static func _fagulhas(pai: Node3D, raio: float) -> void:
	var p := _nova(pai, "Fagulhas", PecasEfeito.malha_particula(&"fagulha", 0.085), PecasEfeito.mat_particula(), raio, 5.0, 1.3)
	p.particle_flag_align_y = true
	p.spread = 22.0
	p.initial_velocity_min = 0.9
	p.initial_velocity_max = 2.3
	p.gravity = Vector3(0.0, 0.3, 0.0)
	p.tangential_accel_min = -1.2
	p.tangential_accel_max = 1.2
	_curva(p, [Vector2(0.0, 1.0), Vector2(1.0, 0.2)])
	_rampa(p, Color(1.0, 0.85, 0.4), Color(1.0, 0.3, 0.05, 0.0))


## Tufos macios e escuros que sobem devagar, crescem e somem.
static func _fumaca(pai: Node3D, raio: float) -> void:
	var tufo := SphereMesh.new()
	tufo.radial_segments = 14
	tufo.rings = 7
	var p := _nova(pai, "Fumaca", tufo, FormasCenario.material_nevoa(FUMACA, 0.4, 2.0), raio * 0.7, 2.0, 2.8)
	p.spread = 12.0
	p.initial_velocity_min = 0.35
	p.initial_velocity_max = 0.7
	p.gravity = Vector3(0.12, 0.05, 0.03)
	_curva(p, [Vector2(0.0, 0.0), Vector2(0.45, 1.0), Vector2(1.0, 0.0)])
	p.scale_amount_min = 0.5
	p.scale_amount_max = 0.95


## Anéis que nascem num ponto da água, se abrem e somem.
static func _ondulacoes(pai: Node3D, raio: float) -> void:
	_criar_anel()
	var p := _nova(pai, "Ondulacoes", _anel, PecasEfeito.mat_particula(), raio, 1.4, 2.2)
	p.initial_velocity_max = 0.0
	p.gravity = Vector3.ZERO
	_curva(p, [Vector2(0.0, 0.08), Vector2(0.4, 0.68), Vector2(1.0, 1.0)])
	p.scale_amount_min = 0.22
	p.scale_amount_max = raio * (1.0 - AREA) * 0.85
	_rampa(p, Color(AGUA_CLARA, 0.6), Color(AGUA_CLARA, 0.0))


static func _criar_anel() -> void:
	if _anel == null:
		_anel = PecasEfeito.anel_plano(0.86, 32)


## Respingo no ponto `pos` (global) da água: coroa de gotas para fora e um anel que se abre. `forca` 0 a 1: do passo
## leve à queda de um salto. Some sozinho.
static func respingo(pai: Node3D, pos: Vector3, forca: float) -> void:
	_criar_anel()
	var gotas := _nova(pai, "Gotas", PecasEfeito.malha_particula(&"gota", 0.085), PecasEfeito.mat_particula(), 0.0, 0.0, 0.6)
	gotas.amount = roundi(lerpf(7.0, 22.0, forca))
	gotas.emission_ring_radius = lerpf(0.25, 0.5, forca)
	gotas.emission_ring_inner_radius = gotas.emission_ring_radius * 0.7
	gotas.particle_flag_align_y = true
	gotas.spread = 30.0
	gotas.initial_velocity_min = lerpf(1.3, 2.4, forca)
	gotas.initial_velocity_max = lerpf(2.3, 4.6, forca)
	gotas.radial_accel_min = 2.0
	gotas.radial_accel_max = 4.0
	gotas.gravity = Vector3(0.0, -9.0, 0.0)
	_curva(gotas, [Vector2(0.0, 0.7), Vector2(0.2, 1.0), Vector2(0.85, 0.8), Vector2(1.0, 0.0)])
	_rampa(gotas, AGUA_CLARA, AGUA_GOTA)
	_soltar(gotas, pos)
	var anel := _nova(pai, "Anel", _anel, PecasEfeito.mat_particula(), 0.0, 0.0, 0.8)
	anel.amount = 1
	anel.initial_velocity_max = 0.0
	anel.gravity = Vector3.ZERO
	var largura := lerpf(0.7, 1.4, forca)
	anel.scale_amount_min = largura
	anel.scale_amount_max = largura
	_curva(anel, [Vector2(0.0, 0.2), Vector2(0.4, 0.75), Vector2(1.0, 1.0)])
	_rampa(anel, Color(AGUA_CLARA, 0.95), Color(AGUA_CLARA, 0.0))
	_soltar(anel, pos)


## Transforma um emissor contínuo num estouro único no ponto dado.
static func _soltar(p: CPUParticles3D, pos: Vector3) -> void:
	p.preprocess = 0.0
	p.explosiveness = 0.95
	p.lifetime_randomness = 0.0
	p.one_shot = true
	p.global_position = Vector3(pos.x, p.global_position.y, pos.z)
	p.finished.connect(p.queue_free)
	p.restart()


## Emissor contínuo espalhado no disco da poça; `por_metro`: partículas por metro de raio.
static func _nova(pai: Node3D, nome: String, malha: Mesh, material: Material, raio: float, por_metro: float,
		vida: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = nome
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.mesh = malha
	p.material_override = material
	p.amount = maxi(2, roundi(raio * por_metro))
	p.lifetime = vida
	p.preprocess = vida
	p.lifetime_randomness = 0.3
	p.randomness = 0.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.0
	p.emission_ring_radius = raio * AREA
	p.emission_ring_inner_radius = 0.0
	p.direction = Vector3.UP
	p.position.y = SUPERFICIE
	pai.add_child(p)
	return p


static func _curva(p: CPUParticles3D, pontos: Array[Vector2]) -> void:
	var curva := Curve.new()
	curva.max_value = 1.2
	for ponto: Vector2 in pontos:
		curva.add_point(ponto)
	p.scale_amount_curve = curva


static func _rampa(p: CPUParticles3D, de: Color, ate: Color) -> void:
	var rampa := Gradient.new()
	rampa.set_color(0, de)
	rampa.set_color(1, ate)
	p.color_ramp = rampa


## Percebe quem está com os pés na água e solta os respingos: um forte ao entrar (ou cair) e um leve a cada passada.
## Só visual: não mexe em quem passa. Quem voa passa por cima da área.
class Respingos extends Area3D:
	## Distância (m) entre dois respingos de quem anda na água.
	const PASSADA := 0.9
	## Altura (m) da área: só pega os pés de quem está no chão.
	const ALTURA := 0.3
	## Velocidade de queda (m/s) que dá o respingo mais forte.
	const QUEDA_FORTE := 12.0

	var raio := 2.0
	## Onde cada corpo soltou o último respingo.
	var _ultimo: Dictionary[Node3D, Vector3] = {}

	func _ready() -> void:
		collision_layer = 0
		collision_mask = Camadas.ATORES
		monitorable = false
		var cilindro := CylinderShape3D.new()
		cilindro.radius = maxf(raio - 0.3, 0.2)
		cilindro.height = ALTURA
		var forma := CollisionShape3D.new()
		forma.shape = cilindro
		forma.position.y = ALTURA * 0.5
		add_child(forma)

	func _physics_process(_delta: float) -> void:
		atualizar(get_overlapping_bodies())

	## Solta os respingos dos `corpos` que tocam a área. Só conta quem está com o centro na água: a borda do corpo
	## encosta antes, e o respingo sairia no piso seco.
	func atualizar(corpos: Array[Node3D]) -> void:
		for corpo: Node3D in _ultimo.keys():
			if not corpos.has(corpo):
				_ultimo.erase(corpo)
		for corpo: Node3D in corpos:
			var plano := corpo.global_position - global_position
			if Vector2(plano.x, plano.z).length() > raio - 0.3:
				_ultimo.erase(corpo)
			elif not _ultimo.has(corpo):
				var queda := maxf(-(corpo as CharacterBody3D).velocity.y, 0.0) if corpo is CharacterBody3D else 0.0
				_respingar(corpo, clampf(0.35 + queda / QUEDA_FORTE, 0.0, 1.0))
			elif corpo.global_position.distance_to(_ultimo[corpo]) >= PASSADA:
				_respingar(corpo, 0.1)

	func _respingar(corpo: Node3D, forca: float) -> void:
		_ultimo[corpo] = corpo.global_position
		if is_visible_in_tree():
			ParticulasPoca.respingo(self, corpo.global_position, forca)
