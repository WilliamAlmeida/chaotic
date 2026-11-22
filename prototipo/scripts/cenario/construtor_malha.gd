class_name ConstrutorMalha
extends RefCounted
## Monta uma ArrayMesh de baixo polígono, pintada por cor de vértice, a partir de peças simples
## (caixa, prisma, esfera, revolução, tubo). Usada pelo cenário: FormasCenario, Relevo e Obstaculo.
##
## Convenções por vértice, lidas por res://shaders/cenario_toon.gdshader:
##   NORMAL = normal suave. O contorno (casco invertido) infla por ela, então vértices no mesmo
##            ponto usam a mesma normal e o traço não abre frestas nas quinas.
##   UV.x   = emissão (0..1).
##   UV.y   = 1 para sombrear facetado (normal da face, calculada no shader); 0 para suave.

## Cor "vazia": usada como padrão de parâmetros opcionais de cor (quer dizer "a mesma da base").
const SEM_COR := Color(0, 0, 0, 0)

var _verts := PackedVector3Array()
var _normais := PackedVector3Array()
var _cores := PackedColorArray()
var _uvs := PackedVector2Array()
var _indices := PackedInt32Array()


## Transformação a partir de posição, rotação (euler, rad) e escala.
static func t(pos: Vector3, rot := Vector3.ZERO, escala := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot) * Basis.from_scale(escala), pos)


## Verdadeiro enquanto nenhuma peça foi acrescentada.
func vazio() -> bool:
	return _indices.is_empty()


## Acrescenta um vértice e devolve o índice dele.
func vertice(p: Vector3, normal: Vector3, cor: Color, emissao := 0.0, facetado := 1.0) -> int:
	_verts.append(p)
	_normais.append(normal)
	_cores.append(Color(cor.r, cor.g, cor.b, 1.0))
	_uvs.append(Vector2(emissao, facetado))
	return _verts.size() - 1


## Triângulo com a frente virada para o lado de `fora` (o Godot usa frente em sentido horário).
func tri(a: int, b: int, c: int, fora: Vector3) -> void:
	var n := (_verts[b] - _verts[a]).cross(_verts[c] - _verts[a])
	_indices.append(a)
	if n.dot(fora) > 0.0:
		_indices.append(c)
		_indices.append(b)
	else:
		_indices.append(b)
		_indices.append(c)


## Quadrilátero a-b-c-d (em volta), com a frente para `fora`.
func quad(a: int, b: int, c: int, d: int, fora: Vector3) -> void:
	tri(a, b, c, fora)
	tri(a, c, d, fora)


## Caixa com a base centrada na origem de `t` e subindo `tamanho.y`. `topo` afunila a face de cima
## (1 = reta, 0 = pirâmide).
func caixa(tr: Transform3D, tamanho: Vector3, cor: Color, topo := 1.0, emissao := 0.0, cor_topo := SEM_COR) -> void:
	var ct := cor if cor_topo.a <= 0.0 else cor_topo
	var centro := tr * Vector3(0.0, tamanho.y * 0.5, 0.0)
	var base := _verts.size()
	for i in 8:
		var alto := i >= 4
		var sx := -0.5 if (i & 1) == 0 else 0.5
		var sz := -0.5 if (i & 2) == 0 else 0.5
		var f := topo if alto else 1.0
		var p := tr * Vector3(sx * tamanho.x * f, tamanho.y if alto else 0.0, sz * tamanho.z * f)
		vertice(p, (p - centro).normalized(), ct if alto else cor, emissao, 1.0)
	_face(base, 0, 1, 3, 2, centro)
	_face(base, 4, 5, 7, 6, centro)
	_face(base, 0, 1, 5, 4, centro)
	_face(base, 2, 3, 7, 6, centro)
	_face(base, 0, 2, 6, 4, centro)
	_face(base, 1, 3, 7, 5, centro)


