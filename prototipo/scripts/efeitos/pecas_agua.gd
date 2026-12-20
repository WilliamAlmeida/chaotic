class_name PecasAgua
extends RefCounted
## Peças de água dos golpes de Maré (frente H3): o material de água (efeito_agua.gdshader: fundo, borda rasa,
## correnteza, espuma na crista, brilhos), a poça no chão (efeito_poca.gdshader) e peças montadas com eles:
## coluna que sobe e desaba, onda que corre pelo chão, coroa de respingo, lençol d'água, espuma, borrifo e névoa.
## Cada peça recebe a raiz do efeito (`r`, que some sozinha) e devolve quantas partículas gastou quando emite.
## Só apresentação: nada aqui mexe em dano, área nem tempo; nenhuma aleatoriedade (formas fixas).

const P := preload("res://scripts/efeitos/pecas_efeito.gd")
const SHADER_AGUA := preload("res://shaders/efeito_agua.gdshader")
const SHADER_POCA := preload("res://shaders/efeito_poca.gdshader")
## Branco-azulado da espuma.
const ESPUMA := Color(0.95, 1.0, 1.0, 1.0)
## Altura da poça sobre o chão: acima da marca do elemento (0,035) e abaixo do aviso (0,05).
const ALTURA_POCA := 0.042

static var _malhas: Dictionary = {}


# =====================================================================
# Cores e materiais
# =====================================================================

## Paleta da água a partir das cores do poder: fundo (escuro e saturado), raso (claro) e espuma.
static func paleta(c1: Color, c2: Color) -> Dictionary:
	# Cor de água saturada (fundo escuro, borda viva): o branco fica só na espuma, senão a água vira névoa
	# contra o chão claro das arenas.
	var base: Color = c1 if c1.s >= 0.25 else c2
	# Valor (brilho) limitado: o glow das arenas lava para branco o que passa de ~0,85.
	var fundo := Color.from_hsv(base.h, minf(1.0, base.s * 1.15 + 0.15), base.v * 0.5)
	var raso := Color.from_hsv(base.h, clampf(base.s * 0.95, 0.55, 1.0), minf(0.8, base.v))
	return {"fundo": fundo, "raso": raso, "espuma": ESPUMA}


## Material de água. `espuma` = parte de cima (pelo UV.y) que vira espuma; `correnteza` negativa = escorre.
static func mat_agua(cores: Dictionary, alfa := 0.85, espuma := 0.3, correnteza := 1.6, ondular := 0.04,
		vazado := 0.25, semente := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_AGUA
	m.set_shader_parameter("cor_fundo", cores["fundo"])
	m.set_shader_parameter("cor_raso", cores["raso"])
	m.set_shader_parameter("cor_espuma", cores["espuma"])
	m.set_shader_parameter("alfa", alfa)
	m.set_shader_parameter("espuma", espuma)
	m.set_shader_parameter("correnteza", correnteza)
	m.set_shader_parameter("ondular", ondular)
	m.set_shader_parameter("miolo_vazado", vazado)
	m.set_shader_parameter("semente", semente)
	return m


# =====================================================================
# Malhas (tamanho 1, cache)
# =====================================================================

## coluna: tromba d'água com pé largo, cintura e boca que abre em coroa (aberta, UV.y = altura).
## crista: parede de onda que se enrola para dentro no alto (anel, raio 1).
## lamina: lençol curvo de água (meio cilindro), para corte e borrifo.
static func malha(nome: StringName) -> Mesh:
	if _malhas.has(nome):
		return _malhas[nome]
	var m: Mesh
	match nome:
		&"coluna":
			m = P.torno([Vector2(0.62, 0.0), Vector2(0.42, 0.12), Vector2(0.3, 0.42), Vector2(0.32, 0.75),
				Vector2(0.46, 0.92), Vector2(0.66, 1.0)], 16, true)
		&"crista":
			m = P.torno([Vector2(1.0, 0.0), Vector2(1.0, 0.3), Vector2(0.97, 0.62), Vector2(0.9, 0.88),
				Vector2(0.8, 1.0), Vector2(0.7, 0.96), Vector2(0.66, 0.84)], 40, true)
		&"gota":
			m = P.malha(&"gota")
		_:
			m = P.malha(nome)
	_malhas[nome] = m
	return m


# =====================================================================
# Peças
# =====================================================================

## Coluna d'água que sobe (`subir` s) até `altura`, fica e desaba de volta para o chão.
static func coluna(r: Node3D, pos: Vector3, raio: float, altura: float, cores: Dictionary, subir := 0.14,
		ficar := 0.12, cair := 0.35, atraso := 0.0, alfa := 0.88) -> MeshInstance3D:
	var mat := mat_agua(cores, alfa, 0.22, 2.4, 0.05, 0.2, pos.x + pos.z)
	var m := P.malha_em(r, malha(&"coluna"), mat, pos, Vector3(raio * 0.6, 0.05, raio * 0.6))
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3(raio, altura, raio), subir).set_delay(atraso).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)
	tw.tween_interval(ficar)
	tw.tween_property(m, "scale", Vector3(raio * 1.35, 0.05, raio * 1.35), cair).set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_IN)
	P.esmaecer(m, mat, cair * 0.6, atraso + subir + ficar + cair * 0.4, alfa)
	_atrasar(m, atraso)
	return m


