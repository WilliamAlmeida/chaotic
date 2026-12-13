class_name TerrenoTeralume
extends StaticBody3D
## Chão do mundo de Teralume: malha do relevo (cel shading com detalhe por região, shaders/mundo_terreno.gdshader)
## e colisão em triângulos, as duas feitas da mesma GradeAltura. A grade e a malha são pré-geradas por
## ferramentas/mundo_gerar_terreno.tscn (gerar em tempo de carga passaria do limite de 3 s, fluxo-de-cenas.md) e
## salvas em cenas/mundo/; se faltarem, são geradas aqui mesmo (mais lento, com aviso).
## Desde o plano de regiões (E1), o relevo, o tamanho e os arquivos vêm da GeografiaRegiao da cena (`id_geografia`):
## o mesmo chão serve ao mundo único de Teralume e às cenas próprias de cada região. Sem geografia indicada nas
## funções estáticas, vale a de Teralume (compatível com quem já as chamava).

const CAMINHO_GRADE := "res://cenas/mundo/teralume_grade.res"
const CAMINHO_MALHA := "res://cenas/mundo/teralume_terreno_malha.res"
const SHADER := preload("res://shaders/mundo_terreno.gdshader")
## Lado do quadrado do relevo (m) e distância entre amostras (m).
const LADO := 440.0
const PASSO := 2.0
## Só o miolo jogável recebe colisão (o resto é paisagem atrás da borda).
const RAIO_COLISAO := 186.0

## Geografia desta cena (GeografiaRegiao.de): &"teralume" = o mundo único atual.
@export var id_geografia: StringName = &"teralume"

## Grade de alturas em uso (carregada ou gerada).
var grade: GradeAltura
## Geografia em uso.
var geografia: GeografiaRegiao


func _ready() -> void:
	geografia = GeografiaRegiao.de(id_geografia)
	grade = carregar_grade(geografia)
	var caminho_malha := geografia.caminho_malha()
	var malha: ArrayMesh = load(caminho_malha) as ArrayMesh if ResourceLoader.exists(caminho_malha) else null
	if malha == null:
		push_warning("TerrenoTeralume: malha pré-gerada ausente; gerando agora (rode ferramentas/mundo_gerar_terreno).")
		malha = gerar_malha(grade, geografia.biomas(), geografia)
	var vis := MeshInstance3D.new()
	vis.name = "Malha"
	vis.mesh = malha
	vis.material_override = material(geografia.biomas(), geografia)
	vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(vis)
	var forma := CollisionShape3D.new()
	forma.name = "Colisao"
	forma.shape = gerar_colisao(grade, geografia)
	add_child(forma)


## Grade salva da geografia (ou gerada agora, se não houver).
static func carregar_grade(geo: GeografiaRegiao = null) -> GradeAltura:
	geo = _geo(geo)
	var caminho := geo.caminho_grade()
	if ResourceLoader.exists(caminho):
		var g := load(caminho) as GradeAltura
		if g != null and g.alturas.size() == g.n * g.n:
			return g
	push_warning("TerrenoTeralume: grade pré-gerada ausente; gerando agora (rode ferramentas/mundo_gerar_terreno).")
	return gerar_grade(geo)


static func _geo(geo: GeografiaRegiao) -> GeografiaRegiao:
	return geo if geo != null else GeografiaTeralume.new()


## As 5 regiões na ordem de MapaTeralume.IDS.
static func biomas() -> Array[BiomaDados]:
	var r: Array[BiomaDados] = []
	for id: StringName in MapaTeralume.IDS:
		r.append(Dados.regiao(id))
	return r


## Amostra a altura da geografia numa grade lado x lado com o passo dela.
static func gerar_grade(geo: GeografiaRegiao = null) -> GradeAltura:
	geo = _geo(geo)
	var lado := geo.lado()
	var passo := geo.passo()
	var g := GradeAltura.new()
	g.n = int(round(lado / passo)) + 1
	g.lado = lado
	var alturas := PackedFloat32Array()
	alturas.resize(g.n * g.n)
	var meio := lado * 0.5
	for j: int in g.n:
		var z := -meio + j * passo
		for i: int in g.n:
			alturas[j * g.n + i] = geo.altura(-meio + i * passo, z)
	g.alturas = alturas
	return g


