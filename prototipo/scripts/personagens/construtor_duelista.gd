class_name ConstrutorDuelista
extends RefCounted
## Monta a figura 3D de um rival a partir do VisualDuelista (plano de finalização v1, G1): humanoide de blocos com as
## proporções do Explorador (cenas/mundo/explorador.tscn), mas cada rival com cabelo, cobertura, roupa, manto e
## acessórios próprios. Todas as peças viram **uma malha só com esqueleto** (cada vértice preso a um osso, peso 1) e a
## cor de cada peça vai no vértice (shader toon_figura): 2 malhas por figura (com e sem contorno) em vez de ~50 nós
## como o Explorador (desempenho-2026-12-19.md, item 2).
## Lógica sem cena: `construir(visual, cor)` devolve as malhas e `ossos(visual)` a lista de ossos (testável).

const SHADER_FIGURA := preload("res://shaders/toon_figura.gdshader")
const SHADER_CONTORNO := preload("res://shaders/contorno.gdshader")
## Espessura do contorno (px), a mesma do Explorador.
const ESPESSURA_CONTORNO := 2.2

## Índices dos ossos (ordem de `ossos()`).
enum Osso { RAIZ, QUADRIL, TRONCO, CABECA, BRACO_ESQ, ANTEBRACO_ESQ, BRACO_DIR, ANTEBRACO_DIR, PERNA_ESQ, CANELA_ESQ,
	PERNA_DIR, CANELA_DIR, CAPA, ABA, OBJETO }
const NOMES_OSSOS: Array[StringName] = [&"Raiz", &"Quadril", &"Tronco", &"Cabeca", &"BracoEsq", &"AntebracoEsq",
	&"BracoDir", &"AntebracoDir", &"PernaEsq", &"CanelaEsq", &"PernaDir", &"CanelaDir", &"Capa", &"Aba", &"Objeto"]

## Cores fixas (metais e brilhos) que não vêm do visual.
const OURO := Color(0.97, 0.76, 0.33)
const COBRE := Color(0.93, 0.55, 0.27)
const METAL := Color(0.42, 0.45, 0.52)
const PEDRA := Color(0.66, 0.64, 0.62)
const BRANCO := Color(0.98, 0.97, 0.94)
const CINTO := Color(0.3, 0.19, 0.15)

static var _cache := {}
static var _mat_corpo: ShaderMaterial
static var _mat_detalhe: ShaderMaterial

var _v: VisualDuelista
var _cor: Color
var _globais: Array[Vector3] = []
var _corpo := Lote.new()
var _detalhe := Lote.new()


## Ossos da figura: [nome, índice do pai (-1 = sem pai), posição de repouso no espaço do pai]. Ombros e pernas abrem
## com a largura do visual.
static func ossos(visual: VisualDuelista) -> Array:
	var l := visual.largura if visual != null else 1.0
	return [
		[NOMES_OSSOS[0], -1, Vector3.ZERO],
		[NOMES_OSSOS[1], Osso.RAIZ, Vector3(0, 0.88, 0)],
		[NOMES_OSSOS[2], Osso.QUADRIL, Vector3(0, 0.2, 0)],
		[NOMES_OSSOS[3], Osso.TRONCO, Vector3(0, 0.5, 0)],
		[NOMES_OSSOS[4], Osso.TRONCO, Vector3(-0.28 * l, 0.37, 0)],
		[NOMES_OSSOS[5], Osso.BRACO_ESQ, Vector3(0, -0.27, 0)],
		[NOMES_OSSOS[6], Osso.TRONCO, Vector3(0.28 * l, 0.37, 0)],
		[NOMES_OSSOS[7], Osso.BRACO_DIR, Vector3(0, -0.27, 0)],
		[NOMES_OSSOS[8], Osso.QUADRIL, Vector3(-0.118 * l, 0, 0)],
		[NOMES_OSSOS[9], Osso.PERNA_ESQ, Vector3(0, -0.42, 0)],
		[NOMES_OSSOS[10], Osso.QUADRIL, Vector3(0.118 * l, 0, 0)],
		[NOMES_OSSOS[11], Osso.PERNA_DIR, Vector3(0, -0.42, 0)],
		[NOMES_OSSOS[12], Osso.TRONCO, Vector3(0, 0.45, 0.13)],
		[NOMES_OSSOS[13], Osso.QUADRIL, Vector3(0, 0.12, 0)],
		[NOMES_OSSOS[14], Osso.ANTEBRACO_DIR, Vector3(0, -0.27, 0)],
	]


## Malhas da figura: {"corpo": ArrayMesh (com contorno), "detalhes": ArrayMesh (olhos, boca, frisos; sem contorno)}.
## `cor` é a cor de destaque (facção da criatura). Guarda em cache por visual e cor.
static func construir(visual: VisualDuelista, cor: Color) -> Dictionary:
	var chave := "%s|%d|%s" % [visual.resource_path, visual.get_instance_id() if visual.resource_path == "" else 0,
		cor.to_html()]
	if _cache.has(chave):
		return _cache[chave]
	var c := ConstrutorDuelista.new()
	c._v = visual
	c._cor = cor
	c._montar()
	var r := {"corpo": c._corpo.malha(), "detalhes": c._detalhe.malha()}
	_cache[chave] = r
	return r


