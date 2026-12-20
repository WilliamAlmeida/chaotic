class_name CorpoProjetil
extends Node3D
## Corpo visível de um projétil (filho do Projetil ou de um ProjetilVisual): monta a forma do VisualPoder
## (agulha, lança, lasca, pena, pérola, nota, feixe, dardo, fagulhas, sol, ...), aponta para o rumo do pai a cada
## quadro e gira/balança conforme a forma. Não tem colisão: o acerto continua sendo o raio do Projetil.

const P := preload("res://scripts/efeitos/pecas_efeito.gd")

## Giro em torno do rumo (rad/s).
var rolagem := 0.0
## Giro do pivô das peças em órbita (rad/s).
var giro_pivo := 0.0
## Balanço lateral (pena, nota): amplitude em rad.
var balanco := 0.0
## Rumo usado quando o pai não tem `direcao`.
var rumo := Vector3.FORWARD

var _pivo: Node3D
var _forma: Node3D
var _t := 0.0


## Monta a forma `vis.corpo` com tamanho base `raio` (o raio do projétil na regra) e as cores dadas.
func montar(vis: VisualPoder, c1: Color, c2: Color, raio: float) -> void:
	_forma = Node3D.new()
	_forma.name = "Forma"
	add_child(_forma)
	_pivo = Node3D.new()
	_pivo.name = "Pivo"
	_forma.add_child(_pivo)
	# Um pouco maior que a esfera de acerto: de longe, atrás do jogador, o corpo precisa ser lido.
	var k: float = maxf(raio, 0.28) * vis.escala * 1.25
	match vis.corpo:
		&"agulha":
			P.malha_em(_forma, P.malha(&"agulha"), P.mat_solido(c2, 0.4), Vector3.ZERO, Vector3(k * 2.2, k * 6.0, k * 2.2),
				P.DEITAR)
			P.malha_em(_forma, P.malha(&"esfera"), P.mat_energia(c1, Color(1, 0.95, 0.6), 1.0, 1.8, 0.0, 0.6),
				Vector3(0, 0, -k * 2.6), Vector3.ONE * k * 0.45)
			balanco = 0.0
		&"lanca":
			P.malha_em(_forma, P.malha(&"lanca"), P.mat_solido(c1, 0.6), Vector3.ZERO, Vector3(k * 2.4, k * 7.0, k * 2.4),
				P.DEITAR)
			P.malha_em(_forma, P.malha(&"lanca"), P.mat_energia(c2, Color.WHITE, 0.35, 1.5), Vector3.ZERO,
				Vector3(k * 3.4, k * 7.6, k * 3.4), P.DEITAR)
			rolagem = 4.0
		&"lasca":
			P.malha_em(_forma, P.malha(&"lasca"), P.mat_solido(c1, 0.25), Vector3.ZERO, Vector3.ONE * k * 3.0)
			rolagem = 16.0
		&"estilhaco":
			P.malha_em(_forma, P.malha(&"estilhaco"), P.mat_solido(c1, 0.15), Vector3.ZERO, Vector3.ONE * k * 2.6)
			rolagem = 9.0
		&"pena":
			P.malha_em(_forma, P.malha(&"pena"), P.mat_energia(c1, c2, 1.0, 1.25), Vector3.ZERO,
				Vector3(k * 4.5, k * 5.0, k * 4.5), P.DEITAR * Basis(Vector3.UP, PI / 2.0))
			balanco = 0.5
		&"perola":
			P.malha_em(_forma, P.malha(&"esfera"), P.mat_energia(c1, c2, 1.0, 1.5, 0.0, 0.85), Vector3.ZERO, Vector3.ONE * k)
			# Bolha d'água em volta da pérola (estoura no acerto: ImpactosMare "perola").
			P.malha_em(_forma, P.malha(&"esfera"), PecasAgua.mat_agua(PecasAgua.paleta(c2, c1), 0.75, 0.0, 1.0, 0.08, 0.7),
				Vector3.ZERO, Vector3.ONE * k * 1.7)
			var halo := P.malha_em(_pivo, P.malha(&"anel_fino"), P.mat_energia(c2, Color.WHITE, 0.9, 1.6), Vector3.ZERO,
				Vector3.ONE * k * 1.9, Basis(Vector3.RIGHT, 1.1))
			halo.name = "Halo"
			giro_pivo = 6.0
		&"nota":
			P.malha_em(_forma, P.malha(&"nota"), P.mat_energia(c1, c2, 1.0, 1.6, 0.0, 0.3), Vector3.ZERO, Vector3.ONE * k * 2.6)
			P.malha_em(_forma, P.malha(&"esfera"), P.mat_energia(c2, c1, 0.3, 1.4), Vector3.ZERO, Vector3.ONE * k * 1.5)
			balanco = 0.35
		&"feixe":
			P.malha_em(_forma, P.malha(&"cilindro"), P.mat_energia(Color.WHITE, c2, 1.0, 1.8, 6.0), Vector3(0, 0, k * 4.0),
				Vector3(k * 0.45, k * 11.0, k * 0.45), P.DEITAR)
			P.malha_em(_forma, P.malha(&"cilindro"), P.mat_energia(c2, c1, 0.4, 1.6, 0.0), Vector3(0, 0, k * 4.0),
				Vector3(k * 1.0, k * 11.5, k * 1.0), P.DEITAR)
			P.malha_em(_forma, P.malha(&"cristal"), P.mat_energia(Color.WHITE, c2, 1.0, 2.0), Vector3(0, 0, -k * 1.6),
				Vector3.ONE * k * 2.2, P.DEITAR)
		&"dardo":
			P.malha_em(_forma, P.malha(&"dardo"), P.mat_solido(c1, 0.5), Vector3.ZERO, Vector3(k * 2.4, k * 4.5, k * 2.4),
				P.DEITAR)
			rolagem = 20.0
		&"fagulhas":
			P.malha_em(_forma, P.malha(&"esfera"), P.mat_energia(Color(1, 0.95, 0.7), c1, 1.0, 2.0, 0.0, 0.8),
				Vector3.ZERO, Vector3.ONE * k * 0.55)
			for i in 3:
				var a: float = TAU * i / 3.0
				P.malha_em(_pivo, P.malha(&"cristal"), P.mat_energia(c1, c2, 1.0, 1.8), Vector3(cos(a), sin(a), 0) * k * 1.3,
					Vector3(k * 1.3, k * 2.6, k * 1.3), P.DEITAR)
			giro_pivo = 14.0
		&"sol":
			P.malha_em(_forma, P.malha(&"sol"), P.mat_energia(c1, c2, 1.0, 1.7), Vector3.ZERO, Vector3.ONE * k * 3.2)
			P.malha_em(_forma, P.malha(&"esfera"), P.mat_energia(Color(1, 1, 0.85), c1, 1.0, 1.8, 0.0, 0.9), Vector3.ZERO,
				Vector3.ONE * k * 0.8)
			rolagem = 5.0
		&"centelha":
			P.malha_em(_forma, P.malha(&"cristal"), P.mat_energia(c2, c1, 1.0, 2.0, 0.0, 0.6), Vector3.ZERO,
				Vector3(k * 2.4, k * 4.0, k * 2.4), P.DEITAR)
			rolagem = 12.0
		&"jato":
			# Jato d'água: corpo de água correndo para trás, miolo claro e um colar de espuma na ponta.
			var agua: Dictionary = PecasAgua.paleta(c1, c2)
			P.malha_em(_forma, P.malha(&"cometa"), PecasAgua.mat_agua(agua, 0.95, 0.35, -4.0, 0.05, 0.15),
				Vector3(0, 0, k * 0.8), Vector3(k * 1.7, k * 3.8, k * 1.7), P.DEITAR)
			P.malha_em(_forma, P.malha(&"cometa"), P.mat_energia(Color(0.9, 1.0, 1.0), c2, 0.85, 1.5, 4.0, 0.6),
				Vector3(0, 0, k * 0.6), Vector3(k * 0.7, k * 3.0, k * 0.7), P.DEITAR)
			var colar := P.malha_em(_pivo, P.malha(&"coroa"), PecasAgua.mat_agua(agua, 0.9, 0.6, 3.0, 0.04, 0.2),
				Vector3(0, 0, -k * 0.3), Vector3(k * 1.3, k * 0.9, k * 1.3), Basis(Vector3.RIGHT, PI / 2.0))
			colar.name = "Colar"
			giro_pivo = 8.0
		&"lamina":
			P.malha_em(_forma, P.malha(&"lamina"), P.mat_energia(c2, c1, 0.95, 1.5), Vector3.ZERO, Vector3.ONE * k * 2.6,
				Basis(Vector3.RIGHT, -PI / 2.0))
			# Gira em torno do rumo: a lâmina deitada some de lado; girando, lê de qualquer ângulo.
			rolagem = 9.0
			giro_pivo = 0.0
		&"brasa":
			P.malha_em(_forma, P.malha(&"cometa"), P.mat_energia(c1, c2, 1.0, 1.7, 0.0, 0.5), Vector3(0, 0, k * 0.6),
				Vector3(k * 2.0, k * 2.8, k * 2.0), P.DEITAR)
		_:
			P.malha_em(_forma, P.malha(&"esfera"), P.mat_energia(c1, c2, 1.0, 1.6, 0.0, 0.55), Vector3.ZERO, Vector3.ONE * k)
	# Contorno escuro na peça principal: o corpo não some contra chão claro.
	for c in _forma.get_children():
		if c is MeshInstance3D:
			var mat := (c as MeshInstance3D).material_override as ShaderMaterial
			if mat != null and mat.next_pass == null:
				mat.next_pass = Efeitos.material_contorno(2.6)
			break
	_orientar(0.0)


func _process(delta: float) -> void:
	_t += delta
	_orientar(delta)


func _orientar(delta: float) -> void:
	var pai := get_parent()
	if pai != null and "direcao" in pai:
		rumo = pai.get(&"direcao")
	if rumo.length() < 0.001:
		return
	var cima := Vector3.UP if absf(rumo.normalized().y) < 0.98 else Vector3.RIGHT
	global_basis = Basis.looking_at(rumo.normalized(), cima)
	if _forma:
		_forma.rotation = Vector3(0, sin(_t * 9.0) * balanco, _t * rolagem)
	if _pivo and giro_pivo != 0.0:
		_pivo.rotate_z(giro_pivo * delta)
