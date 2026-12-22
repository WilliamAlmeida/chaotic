class_name ParticulasAmbiente
extends CPUParticles3D
## Partículas de ambiente da arena (cena particulas_ambiente.tscn), por tema: brasas, folhas,
## vaga-lumes, areia soprando, chuva... CPUParticles3D porque o renderer é GL Compatibility
## (mesmo padrão de cenas/efeitos/faiscas.tscn). Só visual: não entra na lógica da luta e não
## emite em modo headless (testes e simulação).

## Quantidade padrão por tema (o total por arena fica em poucas centenas).
const QUANTIDADES := {"brasas": 90, "cinzas": 70, "folhas": 55, "vagalumes": 45, "areia": 110, "chuva": 160,
	"centelhas": 36, "poeira": 60, "maresia": 70, "dados": 70}

@export_enum("brasas", "cinzas", "folhas", "vagalumes", "areia", "chuva", "centelhas", "poeira", "maresia", "dados") var tema := "brasas"
## Cor das partículas (alfa 0 = padrão do tema).
@export var cor := Color(0, 0, 0, 0)
## 0 = padrão do tema.
@export_range(0, 300) var quantidade := 0
## Meio lado (m) da área coberta, centrada neste nó.
@export var raio := 25.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		emitting = false
		return
	_configurar()


func _configurar() -> void:
	local_coords = false
	amount = quantidade if quantidade > 0 else int(QUANTIDADES.get(tema, 60))
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	explosiveness = 0.0
	randomness = 0.6
	var padrao := Color.WHITE
	match tema:
		"brasas":
			padrao = Color(1.0, 0.68, 0.22)
			_caixa(0.6, 0.4)
			# Riscos finos virados para onde sobem, no estilo das fagulhas da poça de lava (ParticulasPoca).
			_malha_caixa(Vector3(0.035, 0.26, 0.035))
			_sumir_perto()
			_movimento(Vector3.UP, 30.0, 1.0, 2.8, Vector3(0.3, 0.5, 0.0), 6.0)
			_tamanho(0.6, 1.4, true)
			particle_flag_align_y = true
			tangential_accel_min = -0.9
			tangential_accel_max = 0.9
			color_ramp = _rampa_brasa()
		"cinzas":
			padrao = Color(0.55, 0.5, 0.5, 0.8)
			_caixa(9.0, 1.0)
			_movimento(Vector3.DOWN, 40.0, 0.3, 0.9, Vector3(0.25, -0.25, 0.1), 9.0)
			_tamanho(0.8, 1.8, false)
		"folhas":
			padrao = Color(0.55, 0.75, 0.25)
			_caixa(10.0, 1.0)
			_malha_caixa(Vector3(0.24, 0.02, 0.13))
			_movimento(Vector3(1.0, -0.4, 0.3), 50.0, 0.5, 1.6, Vector3(0.4, -0.7, 0.0), 10.0)
			_tamanho(0.8, 1.5, false)
			angle_min = 0.0
			angle_max = 360.0
			angular_velocity_min = -160.0
			angular_velocity_max = 160.0
			tangential_accel_min = -0.5
			tangential_accel_max = 0.5
			hue_variation_min = -0.06
			hue_variation_max = 0.08
		"vagalumes":
			padrao = Color(0.85, 1.0, 0.4)
			_caixa(1.8, 1.4)
			_movimento(Vector3.UP, 180.0, 0.15, 0.55, Vector3.ZERO, 5.0)
			_tamanho(1.3, 2.4, false)
			_piscar()
		"areia":
			padrao = Color(0.98, 0.86, 0.6, 0.75)
			_caixa(1.3, 1.2)
			_malha_caixa(Vector3(0.03, 0.7, 0.03))
			_movimento(Vector3(1.0, 0.03, 0.35), 6.0, 7.0, 12.0, Vector3.ZERO, 2.4)
			_tamanho(0.8, 1.6, false)
			particle_flag_align_y = true
		"chuva":
			padrao = Color(0.72, 0.85, 1.0, 0.55)
			_caixa(13.0, 0.5)
			_malha_caixa(Vector3(0.025, 0.9, 0.025))
			_movimento(Vector3(0.12, -1.0, 0.05), 2.0, 20.0, 26.0, Vector3.ZERO, 0.62)
			_tamanho(0.8, 1.3, false)
			particle_flag_align_y = true
		"centelhas":
			padrao = Color(0.6, 0.95, 1.0)
			_caixa(2.5, 2.0)
			_movimento(Vector3.UP, 180.0, 1.5, 4.5, Vector3(0.0, -4.0, 0.0), 0.55)
			_tamanho(0.9, 1.9, true)
			explosiveness = 0.35
		"poeira":
			padrao = Color(0.95, 0.9, 0.78, 0.6)
			_caixa(2.5, 2.2)
			_movimento(Vector3(1.0, 0.1, 0.2), 60.0, 0.2, 0.8, Vector3(0.0, 0.05, 0.0), 9.0)
			_tamanho(0.9, 2.0, false)
			_piscar()
		"maresia":
			padrao = Color(0.92, 0.98, 1.0, 0.85)
			emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			emission_ring_axis = Vector3.UP
			emission_ring_height = 0.3
			emission_ring_radius = raio
			emission_ring_inner_radius = raio - 2.5
			_movimento(Vector3.UP, 28.0, 3.0, 6.5, Vector3(0.0, -7.0, 0.0), 1.5)
			_tamanho(1.0, 2.2, true)
		"dados":
			padrao = Color(0.45, 0.9, 1.0, 0.8)
			_caixa(0.5, 0.5)
			_malha_caixa(Vector3(0.1, 0.1, 0.02))
			_movimento(Vector3.UP, 4.0, 0.5, 1.4, Vector3.ZERO, 7.0)
			_tamanho(0.8, 1.8, false)
			_piscar()
	color = cor if cor.a > 0.0 else padrao
	if color_ramp == null:
		var rampa := Gradient.new()
		rampa.set_color(0, Color(1, 1, 1, 1))
		rampa.set_color(1, Color(1, 1, 1, 0))
		color_ramp = rampa
	preprocess = lifetime
	emitting = true


