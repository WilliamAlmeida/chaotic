@tool
class_name FormasCenario
extends RefCounted
## Biblioteca de formas do cenário, todas geradas por código (ConstrutorMalha) e pintadas por cor
## de vértice: props da paisagem (árvore, cristal, farol...), peças de borda e os obstáculos.
## Também entrega os materiais do cenário (cel shading por vértice, líquido, névoa).
## Tudo fica em cache: a mesma forma com as mesmas cores e semente é montada uma vez só.
## Placeholders até os modelos definitivos (Blender/Hunyuan3D/Tripo) entrarem.

## Balanço da brisa no capim alto das arenas (m na ponta por m de altura da folha).
const FORCA_BRISA := 0.09
const SHADER_TOON := preload("res://shaders/cenario_toon.gdshader")
const SHADER_LIQUIDO := preload("res://shaders/cenario_liquido.gdshader")
const SHADER_NEVOA := preload("res://shaders/cenario_nevoa.gdshader")
const SEM_COR := ConstrutorMalha.SEM_COR
const SOMBRA_PADRAO := Color(0.5, 0.47, 0.66)

## Formas de `malha()`. Medidas em metros com a base em y = 0 (salvo "montanha", de raio e altura 1).
const FORMAS: PackedStringArray = [
	"rocha", "rocha_pontuda", "montanha", "vulcao", "basalto", "fumarola",
	"arvore", "pinheiro", "arbusto", "cogumelo", "toco", "tufo", "raiz",
	"cristal", "caco", "ossada",
	"coluna", "coluna_quebrada", "coluna_caida", "arco", "arco_ruina", "muro_ruina", "estatua", "estandarte", "mureta",
	"bloco", "andaime", "guindaste", "paredao_degraus",
	"haste", "bobina", "plataforma", "nuvem", "relampago", "poste",
	"rochedo", "coral", "coluna_coral", "farol", "ilha", "amurada",
	"arquibancada", "torcida", "painel", "torre_rede", "poste_luz", "emblema", "barreira",
]
## Estilos de `obstaculo()`.
const ESTILOS_OBSTACULO: PackedStringArray = [
	"rocha", "pilar", "arvore", "cristal", "coluna_quebrada", "tronco", "coral", "bobina", "bloco",
	"basalto", "pilone", "coluna_coral", "cogumelo", "toco", "pilar_rachado", "torre_choque",
]

static var _malhas: Dictionary = {}
static var _materiais: Dictionary = {}
## Shader do cenário -> a variante dele que dissolve (material_dissolvido).
static var _shaders_dissolver: Dictionary = {}


## Material de cel shading por cor de vértice (com contorno opcional). Compartilhado por chave.
static func material(contorno := true, forca_emissao := 2.0, cor_sombra := SOMBRA_PADRAO, tinta := Color.WHITE) -> ShaderMaterial:
	var chave := "toon|%s|%.2f|%s|%s" % [contorno, forca_emissao, cor_sombra.to_html(), tinta.to_html()]
	if not _materiais.has(chave):
		var mat := ShaderMaterial.new()
		mat.shader = SHADER_TOON
		mat.set_shader_parameter("forca_emissao", forca_emissao)
		mat.set_shader_parameter("cor_sombra", cor_sombra)
		mat.set_shader_parameter("tinta", tinta)
		if contorno:
			mat.next_pass = Efeitos.material_contorno()
		_materiais[chave] = mat
	return _materiais[chave]


## Material do capim alto das arenas: o do cenário, sem contorno, com as folhas balançando ao vento
## (cenario_toon.gdshader, grupo "vento"). `altura`: altura (m) da folha na malha.
static func material_capim(altura: float) -> ShaderMaterial:
	var chave := "capim|%.2f" % altura
	if not _materiais.has(chave):
		var mat := material(false).duplicate() as ShaderMaterial
		mat.set_shader_parameter("forca_vento", FORCA_BRISA)
		mat.set_shader_parameter("altura_vento", altura)
		_materiais[chave] = mat
	return _materiais[chave]


## Cópia de um material do cenário (com o contorno) que sabe se desfazer: o parâmetro "dissolver" vai de 0 (inteira)
## a 1 (sumiu); mude com dissolver(). O GL Compatibility ignora GeometryInstance3D.transparency, por isso a dissolução
## é do shader. A variante é à parte (#define) para o `discard` não pesar em quem nunca some.
## null se algum passo do material não tiver a variante.
static func material_dissolvido(original: Material) -> ShaderMaterial:
	var base := original as ShaderMaterial
	if base == null or base.shader == null or not base.shader.code.contains("#ifdef DISSOLVER"):
		return null
	if not _shaders_dissolver.has(base.shader):
		var variante := Shader.new()
		variante.code = base.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define DISSOLVER")
		_shaders_dissolver[base.shader] = variante
	var mat := base.duplicate() as ShaderMaterial
	mat.shader = _shaders_dissolver[base.shader]
	if base.next_pass != null:
		var passo := material_dissolvido(base.next_pass)
		if passo == null:
			return null
		mat.next_pass = passo
	return mat


## Muda o quanto um material de material_dissolvido() está desfeito (0 a 1), junto com o contorno.
static func dissolver(mat: ShaderMaterial, quanto: float) -> void:
	var passo := mat
	while passo != null:
		passo.set_shader_parameter("dissolver", quanto)
		passo = passo.next_pass as ShaderMaterial


## Material de líquido animado ("lava" ou "agua"). `raio_borda` > 0 desenha a beirada da poça.
static func material_liquido(tipo: String, raio_borda := 0.0, cor_sombra := SOMBRA_PADRAO) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_LIQUIDO
	mat.set_shader_parameter("raio_borda", raio_borda)
	mat.set_shader_parameter("cor_sombra", cor_sombra)
	if tipo == "lava":
		mat.set_shader_parameter("cor_funda", Color(0.8, 0.17, 0.03))
		mat.set_shader_parameter("cor_rasa", Color(1.0, 0.42, 0.06))
		mat.set_shader_parameter("cor_veio", Color(1.0, 0.86, 0.35))
		mat.set_shader_parameter("cor_borda", Color(0.16, 0.07, 0.06))
		mat.set_shader_parameter("emissao", 1.3)
		mat.set_shader_parameter("emissao_veio", 2.6)
		mat.set_shader_parameter("escala", 0.5)
		mat.set_shader_parameter("velocidade", 0.09)
		mat.set_shader_parameter("largura_veio", 0.11)
		mat.set_shader_parameter("largura_borda", 0.3)
	else:
		mat.set_shader_parameter("cor_funda", Color(0.07, 0.3, 0.62))
		mat.set_shader_parameter("cor_rasa", Color(0.16, 0.52, 0.85))
		mat.set_shader_parameter("cor_veio", Color(0.8, 0.96, 1.0))
		mat.set_shader_parameter("cor_borda", Color(0.93, 0.98, 1.0))
		mat.set_shader_parameter("emissao", 0.12)
		mat.set_shader_parameter("emissao_veio", 0.45)
		mat.set_shader_parameter("escala", 0.8)
		mat.set_shader_parameter("velocidade", 0.22)
		mat.set_shader_parameter("largura_veio", 0.07)
		mat.set_shader_parameter("largura_borda", 0.22)
	return mat


## Material de tufo de névoa/fumaça (transparente, sem luz).
static func material_nevoa(cor: Color, opacidade := 0.5, maciez := 2.0) -> ShaderMaterial:
	var chave := "nevoa|%s|%.2f|%.2f" % [cor.to_html(), opacidade, maciez]
	if not _materiais.has(chave):
		var mat := ShaderMaterial.new()
		mat.shader = SHADER_NEVOA
		mat.set_shader_parameter("cor", cor)
		mat.set_shader_parameter("opacidade", opacidade)
		mat.set_shader_parameter("maciez", maciez)
		_materiais[chave] = mat
	return _materiais[chave]


## Malha da forma pedida, pintada com até três cores (a = principal, b = secundária, c = detalhe/brilho).
static func malha(forma: String, cor_a: Color, cor_b: Color, cor_c: Color, semente := 0) -> ArrayMesh:
	var chave := "%s|%s|%s|%s|%d" % [forma, cor_a.to_html(), cor_b.to_html(), cor_c.to_html(), semente]
	if _malhas.has(chave):
		return _malhas[chave]
	var c := ConstrutorMalha.new()
	var g := RandomNumberGenerator.new()
	g.seed = hash(forma) + semente * 7919
	match forma:
		"rocha": _rocha(c, cor_a, g)
		"rocha_pontuda": _rocha_pontuda(c, cor_a, g)
		"montanha": _montanha(c, cor_a, cor_b, cor_c, g)
		"vulcao": _vulcao(c, cor_a, cor_b, cor_c, g)
		"basalto": _basalto(c, cor_a, g)
		"fumarola": _fumarola(c, cor_a, cor_c, g)
		"arvore": _arvore(c, cor_a, cor_b, cor_c, g)
		"pinheiro": _pinheiro(c, cor_a, cor_b, cor_c)
		"arbusto": _arbusto(c, cor_b, cor_c, g)
		"cogumelo": _cogumelo(c, cor_a, cor_b, cor_c)
		"toco": _toco(c, cor_a, cor_b)
		"tufo": _tufo(c, cor_b, cor_c, g)
		"raiz": _raiz(c, cor_a, cor_b, g)
		"cristal": _cristal(c, cor_a, cor_b, cor_c, g)
		"caco": _caco(c, cor_a, cor_b, g)
		"ossada": _ossada(c, cor_a)
		"coluna": _coluna(c, cor_a)
		"coluna_quebrada": _coluna_quebrada(c, cor_a, g)
		"coluna_caida": _coluna_caida(c, cor_a)
		"arco": _arco(c, cor_a, g, false)
		"arco_ruina": _arco(c, cor_a, g, true)
		"muro_ruina": _muro_ruina(c, cor_a, g)
		"estatua": _estatua(c, cor_a, cor_b, cor_c)
		"estandarte": _estandarte(c, cor_a, cor_b, cor_c)
		"mureta": _mureta(c, cor_a, g)
		"bloco": _bloco(c, cor_a, g)
		"andaime": _andaime(c, cor_a, cor_b)
		"guindaste": _guindaste(c, cor_a, cor_b, cor_c)
		"paredao_degraus": _paredao_degraus(c, cor_a, cor_b, g)
		"haste": _haste(c, cor_a, cor_b, cor_c)
		"bobina": _bobina(c, cor_a, cor_b, cor_c)
		"plataforma": _plataforma(c, cor_a, cor_b, cor_c, g)
		"nuvem": _nuvem(c, cor_a, cor_b, g)
		"relampago": _relampago(c, cor_c, g)
		"poste": _poste(c, cor_a, cor_b, cor_c)
		"rochedo": _rochedo(c, cor_a, cor_b, g)
		"coral": _coral(c, cor_a, cor_b, cor_c, g)
		"coluna_coral": _coluna_coral(c, cor_a, cor_b, cor_c, g)
		"farol": _farol(c, cor_a, cor_b, cor_c, g)
		"ilha": _ilha(c, cor_a, cor_b, cor_c, g)
		"amurada": _amurada(c, cor_a, cor_b)
		"arquibancada": _arquibancada(c, cor_a, cor_b, cor_c)
		"torcida": _torcida(c, cor_a, cor_b, cor_c, g)
		"painel": _painel(c, cor_a, cor_b, cor_c, g)
		"torre_rede": _torre_rede(c, cor_a, cor_b, cor_c)
		"poste_luz": _poste_luz(c, cor_a, cor_c)
		"emblema": _emblema(c, cor_b, cor_c)
		"barreira": _barreira(c, cor_a, cor_c)
		_: _rocha(c, cor_a, g)
	var resultado := c.malha()
	_malhas[chave] = resultado
	return resultado


