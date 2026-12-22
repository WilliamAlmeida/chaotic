class_name ConstrutorLume
extends RefCounted
## Malhas do Lume (design/conteudo/historia-e-cenas.md; conceito "A" em docs/gui-conceito/lume): um registro
## incompleto. Casca de cristal facetada com uma janela na frente (o miolo claro aparece e vira o rosto) e o lado
## direito dele quebrado; uma orelha inteira e a outra só em arame; estilhaços soltos e um anel dourado partido.
## Lógica sem cena: cada função devolve uma ArrayMesh com a cor no vértice (shader toon_figura; alfa = 1 - brilho).
## Espaço local: rosto para -Z; o lado inteiro fica em +X e o quebrado em -X.

const RAIO := 0.15
const CASCA := Color("#58cfe8")
const CASCA_FUNDO := Color("#2f8fb8")
const MIOLO := Color("#e6fbff")
const ARAME := Color("#a8f1ff")
const OURO := Color("#f2b640")
const OLHO := Color("#14506e")
## Divisões de cada face do icosaedro (3 = 180 faces, grandes o bastante para ler de longe).
const DIVISOES := 3
## Abertura do rosto (cosseno do ângulo até a frente) e do lado quebrado.
const COS_ROSTO := 0.72
const COS_QUEBRA := 0.80
const LADO_QUEBRADO := Vector3(-0.86, 0.12, -0.50)
## Furos menores da quebra: [direção, cosseno].
const LASCAS := [[Vector3(-0.72, 0.68, -0.15), 0.94], [Vector3(-0.62, -0.72, -0.30), 0.94]]