func _face(base: int, a: int, b: int, c: int, d: int, centro: Vector3) -> void:
	var meio := (_verts[base + a] + _verts[base + b] + _verts[base + c] + _verts[base + d]) * 0.25
	quad(base + a, base + b, base + c, base + d, meio - centro)


## Prisma/tronco de cone/cone de `lados` faces, com a base na origem de `t`.
func prisma(tr: Transform3D, raio_base: float, raio_topo: float, altura: float, lados: int, cor: Color,
		facetado := true, cor_topo := SEM_COR, emissao := 0.0, fechar_base := false) -> void:
	var ct := cor if cor_topo.a <= 0.0 else cor_topo
	var f := 1.0 if facetado else 0.0
	var centro := tr * Vector3(0.0, altura * 0.5, 0.0)
	var cima := (tr.basis * Vector3.UP).normalized()
	var b0 := _verts.size()
	for k in 2:
		for i in lados:
			var ang := TAU * i / lados
			var direcao := Vector3(cos(ang), 0.0, sin(ang))
			var raio := raio_base if k == 0 else raio_topo
			var p := tr * (direcao * raio + Vector3(0.0, altura * k, 0.0))
			vertice(p, (tr.basis * direcao).normalized(), cor if k == 0 else ct, emissao, f)
	for i in lados:
		var j := (i + 1) % lados
		var fora := (_verts[b0 + i] + _verts[b0 + j] + _verts[b0 + lados + i] + _verts[b0 + lados + j]) * 0.25 - centro
		quad(b0 + i, b0 + j, b0 + lados + j, b0 + lados + i, fora)
	if raio_topo > 0.001:
		_tampa(tr, raio_topo, altura, lados, ct, emissao, cima)
	if fechar_base and raio_base > 0.001:
		_tampa(tr, raio_base, 0.0, lados, cor, emissao, -cima)


func _tampa(tr: Transform3D, raio: float, y: float, lados: int, cor: Color, emissao: float, fora: Vector3) -> void:
	var meio := vertice(tr * Vector3(0.0, y, 0.0), fora, cor, emissao, 1.0)
	var b0 := _verts.size()
	for i in lados:
		var ang := TAU * i / lados
		var direcao := Vector3(cos(ang), 0.0, sin(ang))
		vertice(tr * (direcao * raio + Vector3(0.0, y, 0.0)), (tr.basis * direcao).normalized(), cor, emissao, 1.0)
	for i in lados:
		tri(meio, b0 + i, b0 + (i + 1) % lados, fora)


## Esfera/elipsoide centrada na origem de `t`. `ruido` amassa os vértices (pedras, copas);
## a cor vai de `cor` (embaixo) a `cor_topo` (em cima).
func esfera(tr: Transform3D, raios: Vector3, cor: Color, segmentos := 8, aneis := 5, ruido := 0.0,
		rng: RandomNumberGenerator = null, facetado := false, cor_topo := SEM_COR, emissao := 0.0) -> void:
	var ct := cor if cor_topo.a <= 0.0 else cor_topo
	var f := 1.0 if facetado else 0.0
	var centro := tr.origin
	var b0 := _verts.size()
	# Anel 0 = polo de baixo, anel `aneis` = polo de cima (um vértice por polo).
	for k in aneis + 1:
		var lat := -PI * 0.5 + PI * k / aneis
		var quantos := 1 if (k == 0 or k == aneis) else segmentos
		for i in quantos:
			var lon := TAU * i / segmentos
			var direcao := Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))
			var fator := 1.0
			if ruido > 0.0 and rng != null:
				fator += rng.randf_range(-ruido, ruido)
			var p := tr * (direcao * raios * fator)
			vertice(p, (tr.basis * direcao).normalized(), cor.lerp(ct, float(k) / aneis), emissao, f)
	# Índice do primeiro vértice de cada anel.
	var inicio := PackedInt32Array()
	var acumulado := b0
	for k in aneis + 1:
		inicio.append(acumulado)
		acumulado += 1 if (k == 0 or k == aneis) else segmentos
	for k in aneis:
		for i in segmentos:
			var j := (i + 1) % segmentos
			var a := inicio[k] + (0 if k == 0 else i)
			var b := inicio[k] + (0 if k == 0 else j)
			var c := inicio[k + 1] + (0 if k + 1 == aneis else j)
			var d := inicio[k + 1] + (0 if k + 1 == aneis else i)
			var fora := (_verts[a] + _verts[b] + _verts[c] + _verts[d]) * 0.25 - centro
			if k == 0:
				tri(a, c, d, fora)
			elif k + 1 == aneis:
				tri(a, b, c, fora)
			else:
				quad(a, b, c, d, fora)


