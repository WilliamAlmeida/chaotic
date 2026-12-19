class_name FormasMiudezas
extends RefCounted
## Formas das miudezas do chão (frente G5): peças pequenas e de poucos triângulos (12 a 70), feitas com o
## ConstrutorMalha e pintadas por cor de vértice como o resto do cenário (FormasCenario.material). Medidas em metros
## com a base em y = 0. As miudezas (FORMAS) cabem num disco de ~0,35 m e ficam abaixo de ~0,35 m de altura; as de
## porte médio (FORMAS_MEDIAS, camadas de enfeite das Dunas) ficam abaixo de ~1 m e também não escondem criatura.
## Ficam em cache por forma e cores.

const FORMAS: PackedStringArray = ["seixos", "flores", "conchas", "brasas", "ossos", "cristais", "galhos"]
## Porte médio (EnfeitesTeralume usa estas no lugar das de FormasCenario quando a camada pede uma delas).
const FORMAS_MEDIAS: PackedStringArray = ["capim_duna", "arbusto_seco", "pedra_vento", "ruina_baixa", "costelas",
	"vidro_fundido"]

static var _cache: Dictionary = {}


## Malha da forma `forma` com as cores dadas (`emite` = 1 liga o brilho das partes que brilham).
static func malha(forma: String, a: Color, b: Color, c: Color) -> ArrayMesh:
	var chave := "%s|%s|%s|%s" % [forma, a.to_html(), b.to_html(), c.to_html()]
	if _cache.has(chave):
		return _cache[chave]
	var m := ConstrutorMalha.new()
	var g := RandomNumberGenerator.new()
	g.seed = hash(forma) + 31
	match forma:
		"flores": _flores(m, a, b, c, g)
		"conchas": _conchas(m, a, b, g)
		"brasas": _brasas(m, a, b, g)
		"ossos": _ossos(m, a)
		"cristais": _cristais(m, a, b, g)
		"galhos": _galhos(m, a, b, g)
		"capim_duna": _capim_duna(m, a, b, g)
		"arbusto_seco": _arbusto_seco(m, a, b, g)
		"pedra_vento": _pedra_vento(m, a, b, g)
		"ruina_baixa": _ruina_baixa(m, a, b, g)
		"costelas": _costelas(m, a, g)
		"vidro_fundido": _vidro_fundido(m, a, b, c, g)
		_: _seixos(m, a, b, g)
	var r := m.malha()
	_cache[chave] = r
	return r


static func _t(pos: Vector3, rot := Vector3.ZERO, escala := Vector3.ONE) -> Transform3D:
	return ConstrutorMalha.t(pos, rot, escala)


## Duas pedrinhas achatadas, a maior com o topo claro (18 triângulos).
static func _seixos(m: ConstrutorMalha, a: Color, b: Color, g: RandomNumberGenerator) -> void:
	m.esfera(_t(Vector3(0, 0.03, 0)), Vector3(0.13, 0.07, 0.1), a.darkened(0.15), 5, 2, 0.15, g, true, b)
	m.esfera(_t(Vector3(0.17, 0.02, 0.08)), Vector3(0.07, 0.045, 0.06), a.darkened(0.2), 4, 2, 0.15, g, true, a)


## Moita de 3 flores: haste fina e uma corola achatada que vai da pétala (b, por fora) ao miolo (c, no meio).
## a = haste. ~48 triângulos.
static func _flores(m: ConstrutorMalha, a: Color, b: Color, c: Color, g: RandomNumberGenerator) -> void:
	for i: int in 3:
		var ang := TAU * i / 3.0 + g.randf_range(-0.4, 0.4)
		var p := Vector3(cos(ang), 0.0, sin(ang)) * g.randf_range(0.04, 0.12)
		var alto := g.randf_range(0.16, 0.3)
		var rot := Vector3(g.randf_range(-0.25, 0.25), 0.0, g.randf_range(-0.25, 0.25))
		var haste := _t(p, rot)
		m.prisma(haste, 0.014, 0.0, alto + 0.02, 3, a.darkened(0.2), true, a)
		var topo := haste * _t(Vector3(0, alto, 0), Vector3(g.randf_range(-0.35, 0.35), g.randf() * TAU, 0))
		m.esfera(topo, Vector3(0.075, 0.022, 0.075), b, 5, 2, 0.0, null, true, c)