## Malha de um obstáculo: cabe no cilindro de colisão `raio` x `altura` (só a copa da árvore
## passa do raio, bem acima da cabeça dos lutadores).
static func obstaculo(estilo: String, raio: float, altura: float, cor: Color, cor_detalhe: Color, semente := 0) -> ArrayMesh:
	var chave := "obst|%s|%.2f|%.2f|%s|%s|%d" % [estilo, raio, altura, cor.to_html(), cor_detalhe.to_html(), semente]
	if _malhas.has(chave):
		return _malhas[chave]
	var c := ConstrutorMalha.new()
	var g := RandomNumberGenerator.new()
	g.seed = hash(estilo) + semente * 7919
	var d := cor_detalhe
	match estilo:
		"pilar": _obst_pilar(c, raio, altura, d if d.a > 0.0 else Color(0.85, 0.84, 0.78))
		"arvore": _obst_arvore(c, raio, altura, Color(0.42, 0.28, 0.17), d if d.a > 0.0 else Color(0.24, 0.52, 0.26), g)
		"cristal": _obst_cristal(c, raio, altura, cor, d if d.a > 0.0 else Color(0.55, 0.9, 0.95), g)
		"coluna_quebrada": _obst_coluna_quebrada(c, raio, altura, d if d.a > 0.0 else Color(0.82, 0.8, 0.72), g)
		"tronco": _obst_tronco(c, raio, altura, Color(0.36, 0.25, 0.17), d if d.a > 0.0 else Color(0.3, 0.5, 0.25), g)
		"coral": _obst_coral(c, raio, altura, cor, d if d.a > 0.0 else Color(0.95, 0.45, 0.5), g)
		"bobina": _obst_bobina(c, raio, altura, cor, d if d.a > 0.0 else Color(0.5, 0.9, 1.0))
		"bloco": _obst_bloco(c, raio, altura, cor, g)
		"basalto": _obst_basalto(c, raio, altura, cor, g)
		"pilone": _obst_pilone(c, raio, altura, cor, d if d.a > 0.0 else Color(0.4, 0.9, 1.0))
		"coluna_coral": _obst_coluna_coral(c, raio, altura, cor, d if d.a > 0.0 else Color(0.95, 0.5, 0.45), g)
		"cogumelo": _obst_cogumelo(c, raio, altura, d if d.a > 0.0 else Color(0.16, 0.62, 0.66), g)
		"pilar_rachado": _obst_pilar_rachado(c, raio, altura, d if d.a > 0.0 else cor.lightened(0.25), g)
		"torre_choque": _obst_torre_choque(c, raio, altura, cor, d if d.a > 0.0 else Color(1.0, 0.86, 0.2))
		"toco": _obst_toco(c, raio, altura, Color(0.42, 0.28, 0.17), d if d.a > 0.0 else Color(0.3, 0.5, 0.25), g)
		_: _obst_rocha(c, raio, altura, cor, g)
	var resultado := c.malha()
	_malhas[chave] = resultado
	return resultado


static func _t(pos: Vector3, rot := Vector3.ZERO, escala := Vector3.ONE) -> Transform3D:
	return ConstrutorMalha.t(pos, rot, escala)


# --- Rocha, vulcão e afins ---------------------------------------------------------------------

static func _rocha(c: ConstrutorMalha, a: Color, g: RandomNumberGenerator) -> void:
	c.esfera(_t(Vector3(0, 0.45, 0)), Vector3(1.0, 0.85, 0.9), a.darkened(0.2), 7, 4, 0.2, g, true, a.lightened(0.08))
	c.esfera(_t(Vector3(0.8, 0.2, 0.35)), Vector3(0.5, 0.42, 0.45), a.darkened(0.27), 6, 3, 0.2, g, true, a)
	c.esfera(_t(Vector3(-0.6, 0.15, -0.55)), Vector3(0.38, 0.3, 0.4), a.darkened(0.24), 6, 3, 0.2, g, true, a.darkened(0.05))


static func _rocha_pontuda(c: ConstrutorMalha, a: Color, g: RandomNumberGenerator) -> void:
	for i in 5:
		var pos := Vector3(g.randf_range(-0.6, 0.6), -0.2, g.randf_range(-0.6, 0.6))
		var rot := Vector3(g.randf_range(-0.28, 0.28), g.randf() * TAU, g.randf_range(-0.28, 0.28))
		var h := 4.6 if i == 0 else g.randf_range(1.6, 3.6)
		c.prisma(_t(pos, rot), g.randf_range(0.42, 0.7), g.randf_range(0.04, 0.16), h, 5, a.darkened(0.22), true, a.lightened(0.1))


static func _montanha(c: ConstrutorMalha, a: Color, b: Color, d: Color, g: RandomNumberGenerator) -> void:
	var perfil := PackedVector2Array([Vector2(1.0, -0.02), Vector2(0.8, 0.16), Vector2(0.58, 0.4), Vector2(0.36, 0.64),
		Vector2(0.17, 0.86), Vector2(0.0, 1.0)])
	var cores := PackedColorArray([a.darkened(0.12), a, a.lerp(b, 0.5), b, d, d])
	c.revolucao(_t(Vector3.ZERO), perfil, 9, cores, true, 0.2, g)
	c.revolucao(_t(Vector3(0.62, 0.0, 0.3), Vector3(0, 1.0, 0), Vector3(0.62, 0.6, 0.62)), perfil, 7, cores, true, 0.22, g)
	c.revolucao(_t(Vector3(-0.55, 0.0, -0.4), Vector3(0, 2.3, 0), Vector3(0.5, 0.42, 0.5)), perfil, 7, cores, true, 0.22, g)


static func _vulcao(c: ConstrutorMalha, a: Color, b: Color, d: Color, g: RandomNumberGenerator) -> void:
	var perfil := PackedVector2Array([Vector2(78, -2), Vector2(56, 8), Vector2(40, 20), Vector2(28, 32), Vector2(20, 42),
		Vector2(16, 48), Vector2(11, 44), Vector2(0, 43)])
	var cores := PackedColorArray([a.darkened(0.15), a, a, b, b, b.lightened(0.1), d, d])
	var emissoes := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.2, 1.0, 1.0])
	c.revolucao(_t(Vector3.ZERO), perfil, 12, cores, true, 0.05, g, emissoes)
	# Escorridos de lava descendo a encosta.
	for i in 5:
		var ang := TAU * i / 5.0 + g.randf_range(-0.3, 0.3)
		var pontos := PackedVector3Array()
		for k in 6:
			var p := perfil[5 - k]
			var desvio := ang + sin(k * 1.7 + i) * 0.1
			pontos.append(Vector3(cos(desvio) * (p.x + 1.6), p.y + 0.6, sin(desvio) * (p.x + 1.6)))
		c.tubo(_t(Vector3.ZERO), pontos, 2.6, 1.0, 5, d, true, d.darkened(0.25), 1.0)


static func _basalto(c: ConstrutorMalha, a: Color, g: RandomNumberGenerator) -> void:
	var passos: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 0.87), Vector2(-0.5, 0.87), Vector2(-1, 0),
		Vector2(-0.5, -0.87), Vector2(0.5, -0.87)]
	for i in passos.size():
		var p := passos[i]
		var h := 4.6 if i == 0 else g.randf_range(1.2, 3.8)
		c.prisma(_t(Vector3(p.x * 0.95, -0.2, p.y * 0.95), Vector3(0, PI / 6.0, 0)), 0.56, 0.52, h, 6, a.darkened(0.28), true, a.lightened(0.12))


static func _fumarola(c: ConstrutorMalha, a: Color, d: Color, g: RandomNumberGenerator) -> void:
	var perfil := PackedVector2Array([Vector2(1.9, -0.2), Vector2(1.3, 0.8), Vector2(0.85, 1.7), Vector2(0.6, 1.5), Vector2(0.0, 1.45)])
	var cores := PackedColorArray([a.darkened(0.2), a, a.lightened(0.1), d, d])
	c.revolucao(_t(Vector3.ZERO), perfil, 7, cores, true, 0.12, g, PackedFloat32Array([0.0, 0.0, 0.1, 1.0, 1.0]))


# --- Vegetação ----------------------------------------------------------------------------------

static func _arvore(c: ConstrutorMalha, a: Color, b: Color, d: Color, g: RandomNumberGenerator) -> void:
	var tr := _t(Vector3.ZERO)
	c.prisma(_t(Vector3(0, -0.2, 0)), 1.0, 0.55, 1.0, 7, a.darkened(0.22), false, a)
	c.tubo(tr, PackedVector3Array([Vector3(0, 0.6, 0), Vector3(0.18, 2.6, 0.06), Vector3(-0.05, 4.6, -0.1), Vector3(0.2, 6.6, 0.0)]),
		0.55, 0.32, 7, a, false, a.lightened(0.08))
	c.tubo(tr, PackedVector3Array([Vector3(0.0, 4.2, 0), Vector3(-1.2, 5.4, 0.6), Vector3(-2.0, 6.0, 0.9)]), 0.22, 0.1, 5, a)
	c.tubo(tr, PackedVector3Array([Vector3(0.1, 4.6, 0), Vector3(1.2, 5.6, -0.8), Vector3(1.9, 6.3, -1.3)]), 0.22, 0.1, 5, a)
	var fundo := b.darkened(0.32)
	c.esfera(_t(Vector3(0.2, 7.3, 0.0)), Vector3(3.0, 2.3, 3.0), fundo, 8, 5, 0.1, g, false, b)
	c.esfera(_t(Vector3(-2.1, 6.3, 0.9)), Vector3(2.0, 1.6, 2.0), fundo, 7, 4, 0.1, g, false, b)
	c.esfera(_t(Vector3(2.0, 6.6, -1.3)), Vector3(2.1, 1.7, 2.1), fundo, 7, 4, 0.1, g, false, b)
	c.esfera(_t(Vector3(0.4, 8.9, 0.5)), Vector3(1.9, 1.5, 1.9), b, 7, 4, 0.1, g, false, d)


