class_name BrilhosGrota
extends RefCounted
## O que dá a luz da Grota Velha (frente H4): aglomerados de cristal (no pé e na face dos paredões) e fungos que
## brilham (prateleiras na face e cogumelinhos no chão), todos na malha da rocha (emissão pela cor de vértice, UV.x);
## mais os halos de luz que eles jogam no chão e na parede (uma malha só, aditiva) e onde ficam as poucas luzes
## pontuais, sem sombra. `sortear` é regra pura (lugares); `montar` acrescenta ao ConstrutorMalha; `malha_halos`
## devolve a malha dos halos.

## Cada aglomerado: {"tipo": &"cristal"|&"fungo"|&"cogumelo", "pos": Vector3, "normal": Vector3 (para onde aponta),
## "cor": Color, "tamanho": float, "luz": bool}.
var aglomerados: Array[Dictionary] = []

var _p: PlantaGrota
var _ap: AparenciaGrota
var _g := RandomNumberGenerator.new()


func _init(planta: PlantaGrota, aparencia: AparenciaGrota) -> void:
	_p = planta
	_ap = aparencia
	_g.seed = 5527


## Sorteia os aglomerados. `face`: RochaGrota.face (pontos x, y, z e ângulo na face de dentro dos paredões).
func sortear(face: Array[Vector4]) -> Array[Dictionary]:
	aglomerados.clear()
	var luzes := 0
	# Cristais: a maioria no pé do paredão, alguns saindo da face.
	var tentativas := 0
	var postos := 0
	while postos < _ap.n_cristais and tentativas < _ap.n_cristais * 12:
		tentativas += 1
		var na_face := postos % 3 == 2 and not face.is_empty()
		var pos: Vector3
		var nrm: Vector3
		if na_face:
			var f: Vector4 = face[_g.randi() % face.size()]
			pos = Vector3(f.x, f.y, f.z)
			nrm = (Vector3(_p.centro.x, f.y, _p.centro.y) - pos).normalized()
			nrm = (nrm + Vector3.UP * 0.5).normalized()
		else:
			var a := _g.randf() * TAU
			var q := _p.ponto(a, _g.randf_range(8.45, 8.9))
			pos = Vector3(q.x, _p.chao(q.x, q.y) - 0.08, q.y)
			nrm = Vector3(_p.centro.x - q.x, 0.0, _p.centro.y - q.y).normalized() * 0.35 + Vector3.UP
			nrm = nrm.normalized()
		if not _p.livre(pos.x, pos.z, 0.6) or _perto_de_outro(pos, 3.2):
			continue
		var luz := not na_face and luzes < _ap.n_luzes
		if luz:
			luzes += 1
		var cor := _ap.cor_cristal if _g.randf() < 0.7 else _ap.cor_cristal_b
		aglomerados.append({"tipo": &"cristal", "pos": pos, "normal": nrm, "cor": cor,
				"tamanho": _g.randf_range(0.85, 1.3) * (0.75 if na_face else 1.0), "luz": luz})
		postos += 1
	# Fungos de prateleira na face e cogumelinhos no chão junto do pé.
	for k: int in _ap.n_fungos:
		if k % 2 == 0 and not face.is_empty():
			var f: Vector4 = face[_g.randi() % face.size()]
			var pos := Vector3(f.x, f.y, f.z)
			if not _p.livre(pos.x, pos.z, 0.3):
				continue
			aglomerados.append({"tipo": &"fungo", "pos": pos, "normal": (Vector3(_p.centro.x, f.y, _p.centro.y) - pos).normalized(),
					"cor": _ap.cor_fungo, "tamanho": _g.randf_range(0.8, 1.2), "luz": false})
		else:
			var q := _p.ponto(_g.randf() * TAU, _g.randf_range(7.9, 8.8))
			if not _p.livre(q.x, q.y, 0.4):
				continue
			aglomerados.append({"tipo": &"cogumelo", "pos": Vector3(q.x, _p.chao(q.x, q.y), q.y), "normal": Vector3.UP,
					"cor": _ap.cor_fungo, "tamanho": _g.randf_range(0.8, 1.3), "luz": false})
	return aglomerados


func _perto_de_outro(pos: Vector3, d: float) -> bool:
	for a: Dictionary in aglomerados:
		if (a["pos"] as Vector3).distance_to(pos) < d:
			return true
	return false


## Base com o eixo Y apontando para `n`.
static func _base_para(n: Vector3) -> Basis:
	var y := n.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


