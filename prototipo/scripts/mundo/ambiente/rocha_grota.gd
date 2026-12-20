class_name RochaGrota
extends RefCounted
## Rocha da Grota Velha (frente H4): troca as caixas lisas dos paredões por uma malha de rocha low-poly gerada por
## código, num ConstrutorMalha só (uma superfície, pintada por cor de vértice): faces irregulares com estratos e
## saliências, a crista que avança para dentro (o beiral de onde pendem as estalactites), a moldura de pedra das duas
## bocas (verga com o fundo recortado e ombreiras de blocos) e o rochedo do mirante em camadas.
## Só visual: as colisões (caixas e cilindro da TravessiaTeralume) ficam como estão. A face de dentro fica entre
## PlantaGrota.RAIO_DENTRO e ~0,45 m para dentro dela (o explorador para na colisão, a 9,1 m do centro), e o topo da
## rocha nunca fica abaixo do topo das colisões.

## Espaço (m) entre as colunas e entre as linhas da grade de cada paredão.
const PASSO_COLUNA := 0.72
const PASSO_LINHA := 0.42
## Quanto a rocha desce abaixo do menor chão (m), para não abrir fresta nas encostas.
const FUNDO := 0.8
## Saliência máxima (m) dos estratos para dentro da face.
const SALIENCIA := 0.48
## Largura (m) de cada bloco de estrato ao longo do paredão.
const BLOCO := 2.1
## Raios (m) de dentro e de fora da verga das bocas (a colisão do arco vai de 8,85 a 11,15).
const VERGA_DENTRO := 8.72
const VERGA_FORA := 11.3
## Quanto o fundo recortado da verga desce abaixo da altura livre da boca (m, no máximo).
const RECORTE_VERGA := 0.3
## Altura (m) acima do chão abaixo da qual nenhuma ponta de estalactite desce: sob o beiral e sob a verga.
const LIVRE_BEIRAL := 2.9
const LIVRE_VERGA := 2.55

var _p: PlantaGrota
var _ap: AparenciaGrota
var _c: ConstrutorMalha
var _g := RandomNumberGenerator.new()
var _ruido := FastNoiseLite.new()
## Pontos de onde pendem as estalactites: (x, y, z, menor y da ponta).
var beirais: Array[Vector4] = []
## Pontos da face de dentro do paredão para cristais e fungos: (x, y, z, ângulo).
var face: Array[Vector4] = []


func _init(planta: PlantaGrota, aparencia: AparenciaGrota, construtor: ConstrutorMalha) -> void:
	_p = planta
	_ap = aparencia
	_c = construtor
	_g.seed = 7151
	_ruido.seed = 7151
	_ruido.frequency = 0.9
	_ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX


## Monta os paredões, as molduras das bocas e o rochedo do mirante.
func montar() -> void:
	for arco: Vector2 in _p.arcos:
		_paredao(arco.x, arco.y)
	for i: int in _p.bocas.size():
		_verga(i)
		_moldura(i)
	_rochedo()


# --- Regras da forma ----------------------------------------------------------------------------------------------

static func _hash01(a: int, b: int) -> float:
	return float(posmod(hash(Vector2i(a, b)), 10007)) / 10007.0


## Índice do estrato na altura `y` do ângulo `a` (as camadas mergulham de leve; a mesma conta das linhas no shader
## mundo_rocha_grota, pela posição no mundo).
func _faixa(a: float, y: float) -> float:
	var q := _p.ponto(a, _p.raio)
	return (y + 0.55 * sin(q.x * 0.3) + 0.35 * sin(q.y * 0.23)) / _ap.altura_estrato