static func _pinheiro(c: ConstrutorMalha, a: Color, b: Color, d: Color) -> void:
	c.prisma(_t(Vector3(0, -0.2, 0)), 0.5, 0.3, 3.4, 6, a.darkened(0.15), false, a)
	for i in 4:
		var raio := 2.9 - i * 0.6
		c.prisma(_t(Vector3(0, 2.2 + i * 2.1, 0), Vector3(0, i * 0.5, 0)), raio, 0.3 if i < 3 else 0.0, 3.0, 7,
			b.darkened(0.3 - i * 0.05), false, b.lerp(d, i / 3.0), 0.0, true)


static func _arbusto(c: ConstrutorMalha, b: Color, d: Color, g: RandomNumberGenerator) -> void:
	c.esfera(_t(Vector3(0, 0.55, 0)), Vector3(1.0, 0.8, 1.0), b.darkened(0.32), 7, 4, 0.12, g, false, b)
	c.esfera(_t(Vector3(0.75, 0.4, 0.3)), Vector3(0.65, 0.55, 0.65), b.darkened(0.32), 6, 4, 0.12, g, false, b)
	c.esfera(_t(Vector3(-0.6, 0.45, -0.5)), Vector3(0.7, 0.6, 0.7), b.darkened(0.25), 6, 4, 0.12, g, false, d)


static func _cogumelo(c: ConstrutorMalha, a: Color, b: Color, d: Color) -> void:
	c.revolucao(_t(Vector3.ZERO), PackedVector2Array([Vector2(0.3, -0.1), Vector2(0.2, 0.5), Vector2(0.16, 1.0)]), 7,
		PackedColorArray([a.darkened(0.18), a, a.lightened(0.1)]))
	# Chapéu: por baixo (lamelas) brilha na cor de detalhe.
	c.revolucao(_t(Vector3.ZERO), PackedVector2Array([Vector2(0.14, 0.94), Vector2(0.95, 0.86), Vector2(1.0, 1.0),
		Vector2(0.72, 1.32), Vector2(0.34, 1.5), Vector2(0.0, 1.55)]), 9,
		PackedColorArray([d, d, b.darkened(0.2), b, b.lightened(0.1), b.lightened(0.15)]), false, 0.0, null,
		PackedFloat32Array([0.9, 0.9, 0.0, 0.0, 0.0, 0.0]))
	for i in 5:
		var ang := TAU * i / 5.0 + 0.4
		c.esfera(_t(Vector3(cos(ang) * 0.52, 1.37, sin(ang) * 0.52)), Vector3(0.13, 0.07, 0.13), d.lightened(0.3), 5, 3, 0.0, null,
			false, SEM_COR, 0.6)


static func _toco(c: ConstrutorMalha, a: Color, b: Color) -> void:
	var tr := _t(Vector3.ZERO)
	c.prisma(_t(Vector3(0, -0.1, 0)), 0.9, 0.62, 1.0, 8, a.darkened(0.22), false, a)
	c.prisma(_t(Vector3(0, 0.9, 0)), 0.6, 0.56, 0.1, 8, b, false)
	for i in 3:
		var ang := TAU * i / 3.0 + 0.5
		var dir := Vector3(cos(ang), 0, sin(ang))
		c.tubo(tr, PackedVector3Array([dir * 0.5 + Vector3(0, 0.5, 0), dir * 1.1 + Vector3(0, 0.2, 0), dir * 1.7 + Vector3(0, -0.2, 0)]),
			0.24, 0.1, 5, a.darkened(0.1))


static func _tufo(c: ConstrutorMalha, b: Color, d: Color, g: RandomNumberGenerator) -> void:
	for i in 6:
		var rot := Vector3(g.randf_range(-0.4, 0.4), g.randf() * TAU, g.randf_range(-0.4, 0.4))
		c.prisma(_t(Vector3(g.randf_range(-0.2, 0.2), -0.05, g.randf_range(-0.2, 0.2)), rot), 0.1, 0.0, g.randf_range(0.5, 1.0), 4,
			b.darkened(0.3), true, d)


static func _raiz(c: ConstrutorMalha, a: Color, b: Color, g: RandomNumberGenerator) -> void:
	var tr := _t(Vector3.ZERO)
	c.tubo(tr, PackedVector3Array([Vector3(-1.3, -0.2, 0), Vector3(-0.8, 0.65, 0.12), Vector3(0, 0.95, 0), Vector3(0.8, 0.6, -0.12),
		Vector3(1.35, -0.2, 0)]), 0.3, 0.18, 6, a.darkened(0.18), false, a)
	c.tubo(tr, PackedVector3Array([Vector3(-0.3, 0.85, 0), Vector3(-0.1, 0.5, 0.7), Vector3(0.2, -0.2, 1.1)]), 0.16, 0.08, 5, a)
	c.esfera(_t(Vector3(0.9, 0.2, 0.5)), Vector3(0.45, 0.32, 0.45), b.darkened(0.28), 6, 3, 0.1, g, false, b)


# --- Vidro, cristal e ossos ---------------------------------------------------------------------

## Um cristal: prisma de 6 faces com ponta.
static func _gema(c: ConstrutorMalha, tr: Transform3D, raio: float, altura: float, a: Color, b: Color, d: Color, emissao := 0.3) -> void:
	c.prisma(tr, raio * 0.85, raio, altura * 0.74, 6, a.darkened(0.15), true, b, emissao)
	c.prisma(tr * _t(Vector3(0, altura * 0.74, 0)), raio, 0.0, altura * 0.26, 6, b, true, d, emissao)


static func _cristal(c: ConstrutorMalha, a: Color, b: Color, d: Color, g: RandomNumberGenerator) -> void:
	_gema(c, _t(Vector3(0, -0.15, 0), Vector3(0.06, 0.3, -0.05)), 0.5, 3.4, a, b, d)
	for i in 4:
		var pos := Vector3(g.randf_range(-0.5, 0.5), -0.15, g.randf_range(-0.5, 0.5))
		var rot := Vector3(g.randf_range(-0.5, 0.5), g.randf() * TAU, g.randf_range(-0.5, 0.5))
		var h := g.randf_range(1.2, 2.6)
		_gema(c, _t(pos, rot), h * g.randf_range(0.13, 0.18), h, a, b, d)


static func _caco(c: ConstrutorMalha, a: Color, b: Color, g: RandomNumberGenerator) -> void:
	for i in 3:
		var rot := Vector3(g.randf_range(-0.35, 0.35), g.randf() * TAU, g.randf_range(-0.35, 0.35))
		c.caixa(_t(Vector3(g.randf_range(-0.4, 0.4), -0.1, g.randf_range(-0.4, 0.4)), rot),
			Vector3(g.randf_range(0.5, 0.9), g.randf_range(1.2, 2.6), 0.1), a.darkened(0.1), 0.06, 0.25, b)


static func _ossada(c: ConstrutorMalha, a: Color) -> void:
	var tr := _t(Vector3.ZERO)
	var ponta := a.darkened(0.22)
	c.tubo(tr, PackedVector3Array([Vector3(-3.6, 0.1, 0), Vector3(-1.5, 0.45, 0), Vector3(1.0, 0.5, 0), Vector3(3.2, 0.35, 0)]), 0.16, 0.3, 6, ponta, false, a)
	for k in 6:
		var x := -2.6 + k * 1.0
		var alto := 0.55 + 0.45 * sin(PI * (k + 0.5) / 6.0)
		for lado: float in [-1.0, 1.0]:
			c.tubo(tr, PackedVector3Array([Vector3(x, 0.2, 0.3 * lado), Vector3(x, 1.2 * alto, 1.8 * lado), Vector3(x, 2.6 * alto, 2.0 * lado),
				Vector3(x, 3.6 * alto, 1.2 * lado), Vector3(x, 4.0 * alto, 0.4 * lado)]), 0.2, 0.07, 5, a, false, ponta)
	# Crânio com dois chifres.
	c.esfera(_t(Vector3(4.2, 0.7, 0)), Vector3(1.0, 0.75, 0.75), ponta, 7, 4, 0.08, null, true, a)
	c.caixa(_t(Vector3(5.2, 0.15, 0), Vector3(0, 0, -0.15)), Vector3(1.2, 0.55, 0.7), a, 0.6)
	for lado: float in [-1.0, 1.0]:
		c.tubo(tr, PackedVector3Array([Vector3(3.9, 1.2, 0.45 * lado), Vector3(3.5, 2.0, 1.0 * lado), Vector3(3.8, 2.8, 1.3 * lado)]), 0.2, 0.04, 5, a, false, ponta)


# --- Pedra talhada: colunas, arcos, muros, estátua -----------------------------------------------

static func _coluna(c: ConstrutorMalha, a: Color, altura := 7.0, raio := 0.55) -> void:
	c.caixa(_t(Vector3(0, -0.1, 0)), Vector3(raio * 3.0, 0.5, raio * 3.0), a.darkened(0.2), 1.0, 0.0, a.darkened(0.08))
	c.prisma(_t(Vector3(0, 0.4, 0)), raio * 1.25, raio * 1.05, 0.3, 10, a.darkened(0.1), false)
	c.prisma(_t(Vector3(0, 0.7, 0)), raio, raio * 0.86, altura - 1.6, 10, a.darkened(0.08), false, a.lightened(0.06))
	c.prisma(_t(Vector3(0, altura - 0.9, 0)), raio * 0.9, raio * 1.4, 0.4, 10, a, false)
	c.caixa(_t(Vector3(0, altura - 0.5, 0)), Vector3(raio * 3.1, 0.4, raio * 3.1), a.lightened(0.05))