## Duas conchas em leque (a) e uma espiral pequena (b).
static func _conchas(m: ConstrutorMalha, a: Color, b: Color, g: RandomNumberGenerator) -> void:
	m.esfera(_t(Vector3(0, 0.0, 0), Vector3(0, g.randf() * TAU, 0)), Vector3(0.09, 0.035, 0.075), a.darkened(0.12), 6, 2,
			0.0, null, true, a)
	m.esfera(_t(Vector3(0.16, 0.0, -0.06), Vector3(0, 1.2, 0)), Vector3(0.06, 0.025, 0.05), a.darkened(0.08), 6, 2,
			0.0, null, true, a.lightened(0.1))
	m.prisma(_t(Vector3(-0.1, 0.0, 0.1), Vector3(0, 0, 1.3)), 0.035, 0.0, 0.09, 5, b.darkened(0.15), true, b)


## Pedra de basalto com o miolo em brasa (a = pedra, b = brasa, que brilha).
static func _brasas(m: ConstrutorMalha, a: Color, b: Color, g: RandomNumberGenerator) -> void:
	m.esfera(_t(Vector3(0, 0.03, 0)), Vector3(0.14, 0.08, 0.12), a.darkened(0.1), 5, 2, 0.2, g, true, a)
	m.esfera(_t(Vector3(0.05, 0.075, 0.02)), Vector3(0.06, 0.03, 0.05), b, 4, 2, 0.0, null, true, b.lightened(0.2), 1.0)


## Um osso com as duas pontas e uma lasca ao lado (a = osso alvejado).
static func _ossos(m: ConstrutorMalha, a: Color) -> void:
	m.tubo(_t(Vector3.ZERO), PackedVector3Array([Vector3(-0.17, 0.03, 0), Vector3(0, 0.04, 0.01), Vector3(0.17, 0.03, 0)]),
			0.022, 0.02, 4, a.darkened(0.12), true, a)
	m.esfera(_t(Vector3(-0.18, 0.035, 0)), Vector3(0.04, 0.035, 0.045), a, 4, 2, 0.0, null, true)
	m.esfera(_t(Vector3(0.18, 0.035, 0)), Vector3(0.04, 0.035, 0.045), a, 4, 2, 0.0, null, true)
	m.caixa(_t(Vector3(0.02, 0.0, 0.12), Vector3(0, 0.6, 0)), Vector3(0.1, 0.025, 0.035), a.darkened(0.18), 0.6)


## 3 lascas de cristal pequenas (a = base, b = ponta, que brilha de leve).
static func _cristais(m: ConstrutorMalha, a: Color, b: Color, g: RandomNumberGenerator) -> void:
	for i: int in 3:
		var p := Vector3(g.randf_range(-0.08, 0.08), -0.01, g.randf_range(-0.08, 0.08))
		var rot := Vector3(g.randf_range(-0.5, 0.5), g.randf() * TAU, g.randf_range(-0.5, 0.5))
		var h := g.randf_range(0.12, 0.26)
		m.prisma(_t(p, rot), h * 0.16, h * 0.18, h * 0.7, 4, a, true, b, 0.5)
		m.prisma(_t(p, rot) * _t(Vector3(0, h * 0.7, 0)), h * 0.18, 0.0, h * 0.3, 4, b, true, b.lightened(0.2), 0.8)


## Graveto com folhas secas caídas em volta (a = madeira, b = folha).
static func _galhos(m: ConstrutorMalha, a: Color, b: Color, g: RandomNumberGenerator) -> void:
	m.tubo(_t(Vector3.ZERO), PackedVector3Array([Vector3(-0.2, 0.02, -0.03), Vector3(0.0, 0.03, 0.02), Vector3(0.22, 0.02, -0.02)]),
			0.018, 0.01, 3, a.darkened(0.1), true, a)
	for i: int in 3:
		var p := Vector3(g.randf_range(-0.18, 0.18), 0.005, g.randf_range(-0.16, 0.16))
		m.caixa(_t(p, Vector3(0, g.randf() * TAU, 0)), Vector3(0.09, 0.008, 0.05), b.darkened(g.randf_range(0.0, 0.25)), 0.7)


# --- Porte médio (Mar de Dunas) ----------------------------------------------------------------------------------