## Triângulos da esfera facetada (três pontos na esfera unitária cada).
static func faces(divisoes: int) -> Array[PackedVector3Array]:
	var f := (1.0 + sqrt(5.0)) * 0.5
	var v: Array[Vector3] = [Vector3(-1, f, 0), Vector3(1, f, 0), Vector3(-1, -f, 0), Vector3(1, -f, 0),
		Vector3(0, -1, f), Vector3(0, 1, f), Vector3(0, -1, -f), Vector3(0, 1, -f),
		Vector3(f, 0, -1), Vector3(f, 0, 1), Vector3(-f, 0, -1), Vector3(-f, 0, 1)]
	var ico := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2],
		[10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11],
		[6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var saida: Array[PackedVector3Array] = []
	for t: Array in ico:
		var a := v[t[0]]
		var ab := (v[t[1]] - a) / divisoes
		var ac := (v[t[2]] - a) / divisoes
		for i in divisoes:
			for j in divisoes - i:
				var p := a + ab * i + ac * j
				saida.append(_tri(p, p + ab, p + ac))
				if j < divisoes - i - 1:
					saida.append(_tri(p + ab, p + ab + ac, p + ac))
	return saida


## true se a face (pelo centro) existe na casca; false = janela do rosto ou pedaço que falta.
static func face_inteira(centro: Vector3) -> bool:
	var d := centro.normalized()
	if d.dot(Vector3(0.06, 0.0, -1.0).normalized()) > COS_ROSTO:
		return false
	if d.dot(LADO_QUEBRADO.normalized()) > COS_QUEBRA:
		return false
	for l: Array in LASCAS:
		if d.dot((l[0] as Vector3).normalized()) > float(l[1]):
			return false
	return true


## Casca com espessura: a parte de fora, a de dentro e a borda da quebra.
static func casca() -> ArrayMesh:
	var st := _comecar()
	var arestas: Dictionary = {}
	for t in faces(DIVISOES):
		if not face_inteira((t[0] + t[1] + t[2]) / 3.0):
			continue
		var n := (t[0] + t[1] + t[2]).normalized()
		# Cada faceta com um tom próprio (fixo): lê como cristal mesmo sem sombra.
		var tom := 0.5 + 0.5 * sin(n.x * 9.1 + n.y * 14.3 + n.z * 11.7)
		_face(st, t[0] * RAIO, t[1] * RAIO, t[2] * RAIO, CASCA.lerp(MIOLO, tom * 0.28), 0.22)
		_face(st, t[0] * RAIO * 0.88, t[2] * RAIO * 0.88, t[1] * RAIO * 0.88, CASCA_FUNDO, 0.1)
		for k in 3:
			var a := t[k]
			var b := t[(k + 1) % 3]
			var chave := _chave(a, b)
			if arestas.has(chave):
				arestas.erase(chave)
			else:
				arestas[chave] = [a, b]
	for par: Array in arestas.values():
		var a: Vector3 = par[0]
		var b: Vector3 = par[1]
		_face(st, a * RAIO, b * RAIO * 0.88, b * RAIO, CASCA_FUNDO, 0.15, false)
		_face(st, a * RAIO, a * RAIO * 0.88, b * RAIO * 0.88, CASCA_FUNDO, 0.15, false)
	return st.commit()


## Miolo claro: o rosto (pela janela) e a luz que aparece na quebra.
static func miolo() -> ArrayMesh:
	var st := _comecar()
	for t in faces(DIVISOES):
		_face(st, t[0] * RAIO * 0.9, t[1] * RAIO * 0.9, t[2] * RAIO * 0.9, MIOLO, 0.55)
	return st.commit()


## Orelha inteira: cristal de quatro lados, mais largo perto da base.
static func orelha() -> ArrayMesh:
	var st := _comecar()
	var p := _pontos_orelha()
	for k in 4:
		var a := p[k]
		var b := p[(k + 1) % 4]
		var cor := CASCA.lerp(MIOLO, 0.08 + 0.22 * (k % 2))
		_face(st, a, b, p[4], cor, 0.22)
		_face(st, b, a, p[5], cor.darkened(0.12), 0.18)
	return st.commit()


## Orelha que falta: só as arestas.
static func orelha_arame() -> ArrayMesh:
	var st := _comecar()
	var p := _pontos_orelha()
	for k in 4:
		_haste(st, p[k], p[(k + 1) % 4], 0.0032, ARAME, 0.6)
		_haste(st, p[k], p[4], 0.0032, ARAME, 0.6)
		_haste(st, p[k], p[5], 0.0032, ARAME, 0.6)
	return st.commit()


## Anel dourado com um vão de `vao` graus.
static func anel(vao := 38.0) -> ArrayMesh:
	var st := _comecar()
	var lados := 6
	var passos := 40
	var arco := TAU - deg_to_rad(vao)
	for i in passos:
		for j in lados:
			var p: Array[Vector3] = []
			for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var u := arco * q.x / passos
				var w := TAU * q.y / lados
				var r := RAIO * 1.62 + cos(w) * 0.0075
				p.append(Vector3(sin(u) * r, sin(w) * 0.0105, cos(u) * r))
			var tom := OURO.lightened(0.12) if j < lados / 2 else OURO.darkened(0.15)
			var eixo := Vector3(p[0].x, 0, p[0].z).normalized() * RAIO * 1.62
			_face(st, p[0], p[1], p[2], tom, 0.3, true, eixo)
			_face(st, p[0], p[2], p[3], tom, 0.3, true, eixo)
	return st.commit()


## Estilhaços do lado quebrado: quadradinhos soltos. `grupo` 0 ou 1 (os dois flutuam em ritmos diferentes).
static func estilhacos(grupo: int) -> ArrayMesh:
	var st := _comecar()
	var lista := [[Vector3(-0.185, 0.075, -0.03), 0.034], [Vector3(-0.205, 0.0, -0.085), 0.022],
		[Vector3(-0.17, -0.105, -0.05), 0.03], [Vector3(-0.225, 0.125, 0.0), 0.017],
		[Vector3(-0.21, -0.055, -0.02), 0.014], [Vector3(-0.15, 0.155, -0.06), 0.018],
		[Vector3(-0.245, 0.045, -0.04), 0.013], [Vector3(-0.2, -0.15, -0.01), 0.016],
		[Vector3(-0.13, -0.165, -0.08), 0.013], [Vector3(-0.255, -0.02, -0.07), 0.01]]
	for i in lista.size():
		if i % 2 != grupo:
			continue
		var c: Vector3 = lista[i][0]
		var l: float = lista[i][1] * 0.5
		var giro := Basis.from_euler(Vector3(i * 0.9, i * 1.7, i * 0.5))
		_caixa(st, c, giro, Vector3(l, l, l * 0.35), CASCA.lerp(MIOLO, 0.2 + 0.1 * (i % 4)), 0.4)
	return st.commit()


## Olho aberto (oval), centrado na origem, virado para -Z.
static func olho_aberto() -> ArrayMesh:
	var st := _comecar()
	_disco(st, 0.02, 0.03, 0.0, OLHO, 0.0)
	_disco(st, 0.0125, 0.021, -0.002, Color("#36b9e0"), 0.5)
	_disco(st, 0.0045, 0.006, -0.004, Color.WHITE, 0.9, Vector2(0.004, 0.009))
	return st.commit()


## Olho em arco para cima (feliz) ou em linha (dormindo, piscando): `curva` 1 ou 0.
static func olho_traco(curva: float) -> ArrayMesh:
	var st := _comecar()
	var n := 8
	for i in n:
		var a := _ponto_traco(float(i) / n, curva)
		var b := _ponto_traco(float(i + 1) / n, curva)
		var e := Vector3(0, 0.0038, 0)
		_face(st, a - e, b + e, b - e, OLHO, 0.0, true, Vector3(0, 0, 1))
		_face(st, a - e, a + e, b + e, OLHO, 0.0, true, Vector3(0, 0, 1))
	return st.commit()


## Casco liso (esfera e orelha inteira) para o contorno de desenho: normais suaves, sem frestas entre as facetas.
static func casco_contorno() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in faces(DIVISOES):
		for p in [t[0], t[1], t[2]]:
			st.set_normal((p as Vector3).normalized())
			st.add_vertex(p * RAIO)
	return st.commit()


static func casco_orelha() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := _pontos_orelha()
	var centro := (p[4] + p[5]) * 0.5
	for k in 4:
		for t: Array in [[p[k], p[4], p[(k + 1) % 4]], [p[(k + 1) % 4], p[5], p[k]]]:
			var n: Vector3 = ((t[1] as Vector3) - t[0]).cross((t[2] as Vector3) - t[0])
			if n.dot((t[0] as Vector3) + t[1] + t[2] - centro * 3.0) > 0.0:
				t.reverse()
			for q: Vector3 in t:
				st.set_normal((q - centro).normalized())
				st.add_vertex(q)
	return st.commit()


# --- Peças ----------------------------------------------------------------------------------------------------------

static func _ponto_traco(u: float, curva: float) -> Vector3:
	return Vector3(lerpf(-0.021, 0.021, u), curva * (sin(u * PI) * 0.02 - 0.008), 0.0)


## Quatro cantos da parte larga, a ponta e a base.
static func _pontos_orelha() -> Array[Vector3]:
	return [Vector3(-0.036, 0.075, 0), Vector3(0, 0.07, -0.02), Vector3(0.034, 0.08, 0), Vector3(0, 0.075, 0.022),
		Vector3(0.004, 0.185, 0.004), Vector3(0, -0.02, 0)]


static func _tri(a: Vector3, b: Vector3, c: Vector3) -> PackedVector3Array:
	return PackedVector3Array([a.normalized(), c.normalized(), b.normalized()])


static func _chave(a: Vector3, b: Vector3) -> String:
	var x := str(a.snapped(Vector3.ONE * 0.001) + Vector3.ONE * 2.0)
	var y := str(b.snapped(Vector3.ONE * 0.001) + Vector3.ONE * 2.0)
	return x + y if x < y else y + x


static func _comecar() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## Um triângulo com normal reta (faceta), virado para fora de `centro` quando `orientar`; `orientar` false desenha
## os dois lados (borda fina).
static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, cor: Color, brilho: float, orientar := true,
		centro := Vector3.INF) -> void:
	var n := (c - a).cross(b - a).normalized()
	if centro != Vector3.INF and n.dot((a + b + c) / 3.0 - centro) < 0.0:
		var t := b
		b = c
		c = t
		n = -n
	_emitir(st, a, b, c, n, cor, brilho)
	if not orientar:
		_emitir(st, a, c, b, -n, cor, brilho)


