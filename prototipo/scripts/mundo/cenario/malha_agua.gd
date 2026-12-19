class_name MalhaAgua
extends RefCounted
## Malhas e material da água e da lava do cenário (AguaTeralume): a grade de água com profundidade por vértice para
## shaders/mundo_agua.gdshader e o setor de anel plano do rio de lava.

const SHADER_AGUA := preload("res://shaders/mundo_agua.gdshader")
## Distância da grade da água (m): a mesma do chão, para a profundidade por vértice acompanhar o relevo.
const PASSO_AGUA := 2.0


## Água com profundidade por vértice: grade de PASSO_AGUA metros no retângulo, no nível dado; só entram as células
## que têm algum vértice abaixo d'água (e, com `raio_max` > 0, só até esse raio do centro do mapa). A profundidade
## (nível − chão) vai em UV.x e a distância (m) até a margem seca mais perto em UV.y (a espuma fica numa faixa de
## largura fixa na margem, mesmo na praia quase plana). Os vértices ficam em y = 0 (o nó vai para o nível).
## Devolve null se nenhuma célula fica molhada.
static func grade(relevo: GradeAltura, nivel: float, area: Rect2, raio_max: float) -> ArrayMesh:
	var nx := int(ceilf(area.size.x / PASSO_AGUA)) + 1
	var nz := int(ceilf(area.size.y / PASSO_AGUA)) + 1
	var prof := PackedFloat32Array()
	prof.resize(nx * nz)
	for j: int in nz:
		for i: int in nx:
			var x := area.position.x + i * PASSO_AGUA
			var z := area.position.y + j * PASSO_AGUA
			prof[j * nx + i] = nivel - relevo.altura_em(x, z)
	var margem := distancia_margem(prof, nx, nz)
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var mapa := {}
	for j: int in nz - 1:
		for i: int in nx - 1:
			var cantos := [j * nx + i, j * nx + i + 1, (j + 1) * nx + i, (j + 1) * nx + i + 1]
			var molhado := false
			for k: int in cantos:
				if prof[k] > -0.05:
					molhado = true
			if not molhado:
				continue
			if raio_max > 0.0:
				var cx := area.position.x + (i + 0.5) * PASSO_AGUA
				var cz := area.position.y + (j + 0.5) * PASSO_AGUA
				if cx * cx + cz * cz > raio_max * raio_max:
					continue
			var ids: Array[int] = []
			for k: int in cantos:
				if not mapa.has(k):
					mapa[k] = vertices.size()
					var vi: int = k % nx
					var vj: int = floori(float(k) / float(nx))
					vertices.append(Vector3(area.position.x + vi * PASSO_AGUA, 0.0, area.position.y + vj * PASSO_AGUA))
					uvs.append(Vector2(prof[k], margem[k]))
				ids.append(mapa[k])
			indices.append_array(PackedInt32Array([ids[0], ids[1], ids[2], ids[1], ids[3], ids[2]]))
	if vertices.is_empty():
		return null
	var normais := PackedVector3Array()
	normais.resize(vertices.size())
	normais.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return malha


## Distância (m, aproximação de chanfro com diagonais) de cada vértice até o vértice seco mais perto (0 nos secos).
static func distancia_margem(prof: PackedFloat32Array, nx: int, nz: int) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(nx * nz)
	for k: int in prof.size():
		d[k] = 0.0 if prof[k] <= 0.0 else 1.0e9
	var reto := PASSO_AGUA
	var diag := PASSO_AGUA * 1.414
	# Passada de ida (vizinhos acima e à esquerda) e de volta (abaixo e à direita).
	for j: int in nz:
		for i: int in nx:
			var k := j * nx + i
			if i > 0:
				d[k] = minf(d[k], d[k - 1] + reto)
			if j > 0:
				d[k] = minf(d[k], d[k - nx] + reto)
				if i > 0:
					d[k] = minf(d[k], d[k - nx - 1] + diag)
				if i < nx - 1:
					d[k] = minf(d[k], d[k - nx + 1] + diag)
	for j: int in range(nz - 1, -1, -1):
		for i: int in range(nx - 1, -1, -1):
			var k := j * nx + i
			if i < nx - 1:
				d[k] = minf(d[k], d[k + 1] + reto)
			if j < nz - 1:
				d[k] = minf(d[k], d[k + nx] + reto)
				if i < nx - 1:
					d[k] = minf(d[k], d[k + nx + 1] + diag)
				if i > 0:
					d[k] = minf(d[k], d[k + nx - 1] + diag)
	for k: int in d.size():
		d[k] = minf(d[k], 50.0)
	return d


## Material da água (cor da beira rasa, cor do fundo e profundidade em que a cor já é a do fundo).
static func material(rasa: Color, funda: Color, profundidade_funda: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_AGUA
	mat.set_shader_parameter(&"cor_rasa", rasa)
	mat.set_shader_parameter(&"cor_funda", funda)
	mat.set_shader_parameter(&"profundidade_funda", profundidade_funda)
	return mat


## Setor de anel plano (raio interno/externo, ângulos em graus de atan2(z, x)).
static func setor(raio_in: float, raio_out: float, ang0: float, ang1: float, setores: int, aneis: int,
		uv_x := 0.0, uv_y := 1.0) -> ArrayMesh:
	var c := ConstrutorMalha.new()
	for k: int in aneis + 1:
		var raio := lerpf(raio_in, raio_out, pow(float(k) / aneis, 2.0))
		for i: int in setores + 1:
			var a := deg_to_rad(lerpf(ang0, ang1, float(i) / setores))
			c.vertice(Vector3(cos(a) * raio, 0.0, sin(a) * raio), Vector3.UP, Color.WHITE, uv_x, uv_y)
	for k: int in aneis:
		for i: int in setores:
			var l := setores + 1
			c.quad(k * l + i, k * l + i + 1, (k + 1) * l + i + 1, (k + 1) * l + i, Vector3.UP)
	return c.malha()
