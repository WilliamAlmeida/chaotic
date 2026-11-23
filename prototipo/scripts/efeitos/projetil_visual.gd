class_name ProjetilVisual
extends Node3D
## Golpe só de aparência no mundo (poder de criatura pelo ExecutorPoder): um projétil ou uma investida que corre
## em linha reta por `distancia` metros e termina no impacto do VisualPoder. Sem colisão e sem dano.

## Rumo atual (o CorpoProjetil lê este campo para se orientar).
var direcao := Vector3.FORWARD

var _vis: VisualPoder
var _cor := Color.WHITE
var _velocidade := 20.0
var _restante := 0.0
var _investida := false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Projétil: corpo e rastro do VisualPoder; anda `distancia` m a `velocidade` m/s.
func iniciar(vis: VisualPoder, cor: Color, raio: float, rumo: Vector3, velocidade: float, distancia: float) -> void:
	_vis = vis
	_cor = cor
	direcao = rumo.normalized()
	_velocidade = velocidade
	_restante = distancia
	EfeitoPoder.montar_projetil(self, vis, cor, raio)


## Investida: só os rastros e a peça do corpo, sem lutador.
func iniciar_investida(vis: VisualPoder, cor: Color, rumo: Vector3, distancia: float) -> void:
	_vis = vis
	_cor = cor
	_investida = true
	direcao = rumo.normalized()
	_velocidade = 20.0
	_restante = distancia
	EfeitoPoder.arrancada(self, vis, cor, direcao, distancia / _velocidade, 1.0)


func _process(delta: float) -> void:
	var passo: float = minf(_velocidade * delta, _restante)
	global_position += direcao * passo
	_restante -= passo
	if _restante <= 0.0:
		var pai := get_parent()
		if _investida:
			EfeitoPoder.impacto_investida(pai, global_position + Vector3(0, 1.0, 0), direcao, _vis, _cor, 1.0)
		else:
			EfeitoPoder.impacto_projetil(pai, global_position, _vis, _cor, direcao)
		queue_free()