## Sólido de revolução em torno do eixo Y de `t`. `perfil` = pontos (raio, altura) de baixo para
## cima; `cores` tem uma cor por ponto (ou uma só para tudo); `emissoes` idem (opcional).
## `ruido` varia o raio de cada vértice (montanhas, rochedos); `arco` < TAU deixa uma abertura e
## `fechar_pontas` tampa os dois cortes dessa abertura (o perfil precisa ser um polígono simples).
## O lado de fora fica à direita de quem percorre o perfil: superfícies viradas para o eixo
## (arquibancada, paredão) são listadas de fora para dentro, descendo.
## Pontos repetidos em sequência (troca brusca de cor) recebem o mesmo ruído e não abrem fresta.
func revolucao(tr: Transform3D, perfil: PackedVector2Array, lados: int, cores: PackedColorArray,
		facetado := false, ruido := 0.0, rng: RandomNumberGenerator = null,
		emissoes := PackedFloat32Array(), arco := TAU, fechar_pontas := false) -> void:
	var f := 1.0 if facetado else 0.0
	var fechado := arco >= TAU - 0.001
	var colunas := lados if fechado else lados + 1
	var b0 := _verts.size()
	var fatores := PackedFloat32Array()
	fatores.resize(colunas)
	fatores.fill(1.0)
	for k in perfil.size():
		var antes := perfil[maxi(k - 1, 0)]
		var depois := perfil[mini(k + 1, perfil.size() - 1)]
		var tang := depois - antes
		if tang.length() < 0.0001:
			tang = Vector2(0.0, 1.0)
		var n2 := Vector2(tang.y, -tang.x).normalized()
		var cor := cores[mini(k, cores.size() - 1)]
		var emissao := 0.0
		if not emissoes.is_empty():
			emissao = emissoes[mini(k, emissoes.size() - 1)]
		var repetido := k > 0 and perfil[k].is_equal_approx(perfil[k - 1])
		if ruido > 0.0 and rng != null and not repetido:
			for i in colunas:
				fatores[i] = 1.0 + rng.randf_range(-ruido, ruido)
		for i in colunas:
			var ang := arco * i / lados
			var direcao := Vector3(cos(ang), 0.0, sin(ang))
			var p := tr * (direcao * perfil[k].x * fatores[i] + Vector3(0.0, perfil[k].y, 0.0))
			var normal := (tr.basis * (direcao * n2.x + Vector3.UP * n2.y)).normalized()
			vertice(p, normal, cor, emissao, f)
	for k in perfil.size() - 1:
		for i in lados:
			var j := (i + 1) % colunas
			var a := b0 + k * colunas + i
			var b := b0 + k * colunas + j
			var c := b0 + (k + 1) * colunas + j
			var d := b0 + (k + 1) * colunas + i
			var fora := _normais[a] + _normais[b] + _normais[c] + _normais[d]
			quad(a, b, c, d, fora)
	if fechar_pontas and not fechado:
		var unicos := PackedVector2Array()
		var origem := PackedInt32Array()
		for k in perfil.size():
			if unicos.is_empty() or not perfil[k].is_equal_approx(unicos[unicos.size() - 1]):
				unicos.append(perfil[k])
				origem.append(k)
		var triangulos := Geometry2D.triangulate_polygon(unicos)
		var fora_inicio := (tr.basis * Vector3(0.0, 0.0, -1.0)).normalized()
		var fora_fim := (tr.basis * Vector3(-sin(arco), 0.0, cos(arco))).normalized()
		for n in range(0, triangulos.size() - 2, 3):
			var ka := origem[triangulos[n]] * colunas
			var kb := origem[triangulos[n + 1]] * colunas
			var kc := origem[triangulos[n + 2]] * colunas
			tri(b0 + ka, b0 + kb, b0 + kc, fora_inicio)
			tri(b0 + ka + lados, b0 + kb + lados, b0 + kc + lados, fora_fim)