static func _coluna_quebrada(c: ConstrutorMalha, a: Color, g: RandomNumberGenerator) -> void:
	var raio := 0.55
	var h := g.randf_range(1.8, 3.6)
	c.caixa(_t(Vector3(0, -0.1, 0)), Vector3(raio * 3.0, 0.5, raio * 3.0), a.darkened(0.2), 1.0, 0.0, a.darkened(0.08))
	c.prisma(_t(Vector3(0, 0.4, 0)), raio * 1.25, raio * 1.05, 0.3, 10, a.darkened(0.1), false)
	c.prisma(_t(Vector3(0, 0.7, 0)), raio, raio * 0.92, h, 10, a.darkened(0.08), false, a.lightened(0.04))
	c.prisma(_t(Vector3(0.05, 0.6 + h, 0), Vector3(0.25, g.randf() * TAU, 0.18)), raio * 0.9, raio * 0.4, 0.7, 7, a, true)
	# Tambor caído ao lado.
	c.prisma(_t(Vector3(1.9, 0.5, 0.6), Vector3(0, 0.6, PI * 0.5)), raio, raio, 1.6, 10, a.darkened(0.12), false, a, 0.0, true)


## Base com um toco e o fuste deitado em +X, partido em dois, com o capitel na ponta.
static func _coluna_caida(c: ConstrutorMalha, a: Color) -> void:
	var raio := 0.55
	c.caixa(_t(Vector3(0, -0.1, 0)), Vector3(raio * 3.0, 0.5, raio * 3.0), a.darkened(0.2), 1.0, 0.0, a.darkened(0.08))
	c.prisma(_t(Vector3(0, 0.4, 0)), raio * 1.25, raio * 1.05, 0.3, 10, a.darkened(0.1), false)
	c.prisma(_t(Vector3(0, 0.7, 0)), raio, raio * 0.75, 0.55, 10, a.darkened(0.08), true, a.lightened(0.04))
	var deitado := Vector3(0, 0, -PI * 0.5)
	c.prisma(_t(Vector3(1.5, 0.5, 0.1), deitado + Vector3(0, 0.06, 0)), raio, raio * 0.95, 1.9, 10, a.darkened(0.1), true, a, 0.0, true)
	c.prisma(_t(Vector3(3.6, 0.42, -0.15), deitado + Vector3(0, -0.14, 0.03)), raio * 0.95, raio * 0.86, 1.8, 10, a.darkened(0.06), true,
		a.lightened(0.04), 0.0, true)
	c.caixa(_t(Vector3(5.75, 0.5, 0.25), Vector3(0.1, 0.35, 0.22)), Vector3(0.5, raio * 2.6, raio * 2.6), a.lightened(0.04))


static func _arco(c: ConstrutorMalha, a: Color, g: RandomNumberGenerator, ruina: bool) -> void:
	for lado: float in [-1.0, 1.0]:
		c.caixa(_t(Vector3(3.2 * lado, -0.2, 0)), Vector3(1.5, 0.7, 1.7), a.darkened(0.22))
		c.caixa(_t(Vector3(3.2 * lado, 0.5, 0)), Vector3(1.2, 4.6, 1.4), a.darkened(0.1), 1.0, 0.0, a)
		c.caixa(_t(Vector3(3.2 * lado, 5.1, 0)), Vector3(1.5, 0.4, 1.7), a.lightened(0.05))
	var faltando := g.randi_range(2, 5) if ruina else -9
	for i in 9:
		if i == faltando or i == faltando + 1:
			continue
		var ang := PI * (i + 0.5) / 9.0
		var radial := Vector3(cos(ang), sin(ang), 0)
		var tom := a if i % 2 == 0 else a.darkened(0.1)
		c.caixa(Transform3D(Basis.from_euler(Vector3(0, 0, ang - PI * 0.5)), Vector3(0, 5.5, 0) + radial * 2.7),
			Vector3(1.2, 1.5 if i == 4 else 1.1, 1.4), tom)


static func _muro_ruina(c: ConstrutorMalha, a: Color, g: RandomNumberGenerator) -> void:
	c.caixa(_t(Vector3(0, -0.2, 0)), Vector3(9.0, 0.6, 1.3), a.darkened(0.25))
	var h := g.randf_range(3.8, 5.0)
	for i in 7:
		var x := -3.6 + i * 1.2
		var tom := a.darkened(0.12 if i % 2 == 0 else 0.03)
		if i == 2:
			# Vão de janela: só o peitoril.
			c.caixa(_t(Vector3(x, 0.4, 0)), Vector3(1.22, 1.3, 0.9), tom)
			continue
		c.caixa(_t(Vector3(x, 0.4, g.randf_range(-0.05, 0.05))), Vector3(1.22, h, 0.9), tom, 1.0, 0.0, a.lightened(0.04))
		h = maxf(0.9, h - g.randf_range(0.0, 1.3))
	c.caixa(_t(Vector3(3.6, 0.2, 1.1), Vector3(0.1, 0.7, 0.2)), Vector3(1.0, 0.7, 0.8), a.darkened(0.15))


static func _estatua(c: ConstrutorMalha, a: Color, b: Color, d: Color) -> void:
	var tr := _t(Vector3.ZERO)
	c.caixa(_t(Vector3(0, -0.2, 0)), Vector3(2.2, 0.6, 2.2), b.darkened(0.2))
	c.caixa(_t(Vector3(0, 0.4, 0)), Vector3(1.7, 1.3, 1.7), b, 0.92)
	c.revolucao(tr, PackedVector2Array([Vector2(0.85, 1.7), Vector2(0.62, 2.8), Vector2(0.45, 4.0), Vector2(0.62, 4.7), Vector2(0.24, 5.05)]),
		8, PackedColorArray([a.darkened(0.18), a, a, a.lightened(0.05), a]))
	c.esfera(_t(Vector3(0, 5.5, 0)), Vector3(0.42, 0.48, 0.42), a, 7, 4, 0.0, null, false, a.lightened(0.08))
	c.tubo(tr, PackedVector3Array([Vector3(0.5, 4.6, 0), Vector3(1.05, 5.3, 0.15), Vector3(1.15, 6.3, 0.25)]), 0.2, 0.14, 5, a)
	c.esfera(_t(Vector3(1.15, 6.65, 0.25)), Vector3(0.32, 0.32, 0.32), d, 7, 4, 0.0, null, false, SEM_COR, 1.0)
	c.tubo(tr, PackedVector3Array([Vector3(-0.5, 4.6, 0), Vector3(-0.85, 3.8, 0.2), Vector3(-0.7, 3.0, 0.45)]), 0.2, 0.14, 5, a)


static func _estandarte(c: ConstrutorMalha, a: Color, b: Color, d: Color) -> void:
	c.prisma(_t(Vector3(0, -0.2, 0)), 0.3, 0.22, 0.5, 6, a.darkened(0.2))
	c.prisma(_t(Vector3(0, 0.2, 0)), 0.09, 0.07, 6.6, 5, a, false)
	c.tubo(_t(Vector3.ZERO), PackedVector3Array([Vector3(-0.1, 6.3, 0), Vector3(1.6, 6.3, 0)]), 0.06, 0.06, 4, a)
	c.caixa(_t(Vector3(0.85, 3.0, 0)), Vector3(1.3, 3.25, 0.07), b.darkened(0.15), 1.0, 0.0, b)
	c.caixa(_t(Vector3(0.85, 3.0, 0), Vector3(PI, 0, 0)), Vector3(1.3, 0.8, 0.07), b.darkened(0.15), 0.03)
	c.caixa(_t(Vector3(1.24, 4.0, 0), Vector3(0, 0, PI * 0.25)), Vector3(0.55, 0.55, 0.13), d, 1.0, 0.25)
	c.esfera(_t(Vector3(0, 6.95, 0)), Vector3(0.15, 0.15, 0.15), d, 6, 4)


static func _mureta(c: ConstrutorMalha, a: Color, g: RandomNumberGenerator) -> void:
	var x := -1.3
	for i in 3:
		var largura := g.randf_range(0.7, 1.0)
		var h := g.randf_range(0.5, 1.15)
		c.caixa(_t(Vector3(x + largura * 0.5, -0.1, g.randf_range(-0.05, 0.05)), Vector3(0, g.randf_range(-0.08, 0.08), 0)),
			Vector3(largura, h, 0.6), a.darkened(0.14), 1.0, 0.0, a)
		x += largura


# --- Pedreira -----------------------------------------------------------------------------------

static func _bloco(c: ConstrutorMalha, a: Color, g: RandomNumberGenerator) -> void:
	c.caixa(_t(Vector3(0, -0.15, 0), Vector3(0, g.randf_range(-0.2, 0.2), 0)), Vector3(2.4, 1.4, 1.8), a.darkened(0.14), 1.0, 0.0, a)
	c.caixa(_t(Vector3(g.randf_range(-0.3, 0.3), 1.25, g.randf_range(-0.2, 0.2)), Vector3(0, g.randf_range(-0.5, 0.5), 0)),
		Vector3(1.7, 1.15, 1.5), a.darkened(0.06), 1.0, 0.0, a.lightened(0.06))
	c.caixa(_t(Vector3(1.9, -0.1, 0.9), Vector3(0.0, g.randf() * TAU, 0.12)), Vector3(1.0, 0.8, 0.9), a.darkened(0.18), 1.0, 0.0, a)


static func _andaime(c: ConstrutorMalha, a: Color, b: Color) -> void:
	var tr := _t(Vector3.ZERO)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			c.caixa(_t(Vector3(2.0 * sx, -0.2, 1.0 * sz)), Vector3(0.16, 9.4, 0.16), a)
	for nivel in 3:
		var y := 2.8 + nivel * 3.0
		c.caixa(_t(Vector3(0, y, 0)), Vector3(4.5, 0.14, 2.4), b)
		c.tubo(tr, PackedVector3Array([Vector3(-2.0, y - 2.8, 1.0), Vector3(2.0, y, 1.0)]), 0.06, 0.06, 4, a.darkened(0.15), true)
		c.tubo(tr, PackedVector3Array([Vector3(2.0, y - 2.8, -1.0), Vector3(-2.0, y, -1.0)]), 0.06, 0.06, 4, a.darkened(0.15), true)