## Quanto a face sai para dentro (m) no ângulo `a` e altura `y`: saliência do estrato (degrau entre camadas, constante
## em cada bloco) mais um ruído fino que quebra as faces.
func _saliencia(a: float, y: float) -> float:
	var f := _faixa(a, y)
	var b := int(floorf(f))
	var bloco := int(floorf(a * _p.raio / BLOCO + 0.5 * sin(b * 1.7)))
	var s := lerpf(_hash01(b, bloco), _hash01(b + 1, bloco), smoothstep(0.72, 1.0, f - b))
	# Bojo largo (a parede não é um cilindro) e ruído fino que quebra as faces. A face pode recuar até 0,15 m atrás
	# da colisão (uma fresta que não se nota) e sair até 0,46 m à frente dela.
	var bojo := _ruido.get_noise_2d(a * _p.raio * 0.3, y * 0.35) * 0.22
	return clampf(-0.1 + s * SALIENCIA + bojo + _ruido.get_noise_2d(a * _p.raio * 1.4, y * 1.6) * 0.1, -0.15, 0.46)


## Cor da rocha no estrato da altura `y` (mais escura e úmida perto do chão).
func _cor(a: float, y: float, chao: float) -> Color:
	var b := int(floorf(_faixa(a, y)))
	var cor: Color = _ap.cores_estrato[posmod(b, _ap.cores_estrato.size())]
	var tom := 0.93 + _hash01(b, int(floorf(a * _p.raio / BLOCO))) * 0.12
	cor = Color(cor.r * tom, cor.g * tom, cor.b * tom)
	return cor.lerp(_ap.cor_escura, (1.0 - smoothstep(chao, chao + 1.1, y)) * 0.55)


func _xz(a: float, r: float, y: float) -> Vector3:
	var q := _p.ponto(a, r)
	return Vector3(q.x, y, q.y)


# --- Paredões -----------------------------------------------------------------------------------------------------

## Paredão do arco a0..a1: face de dentro (estratos, saliências e o beiral no alto), crista, face de fora e as duas
## pontas (junto das bocas).
func _paredao(a0: float, a1: float) -> void:
	var n := maxi(2, ceili((a1 - a0) * _p.raio / PASSO_COLUNA))
	var angulos := PackedFloat32Array()
	var bases := PackedFloat32Array()
	var topos := PackedFloat32Array()
	var chaos := PackedFloat32Array()
	var beiral := PackedFloat32Array()
	var alto_max := 0.0
	for i: int in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		if i > 0 and i < n:
			a += _g.randf_range(-0.22, 0.22) * (a1 - a0) / n
		angulos.append(a)
		var chao := _p.chao_min(a, PlantaGrota.RAIO_DENTRO - 0.4, PlantaGrota.RAIO_FORA + 0.6)
		chaos.append(_p.chao_min(a, PlantaGrota.RAIO_DENTRO - 0.4, PlantaGrota.RAIO_DENTRO))
		bases.append(chao - FUNDO)
		topos.append(_p.topo(a) + 0.18 + absf(_ruido.get_noise_1d(a * 9.0)) * 0.6 + _g.randf_range(0.0, 0.3))
		var b := lerpf(_ap.beiral_min, _ap.beiral_max, clampf(0.5 + _ruido.get_noise_1d(a * 4.0 + 50.0) * 0.9, 0.0, 1.0))
		# Perto das bocas o beiral some (a moldura toma o lugar).
		var perto_boca := minf(absf(a - a0), absf(a1 - a)) * _p.raio
		beiral.append(b * smoothstep(0.6, 2.6, perto_boca))
		alto_max = maxf(alto_max, topos[i] - bases[i])
	var m := ceili(alto_max / PASSO_LINHA)
	var dentro: Array = []
	var fora: Array = []
	for i: int in n + 1:
		var a := angulos[i]
		var col_d := PackedVector3Array()
		var col_f := PackedVector3Array()
		for j: int in m + 1:
			var y := lerpf(bases[i], topos[i], float(j) / m)
			var t := smoothstep(topos[i] - 1.9, topos[i], y)
			col_d.append(_xz(a, PlantaGrota.RAIO_DENTRO - _saliencia(a, y) - beiral[i] * t * t, y))
			var talude := 0.45 * (1.0 - smoothstep(bases[i], bases[i] + FUNDO + 1.3, y))
			col_f.append(_xz(a, PlantaGrota.RAIO_FORA + _saliencia(a + 1.7, y) * 0.7 + talude, y))
		dentro.append(col_d)
		fora.append(col_f)
		# Pontos para estalactites (sob o beiral) e para cristais e fungos na face.
		if beiral[i] > 0.45 and i % 2 == 0:
			var raiz := _xz(a, PlantaGrota.RAIO_DENTRO - beiral[i] * 0.8 + 0.12, topos[i] - 0.45)
			beirais.append(Vector4(raiz.x, raiz.y, raiz.z, chaos[i] + LIVRE_BEIRAL))
		if i % 3 == 1:
			var yf := chaos[i] + _g.randf_range(0.5, 3.4)
			var pf := _xz(a, PlantaGrota.RAIO_DENTRO - _saliencia(a, yf), yf)
			face.append(Vector4(pf.x, pf.y, pf.z, a))
	_grade(dentro, angulos, chaos, true)
	_grade(fora, angulos, chaos, false)
	_crista(dentro, fora, angulos, chaos)
	_ponta(dentro[0], fora[0], angulos[0], -1.0, chaos[0])
	_ponta(dentro[n], fora[n], angulos[n], 1.0, chaos[n])


