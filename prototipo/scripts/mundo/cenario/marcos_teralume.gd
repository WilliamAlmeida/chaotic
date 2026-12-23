class_name MarcosTeralume
extends RefCounted
## Os marcos altos do cenário (nó `Marcos`): em Teralume, a árvore-mãe ao lado da Clareira, o vulcão atrás das
## Encostas, o círculo de pedras da Clareira, o espigão de cristal da Colmeia e o arco de ossada das Dunas; nas cenas
## de região, o marco dela visto de longe. Os marcos usam shaders/mundo_marco.gdshader, cuja atmosfera o
## ClimaTeralume pinta com a cor da névoa.

const SHADER_MARCO := preload("res://shaders/mundo_marco.gdshader")
## Árvore-mãe (x, z), ao lado da Clareira.
const ARVORE_MAE := Vector2(-26, -20)
## Círculo da Clareira: nove colunas, uma por povo de Aetheris (design/conteudo/historia-completa.md). As que continuam
## em pé são as dos quatro povos que restaram, cada uma do lado da terra dele; as outras cinco caíram.
const COLUNAS := 9
const COLUNAS_EM_PE: Array[int] = [2, 5, 7, 8]
const RAIO_COLUNAS := 15.5
## Giro (graus) da primeira: assim nenhuma cai numa trilha.
const GIRO_COLUNAS := 20.0
## Farol do costão do Sul (x, z), no corredor de vista da Clareira (TrilhasTeralume.VISTAS).
const FAROL := Vector2(9, 112)

## Materiais dos marcos montados (para o ClimaTeralume).
var materiais: Array[ShaderMaterial] = []
var _ctx: ContextoCenario


func _init(contexto: ContextoCenario) -> void:
	_ctx = contexto


## Marcos do mundo único de Teralume.
func montar_teralume() -> void:
	var marcos := _no_marcos()
	var obstaculos := _ctx.obstaculos
	# Árvore-mãe, ao lado da Clareira (Bosque).
	var am := ARVORE_MAE
	var arvore := _prop(marcos, "ArvoreMae", "arvore", Color(0.44, 0.31, 0.22), Color(0.22, 0.54, 0.4), Color(0.64, 0.92, 0.56),
			Vector3(am.x, 0, am.y), 5.5, 0.3, 2.0)
	arvore.position.y = _ctx.altura(am.x, am.y) - 0.6
	ContextoCenario.cilindro(obstaculos, Vector3(am.x, _ctx.altura(am.x, am.y), am.y), 2.6, 20.0)
	# Clareira própria em volta dela: o tronco aparece inteiro visto da Clareira da Rede.
	_ctx.ocupados.append(Vector3(am.x, am.y, 10.0))
	for i: int in 7:
		var ang := TAU * i / 7.0 + 0.3
		var p := Vector3(am.x + cos(ang) * 7.0, 0, am.y + sin(ang) * 7.0)
		var raiz := _prop(marcos, "RaizMae%d" % i, "raiz", Color(0.4, 0.28, 0.2), Color(0.3, 0.5, 0.24), Color(0, 0, 0),
				p, 2.6, -ang + PI * 0.5, 2.0)
		raiz.position.y = _ctx.altura(p.x, p.z) - 0.5
	# Vulcão com lava escorrendo, atrás das Encostas (Norte).
	_vulcao(marcos, Vector3(10, -8, -268), Vector3(14, 112, -268))
	# As nove colunas da Clareira da Rede, em volta do Nó central.
	for i: int in COLUNAS:
		var c := coluna(i)
		var de_pe := COLUNAS_EM_PE.has(i)
		var p := Vector3(c.x, 0, c.y)
		var pedra := _prop(marcos, "ColunaClareira%d" % (i + 1), "coluna" if de_pe else "coluna_caida", Color(0.74, 0.74, 0.7),
				Color(0, 0, 0), Color(0, 0, 0), p, 0.72, -c.angle(), 2.0)
		pedra.position.y = _ctx.altura(p.x, p.z) - 0.1
		ContextoCenario.cilindro(obstaculos, Vector3(p.x, _ctx.altura(p.x, p.z), p.z), 0.7, 4.5 if de_pe else 1.0)
		if not de_pe:
			# O fuste deitado para fora do círculo.
			for d: float in [1.6, 2.5, 3.4]:
				var q := c + c.normalized() * d
				ContextoCenario.cilindro(obstaculos, Vector3(q.x, _ctx.altura(q.x, q.y), q.y), 0.45, 0.8)
	# Farol no alto do costão do Sul, à direita da passagem para as Marés (o da cena delas fica além do recife).
	var farol := _prop(marcos, "Farol", "farol", Color(0.95, 0.95, 0.92), Color(0.85, 0.25, 0.22), Color(0.45, 0.45, 0.48),
			Vector3(FAROL.x, 0, FAROL.y), 0.75, 0.4, 3.0, false, 0.4, true)
	farol.position.y = _ctx.altura(FAROL.x, FAROL.y) - 0.5
	# Espigão de cristal violeta, atrás da Colmeia (Oeste).
	var cor_a := Color(0.42, 0.28, 0.66)
	var cor_b := Color(0.72, 0.52, 0.95)
	var cor_c := Color(1.0, 0.86, 1.0)
	var espigao := _prop(marcos, "EspigaoCristal", "cristal", cor_a, cor_b, cor_c, Vector3(-214, 0, -14), 13.0, 0.2, 2.4, false, 0.4, true)
	espigao.position.y = _ctx.altura(-214, -14) - 4.0
	espigao.scale = Vector3(11.0, 14.0, 11.0)
	for k: int in 3:
		var ang := 1.1 + k * 2.1
		var p := Vector3(-214 + cos(ang) * 22.0, 0, -14 + sin(ang) * 22.0)
		var menor := _prop(marcos, "EspigaoMenor%d" % k, "cristal", cor_a, cor_b, cor_c, p, 6.0 - k, ang, 2.4, false, 0.4, true)
		menor.position.y = _ctx.altura(p.x, p.z) - 3.0
	# Arco de ossada gigante, no fundo do Mar de Dunas (Leste).
	var arco := _prop(marcos, "ArcoOssada", "ossada", Color(0.92, 0.88, 0.76), Color(0, 0, 0), Color(0, 0, 0),
			Vector3(214, 0, 10), 9.5, 0.35, 2.0, false, 0.4, true)
	arco.position.y = _ctx.altura(214, 10) - 3.5