## Material das peças com contorno (o mesmo para todas as figuras).
static func material_corpo() -> ShaderMaterial:
	if _mat_corpo == null:
		var contorno := ShaderMaterial.new()
		contorno.shader = SHADER_CONTORNO
		contorno.set_shader_parameter(&"espessura_px", ESPESSURA_CONTORNO)
		_mat_corpo = ShaderMaterial.new()
		_mat_corpo.shader = SHADER_FIGURA
		_mat_corpo.next_pass = contorno
	return _mat_corpo


## Material das peças sem contorno (olhos, boca, frisos).
static func material_detalhe() -> ShaderMaterial:
	if _mat_detalhe == null:
		_mat_detalhe = ShaderMaterial.new()
		_mat_detalhe.shader = SHADER_FIGURA
	return _mat_detalhe


# --- Montagem -------------------------------------------------------------------------------------------------------

func _montar() -> void:
	var lista := ossos(_v)
	for o in lista:
		var pai: int = o[1]
		_globais.append((o[2] as Vector3) + (_globais[pai] if pai >= 0 else Vector3.ZERO))
	_corpo_base()
	_rosto()
	_cabelo()
	_cobertura()
	_tronco()
	_manto()
	_acessorios()


func _corpo_base() -> void:
	var l := _v.largura
	var calca := _v.cor_calca
	# Quadril: pelve, cinto e fivela.
	_caixa(Osso.QUADRIL, Vector3(0.38 * l, 0.17, 0.25), Vector3(0, 0.06, 0), calca)
	var cinto := CINTO if _v.tronco != "armadura" else _v.cor_roupa_detalhe.darkened(0.3)
	_caixa(Osso.QUADRIL, Vector3(0.4 * l, 0.075, 0.28), Vector3(0, 0.16, 0), cinto, Vector3.ZERO, false)
	var fivela := Vector3(0.1, 0.09, 0.03) if _v.tronco != "armadura" else Vector3(0.15, 0.12, 0.035)
	_caixa(Osso.QUADRIL, fivela, Vector3(0, 0.16, -0.145), OURO, Vector3.ZERO, false)
	# Pernas: coxa, canela, bota e pé (o pé toca o chão em y = 0).
	for lado in [[Osso.PERNA_ESQ, Osso.CANELA_ESQ], [Osso.PERNA_DIR, Osso.CANELA_DIR]]:
		_capsula(lado[0], 0.093, 0.48, Vector3(0, -0.2, 0), calca)
		_capsula(lado[1], 0.082, 0.3, Vector3(0, -0.1, 0), calca, Vector3.ZERO, false)
		var bota := _v.cor_botas
		var brilho := _v.brilho_botas
		_cilindro(lado[1], 0.105, 0.11, 0.25, Vector3(0, -0.3, 0), bota, Vector3.ZERO, true, brilho)
		_cilindro(lado[1], 0.125, 0.12, 0.07, Vector3(0, -0.185, 0), bota.lightened(0.18), Vector3.ZERO, false, brilho)
		_caixa(lado[1], Vector3(0.2, 0.15, 0.33), Vector3(0, -0.385, -0.06), bota, Vector3.ZERO, true, brilho)
		if _v.cobertura == "bone":
			# Tênis: sola branca.
			_caixa(lado[1], Vector3(0.21, 0.045, 0.34), Vector3(0, -0.445, -0.06), BRANCO, Vector3.ZERO, false)
	# Tronco e ombros (a peça de cima muda em _tronco).
	_cilindro(Osso.TRONCO, 0.235 * l, 0.19 * l, 0.46, Vector3(0, 0.21, 0), _v.cor_roupa, Vector3.ZERO, true, 0.0,
		Vector3(1, 1, 0.74))
	_cilindro(Osso.TRONCO, 0.2 * l, 0.215 * l, 0.09, Vector3(0, -0.02, 0), _v.cor_roupa_detalhe, Vector3.ZERO, false, 0.0,
		Vector3(1, 1, 0.76))
	for x in [-0.255 * l, 0.255 * l]:
		_esfera(Osso.TRONCO, 0.108, Vector3(x, 0.38, 0), _v.cor_roupa, Vector3.ONE, false)
	# Braços: manga, punho e mão.
	for lado in [[Osso.BRACO_ESQ, Osso.ANTEBRACO_ESQ], [Osso.BRACO_DIR, Osso.ANTEBRACO_DIR]]:
		_capsula(lado[0], 0.072, 0.31, Vector3(0, -0.13, 0), _v.cor_roupa)
		_capsula(lado[1], 0.064, 0.28, Vector3(0, -0.11, 0), _v.cor_roupa_detalhe if _v.tronco == "jaqueta" else _v.cor_roupa)
		_esfera(lado[1], 0.074, Vector3(0, -0.27, 0), _v.cor_maos, Vector3.ONE, false)
	# Cabeça: pescoço, rosto e orelhas.
	_cilindro(Osso.CABECA, 0.065, 0.07, 0.12, Vector3(0, 0.03, 0), _v.pele, Vector3.ZERO, false)
	_esfera(Osso.CABECA, 0.19, Vector3(0, 0.22, 0), _v.pele)
	for x in [-0.182, 0.182]:
		_esfera(Osso.CABECA, 0.045, Vector3(x, 0.205, 0.015), _v.pele, Vector3(0.55, 1.0, 0.8))