static func _guindaste(c: ConstrutorMalha, a: Color, b: Color, d: Color) -> void:
	var tr := _t(Vector3.ZERO)
	var escuro := a.darkened(0.3)
	c.caixa(_t(Vector3(0, -0.2, 0)), Vector3(4.0, 1.2, 4.0), b.darkened(0.25))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			c.caixa(_t(Vector3(0.8 * sx, 1.0, 0.8 * sz)), Vector3(0.22, 20.0, 0.22), a)
	for k in 5:
		var y := 1.0 + k * 4.0
		c.caixa(_t(Vector3(0, y, 0)), Vector3(1.9, 0.14, 1.9), escuro)
		c.tubo(tr, PackedVector3Array([Vector3(-0.8, y, 0.8), Vector3(0.8, y + 4.0, 0.8)]), 0.07, 0.07, 4, escuro, true)
		c.tubo(tr, PackedVector3Array([Vector3(0.8, y, -0.8), Vector3(-0.8, y + 4.0, -0.8)]), 0.07, 0.07, 4, escuro, true)
		c.tubo(tr, PackedVector3Array([Vector3(0.8, y, 0.8), Vector3(0.8, y + 4.0, -0.8)]), 0.07, 0.07, 4, escuro, true)
		c.tubo(tr, PackedVector3Array([Vector3(-0.8, y, -0.8), Vector3(-0.8, y + 4.0, 0.8)]), 0.07, 0.07, 4, escuro, true)
	c.caixa(_t(Vector3(0, 21.0, 0)), Vector3(2.2, 1.8, 2.2), a.darkened(0.1), 1.0, 0.0, a)
	c.caixa(_t(Vector3(0.95, 21.5, 0)), Vector3(0.5, 0.9, 1.6), d, 1.0, 0.6)
	# Lança, contralança e contrapeso.
	c.caixa(_t(Vector3(9.0, 22.8, 0)), Vector3(18.0, 0.7, 0.9), a)
	c.caixa(_t(Vector3(-3.8, 22.8, 0)), Vector3(7.6, 0.6, 0.9), a)
	c.caixa(_t(Vector3(-6.4, 21.1, 0)), Vector3(2.2, 1.7, 1.6), b.darkened(0.3))
	c.caixa(_t(Vector3(0, 22.8, 0)), Vector3(0.4, 4.2, 0.4), a)
	c.tubo(tr, PackedVector3Array([Vector3(0, 27.0, 0), Vector3(16.5, 23.5, 0)]), 0.07, 0.07, 4, escuro, true)
	c.tubo(tr, PackedVector3Array([Vector3(0, 27.0, 0), Vector3(-6.5, 23.4, 0)]), 0.07, 0.07, 4, escuro, true)
	# Cabo, moitão e a pedra içada.
	c.tubo(tr, PackedVector3Array([Vector3(15.0, 22.8, 0), Vector3(15.0, 12.4, 0)]), 0.05, 0.05, 4, escuro, true)
	c.caixa(_t(Vector3(15.0, 11.8, 0)), Vector3(0.6, 0.6, 0.4), escuro)
	c.caixa(_t(Vector3(15.0, 9.6, 0), Vector3(0, 0.4, 0)), Vector3(2.6, 1.9, 2.0), b, 1.0, 0.0, b.lightened(0.08))
	c.tubo(tr, PackedVector3Array([Vector3(15.0, 11.9, 0), Vector3(14.0, 11.45, 0.7)]), 0.04, 0.04, 4, escuro, true)
	c.tubo(tr, PackedVector3Array([Vector3(15.0, 11.9, 0), Vector3(16.0, 11.45, -0.7)]), 0.04, 0.04, 4, escuro, true)


## Paredão da pedreira em degraus (bancadas), com uma abertura de rampa. Vai de 30 m a 140 m do centro.
static func _paredao_degraus(c: ConstrutorMalha, a: Color, b: Color, g: RandomNumberGenerator) -> void:
	var niveis: Array[Vector2] = [Vector2(58, 15.5), Vector2(48, 11.0), Vector2(39, 7.0), Vector2(31, 3.5)]
	var perfil := PackedVector2Array([Vector2(140, niveis[0].y - 1.0)])
	var cores := PackedColorArray([b.darkened(0.1)])
	for i in niveis.size():
		var n := niveis[i]
		var chao := 0.0 if i == niveis.size() - 1 else niveis[i + 1].y
		# Fim da bancada (cor de piso), depois a face cortada (cor de rocha, mais escura embaixo).
		perfil.append(n)
		cores.append(b)
		perfil.append(n)
		cores.append(a.lightened(0.05))
		perfil.append(Vector2(n.x - 0.6, chao - (1.2 if i == niveis.size() - 1 else 0.0)))
		cores.append(a.darkened(0.22))
		if i < niveis.size() - 1:
			perfil.append(Vector2(n.x - 0.6, chao))
			cores.append(b.darkened(0.05))
	c.revolucao(_t(Vector3.ZERO), perfil, 26, cores, true, 0.035, g, PackedFloat32Array(), TAU * 0.88, true)


# --- Tempestade ---------------------------------------------------------------------------------

static func _haste(c: ConstrutorMalha, a: Color, b: Color, d: Color) -> void:
	c.prisma(_t(Vector3(0, -0.2, 0)), 0.55, 0.38, 0.7, 6, a.darkened(0.25))
	c.prisma(_t(Vector3(0, 0.5, 0)), 0.13, 0.06, 8.6, 6, a, false, a.lightened(0.15))
	for y: float in [3.0, 5.0, 6.6]:
		c.prisma(_t(Vector3(0, y, 0)), 0.36, 0.36, 0.12, 8, b, false)
	c.esfera(_t(Vector3(0, 9.3, 0)), Vector3(0.3, 0.3, 0.3), d, 7, 4, 0.0, null, false, SEM_COR, 1.0)


## Toro em pé no eixo Y (anel de bobina), como sólido de revolução.
static func _toro(c: ConstrutorMalha, tr: Transform3D, raio: float, espessura: float, lados: int, cor: Color, emissao := 0.0) -> void:
	var perfil := PackedVector2Array()
	for i in 7:
		var ang := TAU * i / 6.0 + PI
		perfil.append(Vector2(raio + cos(ang) * espessura, sin(ang) * espessura))
	c.revolucao(tr, perfil, lados, PackedColorArray([cor]), false, 0.0, null, PackedFloat32Array([emissao]))


static func _bobina(c: ConstrutorMalha, a: Color, b: Color, d: Color) -> void:
	c.prisma(_t(Vector3(0, -0.2, 0)), 1.25, 1.05, 1.0, 8, a.darkened(0.3), true, a.darkened(0.1))
	c.prisma(_t(Vector3(0, 0.8, 0)), 0.55, 0.5, 4.2, 10, b.darkened(0.25), false, b)
	for i in 7:
		c.prisma(_t(Vector3(0, 1.2 + i * 0.55, 0)), 0.72, 0.72, 0.2, 10, b, false)
	_toro(c, _t(Vector3(0, 5.6, 0)), 1.3, 0.45, 14, a.lightened(0.1))
	c.esfera(_t(Vector3(0, 6.5, 0)), Vector3(0.4, 0.4, 0.4), d, 7, 4, 0.0, null, false, SEM_COR, 1.0)


static func _plataforma(c: ConstrutorMalha, a: Color, b: Color, d: Color, g: RandomNumberGenerator) -> void:
	# Rocha invertida por baixo, laje por cima e um anel aceso entre as duas.
	var perfil := PackedVector2Array([Vector2(0.0, -5.2), Vector2(1.2, -3.4), Vector2(2.6, -1.7), Vector2(3.6, -0.5), Vector2(3.9, 0.0)])
	c.revolucao(_t(Vector3.ZERO), perfil, 8, PackedColorArray([a.darkened(0.35), a.darkened(0.25), a.darkened(0.1), a, a]), true, 0.14, g)
	c.prisma(_t(Vector3(0, -0.2, 0)), 4.05, 4.05, 0.14, 12, d, false, SEM_COR, 1.0)
	c.prisma(_t(Vector3(0, -0.06, 0)), 4.0, 3.8, 0.4, 12, b.darkened(0.15), false, b)
	c.prisma(_t(Vector3(1.6, 0.3, -0.8)), 0.1, 0.05, 3.2, 5, b.lightened(0.1), false)
	c.esfera(_t(Vector3(1.6, 3.6, -0.8)), Vector3(0.22, 0.22, 0.22), d, 6, 4, 0.0, null, false, SEM_COR, 1.0)


static func _nuvem(c: ConstrutorMalha, a: Color, b: Color, g: RandomNumberGenerator) -> void:
	var x := -5.0
	for i in 5:
		var raio := g.randf_range(2.4, 4.2)
		c.esfera(_t(Vector3(x, raio * 0.25, g.randf_range(-1.2, 1.2))), Vector3(raio * 1.25, raio * 0.6, raio), b, 8, 5, 0.06, g, false, a)
		x += raio * 0.85


static func _relampago(c: ConstrutorMalha, d: Color, g: RandomNumberGenerator) -> void:
	var pontos := PackedVector3Array()
	var x := 0.0
	var z := 0.0
	for i in 9:
		pontos.append(Vector3(x, 70.0 - i * 8.75, z))
		x += g.randf_range(-5.0, 5.0)
		z += g.randf_range(-3.0, 3.0)
	c.tubo(_t(Vector3.ZERO), pontos, 0.9, 0.35, 4, d, true, SEM_COR, 1.0)
	c.tubo(_t(Vector3.ZERO), PackedVector3Array([pontos[3], pontos[3] + Vector3(7, -9, 2), pontos[3] + Vector3(9, -20, -1)]), 0.45, 0.1, 4, d, true, SEM_COR, 1.0)


static func _poste(c: ConstrutorMalha, a: Color, b: Color, d: Color) -> void:
	c.prisma(_t(Vector3(0, -0.1, 0)), 0.27, 0.2, 1.2, 6, a.darkened(0.18), true, a)
	c.prisma(_t(Vector3(0, 1.1, 0)), 0.25, 0.25, 0.12, 6, b)
	c.esfera(_t(Vector3(0, 1.4, 0)), Vector3(0.2, 0.2, 0.2), d, 6, 4, 0.0, null, false, SEM_COR, 1.0)


# --- Mar ----------------------------------------------------------------------------------------

static func _rochedo(c: ConstrutorMalha, a: Color, b: Color, g: RandomNumberGenerator) -> void:
	var perfil := PackedVector2Array([Vector2(3.6, -3.0), Vector2(3.0, 1.0), Vector2(2.4, 4.0), Vector2(2.6, 6.5), Vector2(2.0, 8.8),
		Vector2(1.0, 9.6), Vector2(0.0, 9.8)])
	var cores := PackedColorArray([a.darkened(0.35), a.darkened(0.2), a, a.lightened(0.06), b.darkened(0.1), b, b])
	c.revolucao(_t(Vector3.ZERO), perfil, 8, cores, true, 0.18, g)
	c.esfera(_t(Vector3(3.2, 0.2, 1.4)), Vector3(1.6, 1.3, 1.4), a.darkened(0.3), 6, 3, 0.2, g, true, a)


