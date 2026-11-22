class_name Faiscas
extends CPUParticles3D
## Partículas simples (cena faiscas.tscn). CPUParticles3D porque o renderer é GL Compatibility.
## Dois usos: estouro no impacto (estourar) e rastro contínuo de projétil (rastrear).
## Só visual: o gerador interno das partículas não entra na lógica da luta.

const COR_NEUTRA := Color(1.0, 0.82, 0.25)


## Estouro único na cor do elemento; some sozinho.
func estourar(cor: Color, quantidade: int, forca: float, duracao: float) -> void:
	_comum(cor)
	amount = maxi(1, quantidade)
	lifetime = duracao
	one_shot = true
	explosiveness = 1.0
	direction = Vector3.UP
	spread = 180.0
	initial_velocity_min = forca * 0.35
	initial_velocity_max = forca
	gravity = Vector3(0.0, -16.0, 0.0)
	scale_amount_min = 1.4
	scale_amount_max = 3.2
	emitting = true
	get_tree().create_timer(duracao + 0.4).timeout.connect(queue_free)


## Rastro contínuo (filho de quem se move); as partículas ficam no mundo.
func rastrear(cor: Color, tamanho: float) -> void:
	_comum(cor)
	amount = 96
	lifetime = 0.7
	one_shot = false
	explosiveness = 0.0
	spread = 180.0
	initial_velocity_min = 0.1
	initial_velocity_max = 0.5
	gravity = Vector3.ZERO
	var escala: float = maxf(1.0, tamanho / 0.09)
	scale_amount_min = escala * 1.6
	scale_amount_max = escala * 2.4
	emitting = true


func _comum(cor: Color) -> void:
	local_coords = false
	# Golpe sem elemento (quase branco) some no chão claro: vira dourado.
	color = cor if cor.s >= 0.2 else COR_NEUTRA
	var rampa: Gradient = Gradient.new()
	rampa.set_color(0, Color(1, 1, 1, 1))
	rampa.set_color(1, Color(1, 1, 1, 0))
	color_ramp = rampa
	var curva: Curve = Curve.new()
	curva.add_point(Vector2(0.0, 1.0))
	curva.add_point(Vector2(1.0, 0.1))
	scale_amount_curve = curva
