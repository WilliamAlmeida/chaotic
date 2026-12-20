class_name ConstrutorAcampamento
extends RefCounted
## Monta os objetos do acampamento de um rival (plano de finalização v1, H1) numa malha só, low-poly com cor no vértice
## e o contorno escuro das figuras (ConstrutorDuelista.material_corpo): a esteira sob o rival e os objetos com a cara
## dele (AcampamentoDados.objetos). Espaço do acampamento: o rival fica na origem olhando para -Z; os objetos ficam
## atrás e dos lados, sem tapar quem chega pela frente. Devolve também os cilindros de colisão de cada objeto.

## Cores neutras das peças.
const MADEIRA := Color(0.45, 0.3, 0.2)
const MADEIRA_ESC := Color(0.3, 0.2, 0.14)
const FERRO := Color(0.22, 0.23, 0.28)
const OURO := Color(0.97, 0.76, 0.33)
const COBRE := Color(0.82, 0.5, 0.3)
const PEDRA := Color(0.52, 0.5, 0.48)

## Onde cada objeto fica (x, z) no espaço do acampamento; o 1º objeto da lista vai à esquerda, o 2º à direita.
const LUGARES: Array[Vector2] = [Vector2(-1.7, 0.9), Vector2(1.8, 0.7)]


## {"malha": ArrayMesh, "colisoes": Array[Vector4] (x, z, raio, altura)} dos `objetos` na cor do rival.
static func construir(objetos: Array[StringName], cor: Color) -> Dictionary:
	var l := ConstrutorDuelista.Lote.new()
	l.com_ossos = false
	var colisoes: Array[Vector4] = []
	_esteira(l, cor)
	for i in objetos.size():
		var lugar := LUGARES[mini(i, LUGARES.size() - 1)]
		var base := Transform3D(Basis(), Vector3(lugar.x, 0, lugar.y))
		var raio := _objeto(l, objetos[i], base, cor)
		if raio > 0.0:
			colisoes.append(Vector4(lugar.x, lugar.y, raio, 2.0))
	return {"malha": l.malha(), "colisoes": colisoes}


## Tipos de objeto que o construtor sabe montar.
static func tipos() -> Array[StringName]:
	return [&"estandarte", &"blocos", &"biruta", &"luneta", &"ancora", &"braseiro"]


## Monta um objeto em `base`; devolve o raio da colisão (0 = tipo desconhecido, nada montado).
static func _objeto(l: ConstrutorDuelista.Lote, tipo: StringName, base: Transform3D, cor: Color) -> float:
	match tipo:
		&"estandarte":
			_estandarte(l, base, cor)
			return 0.35
		&"blocos":
			_blocos(l, base, cor)
			return 0.75
		&"biruta":
			_biruta(l, base, cor)
			return 0.45
		&"luneta":
			_luneta(l, base)
			return 0.55
		&"ancora":
			_ancora(l, base)
			return 0.7
		&"braseiro":
			_braseiro(l, base, cor)
			return 0.6
	return 0.0


## Esteira sob o rival: lona na cor dele com faixas e franjas claras, e um anel de pedras de fogueira apagada atrás.
static func _esteira(l: ConstrutorDuelista.Lote, cor: Color) -> void:
	var t := Transform3D(Basis(), Vector3(0, 0, 0.55))
	_caixa(l, t, Vector3(2.5, 0.05, 1.7), Vector3(0, 0.025, 0), cor.darkened(0.5))
	for x in [-1.0, 1.0]:
		_caixa(l, t, Vector3(0.14, 0.06, 1.72), Vector3(x, 0.03, 0), cor.lightened(0.15))
	_caixa(l, t, Vector3(2.52, 0.06, 0.1), Vector3(0, 0.03, -0.8), cor.lightened(0.35))
	# Fogueira apagada: anel de pedras e duas achas.
	var fogo := Transform3D(Basis(), Vector3(0.05, 0, 2.1))
	for k in 7:
		var a := TAU * float(k) / 7.0
		_esfera(l, fogo, 0.16, Vector3(cos(a) * 0.42, 0.08, sin(a) * 0.42), PEDRA.darkened(0.1 * float(k % 3)),
			Vector3(1.2, 0.7, 1.0))
	_cil(l, fogo, 0.06, 0.06, 0.7, Vector3(0, 0.08, 0), MADEIRA_ESC, 6, Vector3(0, 30, 90))
	_cil(l, fogo, 0.06, 0.06, 0.7, Vector3(0, 0.12, 0), MADEIRA_ESC, 6, Vector3(0, -40, 90))