static func _coral(c: ConstrutorMalha, a: Color, b: Color, d: Color, g: RandomNumberGenerator) -> void:
	var tr := _t(Vector3.ZERO)
	c.esfera(_t(Vector3(0, 0.1, 0)), Vector3(0.7, 0.4, 0.7), a.darkened(0.2), 6, 3, 0.15, g, true, a)
	for i in 6:
		var ang := TAU * i / 6.0 + g.randf_range(-0.3, 0.3)
		var alcance := g.randf_range(0.5, 1.0)
		var topo := Vector3(cos(ang) * alcance, g.randf_range(1.3, 2.2), sin(ang) * alcance)
		c.tubo(tr, PackedVector3Array([Vector3(0, 0.2, 0), Vector3(topo.x * 0.45, topo.y * 0.5, topo.z * 0.45), topo]), 0.2, 0.09, 5,
			b.darkened(0.2), false, b)
		c.esfera(_t(topo), Vector3(0.2, 0.2, 0.2), d, 5, 3)


static func _coluna_coral(c: ConstrutorMalha, a: Color, b: Color, d: Color, g: RandomNumberGenerator) -> void:
	_obst_coluna_coral(c, 0.85, 7.0, a, b, g)
	c.esfera(_t(Vector3(0.9, 0.2, -0.6)), Vector3(0.6, 0.4, 0.6), d, 6, 3, 0.15, g, false, d.lightened(0.15))


static func _farol(c: ConstrutorMalha, a: Color, b: Color, d: Color, g: RandomNumberGenerator) -> void:
	# Rochedo de base.
	c.revolucao(_t(Vector3.ZERO), PackedVector2Array([Vector2(13, -4), Vector2(10, 1), Vector2(7, 3.6), Vector2(0, 4.2)]), 9,
		PackedColorArray([d.darkened(0.3), d.darkened(0.1), d, d.lightened(0.05)]), true, 0.16, g)
	# Torre listrada.
	var perfil := PackedVector2Array()
	var cores := PackedColorArray()
	for i in 6:
		var y0 := 3.6 + i * 3.6
		var r0 := 4.2 - i * 0.3
		var cor := a if i % 2 == 0 else b
		perfil.append(Vector2(r0, y0))
		cores.append(cor.darkened(0.06))
		perfil.append(Vector2(r0 - 0.3, y0 + 3.6))
		cores.append(cor)
	c.revolucao(_t(Vector3.ZERO), perfil, 12, cores)
	c.prisma(_t(Vector3(0, 25.2, 0)), 3.6, 3.6, 0.5, 12, b.darkened(0.35), false)
	c.prisma(_t(Vector3(0, 25.7, 0)), 1.9, 1.9, 3.0, 10, Color(1.0, 0.92, 0.55), false, SEM_COR, 1.0)
	c.prisma(_t(Vector3(0, 28.7, 0)), 2.5, 0.0, 2.6, 10, b.darkened(0.15), false, b, 0.0, true)


static func _ilha(c: ConstrutorMalha, a: Color, b: Color, d: Color, g: RandomNumberGenerator) -> void:
	c.revolucao(_t(Vector3.ZERO), PackedVector2Array([Vector2(27, -3), Vector2(23, 0.4), Vector2(16, 3.4), Vector2(8, 6.4), Vector2(0, 7.6)]), 10,
		PackedColorArray([a.darkened(0.2), a, b.darkened(0.15), b, b.lightened(0.05)]), true, 0.2, g)
	for i in 7:
		var ang := g.randf() * TAU
		var raio := g.randf_range(2.0, 13.0)
		var base := Vector3(cos(ang) * raio, 6.6 - raio * 0.3, sin(ang) * raio)
		c.prisma(_t(base), 0.35, 0.25, 3.2, 5, d.darkened(0.5), false)
		c.esfera(_t(base + Vector3(0, 4.2, 0)), Vector3(2.4, 1.7, 2.4), d.darkened(0.3), 6, 4, 0.12, g, false, d)


static func _amurada(c: ConstrutorMalha, a: Color, b: Color) -> void:
	c.caixa(_t(Vector3(0, -0.1, 0)), Vector3(2.7, 0.28, 0.45), a.darkened(0.18))
	for i in 4:
		c.prisma(_t(Vector3(-0.72 + i * 0.6, 0.18, 0)), 0.11, 0.08, 0.72, 6, a, false)
	c.caixa(_t(Vector3(0, 0.9, 0)), Vector3(2.7, 0.16, 0.4), a.lightened(0.05))
	c.caixa(_t(Vector3(-1.35, -0.1, 0)), Vector3(0.42, 1.3, 0.5), a.darkened(0.06))
	c.esfera(_t(Vector3(-1.35, 1.4, 0)), Vector3(0.24, 0.24, 0.24), b, 6, 4)


# --- Estádio da Rede ----------------------------------------------------------------------------

## Fileiras da arquibancada: (raio do meio do degrau, altura do piso).
const _FILEIRAS: Array[Vector2] = [Vector2(43, 8.2), Vector2(41, 7.1), Vector2(39, 6.0), Vector2(37, 4.9), Vector2(35, 3.8), Vector2(33, 2.7)]


static func _arquibancada(c: ConstrutorMalha, a: Color, b: Color, d: Color) -> void:
	# Perfil de fora para dentro (a face visível olha para a arena).
	var perfil := PackedVector2Array([Vector2(45.6, -1.0), Vector2(45.6, 10.6), Vector2(44.0, 10.6)])
	var cores := PackedColorArray([a.darkened(0.3), a, a.lightened(0.05)])
	for i in _FILEIRAS.size():
		var f := _FILEIRAS[i]
		var tom := b if i % 2 == 0 else b.darkened(0.15)
		perfil.append(Vector2(f.x + 1.0, f.y))
		cores.append(tom)
		perfil.append(Vector2(f.x - 1.0, f.y))
		cores.append(tom)
	perfil.append(Vector2(32.0, -1.0))
	cores.append(a.darkened(0.2))
	c.revolucao(_t(Vector3.ZERO), perfil, 40, cores, true)
	# Faixa acesa no muro da frente e a cobertura em anel.
	c.revolucao(_t(Vector3.ZERO), PackedVector2Array([Vector2(31.94, 2.1), Vector2(31.94, 1.7)]), 40, PackedColorArray([d]), true, 0.0, null,
		PackedFloat32Array([1.0]))
	c.revolucao(_t(Vector3.ZERO), PackedVector2Array([Vector2(47.0, 13.2), Vector2(47.0, 13.7), Vector2(37.0, 15.4), Vector2(37.0, 15.0),
		Vector2(47.0, 13.2)]), 40, PackedColorArray([a.lightened(0.1), a.lightened(0.15), a.lightened(0.15), d, a.lightened(0.1)]), true, 0.0, null,
		PackedFloat32Array([0.0, 0.0, 0.0, 0.8, 0.0]))
	for i in 16:
		var ang := TAU * i / 16.0
		c.prisma(_t(Vector3(cos(ang) * 45.0, 10.5, sin(ang) * 45.0)), 0.3, 0.25, 2.9, 6, a.darkened(0.25), false)


static func _torcida(c: ConstrutorMalha, a: Color, b: Color, d: Color, g: RandomNumberGenerator) -> void:
	var paleta: Array[Color] = [a, b, d, a.lightened(0.3), b.lightened(0.25), Color(0.95, 0.93, 0.88), Color(0.2, 0.22, 0.3)]
	for f in _FILEIRAS:
		var lugares := int(TAU * f.x / 1.5)
		for i in lugares:
			if g.randf() > 0.72:
				continue
			var ang := TAU * (i + g.randf_range(-0.2, 0.2)) / lugares
			var cor := paleta[g.randi_range(0, paleta.size() - 1)]
			c.caixa(_t(Vector3(cos(ang) * f.x, f.y, sin(ang) * f.x), Vector3(0, -ang, 0)), Vector3(0.5, g.randf_range(0.8, 1.15), 0.6), cor.darkened(0.2), 0.8, 0.0, cor)


static func _painel(c: ConstrutorMalha, a: Color, b: Color, d: Color, g: RandomNumberGenerator) -> void:
	for lado: float in [-1.0, 1.0]:
		c.prisma(_t(Vector3(4.7 * lado, -0.2, 0)), 0.28, 0.22, 3.4, 6, a.darkened(0.2), false)
	c.caixa(_t(Vector3(0, 3.0, 0)), Vector3(10.2, 5.8, 0.4), a.darkened(0.35))
	c.caixa(_t(Vector3(0, 3.3, 0.14)), Vector3(9.5, 5.2, 0.2), d.darkened(0.6), 1.0, 0.4)
	for i in 6:
		var h := g.randf_range(1.0, 4.2)
		c.caixa(_t(Vector3(-3.7 + i * 1.48, 3.7, 0.22)), Vector3(0.95, h, 0.14), d if i % 2 == 0 else b, 1.0, 1.0)


static func _torre_rede(c: ConstrutorMalha, a: Color, b: Color, d: Color) -> void:
	c.prisma(_t(Vector3(0, -1.0, 0)), 3.4, 2.2, 32.0, 6, a.darkened(0.18), true, a.lightened(0.05))
	for k in 4:
		var y := 5.0 + k * 7.0
		var raio := 3.4 - 1.2 * (y + 1.0) / 32.0
		c.prisma(_t(Vector3(0, y, 0)), raio + 0.08, raio + 0.06, 0.6, 6, d, true, SEM_COR, 1.0)
	c.prisma(_t(Vector3(0, 31.0, 0)), 1.3, 0.9, 2.5, 6, b)
	c.prisma(_t(Vector3(0, 33.5, 0)), 0.16, 0.05, 8.0, 4, a)
	c.esfera(_t(Vector3(0, 41.6, 0)), Vector3(0.45, 0.45, 0.45), d, 6, 4, 0.0, null, false, SEM_COR, 1.0)


static func _poste_luz(c: ConstrutorMalha, a: Color, d: Color) -> void:
	c.prisma(_t(Vector3(0, -0.3, 0)), 0.6, 0.45, 1.0, 6, a.darkened(0.25))
	c.prisma(_t(Vector3(0, 0.7, 0)), 0.32, 0.2, 15.0, 6, a, false)
	var tr := _t(Vector3(0, 15.4, 0.3), Vector3(0.5, 0, 0))
	c.caixa(tr, Vector3(4.2, 1.8, 0.5), a.darkened(0.3))
	c.caixa(tr * _t(Vector3(0, 0.2, 0.26)), Vector3(3.8, 1.4, 0.1), d, 1.0, 1.0)