func _rosto() -> void:
	var e := _v.expressao
	var olho_y := 0.235
	for s in [-1.0, 1.0]:
		var x: float = 0.068 * s
		if e == "calmo":
			# Olhos semicerrados: um traço.
			_caixa(Osso.CABECA, Vector3(0.052, 0.014, 0.02), Vector3(x, olho_y - 0.005, -0.171), _v.cor_olhos,
				Vector3(0, 0, -6.0 * s), false)
		else:
			var alto := 0.058 if e != "bravo" else 0.046
			_capsula(Osso.CABECA, 0.021, alto, Vector3(x, olho_y, -0.17), _v.cor_olhos, Vector3.ZERO, false)
			_esfera(Osso.CABECA, 0.0085, Vector3(x - 0.008, olho_y + 0.012, -0.19), BRANCO, Vector3.ONE, false, 0.6)
		# Sobrancelhas: a ponta de dentro desce no "bravo" e sobe no "alegre".
		var giro := {"bravo": -16.0, "alegre": 12.0, "calmo": -4.0}.get(e, 0.0) as float
		var y_sob := olho_y + (0.058 if e == "alegre" else 0.048)
		_caixa(Osso.CABECA, Vector3(0.072, 0.019, 0.02), Vector3(x, y_sob, -0.168), _v.cor_cabelo.darkened(0.15),
			Vector3(0, 0, -giro * s), false)
	# Nariz e boca.
	_esfera(Osso.CABECA, 0.022, Vector3(0, 0.185, -0.188), _v.pele.darkened(0.08), Vector3(1, 0.9, 1), false)
	var boca := _v.pele.darkened(0.55).lerp(Color(0.5, 0.15, 0.15), 0.4)
	if e == "alegre":
		_caixa(Osso.CABECA, Vector3(0.07, 0.022, 0.02), Vector3(0, 0.135, -0.172), boca, Vector3.ZERO, false)
		_caixa(Osso.CABECA, Vector3(0.05, 0.01, 0.022), Vector3(0, 0.14, -0.174), BRANCO, Vector3.ZERO, false)
	else:
		var largura_boca := 0.05 if e == "bravo" else 0.06
		_caixa(Osso.CABECA, Vector3(largura_boca, 0.012, 0.02), Vector3(0, 0.133, -0.172), boca, Vector3.ZERO, false)
	if _v.barba:
		# Cavanhaque pontudo e bigode fino.
		_prisma(Osso.CABECA, Vector3(0.1, 0.12, 0.05), Vector3(0, 0.07, -0.16), _v.cor_cabelo, Vector3(180 + 15, 0, 0), true)
		for s in [-1.0, 1.0]:
			_caixa(Osso.CABECA, Vector3(0.06, 0.018, 0.025), Vector3(0.032 * s, 0.155, -0.18), _v.cor_cabelo,
				Vector3(0, 0, -12.0 * s), false)