## Onda que corre pelo chão do centro até `raio`, baixando enquanto abre (crista com espuma).
static func onda(r: Node3D, pos: Vector3, raio: float, altura: float, cores: Dictionary, dur := 0.5,
		atraso := 0.0, alfa := 0.85) -> MeshInstance3D:
	var mat := mat_agua(cores, alfa, 0.13, 2.0, 0.06, 0.3, raio)
	var m := P.malha_em(r, malha(&"crista"), mat, pos, Vector3(raio * 0.2, altura, raio * 0.2))
	var tw := m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "scale", Vector3(raio, altura * 0.3, raio), dur).set_delay(atraso) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "rotation:y", 0.8, dur).set_delay(atraso)
	P.esmaecer(m, mat, dur * 0.55, atraso + dur * 0.45, alfa)
	_atrasar(m, atraso)
	return m


## Coroa de respingo: parede de água que abre para fora e termina em pontas de espuma. `vazado` alto deixa ver
## quem está dentro dela.
static func coroa(r: Node3D, pos: Vector3, largura: float, altura: float, cores: Dictionary, dur := 0.22,
		base := Basis.IDENTITY, alfa := 0.9, vazado := 0.15) -> MeshInstance3D:
	var mat := mat_agua(cores, alfa, 0.3, 3.0, 0.03, vazado, largura)
	var m := P.malha_em(r, P.malha(&"coroa"), mat, pos, Vector3(largura * 0.35, altura * 0.2, largura * 0.35), base)
	m.create_tween().tween_property(m, "scale", Vector3(largura, altura, largura), dur).set_trans(Tween.TRANS_CUBIC) \
		.set_ease(Tween.EASE_OUT)
	P.esmaecer(m, mat, dur * 1.1, dur * 0.8, alfa)
	return m


## Lençol d'água: leque curvo que abre no rumo `dir` (inclinado para cima por `inclinar`).
static func lencol(r: Node3D, pos: Vector3, dir: Vector3, raio: float, cores: Dictionary, dur := 0.25,
		inclinar := 0.35, alfa := 0.85) -> MeshInstance3D:
	var d := Vector3(dir.x, 0.0, dir.z)
	d = d.normalized() if d.length() > 0.01 else Vector3.FORWARD
	var mat := mat_agua(cores, alfa, 0.25, 3.0, 0.05, 0.2, raio * 2.0)
	var base := Basis(Vector3.UP, atan2(-d.x, -d.z)) * Basis(Vector3.RIGHT, inclinar)
	var m := P.malha_em(r, P.malha(&"leque"), mat, pos, Vector3(raio * 0.25, 1.0, raio * 0.25), base)
	m.create_tween().tween_property(m, "scale", Vector3(raio, 1.0, raio), dur).set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_OUT)
	P.esmaecer(m, mat, dur * 0.8, dur * 0.6, alfa)
	return m