static func _emblema(c: ConstrutorMalha, b: Color, d: Color) -> void:
	_toro(c, _t(Vector3.ZERO, Vector3(PI * 0.5, 0, 0)), 2.6, 0.22, 20, d, 1.0)
	var giro := Basis.from_euler(Vector3(0, 0, PI * 0.25))
	c.caixa(Transform3D(giro, -(giro * Vector3(0, 0.9, 0))), Vector3(1.8, 1.8, 0.3), b, 1.0, 1.0)


static func _barreira(c: ConstrutorMalha, a: Color, d: Color) -> void:
	c.caixa(_t(Vector3(0, -0.1, 0)), Vector3(2.9, 0.75, 0.35), a.darkened(0.12), 0.9, 0.0, a)
	c.caixa(_t(Vector3(0, 0.64, 0)), Vector3(2.5, 0.1, 0.2), d, 1.0, 1.0)


# --- Obstáculos (cabem no cilindro raio x altura) -----------------------------------------------

static func _obst_rocha(c: ConstrutorMalha, r: float, h: float, cor: Color, g: RandomNumberGenerator) -> void:
	var perfil := PackedVector2Array([Vector2(r * 0.9, -0.05), Vector2(r * 0.92, h * 0.22), Vector2(r * 0.78, h * 0.55),
		Vector2(r * 0.55, h * 0.85), Vector2(r * 0.22, h * 0.99), Vector2(0.0, h)])
	var cores := PackedColorArray([cor.darkened(0.28), cor.darkened(0.15), cor, cor.lightened(0.08), cor.lightened(0.14), cor.lightened(0.14)])
	c.revolucao(_t(Vector3.ZERO), perfil, 7, cores, true, 0.1, g)
	c.esfera(_t(Vector3(r * 0.5, 0.15, r * 0.45)), Vector3(r * 0.34, r * 0.3, r * 0.34), cor.darkened(0.25), 6, 3, 0.15, g, true, cor)


static func _obst_pilar(c: ConstrutorMalha, r: float, h: float, cor: Color) -> void:
	c.prisma(_t(Vector3(0, -0.05, 0)), r, r * 0.94, 0.4, 8, cor.darkened(0.25), true, cor.darkened(0.12))
	c.prisma(_t(Vector3(0, 0.35, 0)), r * 0.72, r * 0.64, h - 0.95, 10, cor.darkened(0.1), false, cor.lightened(0.05))
	c.prisma(_t(Vector3(0, h - 0.6, 0)), r * 0.66, r, 0.32, 8, cor, true)
	c.prisma(_t(Vector3(0, h - 0.28, 0)), r, r, 0.28, 8, cor.lightened(0.06), true)


static func _obst_arvore(c: ConstrutorMalha, r: float, h: float, tronco: Color, copa: Color, g: RandomNumberGenerator) -> void:
	var tr := _t(Vector3.ZERO)
	c.prisma(_t(Vector3(0, -0.05, 0)), r, r * 0.66, 0.6, 7, tronco.darkened(0.25), false, tronco)
	c.tubo(tr, PackedVector3Array([Vector3(0, 0.5, 0), Vector3(r * 0.12, h * 0.4, r * 0.05), Vector3(-r * 0.06, h * 0.75, -r * 0.08),
		Vector3(r * 0.05, h, 0)]), r * 0.66, r * 0.42, 7, tronco, false, tronco.lightened(0.08))
	var fundo := copa.darkened(0.32)
	c.esfera(_t(Vector3(0, h + r * 0.35, 0)), Vector3(r * 2.1, r * 1.5, r * 2.1), fundo, 8, 5, 0.1, g, false, copa)
	c.esfera(_t(Vector3(-r * 1.3, h - r * 0.1, r * 0.6)), Vector3(r * 1.3, r * 1.0, r * 1.3), fundo, 7, 4, 0.1, g, false, copa)
	c.esfera(_t(Vector3(r * 1.2, h + r * 0.1, -r * 0.8)), Vector3(r * 1.35, r * 1.05, r * 1.35), fundo, 7, 4, 0.1, g, false, copa)
	c.esfera(_t(Vector3(r * 0.2, h + r * 1.35, r * 0.3)), Vector3(r * 1.25, r * 0.95, r * 1.25), copa, 7, 4, 0.1, g, false, copa.lightened(0.18))


static func _obst_cristal(c: ConstrutorMalha, r: float, h: float, cor: Color, brilho: Color, g: RandomNumberGenerator) -> void:
	var corpo := brilho.darkened(0.35)
	c.esfera(_t(Vector3(0, 0.05, 0)), Vector3(r * 0.95, 0.3, r * 0.95), cor.darkened(0.2), 7, 3, 0.1, g, true, cor)
	_gema(c, _t(Vector3(0, 0.0, 0), Vector3(0.04, 0.4, -0.03)), r * 0.52, h, corpo, brilho, brilho.lightened(0.4), 0.35)
	for i in 4:
		var ang := TAU * i / 4.0 + g.randf_range(-0.3, 0.3)
		var hh := h * g.randf_range(0.32, 0.58)
		var rot := Vector3(sin(ang) * 0.32, g.randf() * TAU, -cos(ang) * 0.32)
		_gema(c, _t(Vector3(cos(ang) * r * 0.5, 0.0, sin(ang) * r * 0.5), rot), r * 0.24, hh, corpo, brilho, brilho.lightened(0.4), 0.35)


static func _obst_coluna_quebrada(c: ConstrutorMalha, r: float, h: float, cor: Color, g: RandomNumberGenerator) -> void:
	c.prisma(_t(Vector3(0, -0.05, 0)), r, r * 0.94, 0.4, 8, cor.darkened(0.25), true, cor.darkened(0.12))
	c.prisma(_t(Vector3(0, 0.35, 0)), r * 0.74, r * 0.68, h * 0.72 - 0.35, 10, cor.darkened(0.1), false, cor.lightened(0.04))
	# Topo quebrado em dois dentes.
	c.prisma(_t(Vector3(r * 0.2, h * 0.7, 0), Vector3(0.1, g.randf() * TAU, 0.08)), r * 0.45, r * 0.12, h * 0.3, 5, cor, true)
	c.prisma(_t(Vector3(-r * 0.25, h * 0.7, r * 0.1), Vector3(-0.08, g.randf() * TAU, 0.1)), r * 0.38, r * 0.1, h * 0.17, 5, cor.darkened(0.06), true)
	c.prisma(_t(Vector3(r * 0.55, 0.3, -r * 0.5), Vector3(0.3, 0.8, PI * 0.5)), r * 0.28, r * 0.28, r * 0.5, 8, cor.darkened(0.15), false, cor, 0.0, true)


static func _obst_tronco(c: ConstrutorMalha, r: float, h: float, tronco: Color, musgo: Color, g: RandomNumberGenerator) -> void:
	var tr := _t(Vector3.ZERO)
	c.prisma(_t(Vector3(0, -0.05, 0)), r, r * 0.7, 0.7, 8, tronco.darkened(0.25), false, tronco)
	c.tubo(tr, PackedVector3Array([Vector3(0, 0.6, 0), Vector3(r * 0.1, h * 0.45, 0), Vector3(-r * 0.05, h * 0.82, r * 0.05)]),
		r * 0.7, r * 0.58, 8, tronco, false, tronco.lightened(0.06))
	c.prisma(_t(Vector3(-r * 0.1, h * 0.8, r * 0.05), Vector3(0.12, g.randf() * TAU, 0.1)), r * 0.45, r * 0.08, h * 0.2, 5, tronco.lightened(0.15), true)
	c.tubo(tr, PackedVector3Array([Vector3(r * 0.4, h * 0.5, 0), Vector3(r * 0.75, h * 0.62, r * 0.1), Vector3(r * 0.9, h * 0.72, r * 0.15)]), r * 0.2, r * 0.08, 5, tronco)
	c.esfera(_t(Vector3(-r * 0.35, h * 0.34, r * 0.45)), Vector3(r * 0.42, r * 0.3, r * 0.42), musgo.darkened(0.3), 6, 3, 0.1, g, false, musgo)
	c.esfera(_t(Vector3(r * 0.3, 0.25, -r * 0.5)), Vector3(r * 0.4, r * 0.3, r * 0.4), musgo.darkened(0.3), 6, 3, 0.1, g, false, musgo)


static func _obst_coral(c: ConstrutorMalha, r: float, h: float, cor: Color, coral: Color, g: RandomNumberGenerator) -> void:
	var tr := _t(Vector3.ZERO)
	c.esfera(_t(Vector3(0, 0.1, 0)), Vector3(r * 0.95, 0.4, r * 0.95), cor.darkened(0.25), 7, 3, 0.12, g, true, cor)
	c.prisma(_t(Vector3(0, 0.1, 0)), r * 0.5, r * 0.36, h * 0.45, 7, coral.darkened(0.35), false, coral.darkened(0.15))
	for i in 5:
		var ang := TAU * i / 5.0 + g.randf_range(-0.25, 0.25)
		var alcance := r * g.randf_range(0.45, 0.72)
		var topo := Vector3(cos(ang) * alcance, h * g.randf_range(0.7, 0.96), sin(ang) * alcance)
		c.tubo(tr, PackedVector3Array([Vector3(0, h * 0.35, 0), Vector3(topo.x * 0.6, h * 0.55, topo.z * 0.6), topo]), r * 0.24, r * 0.12, 6,
			coral.darkened(0.2), false, coral)
		c.esfera(_t(topo), Vector3(r * 0.2, r * 0.2, r * 0.2), coral.lightened(0.3), 5, 3)
	c.tubo(tr, PackedVector3Array([Vector3(0, h * 0.4, 0), Vector3(0, h * 0.75, 0), Vector3(r * 0.05, h * 0.98, 0)]), r * 0.3, r * 0.14, 6, coral.darkened(0.2), false, coral)