## Tubo afunilado ao longo de `pontos` (galhos, raízes, costelas, cabos), com as pontas fechadas.
func tubo(tr: Transform3D, pontos: PackedVector3Array, raio_inicio: float, raio_fim: float, lados: int,
		cor: Color, facetado := false, cor_fim := SEM_COR, emissao := 0.0) -> void:
	if pontos.size() < 2:
		return
	var cf := cor if cor_fim.a <= 0.0 else cor_fim
	var f := 1.0 if facetado else 0.0
	var b0 := _verts.size()
	var total := pontos.size()
	var u := Vector3.ZERO
	for k in total:
		var tang := (pontos[mini(k + 1, total - 1)] - pontos[maxi(k - 1, 0)]).normalized()
		if k == 0:
			var ref := Vector3.UP if absf(tang.y) < 0.9 else Vector3.RIGHT
			u = tang.cross(ref).normalized()
		else:
			# Transporte paralelo: mantém o eixo do anel sem torcer o tubo.
			u = (u - tang * u.dot(tang)).normalized()
		var v := tang.cross(u)
		var peso := float(k) / (total - 1)
		var raio := lerpf(raio_inicio, raio_fim, peso)
		for i in lados:
			var ang := TAU * i / lados
			var radial := u * cos(ang) + v * sin(ang)
			vertice(tr * (pontos[k] + radial * raio), (tr.basis * radial).normalized(), cor.lerp(cf, peso), emissao, f)
	for k in total - 1:
		for i in lados:
			var j := (i + 1) % lados
			var a := b0 + k * lados + i
			var b := b0 + k * lados + j
			var c := b0 + (k + 1) * lados + j
			var d := b0 + (k + 1) * lados + i
			quad(a, b, c, d, _normais[a] + _normais[b] + _normais[c] + _normais[d])
	# Pontas.
	var dir_ini := (tr.basis * (pontos[0] - pontos[1])).normalized()
	var dir_fim := (tr.basis * (pontos[total - 1] - pontos[total - 2])).normalized()
	var meio_ini := vertice(tr * pontos[0], dir_ini, cor, emissao, f)
	var meio_fim := vertice(tr * pontos[total - 1], dir_fim, cf, emissao, f)
	for i in lados:
		var j := (i + 1) % lados
		tri(meio_ini, b0 + i, b0 + j, dir_ini)
		tri(meio_fim, b0 + (total - 1) * lados + i, b0 + (total - 1) * lados + j, dir_fim)


## Devolve a malha pronta (uma superfície; vazia se nada foi acrescentado).
func malha() -> ArrayMesh:
	var resultado := ArrayMesh.new()
	if _indices.is_empty():
		return resultado
	var arranjos := []
	arranjos.resize(Mesh.ARRAY_MAX)
	arranjos[Mesh.ARRAY_VERTEX] = _verts
	arranjos[Mesh.ARRAY_NORMAL] = _normais
	arranjos[Mesh.ARRAY_COLOR] = _cores
	arranjos[Mesh.ARRAY_TEX_UV] = _uvs
	arranjos[Mesh.ARRAY_INDEX] = _indices
	resultado.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arranjos)
	return resultado
