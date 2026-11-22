class_name Tempestade
extends Node3D
## Relâmpagos da arena (só visual): de tempos em tempos acende um raio distante e faz a luz do
## Sol piscar. Não causa dano nem mexe na luta; usa um gerador próprio com semente fixa e não
## roda em modo headless (testes e simulação).

@export var caminho_sol := NodePath("../Sol")
@export var cor := Color(0.82, 0.92, 1.0)
@export var semente := 7
@export_group("Ritmo (s)")
@export var intervalo_min := 3.5
@export var intervalo_max := 9.0
@export_group("Onde cai (m do centro)")
@export var distancia_min := 80.0
@export var distancia_max := 140.0
## Quanto a energia do Sol sobe no clarão.
@export var forca_clarao := 1.8

var _gerador := RandomNumberGenerator.new()
var _raio: PropCenario
var _sol: DirectionalLight3D
var _energia_base := 1.0
var _espera := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	_gerador.seed = semente
	_espera = _gerador.randf_range(1.0, intervalo_min)
	_sol = get_node_or_null(caminho_sol) as DirectionalLight3D
	if _sol:
		_energia_base = _sol.light_energy
	_raio = PropCenario.new()
	_raio.forma = "relampago"
	_raio.cor_c = cor
	_raio.contorno = false
	_raio.forca_emissao = 6.0
	_raio.visible = false
	add_child(_raio)


func _process(delta: float) -> void:
	_espera -= delta
	if _espera <= 0.0:
		_espera = _gerador.randf_range(intervalo_min, intervalo_max)
		disparar()


## Cai um raio agora, num ponto sorteado do horizonte (ou no ângulo dado, em radianos).
func disparar(angulo := INF) -> void:
	if _raio == null:
		return
	var ang := _gerador.randf() * TAU if is_inf(angulo) else angulo
	var distancia := _gerador.randf_range(distancia_min, distancia_max)
	_raio.position = Vector3(cos(ang) * distancia, 0.0, sin(ang) * distancia)
	_raio.rotation.y = _gerador.randf() * TAU
	var tw := create_tween()
	tw.tween_callback(_clarao.bind(true))
	tw.tween_interval(0.1)
	tw.tween_callback(_clarao.bind(false))
	tw.tween_interval(0.07)
	tw.tween_callback(_clarao.bind(true))
	tw.tween_interval(0.16)
	tw.tween_callback(_clarao.bind(false))


func _clarao(aceso: bool) -> void:
	_raio.visible = aceso
	if _sol:
		_sol.light_energy = _energia_base + (forca_clarao if aceso else 0.0)