## Acrescenta a grade de faces (colunas x linhas), virada para o centro (`para_dentro`) ou para fora.
func _grade(colunas: Array, angulos: PackedFloat32Array, chaos: PackedFloat32Array, para_dentro: bool) -> void:
	var n := colunas.size()
	var m: int = (colunas[0] as PackedVector3Array).size()
	var idx: Array = []
	for i: int in n:
		var col: PackedVector3Array = colunas[i]
		var linha := PackedInt32Array()
		for j: int in m:
			var p := col[j]
			var ta: Vector3 = (colunas[mini(i + 1, n - 1)] as PackedVector3Array)[j] - (colunas[maxi(i - 1, 0)] as PackedVector3Array)[j]
			var ty := col[mini(j + 1, m - 1)] - col[maxi(j - 1, 0)]
			var nrm := ta.cross(ty).normalized()
			var centro := Vector3(_p.centro.x, p.y, _p.centro.y)
			var lado := (centro - p) if para_dentro else (p - centro)
			if nrm.dot(lado) < 0.0:
				nrm = -nrm
			var cor := _cor(angulos[i] + (0.0 if para_dentro else 1.7), p.y, chaos[i])
			linha.append(_c.vertice(p, nrm, cor))
		idx.append(linha)
	for i: int in n - 1:
		for j: int in m - 1:
			var a: int = idx[i][j]
			var b: int = idx[i + 1][j]
			var cc: int = idx[i + 1][j + 1]
			var d: int = idx[i][j + 1]
			var p := (colunas[i] as PackedVector3Array)[j]
			var centro := Vector3(_p.centro.x, p.y, _p.centro.y)
			_c.quad(a, b, cc, d, (centro - p) if para_dentro else (p - centro))


## Crista: do alto da face de dentro (o beiral) ao alto da face de fora, passando por um cume irregular.
func _crista(dentro: Array, fora: Array, angulos: PackedFloat32Array, chaos: PackedFloat32Array) -> void:
	var n := dentro.size()
	var idx: Array = []
	for i: int in n:
		var d: PackedVector3Array = dentro[i]
		var f: PackedVector3Array = fora[i]
		var pd := d[d.size() - 1]
		var pf := f[f.size() - 1]
		var meio := (pd + pf) * 0.5 + Vector3(0.0, 0.22 + _ruido.get_noise_1d(angulos[i] * 13.0) * 0.18, 0.0)
		var cor := _cor(angulos[i], pd.y, chaos[i]).lightened(0.08)
		idx.append([_c.vertice(pd, (Vector3.UP + (Vector3(_p.centro.x, pd.y, _p.centro.y) - pd).normalized()).normalized(), cor),
			_c.vertice(meio, Vector3.UP, cor),
			_c.vertice(pf, (Vector3.UP + (pf - Vector3(_p.centro.x, pf.y, _p.centro.y)).normalized()).normalized(), cor)])
	for i: int in n - 1:
		for k: int in 2:
			_c.quad(idx[i][k], idx[i + 1][k], idx[i + 1][k + 1], idx[i][k + 1], Vector3.UP)