func _cabelo() -> void:
	var c := _v.cor_cabelo
	match _v.cabelo:
		"coberto":
			# Só a franja aparece por baixo do capuz.
			_caixa(Osso.CABECA, Vector3(0.24, 0.06, 0.08), Vector3(0, 0.34, -0.13), c, Vector3(-20, 0, 6))
			return
		"curto":
			_hemisferio(Osso.CABECA, 0.2, Vector3(0, 0.25, 0.015), c, Vector3(1, 0.92, 1))
			_caixa(Osso.CABECA, Vector3(0.3, 0.06, 0.1), Vector3(0, 0.335, -0.135), c, Vector3(-14, 0, 0))
			for x in [-0.18, 0.18]:
				_caixa(Osso.CABECA, Vector3(0.035, 0.1, 0.08), Vector3(x, 0.24, -0.06), c, Vector3.ZERO, false)
		"espetado":
			_hemisferio(Osso.CABECA, 0.205, Vector3(0, 0.245, 0.02), c)
			var pontas := [Vector3(0, 0.95, -0.3), Vector3(-0.45, 0.85, -0.1), Vector3(0.45, 0.85, -0.05),
				Vector3(-0.2, 0.9, 0.35), Vector3(0.25, 0.85, 0.4), Vector3(0, 0.45, 0.9), Vector3(-0.6, 0.35, 0.7),
				Vector3(0.6, 0.35, 0.7)]
			for d: Vector3 in pontas:
				_ponta(Osso.CABECA, Vector3(0, 0.26, 0.03) + d.normalized() * 0.17, d, 0.075, 0.2, c)
			# Franja em mechas.
			for k in 3:
				var x := -0.09 + 0.09 * k
				_ponta(Osso.CABECA, Vector3(x, 0.37, -0.12), Vector3(0.15 * (k - 1), -0.6, -1.0), 0.06, 0.13, c)
		"preso_baixo":
			# Penteado para trás, com o rabo baixo na nuca preso por um anel.
			_hemisferio(Osso.CABECA, 0.2, Vector3(0, 0.27, 0.03), c, Vector3(1, 0.88, 1))
			for x in [-0.175, 0.175]:
				_caixa(Osso.CABECA, Vector3(0.04, 0.13, 0.15), Vector3(x, 0.24, 0.03), c, Vector3.ZERO, false)
			_cilindro(Osso.CABECA, 0.05, 0.05, 0.06, Vector3(0, 0.12, 0.19), _v.cor_roupa_detalhe, Vector3(-25, 0, 0), false)
			_capsula(Osso.CABECA, 0.055, 0.3, Vector3(0, -0.02, 0.22), c, Vector3(-12, 0, 0))
		"rabo_alto":
			_hemisferio(Osso.CABECA, 0.205, Vector3(0, 0.245, 0.02), c)
			_caixa(Osso.CABECA, Vector3(0.18, 0.08, 0.1), Vector3(-0.06, 0.34, -0.13), c, Vector3(-18, 0, 16))
			_esfera(Osso.CABECA, 0.065, Vector3(0, 0.43, 0.1), c)
			_cilindro(Osso.CABECA, 0.05, 0.05, 0.05, Vector3(0, 0.44, 0.13), OURO, Vector3(-60, 0, 0), false)
			_capsula(Osso.CABECA, 0.07, 0.46, Vector3(0, 0.3, 0.3), c, Vector3(-28, 0, 0))
			_ponta(Osso.CABECA, Vector3(0, 0.1, 0.38), Vector3(0, -1, 0.35), 0.06, 0.14, c)


func _cobertura() -> void:
	var c := _v.cor_cobertura
	match _v.cobertura:
		"bone":
			# Boné virado para trás.
			_hemisferio(Osso.CABECA, 0.212, Vector3(0, 0.275, 0.015), c, Vector3(1, 0.85, 1))
			_caixa(Osso.CABECA, Vector3(0.22, 0.025, 0.17), Vector3(0, 0.29, 0.25), c.darkened(0.15), Vector3(-12, 0, 0))
			_esfera(Osso.CABECA, 0.025, Vector3(0, 0.455, 0.015), BRANCO, Vector3.ONE, false)
			_caixa(Osso.CABECA, Vector3(0.12, 0.05, 0.02), Vector3(0, 0.34, -0.19), BRANCO, Vector3(-30, 0, 0), false)
		"faixa":
			_cilindro(Osso.CABECA, 0.203, 0.203, 0.055, Vector3(0, 0.3, 0.0), c, Vector3.ZERO, true, 0.0, Vector3(1, 1, 1))
			for s in [-1.0, 1.0]:
				_caixa(Osso.CABECA, Vector3(0.05, 0.22, 0.015), Vector3(0.04 * s, 0.2, 0.21), c, Vector3(25, 0, 14 * s))
		"capuz":
			_esfera(Osso.CABECA, 0.23, Vector3(0, 0.25, 0.09), c, Vector3(1, 1.03, 1))
			# Aro do capuz em volta do rosto e a parte que cai nas costas.
			_toro(Osso.CABECA, 0.155, 0.195, Vector3(0, 0.24, -0.095), c.darkened(0.12), Vector3(80, 0, 0))
			_cilindro(Osso.TRONCO, 0.17, 0.26, 0.16, Vector3(0, 0.47, 0.03), c, Vector3.ZERO, true, 0.0, Vector3(1, 1, 0.85))
		"chapeu":
			_cilindro(Osso.CABECA, 0.4, 0.4, 0.025, Vector3(0, 0.37, 0.01), c, Vector3(-6, 0, 0))
			_cilindro(Osso.CABECA, 0.165, 0.2, 0.19, Vector3(0, 0.47, 0.02), c, Vector3(-6, 0, 0))
			var faixa := COBRE if _v.fios_cobre else _cor
			_cilindro(Osso.CABECA, 0.205, 0.205, 0.045, Vector3(0, 0.405, 0.016), faixa, Vector3(-6, 0, 0), false,
				0.4 if _v.fios_cobre else 0.0)
		"tiara":
			_cilindro(Osso.CABECA, 0.207, 0.207, 0.035, Vector3(0, 0.33, 0.0), OURO, Vector3(-8, 0, 0))
			_esfera(Osso.CABECA, 0.034, Vector3(0, 0.36, -0.2), _cor, Vector3(1, 1.3, 0.6), false, 0.7)
			_ponta(Osso.CABECA, Vector3(0, 0.37, -0.19), Vector3(0, 1, -0.2), 0.05, 0.09, OURO)
	if _v.lenco_rosto:
		# Lenço sobre nariz e boca, com a ponta em triângulo.
		_cilindro(Osso.CABECA, 0.198, 0.205, 0.13, Vector3(0, 0.13, 0), c.lightened(0.08))
		_prisma(Osso.CABECA, Vector3(0.2, 0.12, 0.04), Vector3(0, 0.03, -0.17), c.lightened(0.08), Vector3(180, 0, 0))
	if _v.oculos:
		_cilindro(Osso.CABECA, 0.208, 0.208, 0.04, Vector3(0, 0.335, 0.005), Color(0.2, 0.18, 0.2), Vector3(-10, 0, 0),
			false)
		for s in [-1.0, 1.0]:
			_cilindro(Osso.CABECA, 0.05, 0.05, 0.035, Vector3(0.068 * s, 0.355, -0.185), Color(0.25, 0.22, 0.22),
				Vector3(70, 0, 0))
			_cilindro(Osso.CABECA, 0.038, 0.038, 0.04, Vector3(0.068 * s, 0.357, -0.19), _cor.lightened(0.35),
				Vector3(70, 0, 0), false, 0.8)