## Acrescenta cristais e fungos ao ConstrutorMalha `c` (emissão pela UV.x).
func montar(c: ConstrutorMalha) -> void:
	for ag: Dictionary in aglomerados:
		var pos: Vector3 = ag["pos"]
		var cor: Color = ag["cor"]
		var t: float = ag["tamanho"]
		var eixo := _base_para(ag["normal"])
		match ag["tipo"]:
			&"cristal":
				var n := _g.randi_range(4, 7)
				for k: int in n:
					var alto := t * (_g.randf_range(0.45, 1.25) if k > 0 else 1.45)
					var raio := alto * _g.randf_range(0.12, 0.17)
					var inclina := Basis.from_euler(Vector3(_g.randf_range(-0.55, 0.55), _g.randf() * TAU,
							_g.randf_range(-0.55, 0.55))) if k > 0 else Basis(Vector3.UP, _g.randf() * TAU)
					var b := eixo * inclina
					var desvio := eixo * (Vector3(_g.randf_range(-0.2, 0.2), 0, _g.randf_range(-0.2, 0.2)) * t)
					var base := Transform3D(b, pos + desvio)
					var escura := cor.darkened(0.25)
					c.prisma(base, raio, raio * 0.85, alto * 0.72, 5, escura, true, cor, 0.55)
					c.prisma(base * Transform3D(Basis.IDENTITY, Vector3(0, alto * 0.72, 0)), raio * 0.85, 0.0, alto * 0.28, 5,
							cor, true, cor.lightened(0.5), 1.0)
				# Pedra-mãe do aglomerado.
				c.esfera(Transform3D(eixo, pos), Vector3(0.45, 0.22, 0.4) * t, _ap.cor_escura.lightened(0.1), 6, 3, 0.18,
						_g, true)
			&"fungo":
				var tang := eixo.y.cross(Vector3.UP).normalized()
				if tang.length() < 0.1:
					tang = Vector3.RIGHT
				for k: int in _g.randi_range(3, 5):
					var p := pos + Vector3.UP * (k * 0.17 + _g.randf_range(-0.05, 0.05)) + tang * _g.randf_range(-0.35, 0.35) \
							+ eixo.y * 0.04
					var r := _g.randf_range(0.12, 0.24) * t
					var b := Basis(tang, Vector3.UP, tang.cross(Vector3.UP)).orthonormalized()
					c.esfera(Transform3D(b, p), Vector3(r, r * 0.28, r * 0.85), cor.darkened(0.35), 7, 3, 0.0, null, true,
							cor, 0.85)
			&"cogumelo":
				for k: int in _g.randi_range(3, 6):
					var p := pos + Vector3(_g.randf_range(-0.35, 0.35), -0.02, _g.randf_range(-0.35, 0.35))
					var h := _g.randf_range(0.1, 0.28) * t
					var r := h * _g.randf_range(0.45, 0.7)
					c.prisma(Transform3D(Basis.IDENTITY, p), r * 0.22, r * 0.18, h, 5, Color(0.78, 0.8, 0.7), true)
					c.esfera(Transform3D(Basis.IDENTITY, p + Vector3(0, h, 0)), Vector3(r, r * 0.55, r), cor.darkened(0.3),
							6, 3, 0.0, null, true, cor, 0.9)


## Malha dos halos: um disco no chão debaixo de cada aglomerado e, nos do pé do paredão, outro na parede atrás.
## Cor de vértice = cor do brilho; UV de -1 a 1 (o shader faz a queda radial).
func malha_halos() -> ArrayMesh:
	var v := PackedVector3Array()
	var cores := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for ag: Dictionary in aglomerados:
		var pos: Vector3 = ag["pos"]
		var cor: Color = ag["cor"]
		var forca := 1.0 if ag["tipo"] == &"cristal" else 0.55
		var raio := (2.4 if ag["tipo"] == &"cristal" else 1.3) * float(ag["tamanho"])
		var para_centro := Vector3(_p.centro.x - pos.x, 0.0, _p.centro.y - pos.z).normalized()
		# Disco no chão: 4 cantos seguindo o relevo.
		var lado := para_centro.cross(Vector3.UP)
		var b0 := v.size()
		for k: int in 4:
			var s := Vector2(-1 if k == 0 or k == 3 else 1, -1 if k < 2 else 1)
			var p := pos + lado * s.x * raio + para_centro * s.y * raio
			v.append(Vector3(p.x, _p.chao(p.x, p.z) + 0.07, p.z))
			cores.append(Color(cor, forca))
			uv.append(s)
		idx.append_array(PackedInt32Array([b0, b0 + 1, b0 + 2, b0, b0 + 2, b0 + 3]))
		# Na parede: um quadro vertical atrás do aglomerado, virado para o centro.
		if ag["tipo"] != &"fungo":
			var atras := pos - para_centro * 0.25
			var meia := raio * 0.8
			var b1 := v.size()
			for k: int in 4:
				var s := Vector2(-1 if k == 0 or k == 3 else 1, -1 if k < 2 else 1)
				v.append(atras + lado * s.x * meia + Vector3.UP * (s.y + 0.6) * meia)
				cores.append(Color(cor, forca * 0.7))
				uv.append(s)
			idx.append_array(PackedInt32Array([b1, b1 + 1, b1 + 2, b1, b1 + 2, b1 + 3]))
	var m := ArrayMesh.new()
	if idx.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = cores
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Onde ficam as luzes pontuais: (posição, cor) dos aglomerados marcados com luz.
func luzes() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for ag: Dictionary in aglomerados:
		if ag["luz"]:
			var pos: Vector3 = ag["pos"]
			var para_centro := Vector3(_p.centro.x - pos.x, 0.0, _p.centro.y - pos.z).normalized()
			lista.append({"pos": pos + Vector3.UP * 0.9 + para_centro * 0.7, "cor": ag["cor"]})
	return lista