## Tampa da ponta do paredão junto da boca (lado `sinal` da tangente).
func _ponta(d: PackedVector3Array, f: PackedVector3Array, a: float, sinal: float, chao: float) -> void:
	var tang := Vector3(-sin(a), 0.0, cos(a)) * sinal
	var ids_d := PackedInt32Array()
	var ids_f := PackedInt32Array()
	for j: int in d.size():
		ids_d.append(_c.vertice(d[j], tang, _cor(a, d[j].y, chao)))
		ids_f.append(_c.vertice(f[j], tang, _cor(a, f[j].y, chao)))
	for j: int in d.size() - 1:
		_c.quad(ids_d[j], ids_d[j + 1], ids_f[j + 1], ids_f[j], tang)


# --- Bocas --------------------------------------------------------------------------------------------------------

## Verga de pedra sobre a boca `i`: cobre a caixa do arco (da altura livre ao topo dos paredões), com o fundo
## recortado (desce até RECORTE_VERGA abaixo da altura livre) e a crista como a dos paredões.
func _verga(i: int) -> void:
	var ab := _p.bocas[i]
	var meia := _p.meia_boca + 0.09
	var chao := _p.chao_bocas[i] if i < _p.chao_bocas.size() else _p.chao_min(ab, 8.8, 11.2)
	var livre := chao + _p.altura_boca
	var n := maxi(4, ceili(meia * 2.0 * _p.raio / 0.55))
	var m := 6
	var dentro: Array = []
	var fora: Array = []
	var angulos := PackedFloat32Array()
	var chaos := PackedFloat32Array()
	var fundos := PackedFloat32Array()
	for k: int in n + 1:
		var a := ab - meia + 2.0 * meia * k / n
		angulos.append(a)
		chaos.append(chao)
		var topo := _p.topo(a) + 0.25 + absf(_ruido.get_noise_1d(a * 9.0)) * 0.35
		var fundo := livre - _g.randf_range(0.0, RECORTE_VERGA)
		fundos.append(fundo)
		var cd := PackedVector3Array()
		var cf := PackedVector3Array()
		for j: int in m + 1:
			var y := lerpf(fundo, topo, float(j) / m)
			cd.append(_xz(a, VERGA_DENTRO - _saliencia(a, y) * 0.6, y))
			cf.append(_xz(a, VERGA_FORA + _saliencia(a + 1.7, y) * 0.6, y))
		dentro.append(cd)
		fora.append(cf)
	_grade(dentro, angulos, chaos, true)
	_grade(fora, angulos, chaos, false)
	_crista(dentro, fora, angulos, chaos)
	# Fundo da verga (o teto da passagem): três fileiras recortadas da face de dentro à de fora, escuras.
	var idx: Array = []
	for k: int in n + 1:
		var a := angulos[k]
		var linha := PackedInt32Array()
		for s: int in 4:
			var r := lerpf(VERGA_DENTRO, VERGA_FORA, s / 3.0)
			var y := fundos[k] if s == 0 or s == 3 else fundos[k] - _g.randf_range(0.0, 0.18)
			if s == 0:
				y = (dentro[k] as PackedVector3Array)[0].y
			elif s == 3:
				y = (fora[k] as PackedVector3Array)[0].y
			var p := _xz(a, r, y)
			linha.append(_c.vertice(p, Vector3.DOWN, _ap.cor_escura.lerp(_cor(a, y, chao), 0.65)))
			if s > 0 and s < 3 and k % 2 == 1:
				beirais.append(Vector4(p.x, y + 0.08, p.z, chao + LIVRE_VERGA))
		idx.append(linha)
	for k: int in n:
		for s: int in 3:
			_c.quad(idx[k][s], idx[k + 1][s], idx[k + 1][s + 1], idx[k][s + 1], Vector3.DOWN)
	# Pontas da verga (dentro dos paredões, mas fecham a vista de lado).
	_ponta(dentro[0], fora[0], angulos[0], -1.0, chao)
	_ponta(dentro[n], fora[n], angulos[n], 1.0, chao)