func _tronco() -> void:
	var l := _v.largura
	var d := _v.cor_roupa_detalhe
	match _v.tronco:
		"jaqueta":
			_caixa(Osso.TRONCO, Vector3(0.035, 0.42, 0.02), Vector3(0, 0.2, -0.155), d.darkened(0.3), Vector3(5, 0, 0),
				false)
			# Capuz caído nas costas e faixa da facção no peito e nas mangas.
			_toro(Osso.TRONCO, 0.07, 0.16, Vector3(0, 0.44, 0.12), d, Vector3(-60, 0, 0))
			_caixa(Osso.TRONCO, Vector3(0.44 * l, 0.05, 0.3), Vector3(0, 0.3, 0.0), _cor, Vector3.ZERO, false, 0.0,
				Vector3(1, 1, 1))
			for o in [Osso.BRACO_ESQ, Osso.BRACO_DIR]:
				_cilindro(o, 0.077, 0.077, 0.05, Vector3(0, -0.07, 0), _cor, Vector3.ZERO, false)
		"tunica":
			# Gola em V e faixa larga na cintura, com a ponta caindo do lado.
			_prisma(Osso.TRONCO, Vector3(0.16, 0.14, 0.02), Vector3(0, 0.37, -0.165), d.darkened(0.25), Vector3(180, 0, 0))
			_cilindro(Osso.TRONCO, 0.205 * l, 0.198 * l, 0.11, Vector3(0, 0.05, 0), _cor, Vector3.ZERO, true, 0.0,
				Vector3(1, 1, 0.78))
			_trapezio(Osso.QUADRIL, Vector2(0.09, 0.12), 0.32, 0.03, Vector3(0.17 * l, 0.05, -0.1), _cor,
				Vector3(0, 0, 8))
			if _v.casaco_longo:
				_cilindro(Osso.TRONCO, 0.13, 0.17, 0.13, Vector3(0, 0.47, 0.0), d, Vector3.ZERO, true)
				for s in [-1.0, 1.0]:
					_caixa(Osso.TRONCO, Vector3(0.025, 0.035, 0.02), Vector3(0.05 * s, 0.32, -0.165), OURO,
						Vector3.ZERO, false)
					_caixa(Osso.TRONCO, Vector3(0.025, 0.035, 0.02), Vector3(0.05 * s, 0.2, -0.165), OURO,
						Vector3.ZERO, false)
		"armadura":
			_caixa(Osso.TRONCO, Vector3(0.37 * l, 0.3, 0.07), Vector3(0, 0.26, -0.125), d, Vector3(-6, 0, 0))
			_caixa(Osso.TRONCO, Vector3(0.3 * l, 0.06, 0.06), Vector3(0, 0.07, -0.13), d.darkened(0.15))
			_caixa(Osso.TRONCO, Vector3(0.12, 0.1, 0.02), Vector3(0, 0.28, -0.165), OURO, Vector3(0, 0, 45), false)
			_cilindro(Osso.TRONCO, 0.12, 0.16, 0.1, Vector3(0, 0.47, 0.0), d)
	if _v.fios_cobre:
		for x in [-0.1, 0.1]:
			_caixa(Osso.TRONCO, Vector3(0.012, 0.38, 0.012), Vector3(x * l, 0.21, -0.158), COBRE, Vector3.ZERO, false, 0.5)


