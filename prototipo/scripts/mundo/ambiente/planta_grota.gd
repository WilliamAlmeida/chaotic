class_name PlantaGrota
extends RefCounted
## Planta da Grota Velha para o visual de rocha (frente H4): os dois arcos de paredão entre as bocas, o chão e o topo
## dos paredões em cada ângulo (o topo lido das colisões que a TravessiaTeralume montou, para a rocha nunca ficar
## abaixo delas) e onde um enfeite sem colisão pode ficar sem tapar as bocas, a subida do mirante nem a moita de
## capim. Regra pura: não cria nós. Ângulos em radianos no plano (x, z), como TravessiaTeralume.ponto_boca.

## Face de dentro do visual do paredão (m do centro; a colisão começa em GROTA_RAIO - MURO_ESPESSURA / 2 = 9,1).
const RAIO_DENTRO := 9.15
## Face de fora do visual (a colisão termina em 10,9).
const RAIO_FORA := 10.85
## Folga (rad) além da meia boca em que nada sem colisão entra (o corredor de cada boca).
const FOLGA_BOCA := 0.16
## Distância (m) do pé da borda do mirante em que o chão fica livre (a subida e a marca do bloqueio).
const FOLGA_BORDA := 2.2

var centro := Vector2.ZERO
var raio := 10.0
## Metade da largura de cada boca, em ângulo.
var meia_boca := 0.18
## Ângulo de cada boca (entrada, fundo).
var bocas: Array[float] = []
## Arcos de paredão (a0, a1), com a1 > a0 (o segundo dá a volta por TAU).
var arcos: Array[Vector2] = []
## Rochedo do mirante: centro, raio, chão no pé da borda e topo.
var centro_mesa := Vector2.ZERO
var raio_mesa := 2.4
var topo_mesa := 0.0
var pe_borda := Vector2.ZERO
## Moitas (x, z, raio) que ficam livres.
var moitas: Array[Vector3] = []
## Altura da boca livre (m acima do chão dela) e o chão de cada boca.
var altura_boca := 3.2
var chao_bocas: Array[float] = []

var _altura: Callable
## Caixas do paredão: (ângulo do centro, meia largura em ângulo, y do topo).
var _caixas: Array[Vector3] = []


## `altura`: Callable (x, z) -> float do chão.
func _init(altura: Callable) -> void:
	_altura = altura


## Planta a partir da Travessia já montada (paredões, arcos e rochedo).
static func de_travessia(t: TravessiaTeralume) -> PlantaGrota:
	var p := PlantaGrota.new(t.altura)
	p.centro = TravessiaTeralume.GROTA
	p.raio = TravessiaTeralume.GROTA_RAIO
	p.meia_boca = (TravessiaTeralume.BOCA_LARGURA * 0.5) / TravessiaTeralume.GROTA_RAIO
	p.altura_boca = TravessiaTeralume.BOCA_ALTURA
	p.bocas = [deg_to_rad(TravessiaTeralume.ANG_ENTRADA), deg_to_rad(TravessiaTeralume.ANG_FUNDO)]
	p.centro_mesa = t.centro_mesa()
	p.raio_mesa = TravessiaTeralume.MESA_RAIO
	p.topo_mesa = t.topo_mesa()
	p.pe_borda = t.pe_da_borda()
	p.moitas = MoitasTeralume.MOITAS
	var muros := t.get_node_or_null(^"Muros")
	if muros != null:
		for cs: Node in muros.get_children():
			if cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D:
				var tr := (cs as CollisionShape3D).transform
				var tam := ((cs as CollisionShape3D).shape as BoxShape3D).size
				p.acrescentar_caixa(Vector2(tr.origin.x, tr.origin.z), tam.x, tr.origin.y + tam.y * 0.5)
	for nome: String in ["ArcoEntrada", "ArcoFundo"]:
		var arco := t.get_node_or_null(NodePath(nome)) as Node3D
		if arco == null:
			continue
		var cs := arco.get_child(0) as CollisionShape3D
		var tam := (cs.shape as BoxShape3D).size
		p.acrescentar_caixa(Vector2(arco.position.x, arco.position.z), tam.x, arco.position.y + tam.y * 0.5)
		p.chao_bocas.append(arco.position.y - tam.y * 0.5 - p.altura_boca)
	p.calcular_arcos()
	return p


## Registra uma caixa de colisão do anel (centro no plano, largura na tangente, y do topo).
func acrescentar_caixa(c: Vector2, largura: float, topo: float) -> void:
	var rel := c - centro
	_caixas.append(Vector3(atan2(rel.y, rel.x), largura * 0.5 / maxf(rel.length(), 0.01), topo))


## Os arcos entre as bocas (como TravessiaTeralume._montar_muros).
func calcular_arcos() -> void:
	var b := bocas.duplicate()
	b.sort()
	arcos = [Vector2(b[0] + meia_boca, b[1] - meia_boca), Vector2(b[1] + meia_boca, b[0] + TAU - meia_boca)]


## Ponto do plano no ângulo `a` e distância `r` do centro.
func ponto(a: float, r: float) -> Vector2:
	return centro + Vector2(cos(a), sin(a)) * r


## Altura do chão em (x, z).
func chao(x: float, z: float) -> float:
	return _altura.call(x, z)


## Menor altura do chão no ângulo `a` entre `r0` e `r1` m do centro.
func chao_min(a: float, r0: float, r1: float) -> float:
	var mn := INF
	for k: int in 4:
		var p := ponto(a, lerpf(r0, r1, k / 3.0))
		mn = minf(mn, chao(p.x, p.y))
	return mn


## Topo das colisões no ângulo `a` (a maior caixa que cobre o ângulo; sem nenhuma, a mais perto).
func topo(a: float) -> float:
	var melhor := -INF
	var perto := INF
	var topo_perto := 0.0
	for c: Vector3 in _caixas:
		var d := absf(angle_difference(a, c.x))
		if d <= c.y + 0.02:
			melhor = maxf(melhor, c.z)
		if d < perto:
			perto = d
			topo_perto = c.z
	return melhor if melhor > -INF else topo_perto


## Índice da boca em cujo corredor está o ângulo `a` (com `folga` rad além da meia boca), ou -1.
func boca_em(a: float, folga := FOLGA_BOCA) -> int:
	for i: int in bocas.size():
		if absf(angle_difference(a, bocas[i])) < meia_boca + folga:
			return i
	return -1


## true se um enfeite sem colisão de raio `r` em (x, z) não atrapalha: fora do corredor das bocas, da subida do
## mirante e das moitas.
func livre(x: float, z: float, r := 0.0) -> bool:
	var rel := Vector2(x, z) - centro
	if boca_em(atan2(rel.y, rel.x), FOLGA_BOCA + r / maxf(rel.length(), 1.0)) >= 0:
		return false
	if Vector2(x, z).distance_to(pe_borda) < FOLGA_BORDA + r:
		return false
	for m: Vector3 in moitas:
		if Vector2(x, z).distance_to(Vector2(m.x, m.y)) < m.z + r + 0.3:
			return false
	return true