## Moldura da boca `i`, nas duas faces (a de fora maior): um arco de blocos angulosos de tamanhos variados em volta
## do vão (que fica livre): os maiores no pé das ombreiras, blocos de canto inclinados, a fiada de cima com o fecho
## no meio (mais alto e saliente) e musgo escorrendo do fecho e dos blocos de cima.
func _moldura(i: int) -> void:
	var ab := _p.bocas[i]
	var chao := _p.chao_bocas[i] if i < _p.chao_bocas.size() else _p.chao_min(ab, 8.8, 11.2)
	for fora: bool in [true, false]:
		var r := 11.28 if fora else 8.78
		var escala := 1.0 if fora else 0.8
		var vao := _p.meia_boca * r
		var livre := _p.altura_boca
		# Ombreiras: do pé até o canto, blocos cada vez menores.
		for lado: float in [-1.0, 1.0]:
			var h := -0.3
			var k := 0
			while h < livre - 0.55:
				var alto := (1.2 - k * 0.17 + _g.randf_range(-0.1, 0.1)) * escala
				alto = minf(alto, livre - 0.4 - h)
				var largo := (1.05 - k * 0.12 + _g.randf_range(-0.08, 0.12)) * escala
				_bloco(ab, r, lado * (vao + largo * 0.5 + 0.04), h, Vector3(largo, alto, 0.62 * escala), lado * _g.randf_range(-0.05, 0.05),
						chao, fora, 0.0)
				h += alto + 0.03
				k += 1
			# Bloco de canto, inclinado para o fecho.
			var canto := Vector3(0.78, 0.62, 0.6) * escala
			_bloco(ab, r, lado * (vao - 0.12), livre - 0.38, canto, -lado * 0.62, chao, fora, 0.08)
		# Fiada de cima: aduelas de larguras sorteadas até o fecho, dos dois lados para o meio.
		var u := vao - 0.55 * escala
		var aduelas: Array[Vector2] = []
		while u > 0.62 * escala:
			var largo := _g.randf_range(0.45, 0.68) * escala
			aduelas.append(Vector2(u - largo * 0.5, largo))
			u -= largo + 0.03
		for lado: float in [-1.0, 1.0]:
			for ad: Vector2 in aduelas:
				var subida := (1.0 - ad.x / vao) * 0.22
				var alto := _g.randf_range(0.5, 0.66) * escala
				_bloco(ab, r, lado * ad.x, livre - 0.06 + subida, Vector3(ad.y, alto, 0.56 * escala),
						lado * (ad.x / vao) * 0.22, chao, fora, 0.04)
				if fora and _g.randf() < 0.55:
					_musgo_escorrendo(ab, r + 0.3, lado * ad.x, livre - 0.02 + subida, chao)
		# Fecho: o bloco do meio, mais alto, mais largo em cima, saliente e um pouco mais baixo que os vizinhos.
		var fecho := Vector3(0.62, 0.95, 0.75) * escala
		_bloco(ab, r + (0.14 if fora else -0.14), 0.0, livre - 0.2, fecho, 0.0, chao, fora, 0.12, 1.25)
		if fora:
			for k: int in 3:
				_musgo_escorrendo(ab, r + 0.48, _g.randf_range(-0.22, 0.22), livre - 0.16, chao)


## Um bloco da moldura: base em (u m ao longo da boca, h m acima do chão), na distância `r` do centro, girado
## `giro` rad no plano da face; `claro` clareia o tom; `alarga` > 1 deixa o topo mais largo (o fecho).
func _bloco(ab: float, r: float, u: float, h: float, tam: Vector3, giro: float, chao: float, fora: bool,
		claro: float, alarga := 1.0) -> void:
	var a := ab + u / r
	var base := _xz(a, r, chao + h)
	var para_fora := Vector3(cos(a), 0.0, sin(a))
	var tang := Vector3(-sin(a), 0.0, cos(a))
	var b := Basis(tang, Vector3.UP, para_fora if fora else -para_fora).orthonormalized()
	b = b * Basis(Vector3.BACK, giro) * Basis.from_euler(Vector3(_g.randf_range(-0.06, 0.06), _g.randf_range(-0.1, 0.1), 0.0))
	var cor := _cor(a, chao + h + tam.y * 0.5, chao).lightened(0.1 + claro + _g.randf_range(-0.04, 0.06))
	_c.caixa(Transform3D(b, base), tam, cor, alarga * _g.randf_range(0.82, 0.96), 0.0, cor.lightened(0.05))