## Estandarte: mastro com travessa, flâmula na cor do rival com losango dourado e base de pedras.
static func _estandarte(l: ConstrutorDuelista.Lote, b: Transform3D, cor: Color) -> void:
	_cil(l, b, 0.05, 0.06, 2.7, Vector3(0, 1.35, 0), MADEIRA, 6)
	_cil(l, b, 0.035, 0.035, 0.9, Vector3(0, 2.55, 0), MADEIRA_ESC, 6, Vector3(0, 0, 90))
	_esfera(l, b, 0.08, Vector3(0, 2.75, 0), OURO)
	_caixa(l, b, Vector3(0.8, 1.15, 0.04), Vector3(0, 1.93, 0.02), cor)
	_caixa(l, b, Vector3(0.84, 0.08, 0.06), Vector3(0, 1.38, 0.02), cor.darkened(0.35))
	# Pontas da flâmula (cauda de andorinha) e o losango.
	_caixa(l, b, Vector3(0.26, 0.3, 0.04), Vector3(-0.27, 1.25, 0.02), cor, Vector3(0, 0, 18))
	_caixa(l, b, Vector3(0.26, 0.3, 0.04), Vector3(0.27, 1.25, 0.02), cor, Vector3(0, 0, -18))
	_caixa(l, b, Vector3(0.3, 0.3, 0.06), Vector3(0, 1.98, 0.0), OURO, Vector3(0, 0, 45), 0.15)
	_caixa(l, b, Vector3(0.14, 0.14, 0.08), Vector3(0, 1.98, 0.0), cor.lightened(0.3), Vector3(0, 0, 45))
	for k in 4:
		var a := TAU * float(k) / 4.0 + 0.4
		_esfera(l, b, 0.17, Vector3(cos(a) * 0.2, 0.1, sin(a) * 0.2), PEDRA, Vector3(1.2, 0.8, 1.1))


## Blocos de pedra polida empilhados (a Duelista da Pedreira): três degraus de bloco e um martelo apoiado.
static func _blocos(l: ConstrutorDuelista.Lote, b: Transform3D, cor: Color) -> void:
	var ocre := Color(0.7, 0.5, 0.3)
	_caixa(l, b, Vector3(1.1, 0.5, 0.8), Vector3(0, 0.25, 0), ocre.darkened(0.15), Vector3(0, 8, 0))
	_caixa(l, b, Vector3(0.75, 0.42, 0.6), Vector3(0.08, 0.71, 0.02), ocre, Vector3(0, -12, 0))
	_caixa(l, b, Vector3(0.42, 0.34, 0.4), Vector3(-0.05, 1.09, 0.0), ocre.lightened(0.15), Vector3(0, 20, 0))
	# Frisos polidos e uma faixa na cor do rival.
	_caixa(l, b, Vector3(1.12, 0.05, 0.82), Vector3(0, 0.47, 0), ocre.lightened(0.3), Vector3(0, 8, 0))
	_caixa(l, b, Vector3(0.77, 0.08, 0.62), Vector3(0.08, 0.62, 0.02), cor, Vector3(0, -12, 0))
	# Bloco solto no chão e o martelo de pedreiro encostado.
	_caixa(l, b, Vector3(0.45, 0.3, 0.38), Vector3(0.75, 0.15, -0.35), ocre.darkened(0.25), Vector3(0, 35, 0))
	_cil(l, b, 0.035, 0.035, 0.9, Vector3(-0.62, 0.42, -0.1), MADEIRA, 6, Vector3(0, 0, -25))
	_caixa(l, b, Vector3(0.3, 0.14, 0.14), Vector3(-0.8, 0.82, -0.1), FERRO, Vector3(0, 0, -25))