## Tufo de capim de duna: 5 folhas finas e altas, curvadas pelo vento (a = pé, b = ponta clara). 30 triângulos.
static func _capim_duna(m: ConstrutorMalha, a: Color, b: Color, g: RandomNumberGenerator) -> void:
	for i: int in 5:
		var p := Vector3(g.randf_range(-0.12, 0.12), 0.0, g.randf_range(-0.12, 0.12))
		var rot := Vector3(g.randf_range(-0.35, 0.1), g.randf() * TAU, g.randf_range(0.15, 0.5))
		m.prisma(_t(p, rot), 0.035, 0.0, g.randf_range(0.45, 0.85), 3, a, true, b)


## Arbusto seco: galhos retorcidos saindo do mesmo pé (a = madeira, b = pontas). ~48 triângulos.
static func _arbusto_seco(m: ConstrutorMalha, a: Color, b: Color, g: RandomNumberGenerator) -> void:
	for i: int in 4:
		var ang := TAU * i / 4.0 + g.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var alto := g.randf_range(0.45, 0.8)
		m.tubo(_t(Vector3.ZERO), PackedVector3Array([Vector3(0, 0, 0), dir * 0.25 + Vector3(0, alto * 0.55, 0),
				dir * 0.45 + Vector3(0, alto, 0)]), 0.035, 0.012, 3, a.darkened(0.15), true, b)


## Pedra esculpida pelo vento: pé estreito e uma cabeça larga inclinada, com uma lasca ao lado (a = pé, b = topo
## claro). 36 triângulos.
static func _pedra_vento(m: ConstrutorMalha, a: Color, b: Color, g: RandomNumberGenerator) -> void:
	m.caixa(_t(Vector3(0, -0.05, 0), Vector3(0, g.randf() * TAU, 0.08)), Vector3(0.35, 0.5, 0.3), a.darkened(0.2), 0.75, 0.0, a)
	m.caixa(_t(Vector3(0.06, 0.4, 0.0), Vector3(0.05, 0.4, -0.22)), Vector3(0.8, 0.32, 0.55), a, 0.8, 0.0, b)
	m.caixa(_t(Vector3(-0.38, -0.05, 0.18), Vector3(0.2, 1.1, 0.3)), Vector3(0.3, 0.28, 0.24), a.darkened(0.1), 0.5, 0.0, a)


## Resto de ruína meio enterrado: uma laje inclinada e um gomo de coluna caído (a = pedra, b = face de cima).
## 36 triângulos.
static func _ruina_baixa(m: ConstrutorMalha, a: Color, b: Color, g: RandomNumberGenerator) -> void:
	m.caixa(_t(Vector3(0, -0.08, 0), Vector3(0.12, g.randf() * 0.5, -0.08)), Vector3(1.1, 0.22, 0.7), a.darkened(0.12), 0.95, 0.0, b)
	m.prisma(_t(Vector3(0.55, 0.12, 0.55), Vector3(0, 0.7, PI * 0.5)), 0.2, 0.2, 0.9, 6, a.darkened(0.08), true, b)


## Três costelas soltas meio enterradas, em arco (a = osso). 54 triângulos.
static func _costelas(m: ConstrutorMalha, a: Color, g: RandomNumberGenerator) -> void:
	for i: int in 3:
		var z := (i - 1) * 0.28 + g.randf_range(-0.05, 0.05)
		var alto := g.randf_range(0.55, 0.8)
		m.tubo(_t(Vector3(0, 0, z), Vector3(0, g.randf_range(-0.2, 0.2), 0)),
				PackedVector3Array([Vector3(-0.35, -0.05, 0), Vector3(-0.15, alto, 0), Vector3(0.3, alto * 0.75, 0)]),
				0.05, 0.025, 3, a.darkened(0.15), true, a)


## Vidro fundido: uma placa vidrada rente ao chão e lascas em pé que brilham (a = borda escura, b = vidro, c =
## brilho). 48 triângulos.
static func _vidro_fundido(m: ConstrutorMalha, a: Color, b: Color, c: Color, g: RandomNumberGenerator) -> void:
	m.caixa(_t(Vector3(0, -0.02, 0), Vector3(0, g.randf() * TAU, 0)), Vector3(1.3, 0.06, 0.9), a, 0.85, 0.35, b)
	for i: int in 3:
		var rot := Vector3(g.randf_range(-0.5, 0.5), g.randf() * TAU, g.randf_range(-0.5, 0.5))
		m.caixa(_t(Vector3(g.randf_range(-0.4, 0.4), 0.0, g.randf_range(-0.3, 0.3)), rot),
				Vector3(0.14, g.randf_range(0.25, 0.5), 0.05), b, 0.2, 0.7, c)
