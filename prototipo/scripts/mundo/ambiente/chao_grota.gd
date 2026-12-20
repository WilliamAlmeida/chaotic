class_name ChaoGrota
extends RefCounted
## Chão da Grota Velha (frente H4): uma pele fina sobre o relevo, do meio iluminado (onde o capim do Bosque continua
## aparecendo) até o pé dos paredões e para fora pelas bocas, pintada pelo shader mundo_chao_grota (lajes rachadas,
## terra úmida perto da parede, manchas de musgo, cascalho) e com a borda recortada; mais os seixos soltos, na mesma
## malha. Só visual (a pele fica CAMADA m acima do chão; colisão e navegação são as do terreno).
##
## Convenção por vértice lida pelo shader: COLOR.a = 0 na pele (COLOR.r = perto da parede, COLOR.g = máscara da
## borda) e 1 nas peças (COLOR.rgb = cor; UV.y = 1 facetado).

## Anéis da pele: do raio de dentro ao de fora (m), com o passo radial e o número de fatias.
const RAIO_MIN := 2.4
const RAIO_MAX := 12.4
const PASSO_RAIO := 0.5
const FATIAS := 128
## Quanto a pele fica acima do chão (m).
const CAMADA := 0.035
## Até onde a pele vai por dentro antes de sumir debaixo do paredão (m do centro).
const RAIO_PAREDE := 9.6

var _p: PlantaGrota
var _ap: AparenciaGrota
var _g := RandomNumberGenerator.new()


func _init(planta: PlantaGrota, aparencia: AparenciaGrota) -> void:
	_p = planta
	_ap = aparencia
	_g.seed = 2207


## Máscara da pele no ângulo `a` e raio `r` (0 = não desenha; a borda é recortada pelo shader).
func mascara(a: float, r: float) -> float:
	var dentro := smoothstep(RAIO_MIN, RAIO_MIN + 2.2, r)
	if r <= RAIO_PAREDE:
		return dentro
	var melhor := 0.0
	for b: float in _p.bocas:
		var d := absf(angle_difference(a, b))
		var na_boca := 1.0 - smoothstep(_p.meia_boca, _p.meia_boca + 0.12, d)
		melhor = maxf(melhor, na_boca * (1.0 - smoothstep(10.6, RAIO_MAX, r)))
	return dentro * melhor


## A malha do chão (pele e seixos).
func malha() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var cores := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var aneis := int(ceilf((RAIO_MAX - RAIO_MIN) / PASSO_RAIO)) + 1
	var masc := PackedFloat32Array()
	for k: int in aneis:
		var r := RAIO_MIN + k * PASSO_RAIO
		for i: int in FATIAS:
			var a := TAU * i / FATIAS
			var q := _p.ponto(a, r)
			v.append(Vector3(q.x, _p.chao(q.x, q.y) + CAMADA, q.y))
			n.append(_normal(q))
			var m := mascara(a, r)
			masc.append(m)
			var perto := smoothstep(6.0, 9.1, r) * (1.0 - smoothstep(9.2, 11.5, r))
			cores.append(Color(perto, m, 0.0, 0.0))
			uv.append(Vector2(0.0, 0.0))
	for k: int in aneis - 1:
		for i: int in FATIAS:
			var j := (i + 1) % FATIAS
			var a := k * FATIAS + i
			var b := k * FATIAS + j
			var c := (k + 1) * FATIAS + j
			var d := (k + 1) * FATIAS + i
			if masc[a] + masc[b] + masc[c] + masc[d] <= 0.0:
				continue
			# Frente para cima (o Godot usa frente em sentido horário vista de cima).
			idx.append_array(PackedInt32Array([a, c, b, a, d, c]))
	# Seixos soltos (peças facetadas, na mesma malha).
	var seixos := ConstrutorMalha.new()
	for s: int in _ap.n_seixos:
		var a := _g.randf() * TAU
		var r := sqrt(lerpf(3.2 * 3.2, 8.9 * 8.9, _g.randf()))
		var q := _p.ponto(a, r)
		var raio := _g.randf_range(0.05, 0.17)
		var cor: Color = _ap.cores_estrato[_g.randi() % _ap.cores_estrato.size()].lightened(_g.randf_range(-0.05, 0.12))
		var b := Basis.from_euler(Vector3(_g.randf_range(-0.3, 0.3), _g.randf() * TAU, 0.0))
		seixos.esfera(Transform3D(b, Vector3(q.x, _p.chao(q.x, q.y) + raio * 0.2, q.y)),
				Vector3(raio, raio * 0.55, raio * 0.8), cor, 5, 3, 0.2, _g, true)
	if not seixos.vazio():
		var s_arr := seixos.malha().surface_get_arrays(0)
		var base := v.size()
		v.append_array(s_arr[Mesh.ARRAY_VERTEX])
		n.append_array(s_arr[Mesh.ARRAY_NORMAL])
		cores.append_array(s_arr[Mesh.ARRAY_COLOR])
		uv.append_array(s_arr[Mesh.ARRAY_TEX_UV])
		for i: int in (s_arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
			idx.append(base + i)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _normal(q: Vector2) -> Vector3:
	var e := 0.4
	return Vector3(_p.chao(q.x - e, q.y) - _p.chao(q.x + e, q.y), 2.0 * e,
			_p.chao(q.x, q.y - e) - _p.chao(q.x, q.y + e)).normalized()
