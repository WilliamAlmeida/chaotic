class_name EspeleotemasGrota
extends RefCounted
## Estalactites, estalagmites e entulho da Grota Velha (frente H4). `sortear` escolhe os lugares (regra pura, testável:
## nada no corredor das bocas nem na subida do mirante; nenhuma ponta de estalactite desce abaixo da folga de cabeça
## de onde ela pende); `montar` acrescenta as peças ao ConstrutorMalha da rocha. Só visual, sem colisão: as
## estalagmites ficam coladas no pé dos paredões e do rochedo, onde o explorador já não chega.

## Faixa (m do centro) do pé dos paredões por dentro, onde ficam as estalagmites e o entulho de dentro.
const PE_DENTRO := Vector2(8.15, 8.95)
## Faixa (m do centro) do talude de fora.
const PE_FORA := Vector2(10.9, 11.8)
## Cor da ponta clara (calcita) das estalactites e estalagmites.
const COR_PONTA := Color(0.66, 0.64, 0.58)

## Cada peça: {"tipo": &"estalactite"|&"estalagmite"|&"entulho", "pos": Vector3 (raiz ou base), "raio": float,
## "comprimento": float}.
var pecas: Array[Dictionary] = []

var _p: PlantaGrota
var _ap: AparenciaGrota
var _g := RandomNumberGenerator.new()


func _init(planta: PlantaGrota, aparencia: AparenciaGrota) -> void:
	_p = planta
	_ap = aparencia
	_g.seed = 9341


## Sorteia as peças. `beirais`: RochaGrota.beirais (raiz x, y, z e o menor y da ponta).
func sortear(beirais: Array[Vector4]) -> Array[Dictionary]:
	pecas.clear()
	_estalactites(beirais)
	_estalagmites()
	_entulho()
	return pecas


func _estalactites(beirais: Array[Vector4]) -> void:
	if beirais.is_empty():
		return
	var postas := 0
	var tentativas := 0
	while postas < _ap.n_estalactites and tentativas < _ap.n_estalactites * 4:
		tentativas += 1
		var b: Vector4 = beirais[_g.randi() % beirais.size()]
		var raiz := Vector3(b.x + _g.randf_range(-0.35, 0.35), b.y, b.z + _g.randf_range(-0.35, 0.35))
		var maximo := raiz.y - b.w
		var comp := minf(_g.randf_range(0.35, 1.7) * (1.0 if _g.randf() < 0.75 else 0.45), maximo)
		if comp < 0.25:
			continue
		pecas.append({"tipo": &"estalactite", "pos": raiz, "raio": comp * _g.randf_range(0.14, 0.22) + 0.04,
				"comprimento": comp})
		postas += 1


func _estalagmites() -> void:
	var postas := 0
	var tentativas := 0
	while postas < _ap.n_estalagmites and tentativas < _ap.n_estalagmites * 8:
		tentativas += 1
		var q: Vector2
		var alto: float
		if postas % 6 == 5:
			# Algumas no pé do rochedo do mirante (fora da subida).
			var a := _g.randf() * TAU
			q = _p.centro_mesa + Vector2(cos(a), sin(a)) * (_p.raio_mesa + 0.12)
			alto = _g.randf_range(0.5, 1.2)
		else:
			var a := _g.randf() * TAU
			var r := _g.randf_range(PE_DENTRO.x, PE_DENTRO.y)
			q = _p.ponto(a, r)
			# Mais altas só bem junto do paredão.
			alto = _g.randf_range(0.3, 0.7) + smoothstep(8.5, 8.95, r) * _g.randf_range(0.0, 0.9)
		var raio := alto * _g.randf_range(0.2, 0.3) + 0.06
		if not _p.livre(q.x, q.y, raio):
			continue
		pecas.append({"tipo": &"estalagmite", "pos": Vector3(q.x, _p.chao(q.x, q.y) - 0.12, q.y), "raio": raio,
				"comprimento": alto})
		postas += 1


func _entulho() -> void:
	var postas := 0
	var tentativas := 0
	while postas < _ap.n_entulho and tentativas < _ap.n_entulho * 8:
		tentativas += 1
		var a := _g.randf() * TAU
		var fora := _g.randf() < 0.45
		var faixa := PE_FORA if fora else PE_DENTRO
		var r := _g.randf_range(faixa.x + 0.3, faixa.y)
		var q := _p.ponto(a, r)
		var raio := _g.randf_range(0.22, 0.6) * (1.25 if fora else 1.0)
		if _p.boca_em(a, PlantaGrota.FOLGA_BOCA + 0.04) >= 0:
			continue
		if not fora and not _p.livre(q.x, q.y, raio * 0.5):
			continue
		pecas.append({"tipo": &"entulho", "pos": Vector3(q.x, _p.chao(q.x, q.y), q.y), "raio": raio, "comprimento": raio})
		postas += 1


## Acrescenta as peças sorteadas ao ConstrutorMalha `c`.
func montar(c: ConstrutorMalha) -> void:
	var cores := _ap.cores_estrato
	for pc: Dictionary in pecas:
		var pos: Vector3 = pc["pos"]
		var raio: float = pc["raio"]
		var comp: float = pc["comprimento"]
		var cor: Color = cores[_g.randi() % cores.size()]
		var giro := Basis(Vector3.UP, _g.randf() * TAU)
		match pc["tipo"]:
			&"estalactite":
				# Cone de cabeça para baixo (a escala -1 em Y; o ConstrutorMalha acerta a frente das faces).
				var b := giro * Basis.from_euler(Vector3(_g.randf_range(-0.06, 0.06), 0, _g.randf_range(-0.06, 0.06))) \
						* Basis.from_scale(Vector3(1, -1, 1))
				c.prisma(Transform3D(b, pos), raio, 0.0, comp, 5, cor.lerp(COR_PONTA, 0.25), true, COR_PONTA)
				# Anel de pingo no meio das maiores.
				if comp > 1.0:
					c.prisma(Transform3D(b, pos + Vector3(0, -comp * 0.35, 0)), raio * 0.72, 0.0, comp * 0.25, 5,
							COR_PONTA.lerp(cor, 0.4), true)
			&"estalagmite":
				var b := giro * Basis.from_euler(Vector3(_g.randf_range(-0.08, 0.08), 0, _g.randf_range(-0.08, 0.08)))
				c.prisma(Transform3D(b, pos), raio, raio * 0.12, comp, 6, cor, true, COR_PONTA.lerp(cor, 0.3))
				if comp > 0.6 and _g.randf() < 0.6:
					# Irmã menor colada.
					var lado := Vector3(_g.randf_range(-1, 1), 0, _g.randf_range(-1, 1)).normalized() * raio * 0.9
					c.prisma(Transform3D(b, pos + lado), raio * 0.55, 0.02, comp * 0.5, 5, cor, true, COR_PONTA)
			&"entulho":
				var b := giro * Basis.from_euler(Vector3(_g.randf_range(-0.3, 0.3), 0, _g.randf_range(-0.3, 0.3)))
				var raios := Vector3(raio, raio * _g.randf_range(0.5, 0.8), raio * _g.randf_range(0.7, 1.0))
				c.esfera(Transform3D(b, pos + Vector3(0, raios.y * 0.25, 0)), raios, cor.darkened(0.08), 6, 4, 0.2, _g,
						true, cor.lightened(0.05))