func _manto() -> void:
	var l := _v.largura
	var c := _v.cor_manto
	match _v.manto:
		"ombros":
			# Manto curto em cúpula que cobre os ombros (poncho), com barra escura e um broche de pedra.
			_hemisferio(Osso.TRONCO, 0.44 * l, Vector3(0, 0.25, 0.01), c, Vector3(1, 0.58, 0.7))
			_cilindro(Osso.TRONCO, 0.445 * l, 0.445 * l, 0.035, Vector3(0, 0.25, 0.01), c.darkened(0.3), Vector3.ZERO,
				false, 0.0, Vector3(1, 1, 0.71))
			_esfera(Osso.TRONCO, 0.05, Vector3(0, 0.42, -0.24), PEDRA.lightened(0.3), Vector3(1, 1, 0.5), false, 0.1)
		"capa", "capa_longa":
			var longa := _v.manto == "capa_longa"
			var altura := 1.22 if longa else 0.62
			_trapezio(Osso.CAPA, Vector2(0.5 * l, (0.78 if longa else 0.6) * l), altura, 0.035,
				Vector3(0, -altura * 0.5, 0.03), c)
			_trapezio(Osso.CAPA, Vector2(0.5 * l, (0.78 if longa else 0.6) * l), altura, 0.01,
				Vector3(0, -altura * 0.5, 0.008), c.darkened(0.35), Vector3.ZERO, false)
			# Barra e fecho da capa.
			_trapezio(Osso.CAPA, Vector2((0.775 if longa else 0.6) * l, (0.78 if longa else 0.6) * l), 0.06, 0.045,
				Vector3(0, -altura + 0.03, 0.03), c.darkened(0.3), Vector3.ZERO, false)
			_cilindro(Osso.TRONCO, 0.16 * l, 0.27 * l, 0.1, Vector3(0, 0.43, 0.02), c, Vector3.ZERO, true, 0.0,
				Vector3(1, 1, 0.8))
			if _v.fios_cobre:
				for k in 5:
					var x := (-0.2 + 0.1 * k) * l
					_caixa(Osso.CAPA, Vector3(0.014, altura * 0.92, 0.012), Vector3(x * (1.0 + 0.25 * absf(x)), -altura * 0.5,
						0.052), COBRE, Vector3(0, 0, -x * 12.0), false, 0.55)
				_caixa(Osso.CAPA, Vector3(0.7 * l, 0.014, 0.012), Vector3(0, -altura * 0.75, 0.052), COBRE, Vector3.ZERO,
					false, 0.55)
	if _v.casaco_longo:
		# Aba do casaco até a canela, presa ao quadril (as pernas ficam dentro), com friso na barra e na abertura.
		_trapezio(Osso.ABA, Vector2(0.42 * l, 0.6 * l), 0.62, 0.3, Vector3(0, -0.3, 0.01), _v.cor_roupa,
			Vector3.ZERO, true, 0.0, 0.42)
		_trapezio(Osso.ABA, Vector2(0.605 * l, 0.61 * l), 0.05, 0.43, Vector3(0, -0.6, 0.01), _v.cor_roupa_detalhe,
			Vector3.ZERO, false, 0.0, 0.43)
		_caixa(Osso.ABA, Vector3(0.035, 0.6, 0.02), Vector3(0, -0.3, -0.19), _v.cor_roupa_detalhe, Vector3(-11, 0, 0),
			false)
	if _v.lenco_rosto:
		# A ponta do lenço voa atrás do ombro.
		_trapezio(Osso.CAPA, Vector2(0.12, 0.07), 0.5, 0.02, Vector3(0.12, -0.22, 0.02), _v.cor_cobertura.lightened(0.08),
			Vector3(0, 0, 12))