## Bolha d'água (esfera que incha e estoura em gotas).
static func bolha(r: Node3D, pos: Vector3, raio: float, cores: Dictionary, dur := 0.2, alfa := 0.75) -> MeshInstance3D:
	var mat := mat_agua(cores, alfa, 0.0, 1.0, 0.06, 0.6, raio)
	var m := P.malha_em(r, P.malha(&"esfera"), mat, pos, Vector3.ONE * raio * 0.4)
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE * raio, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "scale", Vector3.ONE * raio * 1.25, 0.06)
	tw.tween_callback(m.hide)
	return m


## Borrifo: gotas que saltam (para cima, ou no rumo dado). Devolve quantas partículas gastou.
static func borrifo(r: Node3D, pos: Vector3, n: int, cores: Dictionary, vel_min: float, vel_max: float,
		direcao := Vector3.UP, abertura := 45.0, tamanho := 0.14, forma := "ponto", raio_forma := 0.5) -> int:
	if n <= 0:
		return 0
	P.particulas(r, pos, {"quantidade": n, "cor": cores["espuma"], "cor_fim": cores["raso"], "malha": &"gota",
		"tamanho": tamanho, "vida": 0.75, "vel_min": vel_min, "vel_max": vel_max, "direcao": direcao,
		"abertura": abertura, "gravidade": Vector3(0, -17, 0), "alinhar": true, "forma": forma,
		"raio_forma": raio_forma})
	return n


## Espuma: bolhas brancas que ficam boiando baixo e somem, mais uma névoa fina de borrifo.
static func espuma(r: Node3D, pos: Vector3, n: int, raio: float, cores: Dictionary, nevoa := true) -> int:
	var gasto := 0
	if n > 0:
		P.particulas(r, pos, {"quantidade": n, "cor": cores["espuma"], "cor_fim": cores["raso"], "malha": &"bolha",
			"tamanho": 0.13, "vida": 1.0, "vel_min": 0.6, "vel_max": 2.2, "direcao": Vector3.UP, "abertura": 80.0,
			"gravidade": Vector3(0, 0.6, 0), "amortecer": 2.5, "forma": "disco", "raio_forma": raio})
		gasto += n
	if nevoa:
		var c: Color = cores["espuma"]
		P.particulas(r, pos + Vector3(0, 0.3, 0), {"quantidade": 6, "cor": Color(c.r, c.g, c.b, 0.55),
			"cor_fim": cores["raso"], "malha": &"fumaca", "tamanho": clampf(raio * 0.35, 0.3, 0.7), "vida": 0.9,
			"vel_min": 0.6, "vel_max": 1.8, "direcao": Vector3.UP, "abertura": 70.0, "gravidade": Vector3(0, 0.3, 0),
			"amortecer": 2.0, "forma": "disco", "raio_forma": raio * 0.8})
		gasto += 6
	return gasto


## Poça no chão que fica e seca (encolhe e some). Desenhada antes do aviso; nunca o esconde.
static func poca(pai: Node, pos: Vector3, raio: float, cores: Dictionary, vida := 1.8, chao_y := 0.0,
		redemoinho := 0.0, alfa := 0.8) -> void:
	if pai == null or not pai.is_inside_tree() or vida <= 0.0:
		return
	var r := P.raiz(pai, Vector3(pos.x, chao_y + ALTURA_POCA, pos.z), vida, "Poca")
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_POCA
	mat.render_priority = P.PRIORIDADE_MARCA
	mat.set_shader_parameter("cor_fundo", cores["fundo"])
	mat.set_shader_parameter("cor_raso", cores["raso"])
	mat.set_shader_parameter("cor_espuma", cores["espuma"])
	mat.set_shader_parameter("alfa", alfa)
	mat.set_shader_parameter("semente", fmod(absf(pos.x * 3.1 + pos.z * 1.7), 10.0))
	mat.set_shader_parameter("redemoinho", redemoinho)
	var m := P.malha_em(r, P.malha(&"plano"), mat, Vector3.ZERO, Vector3(raio * 0.4, 1.0, raio * 0.4))
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3(raio, 1.0, raio), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	m.create_tween().tween_method(func(f: float) -> void: mat.set_shader_parameter("encolher", f), 0.0, 1.0, vida) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	P.esmaecer(m, mat, vida * 0.45, vida * 0.55, alfa)


static func _atrasar(m: Node3D, atraso: float) -> void:
	if atraso > 0.0:
		m.visible = false
		m.create_tween().tween_callback(func() -> void: m.visible = true).set_delay(atraso)