## Caixa de emissão: `raio` nos lados, `meia_altura` na vertical, centro a `y` acima do nó.
func _caixa(y: float, meia_altura: float) -> void:
	emission_box_extents = Vector3(raio, meia_altura, raio)
	position.y += y


func _movimento(direcao: Vector3, abertura: float, vel_min: float, vel_max: float, gravidade: Vector3, vida: float) -> void:
	direction = direcao.normalized()
	spread = abertura
	initial_velocity_min = vel_min
	initial_velocity_max = vel_max
	gravity = gravidade
	lifetime = vida


func _tamanho(minimo: float, maximo: float, encolhe: bool) -> void:
	scale_amount_min = minimo
	scale_amount_max = maximo
	if encolhe:
		var curva := Curve.new()
		curva.add_point(Vector2(0.0, 1.0))
		curva.add_point(Vector2(1.0, 0.15))
		scale_amount_curve = curva


## Acende e apaga ao longo da vida (vaga-lume, poeira na luz).
func _piscar() -> void:
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1, 1, 1, 0))
	rampa.set_color(1, Color(1, 1, 1, 0))
	rampa.add_point(0.3, Color(1, 1, 1, 1))
	rampa.add_point(0.7, Color(1, 1, 1, 1))
	color_ramp = rampa


## Troca a bolinha padrão por uma caixa (folha, risco de chuva), com o mesmo material.
func _malha_caixa(tamanho: Vector3) -> void:
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	caixa.material = mesh.surface_get_material(0)
	mesh = caixa


## Apaga as partículas coladas na câmera, que virariam um borrão grande na tela.
func _sumir_perto() -> void:
	var material := (mesh.surface_get_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 1.0
	material.distance_fade_max_distance = 3.5
	(mesh as PrimitiveMesh).material = material


## Brasa: nasce clara, esfria para o vermelho e se apaga (multiplica a cor do tema).
func _rampa_brasa() -> Gradient:
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	rampa.set_color(1, Color(0.8, 0.25, 0.2, 0.0))
	rampa.add_point(0.5, Color(1.0, 0.7, 0.5, 1.0))
	return rampa