## Lugar (x, z) da coluna `i` (a partir de 0) da Clareira.
static func coluna(i: int) -> Vector2:
	return Vector2.from_angle(deg_to_rad(GIRO_COLUNAS) + TAU * i / COLUNAS) * RAIO_COLUNAS


## Marcos de uma cena de região: o vulcão das Encostas atrás da serra do Norte (Cinzas); o farol numa ilha além do
## recife (Marés); o arco de ossada gigante atrás das dunas altas do Leste (Dunas).
func montar_regiao() -> void:
	var marcos := _no_marcos()
	var geo := _ctx.geo
	if geo.id() == &"dunas":
		var arco := _prop(marcos, "ArcoOssada", "ossada", Color(0.92, 0.88, 0.76), Color(0, 0, 0), Color(0, 0, 0),
				Vector3(205, 0, -12), 9.5, 0.35, 2.0, false, 0.4, true)
		arco.position.y = geo.altura(205.0, -12.0) - 3.5
		return
	if geo.id() == &"mares":
		var ilha := _prop(marcos, "IlhaFarol", "ilha", Color(0.62, 0.6, 0.55), Color(0.42, 0.6, 0.38), Color(0.3, 0.52, 0.3),
				Vector3(18, MapaTeralume.MAR_NIVEL - 2.2, 190), 0.75, 0.0, 2.0, false, 0.4, true)
		ilha.scale = Vector3(0.75, 0.6, 0.75)
		_prop(marcos, "Farol", "farol", Color(0.95, 0.95, 0.92), Color(0.85, 0.25, 0.22), Color(0.45, 0.45, 0.48),
				Vector3(18, MapaTeralume.MAR_NIVEL + 0.4, 190), 1.3, 0.4, 3.0, false, 0.4, true)
		return
	if geo.id() != &"cinzas":
		return
	_vulcao(marcos, Vector3(18, -8, -235), Vector3(22, 112, -235))


func _no_marcos() -> Node3D:
	var marcos := Node3D.new()
	marcos.name = "Marcos"
	_ctx.raiz.add_child(marcos)
	return marcos


## Vulcão com a fumaça por cima (a fumaça é névoa translúcida).
func _vulcao(marcos: Node3D, pos: Vector3, pos_fumaca: Vector3) -> void:
	var vulcao := _prop(marcos, "Vulcao", "vulcao", Color(0.15, 0.09, 0.1), Color(0.27, 0.15, 0.13), Color(1, 0.42, 0.1),
			pos, 1.9, 0.4, 1.4, false, 0.4, true)
	vulcao.scale = Vector3(1.9, 2.3, 1.9)
	var fumaca := _prop(marcos, "FumacaVulcao", "nuvem", Color(0.3, 0.2, 0.2), Color(0.55, 0.3, 0.22), Color(0, 0, 0),
			pos_fumaca, 4.0, 0.2, 0.0, true, 0.45)
	fumaca.scale = Vector3(4.0, 2.6, 4.0)


## Peça única de cenário (MeshInstance3D com uma forma de FormasCenario).
func _prop(pai: Node3D, nome: String, forma: String, a: Color, b: Color, c: Color, pos: Vector3, escala: float,
		giro: float, emissao := 2.0, nevoa := false, opacidade := 0.4, marco := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nome
	m.mesh = FormasCenario.malha(forma, a, b, c)
	if nevoa:
		m.material_override = FormasCenario.material_nevoa(a, opacidade)
	elif marco:
		var mat := ShaderMaterial.new()
		mat.shader = SHADER_MARCO
		mat.set_shader_parameter(&"forca_emissao", emissao)
		mat.set_shader_parameter(&"cor_sombra", ContextoCenario.sombra_em(pos.x, pos.z))
		mat.next_pass = Efeitos.material_contorno()
		materiais.append(mat)
		m.material_override = mat
	else:
		m.material_override = FormasCenario.material(true, emissao, ContextoCenario.sombra_em(pos.x, pos.z))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = pos
	m.rotation.y = giro
	m.scale = Vector3.ONE * escala
	pai.add_child(m)
	return m