## Malha do relevo: vértice por amostra, cor de vértice misturando as regiões e os pesos das regiões em UV/UV2
## (cinzas, marés | rocha, dunas) para o detalhe do shader.
static func gerar_malha(g: GradeAltura, regioes: Array[BiomaDados], geo: GeografiaRegiao = null) -> ArrayMesh:
	geo = _geo(geo)
	var n := g.n
	var passo := g.passo
	var meio := g.lado * 0.5
	var vertices := PackedVector3Array()
	var normais := PackedVector3Array()
	var cores := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	vertices.resize(n * n)
	normais.resize(n * n)
	cores.resize(n * n)
	uv.resize(n * n)
	uv2.resize(n * n)
	for j: int in n:
		for i: int in n:
			var k := j * n + i
			var x := -meio + i * passo
			var z := -meio + j * passo
			var h := g.alturas[k]
			var nm := Vector3(g.amostra(i - 1, j) - g.amostra(i + 1, j), 2.0 * passo,
					g.amostra(i, j - 1) - g.amostra(i, j + 1)).normalized()
			var w := geo.pesos(x, z)
			vertices[k] = Vector3(x, h, z)
			normais[k] = nm
			cores[k] = geo.cor_do_chao(x, z, h, nm, w, regioes, i * 92821 + j * 68917)
			uv[k] = Vector2(w[1], w[2])
			uv2[k] = Vector2(w[3], w[4])
	var indices := PackedInt32Array()
	indices.resize((n - 1) * (n - 1) * 6)
	var q := 0
	for j: int in n - 1:
		for i: int in n - 1:
			var a := j * n + i
			var b := a + 1
			var c := a + n
			var d := c + 1
			indices[q] = a
			indices[q + 1] = b
			indices[q + 2] = c
			indices[q + 3] = b
			indices[q + 4] = d
			indices[q + 5] = c
			q += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_COLOR] = cores
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## Colisão em triângulos do miolo jogável (mesma triangulação da malha).
static func gerar_colisao(g: GradeAltura, geo: GeografiaRegiao = null) -> ConcavePolygonShape3D:
	geo = _geo(geo)
	var n := g.n
	var passo := g.passo
	var meio := g.lado * 0.5
	var faces := PackedVector3Array()
	for j: int in n - 1:
		var z0 := -meio + j * passo
		for i: int in n - 1:
			var x0 := -meio + i * passo
			var cx := x0 + passo * 0.5
			var cz := z0 + passo * 0.5
			if not geo.tem_colisao(cx, cz):
				continue
			var a := Vector3(x0, g.alturas[j * n + i], z0)
			var b := Vector3(x0 + passo, g.alturas[j * n + i + 1], z0)
			var c := Vector3(x0, g.alturas[(j + 1) * n + i], z0 + passo)
			var d := Vector3(x0 + passo, g.alturas[(j + 1) * n + i + 1], z0 + passo)
			faces.append(a)
			faces.append(b)
			faces.append(c)
			faces.append(b)
			faces.append(d)
			faces.append(c)
	var forma := ConcavePolygonShape3D.new()
	forma.set_faces(faces)
	forma.backface_collision = true
	return forma


## Material do chão (detalhe por região no shader).
static func material(regioes: Array[BiomaDados], geo: GeografiaRegiao = null) -> ShaderMaterial:
	geo = _geo(geo)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"nivel_mar", geo.nivel_mar())
	var sombra := Color(0.45, 0.45, 0.62)
	if not regioes.is_empty() and regioes[0] != null:
		sombra = regioes[0].cor_sombra
	mat.set_shader_parameter(&"cor_sombra", sombra)
	return mat