## Fio de musgo que escorre da beira de baixo de um bloco da moldura (sem passar de 2,2 m acima do chão).
func _musgo_escorrendo(ab: float, r: float, u: float, h: float, chao: float) -> void:
	var a := ab + u / r
	var topo := _xz(a, r, chao + h)
	var comp := _g.randf_range(0.35, minf(1.0, h - 2.2))
	if comp < 0.2:
		return
	var para_fora := Vector3(cos(a), 0.0, sin(a))
	var pontos := PackedVector3Array([Vector3.ZERO, Vector3(0, -comp * 0.5, 0) + para_fora * 0.04,
		Vector3(0, -comp, 0) + para_fora * _g.randf_range(0.0, 0.08)])
	_c.tubo(Transform3D(Basis.IDENTITY, topo), pontos, _g.randf_range(0.05, 0.08), 0.012, 4, _ap.cor_musgo, true,
			_ap.cor_musgo.lightened(0.15))


# --- Rochedo do mirante -------------------------------------------------------------------------------------------

## Rochedo em camadas com o tampo de musgo e o marco de pedra (o raio fica em volta do raio da colisão; o tampo, no
## topo dela, onde o explorador pisa).
func _rochedo() -> void:
	var c := _p.centro_mesa
	var base := INF
	for k: int in 12:
		var q := c + Vector2(cos(TAU * k / 12.0), sin(TAU * k / 12.0)) * _p.raio_mesa
		base = minf(base, _p.chao(q.x, q.y))
	base -= FUNDO
	var topo := _p.topo_mesa
	var perfil := PackedVector2Array()
	var cores := PackedColorArray()
	var y := base
	var r0 := _p.raio_mesa
	var b := 0
	while y < topo - 0.5:
		var raio := r0 * (1.0 + _g.randf_range(-0.04, 0.1))
		var alto := _g.randf_range(0.35, 0.85)
		var cor := _cor(0.0, y + 0.2, base + FUNDO)
		# Cada camada: sobe reta e fecha com um degrau (a saliência da camada seguinte).
		perfil.append(Vector2(raio, y))
		cores.append(cor)
		perfil.append(Vector2(raio * 0.98, minf(y + alto, topo - 0.3)))
		cores.append(cor)
		y += alto + 0.04
		b += 1
	# Tampo um pouco maior que a colisão (as faces do polígono de 11 lados ficam a 0,96 do raio).
	perfil.append(Vector2(r0 * 1.09, topo - 0.12))
	cores.append(_ap.cores_estrato[0].lightened(0.06))
	perfil.append(Vector2(r0 * 1.08, topo + 0.02))
	cores.append(_ap.cor_musgo)
	perfil.append(Vector2(r0 * 0.7, topo + 0.06))
	cores.append(_ap.cor_musgo.lightened(0.05))
	perfil.append(Vector2(0.0, topo + 0.08))
	cores.append(_ap.cor_musgo)
	_c.revolucao(Transform3D(Basis.IDENTITY, Vector3(c.x, 0.0, c.y)), perfil, 11, cores, true, 0.075, _g)
	# Marco de pedra no topo (o mesmo lugar do marco antigo).
	var marco := Vector3(TravessiaTeralume.MESA_RAIO * 0.45, topo, -TravessiaTeralume.MESA_RAIO * 0.3)
	_c.prisma(Transform3D(Basis(Vector3.UP, 0.5), Vector3(c.x + marco.x, topo - 0.05, c.y + marco.z)), 0.26, 0.17, 1.4, 5,
			Color(0.7, 0.68, 0.6), true, Color(0.78, 0.76, 0.68))