## Cogumelo gigante: pé grosso e chapéu da largura da colisão, com pintas claras.
static func _obst_cogumelo(c: ConstrutorMalha, r: float, h: float, chapeu: Color, g: RandomNumberGenerator) -> void:
	var pe := Color(0.9, 0.86, 0.74)
	c.revolucao(_t(Vector3.ZERO), PackedVector2Array([Vector2(r * 0.62, -0.05), Vector2(r * 0.46, h * 0.25), Vector2(r * 0.4, h * 0.6)]), 9,
		PackedColorArray([pe.darkened(0.25), pe.darkened(0.08), pe]))
	c.revolucao(_t(Vector3.ZERO), PackedVector2Array([Vector2(r * 0.34, h * 0.6), Vector2(r * 0.96, h * 0.56), Vector2(r, h * 0.66),
		Vector2(r * 0.78, h * 0.86), Vector2(r * 0.4, h * 0.97), Vector2(0.0, h)]), 11,
		PackedColorArray([pe.darkened(0.15), pe.darkened(0.3), chapeu.darkened(0.2), chapeu, chapeu.lightened(0.12), chapeu.lightened(0.16)]))
	for i in 6:
		var ang := TAU * i / 6.0 + g.randf_range(-0.2, 0.2)
		c.esfera(_t(Vector3(cos(ang) * r * 0.68, h * 0.88, sin(ang) * r * 0.68)), Vector3(r * 0.13, h * 0.03, r * 0.13), pe.lightened(0.3), 6, 3)


## Pilar instável: tambores de pedra desalinhados, com frestas que brilham em dourado (dá para derrubar).
static func _obst_pilar_rachado(c: ConstrutorMalha, r: float, h: float, cor: Color, g: RandomNumberGenerator) -> void:
	c.prisma(_t(Vector3(0, -0.05, 0)), r, r * 0.95, 0.4, 8, cor.darkened(0.3), true, cor.darkened(0.15))
	var tambores := 4
	var alto := (h - 0.35 - 0.45) / tambores
	for i in tambores:
		var y := 0.35 + alto * i
		var fora := Vector3(g.randf_range(-0.07, 0.07) * r, y, g.randf_range(-0.07, 0.07) * r)
		c.prisma(_t(fora, Vector3(0, g.randf() * TAU, 0)), r * 0.76, r * 0.72, alto - 0.12, 9, cor.darkened(0.12), true, cor)
		c.prisma(_t(Vector3(0, y + alto - 0.13, 0)), r * 0.62, r * 0.62, 0.14, 9, Color(1.0, 0.72, 0.2), false, SEM_COR, 0.7)
	c.prisma(_t(Vector3(0, h - 0.45, 0)), r * 0.72, r * 0.98, 0.25, 8, cor, true)
	c.prisma(_t(Vector3(0, h - 0.2, 0)), r * 0.98, r * 0.95, 0.2, 8, cor.lightened(0.08), true)


## Torre de choque: corpo escuro que afina, com faixas de aviso amarelas e um garfo no topo (a esfera é da armadilha).
static func _obst_torre_choque(c: ConstrutorMalha, r: float, h: float, cor: Color, aviso: Color) -> void:
	c.prisma(_t(Vector3(0, -0.05, 0)), r, r * 0.92, 0.5, 6, cor.darkened(0.35), true, cor.darkened(0.15))
	var faixas := 5
	var alto := (h - 0.45 - 0.35) / faixas
	for i in faixas:
		var r0 := lerpf(r * 0.8, r * 0.46, float(i) / faixas)
		var r1 := lerpf(r * 0.8, r * 0.46, float(i + 1) / faixas)
		var amarela := i % 2 == 1
		c.prisma(_t(Vector3(0, 0.45 + alto * i, 0)), r0, r1, alto, 6, aviso.darkened(0.15) if amarela else cor.darkened(0.1), true,
			aviso if amarela else cor.lightened(0.1), 0.35 if amarela else 0.0)
	c.prisma(_t(Vector3(0, h - 0.35, 0)), r * 0.5, r * 0.85, 0.33, 6, cor.lightened(0.15), true)


## Toco largo de árvore cortada, com raízes e musgo: cobertura baixa.
static func _obst_toco(c: ConstrutorMalha, r: float, h: float, tronco: Color, musgo: Color, g: RandomNumberGenerator) -> void:
	c.prisma(_t(Vector3(0, -0.05, 0)), r * 0.98, r * 0.76, h * 0.45, 9, tronco.darkened(0.28), false, tronco.darkened(0.08))
	c.prisma(_t(Vector3(0, h * 0.4 - 0.02, 0)), r * 0.77, r * 0.72, h * 0.6, 9, tronco.darkened(0.08), false, tronco)
	c.prisma(_t(Vector3(0, h - 0.06, 0)), r * 0.62, r * 0.6, 0.06, 9, Color(0.78, 0.6, 0.38), false, Color(0.86, 0.69, 0.46))
	for i in 3:
		var ang := TAU * i / 3.0 + g.randf_range(-0.4, 0.4)
		c.esfera(_t(Vector3(cos(ang) * r * 0.74, h * g.randf_range(0.2, 0.55), sin(ang) * r * 0.74)), Vector3(r * 0.24, h * 0.1, r * 0.24),
			musgo.darkened(0.3), 6, 3, 0.1, g, false, musgo)


static func _obst_bobina(c: ConstrutorMalha, r: float, h: float, cor: Color, brilho: Color) -> void:
	var metal := cor.lightened(0.35)
	var cobre := Color(0.82, 0.5, 0.24)
	c.prisma(_t(Vector3(0, -0.05, 0)), r, r * 0.88, 0.4, 8, metal.darkened(0.35), true, metal.darkened(0.15))
	c.prisma(_t(Vector3(0, 0.35, 0)), r * 0.42, r * 0.38, h - 1.3, 10, cobre.darkened(0.3), false, cobre)
	var aneis := int((h - 1.6) / 0.42)
	for i in aneis:
		c.prisma(_t(Vector3(0, 0.6 + i * 0.42, 0)), r * 0.6, r * 0.6, 0.16, 10, cobre, false)
	_toro(c, _t(Vector3(0, h - 0.7, 0)), r * 0.68, r * 0.3, 12, metal)
	c.esfera(_t(Vector3(0, h - 0.3, 0)), Vector3(r * 0.36, 0.3, r * 0.36), brilho, 7, 4, 0.0, null, false, SEM_COR, 1.0)


static func _obst_bloco(c: ConstrutorMalha, r: float, h: float, cor: Color, g: RandomNumberGenerator) -> void:
	var lado := r * 1.36
	var y := -0.05
	var i := 0
	while y < h - 0.2:
		var alto := minf(g.randf_range(0.9, 1.3), h - y)
		var encolhe := 1.0 - 0.07 * i
		var giro := g.randf_range(-0.12, 0.12)
		c.caixa(_t(Vector3(0, y, 0), Vector3(0, giro, 0)), Vector3(lado * encolhe, alto, lado * encolhe * 0.94),
			cor.darkened(0.2 if i % 2 == 0 else 0.1), 1.0, 0.0, cor.lightened(0.04 * i))
		y += alto
		i += 1


static func _obst_basalto(c: ConstrutorMalha, r: float, h: float, cor: Color, g: RandomNumberGenerator) -> void:
	c.prisma(_t(Vector3(0, -0.05, 0), Vector3(0, PI / 6.0, 0)), r * 0.38, r * 0.36, h, 6, cor.darkened(0.3), true, cor.lightened(0.16))
	for i in 6:
		var ang := TAU * i / 6.0
		var alto := h * g.randf_range(0.42, 0.9)
		c.prisma(_t(Vector3(cos(ang) * r * 0.62, -0.05, sin(ang) * r * 0.62), Vector3(0, PI / 6.0, 0)), r * 0.37, r * 0.35, alto, 6,
			cor.darkened(0.32), true, cor.lightened(0.1))


static func _obst_pilone(c: ConstrutorMalha, r: float, h: float, cor: Color, brilho: Color) -> void:
	var metal := cor.lightened(0.2)
	c.prisma(_t(Vector3(0, -0.05, 0)), r, r * 0.85, 0.35, 6, metal.darkened(0.4), true, metal.darkened(0.2))
	c.prisma(_t(Vector3(0, 0.3, 0)), r * 0.62, r * 0.5, h - 0.6, 6, metal.darkened(0.2), true, metal)
	for parte: float in [0.3, 0.62]:
		var raio := lerpf(r * 0.62, r * 0.5, parte) + 0.03
		c.prisma(_t(Vector3(0, 0.3 + (h - 0.6) * parte, 0)), raio, raio, 0.22, 6, brilho, true, SEM_COR, 1.0)
	c.prisma(_t(Vector3(0, h - 0.3, 0)), r * 0.75, r * 0.6, 0.18, 6, metal.darkened(0.1), true)
	c.prisma(_t(Vector3(0, h - 0.12, 0)), r * 0.45, r * 0.3, 0.12, 6, brilho, true, SEM_COR, 1.0)


static func _obst_coluna_coral(c: ConstrutorMalha, r: float, h: float, cor: Color, coral: Color, g: RandomNumberGenerator) -> void:
	var pedra := cor.lightened(0.45)
	var tr := _t(Vector3.ZERO)
	c.prisma(_t(Vector3(0, -0.05, 0)), r, r * 0.94, 0.4, 8, pedra.darkened(0.3), true, pedra.darkened(0.15))
	c.prisma(_t(Vector3(0, 0.35, 0)), r * 0.72, r * 0.64, h - 0.95, 10, pedra.darkened(0.15), false, pedra)
	c.prisma(_t(Vector3(0, h - 0.6, 0)), r * 0.66, r * 0.95, 0.32, 8, pedra, true)
	c.prisma(_t(Vector3(0, h - 0.28, 0)), r * 0.95, r * 0.9, 0.28, 8, pedra.lightened(0.05), true)
	# Corais grudados no fuste.
	for i in 6:
		var ang := g.randf() * TAU
		var y := h * g.randf_range(0.12, 0.7)
		var dir := Vector3(cos(ang), 0, sin(ang))
		var tom := coral if i % 2 == 0 else coral.lerp(Color(1.0, 0.8, 0.4), 0.5)
		c.esfera(_t(dir * r * 0.72 + Vector3(0, y, 0)), Vector3(r * 0.24, r * 0.2, r * 0.24), tom.darkened(0.25), 6, 3, 0.15, g, false, tom)
		if i < 3:
			c.tubo(tr, PackedVector3Array([dir * r * 0.62 + Vector3(0, y + 0.1, 0), dir * r * 0.86 + Vector3(0, y + 0.45, 0),
				dir * r * 0.8 + Vector3(0, y + 0.9, 0)]), r * 0.1, r * 0.05, 5, tom.darkened(0.15), false, tom.lightened(0.2))