func _acessorios() -> void:
	if _v.bracadeiras_pedra:
		for o in [Osso.ANTEBRACO_ESQ, Osso.ANTEBRACO_DIR]:
			_caixa(o, Vector3(0.16, 0.19, 0.16), Vector3(0, -0.12, 0), PEDRA, Vector3(0, 45, 0))
			_caixa(o, Vector3(0.17, 0.035, 0.17), Vector3(0, -0.035, 0), PEDRA.darkened(0.3), Vector3(0, 45, 0), false)
			_caixa(o, Vector3(0.06, 0.12, 0.02), Vector3(0, -0.12, -0.115), PEDRA.lightened(0.45), Vector3(0, 0, 0),
				false, 0.15)
	if _v.marcas_bracadeira > 0:
		_cilindro(Osso.BRACO_DIR, 0.084, 0.084, 0.08, Vector3(0, -0.14, 0), Color(0.22, 0.13, 0.1), Vector3.ZERO, true)
		var n := _v.marcas_bracadeira
		for k in n:
			var a := deg_to_rad(-75.0 + 150.0 * float(k) / maxf(n - 1, 1))
			_caixa(Osso.BRACO_DIR, Vector3(0.016, 0.05, 0.012), Vector3(sin(a) * 0.087, -0.14, -cos(a) * 0.087), OURO,
				Vector3(0, -rad_to_deg(a), 0), false, 0.35)
	if _v.ombreira:
		# Ombreira de metal no ombro esquerdo (presa ao tronco: não gira com o braço).
		var x := -0.3 * _v.largura
		_hemisferio(Osso.TRONCO, 0.16, Vector3(x, 0.4, 0), _v.cor_roupa_detalhe, Vector3(1.05, 0.8, 1.05), Vector3(0, 0, 22))
		_hemisferio(Osso.TRONCO, 0.13, Vector3(x - 0.03, 0.33, 0), _v.cor_roupa_detalhe.darkened(0.2),
			Vector3(1.05, 0.7, 1.05), Vector3(0, 0, 22))
		_toro(Osso.TRONCO, 0.15, 0.172, Vector3(x, 0.398, 0), OURO, Vector3(0, 0, 22))
	if _v.objeto == "cajado":
		_cilindro(Osso.OBJETO, 0.026, 0.03, 1.62, Vector3(0, 0.03, 0), Color(0.42, 0.28, 0.18))
		_cilindro(Osso.OBJETO, 0.04, 0.04, 0.12, Vector3(0, -0.02, 0), COBRE, Vector3.ZERO, false)
		_cilindro(Osso.OBJETO, 0.035, 0.03, 0.06, Vector3(0, -0.78, 0), METAL, Vector3.ZERO, false)
		_cilindro(Osso.OBJETO, 0.045, 0.07, 0.1, Vector3(0, 0.86, 0), COBRE)
		# Cristal na ponta (octaedro) entre três garras.
		_octaedro(Osso.OBJETO, 0.075, 0.26, Vector3(0, 1.05, 0), _cor.lightened(0.15), 0.85)
		for k in 3:
			var a := TAU * k / 3.0
			_caixa(Osso.OBJETO, Vector3(0.02, 0.16, 0.02), Vector3(sin(a) * 0.07, 0.96, cos(a) * 0.07), COBRE,
				Vector3(cos(a) * 18.0, 0, -sin(a) * 18.0), false)


# --- Peças ---------------------------------------------------------------------------------------------------------

func _lote(contorno: bool) -> Lote:
	return _corpo if contorno else _detalhe


func _xf(osso: int, pos: Vector3, rot: Vector3, esc: Vector3) -> Transform3D:
	var b := Basis.from_euler(rot * (PI / 180.0)) * Basis.from_scale(esc)
	return Transform3D(b, _globais[osso] + pos)


func _caixa(osso: int, tam: Vector3, pos: Vector3, cor: Color, rot := Vector3.ZERO, contorno := true, brilho := 0.0,
		esc := Vector3.ONE) -> void:
	var m := BoxMesh.new()
	m.size = tam
	_lote(contorno).juntar(m.get_mesh_arrays(), _xf(osso, pos, rot, esc), osso, cor, brilho)


func _esfera(osso: int, raio: float, pos: Vector3, cor: Color, esc := Vector3.ONE, contorno := true,
		brilho := 0.0) -> void:
	var m := SphereMesh.new()
	m.radius = raio
	m.height = raio * 2.0
	m.radial_segments = 14 if raio > 0.1 else 10
	m.rings = 7 if raio > 0.1 else 5
	_lote(contorno).juntar(m.get_mesh_arrays(), _xf(osso, pos, Vector3.ZERO, esc), osso, cor, brilho)


func _hemisferio(osso: int, raio: float, pos: Vector3, cor: Color, esc := Vector3.ONE, rot := Vector3.ZERO) -> void:
	var m := SphereMesh.new()
	m.radius = raio
	m.height = raio
	m.is_hemisphere = true
	m.radial_segments = 14
	m.rings = 5
	_corpo.juntar(m.get_mesh_arrays(), _xf(osso, pos, rot, esc), osso, cor, 0.0)


func _cilindro(osso: int, r_topo: float, r_base: float, altura: float, pos: Vector3, cor: Color, rot := Vector3.ZERO,
		contorno := true, brilho := 0.0, esc := Vector3.ONE) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r_topo
	m.bottom_radius = r_base
	m.height = altura
	m.radial_segments = 12 if maxf(r_topo, r_base) > 0.1 else 8
	m.rings = 1
	_lote(contorno).juntar(m.get_mesh_arrays(), _xf(osso, pos, rot, esc), osso, cor, brilho)


func _capsula(osso: int, raio: float, altura: float, pos: Vector3, cor: Color, rot := Vector3.ZERO,
		contorno := true) -> void:
	var m := CapsuleMesh.new()
	m.radius = raio
	m.height = maxf(altura, raio * 2.0)
	m.radial_segments = 10
	m.rings = 3
	_lote(contorno).juntar(m.get_mesh_arrays(), _xf(osso, pos, rot, Vector3.ONE), osso, cor, 0.0)