## Cor de vértice do chão: a de cada região (baixa → alta pela altura, encosta pela inclinação) misturada pelos
## pesos, com um tom sorteado por vértice (hash fixo, sem aleatoriedade global) e as margens de água e lava.
static func cor_do_chao(x: float, z: float, h: float, nm: Vector3, w: PackedFloat32Array, regioes: Array[BiomaDados],
		semente: int) -> Color:
	var cor := _mistura(h, nm, w, regioes)
	# Margens: lama na beira do lago, areia molhada/rocha do recife, chão queimado perto da lava.
	var d_lago := Vector2(x, z).distance_to(MapaTeralume.LAGO)
	if d_lago < MapaTeralume.LAGO_RAIO + 1.0 and h < MapaTeralume.LAGO_NIVEL + 0.5:
		cor = cor.lerp(Color(0.33, 0.3, 0.2), 0.7 * w[0])
	var r := sqrt(x * x + z * z)
	# Clareira da Rede: grama mais clara e dourada em volta do Nó central.
	cor = cor.lerp(Color(0.5, 0.58, 0.32), (1.0 - smoothstep(MapaTeralume.RAIO_CLAREIRA - 3.0, MapaTeralume.RAIO_CLAREIRA + 2.0, r)) * 0.55)
	# Trilhas de terra da Clareira até os Nós, só no Bosque.
	var dt := CenarioTeralume.distancia_trilha(x, z)
	if dt < CenarioTeralume.LARGURA_TRILHA and r > MapaTeralume.RAIO_CLAREIRA - 4.0:
		var trilha := 1.0 - smoothstep(CenarioTeralume.LARGURA_TRILHA * 0.35, CenarioTeralume.LARGURA_TRILHA, dt)
		cor = cor.lerp(Color(0.45, 0.37, 0.25), trilha * 0.75 * w[0])
	if r > 141.0:
		cor = cor.lerp(Color(0.44, 0.46, 0.44), smoothstep(141.0, 148.0, r) * w[2])
	if MapaTeralume.em_rio_lava(x, z, 2.5) or _perto_lava(x, z, 2.8):
		cor = cor.lerp(Color(0.1, 0.06, 0.07), 0.7 * w[1])
	return _tom(cor, semente)


## Cor de chão sem as margens de Teralume: as regiões misturadas pelos pesos e o tom por vértice (cenas de região).
static func cor_base(h: float, nm: Vector3, w: PackedFloat32Array, regioes: Array[BiomaDados], semente: int) -> Color:
	return _tom(_mistura(h, nm, w, regioes), semente)


## A cor de cada região (baixa → alta pela altura, encosta pela inclinação) misturada pelos pesos.
static func _mistura(h: float, nm: Vector3, w: PackedFloat32Array, regioes: Array[BiomaDados]) -> Color:
	var cor := Color(0, 0, 0)
	var encosta := smoothstep(0.93, 0.72, nm.y)
	for k: int in w.size():
		if w[k] <= 0.0001:
			continue
		var b := regioes[k] if k < regioes.size() else null
		if b == null:
			continue
		var c := b.cor_chao.lerp(b.cor_chao_alto, smoothstep(0.0, b.altura_cor_alta, h))
		c = c.lerp(b.cor_encosta, encosta * 0.85)
		cor += c * w[k]
	return cor


## Tom sorteado por vértice (hash fixo, sem aleatoriedade global).
static func _tom(cor: Color, semente: int) -> Color:
	var tom := (float(hash(semente) % 1000) / 1000.0 - 0.5) * 0.08
	return Color(clampf(cor.r + tom, 0.0, 1.0), clampf(cor.g + tom, 0.0, 1.0), clampf(cor.b + tom * 0.8, 0.0, 1.0))


static func _perto_lava(x: float, z: float, folga: float) -> bool:
	for p: Vector3 in MapaTeralume.LAVA_POCAS:
		if Vector2(x, z).distance_to(Vector2(p.x, p.y)) < p.z + folga:
			return true
	return false