## Biruta (a Andarilha das Dunas): mastro alto com a manga de vento listrada esticada pelo vento, e dois cantis de
## vidro fosco no chão.
static func _biruta(l: ConstrutorDuelista.Lote, b: Transform3D, cor: Color) -> void:
	_cil(l, b, 0.04, 0.06, 2.6, Vector3(0, 1.3, 0), MADEIRA, 6)
	_toro(l, b, 0.14, 0.18, Vector3(0.0, 2.5, 0.0), FERRO, Vector3(0, 0, 90))
	var listras: Array[Color] = [cor, Color(0.95, 0.93, 0.86), cor, Color(0.95, 0.93, 0.86)]
	for k in listras.size():
		var r0 := 0.17 - 0.03 * float(k)
		_cil(l, b, r0 - 0.03, r0, 0.26, Vector3(0.16 + 0.26 * float(k), 2.48 - 0.03 * float(k), 0), listras[k], 8,
			Vector3(0, 0, -86))
	var vidro := Color(0.62, 0.85, 0.88)
	_cil(l, b, 0.07, 0.1, 0.32, Vector3(-0.35, 0.16, -0.25), vidro, 8, Vector3.ZERO, 0.25)
	_cil(l, b, 0.035, 0.035, 0.1, Vector3(-0.35, 0.37, -0.25), MADEIRA_ESC, 6)
	_cil(l, b, 0.07, 0.1, 0.32, Vector3(-0.12, 0.08, -0.48), vidro, 8, Vector3(80, 30, 0), 0.25)


## Luneta no tripé (o Vigia do Santuário): três pés de madeira, a luneta de cobre apontada para longe e um baú.
static func _luneta(l: ConstrutorDuelista.Lote, b: Transform3D) -> void:
	for k in 3:
		var a := TAU * float(k) / 3.0
		var pe := Vector3(cos(a) * 0.32, 0.62, sin(a) * 0.32)
		_cil(l, b, 0.03, 0.035, 1.3, pe, MADEIRA, 5, Vector3(sin(a) * -16.0, 0, cos(a) * 16.0))
	_cil(l, b, 0.07, 0.07, 0.12, Vector3(0, 1.25, 0), FERRO, 8)
	var tubo := Vector3(0, 30, 0)
	_cil(l, b, 0.07, 0.09, 1.0, Vector3(0.02, 1.45, -0.12), COBRE, 10, Vector3(-62, 0, 0) + tubo)
	_cil(l, b, 0.1, 0.1, 0.08, Vector3(0.02, 1.66, -0.52), OURO, 10, Vector3(-62, 0, 0) + tubo, 0.2)
	_cil(l, b, 0.05, 0.05, 0.08, Vector3(0.02, 1.22, 0.3), FERRO, 8, Vector3(-62, 0, 0) + tubo)
	_caixa(l, b, Vector3(0.6, 0.36, 0.4), Vector3(0.45, 0.18, 0.45), MADEIRA_ESC, Vector3(0, 20, 0))
	_caixa(l, b, Vector3(0.62, 0.06, 0.42), Vector3(0.45, 0.37, 0.45), COBRE, Vector3(0, 20, 0))


## Âncora fincada na areia (o Mestre das Marés), com a corda enrolada ao pé.
static func _ancora(l: ConstrutorDuelista.Lote, b: Transform3D) -> void:
	var ferro := Color(0.3, 0.34, 0.4)
	var t := b * Transform3D(Basis.from_euler(Vector3(0, 0, deg_to_rad(10.0))), Vector3.ZERO)
	_cil(l, t, 0.07, 0.08, 1.5, Vector3(0, 0.75, 0), ferro, 8)
	_toro(l, t, 0.08, 0.15, Vector3(0, 1.6, 0), ferro, Vector3(90, 0, 0))
	_caixa(l, t, Vector3(0.8, 0.09, 0.09), Vector3(0, 1.3, 0), ferro.lightened(0.1))
	for s in [-1.0, 1.0]:
		_caixa(l, t, Vector3(0.6, 0.12, 0.1), Vector3(0.24 * s, 0.2, 0), ferro, Vector3(0, 0, 32.0 * s))
		_caixa(l, t, Vector3(0.18, 0.24, 0.14), Vector3(0.5 * s, 0.36, 0), ferro.lightened(0.15), Vector3(0, 0, -20.0 * s))
	var corda := Color(0.78, 0.68, 0.48)
	for k in 3:
		var r := 0.3 - 0.06 * float(k)
		_toro(l, b, r - 0.035, r + 0.035, Vector3(0.45, 0.04 + 0.06 * float(k), 0.3), corda, Vector3.ZERO)
	# Concha de nácar apoiada na corda.
	_esfera(l, b, 0.12, Vector3(0.45, 0.2, 0.3), Color(0.92, 0.88, 0.95), Vector3(1.2, 0.5, 1.0), 0.15)