func _prisma(osso: int, tam: Vector3, pos: Vector3, cor: Color, rot := Vector3.ZERO, contorno := false) -> void:
	var m := PrismMesh.new()
	m.size = tam
	_lote(contorno).juntar(m.get_mesh_arrays(), _xf(osso, pos, rot, Vector3.ONE), osso, cor, 0.0)


func _toro(osso: int, interno: float, externo: float, pos: Vector3, cor: Color, rot := Vector3.ZERO) -> void:
	var m := TorusMesh.new()
	m.inner_radius = interno
	m.outer_radius = externo
	m.rings = 16
	m.ring_segments = 6
	_corpo.juntar(m.get_mesh_arrays(), _xf(osso, pos, rot, Vector3.ONE), osso, cor, 0.0)


## Cone fino (mecha de cabelo, ponta de tiara) que sai de `base` na direção `dir`.
func _ponta(osso: int, base: Vector3, dir: Vector3, raio: float, comprimento: float, cor: Color) -> void:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = raio
	m.height = comprimento
	m.radial_segments = 5
	m.rings = 1
	var eixo := dir.normalized()
	var giro := Basis(Quaternion(Vector3.UP, eixo))
	var xf := Transform3D(giro, _globais[osso] + base + eixo * comprimento * 0.5)
	_corpo.juntar(m.get_mesh_arrays(), xf, osso, cor, 0.0)


## Octaedro (cristal) de raio e altura dados.
func _octaedro(osso: int, raio: float, altura: float, pos: Vector3, cor: Color, brilho: float) -> void:
	var m := SphereMesh.new()
	m.radius = raio
	m.height = altura
	m.radial_segments = 4
	m.rings = 1
	_corpo.juntar(m.get_mesh_arrays(), _xf(osso, pos, Vector3.ZERO, Vector3.ONE), osso, cor, brilho)


## Caixa que afina ou alarga de cima para baixo (capa, aba do casaco, ponta de faixa): `larguras` = (topo, base);
## `prof_base` (opcional) = profundidade embaixo (padrão: a mesma de cima).
func _trapezio(osso: int, larguras: Vector2, altura: float, prof: float, pos: Vector3, cor: Color,
		rot := Vector3.ZERO, contorno := true, brilho := 0.0, prof_base := -1.0) -> void:
	var m := BoxMesh.new()
	m.size = Vector3.ONE
	var arr := m.get_mesh_arrays()
	var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var pb := prof if prof_base < 0.0 else prof_base
	for k in vv.size():
		var p := vv[k]
		var f := 0.5 - p.y  # 0 em cima, 1 embaixo
		p.x *= lerpf(larguras.x, larguras.y, f)
		p.z *= lerpf(prof, pb, f)
		p.y *= altura
		vv[k] = p
	arr[Mesh.ARRAY_VERTEX] = vv
	_lote(contorno).juntar(arr, _xf(osso, pos, rot, Vector3.ONE), osso, cor, brilho)


## Peças acumuladas de um material: vértices no espaço do modelo, cada um preso a um osso (peso 1).
class Lote:
	## false = malha sem esqueleto (peças paradas, ex.: o pedestal das bases do Salão).
	var com_ossos := true
	var vertices := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var ossos := PackedInt32Array()
	var pesos := PackedFloat32Array()
	var indices := PackedInt32Array()

	## Junta as arrays de uma malha primitiva, transformadas por `xf`, presas ao `osso`, na `cor` (alfa = 1 - brilho).
	func juntar(arr: Array, xf: Transform3D, osso: int, cor: Color, brilho: float) -> void:
		var base := vertices.size()
		var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var nb := xf.basis.inverse().transposed()
		var c := Color(cor.r, cor.g, cor.b, 1.0 - clampf(brilho, 0.0, 1.0))
		for k in vv.size():
			vertices.append(xf * vv[k])
			normais.append((nb * nn[k]).normalized())
			cores.append(c)
			ossos.append(osso)
			ossos.append(0)
			ossos.append(0)
			ossos.append(0)
			pesos.append(1.0)
			pesos.append(0.0)
			pesos.append(0.0)
			pesos.append(0.0)
		var ii = arr[Mesh.ARRAY_INDEX]
		if ii == null or (ii as PackedInt32Array).is_empty():
			for k in vv.size():
				indices.append(base + k)
		else:
			for k: int in ii:
				indices.append(base + k)

	## Quantos vértices o lote tem.
	func tamanho() -> int:
		return vertices.size()

	## A malha com esqueleto (vazia se o lote não tem peças).
	func malha() -> ArrayMesh:
		var m := ArrayMesh.new()
		if vertices.is_empty():
			return m
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vertices
		arr[Mesh.ARRAY_NORMAL] = normais
		arr[Mesh.ARRAY_COLOR] = cores
		if com_ossos:
			arr[Mesh.ARRAY_BONES] = ossos
			arr[Mesh.ARRAY_WEIGHTS] = pesos
		arr[Mesh.ARRAY_INDEX] = indices
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m