static func _emitir(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, cor: Color, brilho: float) -> void:
	var cv := Color(cor.r, cor.g, cor.b, 1.0 - clampf(brilho, 0.0, 1.0))
	for p: Vector3 in [a, b, c]:
		st.set_normal(n)
		st.set_color(cv)
		st.add_vertex(p)


static func _caixa(st: SurfaceTool, c: Vector3, giro: Basis, m: Vector3, cor: Color, brilho: float) -> void:
	for eixo in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[eixo] = s
			var u := Vector3.ZERO
			u[(eixo + 1) % 3] = 1.0
			var w := Vector3.ZERO
			w[(eixo + 2) % 3] = 1.0
			var q: Array[Vector3] = []
			for par: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				q.append(c + giro * ((n + u * par.x + w * par.y) * m))
			_face(st, q[0], q[1], q[2], cor, brilho, true, c)
			_face(st, q[0], q[2], q[3], cor, brilho, true, c)


## Aresta de arame: caixa fina entre dois pontos.
static func _haste(st: SurfaceTool, a: Vector3, b: Vector3, meia: float, cor: Color, brilho: float) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
	_caixa(st, (a + b) * 0.5, Basis(x, y, x.cross(y)), Vector3(meia, a.distance_to(b) * 0.5, meia), cor, brilho)


## Elipse cheia virada para -Z.
static func _disco(st: SurfaceTool, rx: float, ry: float, z: float, cor: Color, brilho: float,
		centro := Vector2.ZERO) -> void:
	var n := 16
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		_face(st, Vector3(centro.x, centro.y, z), Vector3(centro.x + cos(a) * rx, centro.y + sin(a) * ry, z),
			Vector3(centro.x + cos(b) * rx, centro.y + sin(b) * ry, z), cor, brilho, true, Vector3(0, 0, 1))