## Braseiro de ferro aceso (a Campeã da Rede): bacia em três pés com brasas que brilham e uma lança encostada.
static func _braseiro(l: ConstrutorDuelista.Lote, b: Transform3D, cor: Color) -> void:
	for k in 3:
		var a := TAU * float(k) / 3.0 + 0.5
		_cil(l, b, 0.035, 0.04, 0.75, Vector3(cos(a) * 0.3, 0.36, sin(a) * 0.3), FERRO, 5,
			Vector3(sin(a) * -12.0, 0, cos(a) * 12.0))
	_cil(l, b, 0.5, 0.28, 0.3, Vector3(0, 0.85, 0), FERRO, 8)
	_cil(l, b, 0.52, 0.52, 0.05, Vector3(0, 1.0, 0), cor.darkened(0.3), 8)
	var brasa := Color(1.0, 0.45, 0.12)
	for k in 6:
		var a := TAU * float(k) / 6.0
		_caixa(l, b, Vector3(0.16, 0.1, 0.12), Vector3(cos(a) * 0.22, 1.02, sin(a) * 0.22), brasa, Vector3(0, k * 40, 0),
			0.85)
	_esfera(l, b, 0.14, Vector3(0, 1.06, 0), Color(1.0, 0.75, 0.3), Vector3(1.0, 0.6, 1.0), 1.0)
	# Lança com flâmula na cor do rival, encostada no braseiro.
	_cil(l, b, 0.03, 0.03, 2.2, Vector3(-0.55, 1.05, 0.1), MADEIRA_ESC, 6, Vector3(0, 0, -14))
	var ponta := SphereMesh.new()
	ponta.radius = 0.08
	ponta.height = 0.36
	ponta.radial_segments = 4
	ponta.rings = 1
	l.juntar(ponta.get_mesh_arrays(), b * Transform3D(Basis.from_euler(Vector3(0, 0, deg_to_rad(-14.0))),
		Vector3(-0.29, 2.17, 0.1)), 0, Color(0.8, 0.82, 0.86), 0.1)
	_caixa(l, b, Vector3(0.04, 0.4, 0.3), Vector3(-0.33, 1.85, 0.26), cor, Vector3(0, 0, -14))


# --- Primitivas ------------------------------------------------------------------------------------------------------

static func _caixa(l: ConstrutorDuelista.Lote, b: Transform3D, tam: Vector3, pos: Vector3, cor: Color,
		rot := Vector3.ZERO, brilho := 0.0) -> void:
	var m := BoxMesh.new()
	m.size = tam
	l.juntar(m.get_mesh_arrays(), b * Transform3D(Basis.from_euler(rot * (PI / 180.0)), pos), 0, cor, brilho)


static func _cil(l: ConstrutorDuelista.Lote, b: Transform3D, rt: float, rb: float, h: float, pos: Vector3, cor: Color,
		lados: int, rot := Vector3.ZERO, brilho := 0.0) -> void:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = lados
	m.rings = 1
	l.juntar(m.get_mesh_arrays(), b * Transform3D(Basis.from_euler(rot * (PI / 180.0)), pos), 0, cor, brilho)


static func _esfera(l: ConstrutorDuelista.Lote, b: Transform3D, raio: float, pos: Vector3, cor: Color,
		esc := Vector3.ONE, brilho := 0.0) -> void:
	var m := SphereMesh.new()
	m.radius = raio
	m.height = raio * 2.0
	m.radial_segments = 7
	m.rings = 3
	l.juntar(m.get_mesh_arrays(), b * Transform3D(Basis().scaled(esc), pos), 0, cor, brilho)


static func _toro(l: ConstrutorDuelista.Lote, b: Transform3D, interno: float, externo: float, pos: Vector3, cor: Color,
		rot := Vector3.ZERO) -> void:
	var m := TorusMesh.new()
	m.inner_radius = interno
	m.outer_radius = externo
	m.rings = 12
	m.ring_segments = 5
	l.juntar(m.get_mesh_arrays(), b * Transform3D(Basis.from_euler(rot * (PI / 180.0)), pos), 0, cor, 0.0)
