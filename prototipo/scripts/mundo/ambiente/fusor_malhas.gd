class_name FusorMalhas
extends RefCounted
## Junta várias MeshInstance3D numa só ArrayMesh, com uma superfície por material (frente G5: cada MeshInstance3D é
## uma chamada de desenho no renderer Compatibility, que não agrupa malhas 3D sozinho). Regra pura sobre malhas: não
## mexe na árvore de nós (quem decide o que juntar e o que fazer com as peças é FusaoTravessia).
##
## Materiais "simples" (StandardMaterial3D opaco, sem textura e sem emissão) dividem uma superfície só: a cor de cada
## um vai para a cor de vértice e a superfície usa um material que pinta pela cor de vértice (material_cor_vertice).
## Os outros ficam com o material deles (agrupados pelas propriedades que se veem).

## Chave da superfície das peças simples.
const CHAVE_TOON := "cor_vertice"

## Superfícies em montagem: {chave: {"material": Material, "v": PackedVector3Array, "n": ..., "c": ..., "uv": ...,
## "i": PackedInt32Array}}.
var _superficies: Dictionary = {}
var _toon: Material
var _ordem: PackedStringArray = PackedStringArray()


## `material_simples`: o material que recebe as peças simples, pintando pela cor de vértice (null = cada peça
## fica com o próprio material). Ver material_cor_vertice().
func _init(material_simples: Material = null) -> void:
	_toon = material_simples


## Material que dá às peças simples juntadas a mesma aparência que tinham (StandardMaterial3D com a cor de cada uma
## na cor de vértice, em sRGB).
static func material_cor_vertice(aspereza := 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = aspereza
	return m


## true se ainda não há nada para juntar.
func vazio() -> bool:
	return _superficies.is_empty()


## Quantas superfícies (chamadas de desenho por passada) a malha juntada terá.
func n_superficies() -> int:
	return _superficies.size()


## Acrescenta a malha de `mi` com a transformação `t` (no espaço do nó que vai mostrar a malha juntada).
## Devolve false (e não acrescenta nada) se a peça não dá para juntar.
func acrescentar(mi: MeshInstance3D, t: Transform3D) -> bool:
	if mi.mesh == null or mi.material_overlay != null:
		return false
	if not (mi.mesh is PrimitiveMesh or mi.mesh is ArrayMesh):
		return false
	if mi.mesh is ArrayMesh:
		for s: int in mi.mesh.get_surface_count():
			if (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				return false
	for s: int in mi.mesh.get_surface_count():
		_acrescentar_superficie(mi.mesh.surface_get_arrays(s), mi.get_active_material(s), t)
	return true


## A malha pronta (null se vazia).
func malha() -> ArrayMesh:
	if _superficies.is_empty():
		return null
	var am := ArrayMesh.new()
	for chave: String in _ordem:
		var s: Dictionary = _superficies[chave]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = s["v"]
		arr[Mesh.ARRAY_NORMAL] = s["n"]
		arr[Mesh.ARRAY_COLOR] = s["c"]
		arr[Mesh.ARRAY_TEX_UV] = s["uv"]
		arr[Mesh.ARRAY_INDEX] = s["i"]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, s["material"])
	return am


## true se o material pode ir para a superfície única, com a cor no vértice.
static func simples(m: Material) -> bool:
	var sm := m as StandardMaterial3D
	if sm == null:
		return false
	return sm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and sm.albedo_color.a >= 0.999 \
			and sm.albedo_texture == null and not sm.emission_enabled \
			and sm.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL and sm.next_pass == null


## Chave de agrupamento de um material que não vira cel shading: mesma aparência, mesma superfície.
static func chave_de(m: Material) -> String:
	var sm := m as StandardMaterial3D
	if sm == null:
		return "obj%d" % (m.get_instance_id() if m != null else 0)
	return "std|%s|%d|%s|%.2f|%d|%d" % [sm.albedo_color.to_html(), int(sm.emission_enabled), sm.emission.to_html(),
			sm.emission_energy_multiplier, sm.transparency, sm.shading_mode]


func _acrescentar_superficie(arrays: Array, m: Material, t: Transform3D) -> void:
	var toon := _toon != null and simples(m)
	var chave := CHAVE_TOON if toon else chave_de(m)
	if not _superficies.has(chave):
		_superficies[chave] = {"material": _toon if toon else m, "v": PackedVector3Array(), "n": PackedVector3Array(),
				"c": PackedColorArray(), "uv": PackedVector2Array(), "i": PackedInt32Array()}
		_ordem.append(chave)
	var s: Dictionary = _superficies[chave]
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var idx: Variant = arrays[Mesh.ARRAY_INDEX]
	var cor := (m as StandardMaterial3D).albedo_color if toon else Color.WHITE
	var base: int = (s["v"] as PackedVector3Array).size()
	var nb := t.basis.inverse().transposed()
	var vv: PackedVector3Array = s["v"]
	var nn: PackedVector3Array = s["n"]
	var cc: PackedColorArray = s["c"]
	var uu: PackedVector2Array = s["uv"]
	var ii: PackedInt32Array = s["i"]
	for k: int in v.size():
		vv.append(t * v[k])
		nn.append((nb * n[k]).normalized() if k < n.size() else Vector3.UP)
		cc.append(cor)
		# (UV no padrão do cel shading do cenário: UV.x = emissão, UV.y = facetado; o StandardMaterial3D ignora.)
		uu.append(Vector2(0.0, 1.0))
	# Transformação que espelha (escala negativa) inverte a ordem dos triângulos.
	var espelha := t.basis.determinant() < 0.0
	if idx == null or (idx as PackedInt32Array).is_empty():
		for k: int in range(0, v.size(), 3):
			ii.append_array(PackedInt32Array([base + k, base + k + (2 if espelha else 1), base + k + (1 if espelha else 2)]))
	else:
		var pi: PackedInt32Array = idx
		for k: int in range(0, pi.size(), 3):
			ii.append(base + pi[k])
			ii.append(base + pi[k + (2 if espelha else 1)])
			ii.append(base + pi[k + (1 if espelha else 2)])
	s["v"] = vv
	s["n"] = nn
	s["c"] = cc
	s["uv"] = uu
	s["i"] = ii
