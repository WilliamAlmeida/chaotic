class_name GeografiaMares
extends GeografiaRegiao
## Geografia da cena da Costa das Marés (plano de regiões, E4, 2026-12-13): quadrado de 250 m com a costa de frente
## para o Sul. O perfil é o da Costa de Teralume (praia, lagoa, recife com platô de pedra e o mar aberto), contado
## pela distância à entrada Norte em vez do raio do mundo (`r_virtual`): assim as camadas de enfeites da Costa
## (corais, rochedos, tufos) caem no mesmo lugar do perfil.
## - Norte: corredor no costão com a passagem para o Bosque (PASSAGEM) e o Portal da Rede (PORTAL).
## - Centro: praia de areia descendo até a lagoa.
## - Oeste: a ilhota da anciã Abissarca e o píer no recife (segredo da água funda; só a ponte cruza).
## - Sul: o recife com as poças de maré (a funda é a do Abissarca comum) e o mar aberto.

const MEIO := 125.0
const UTIL := 108.0
## Perfil: r_virtual = R0 + (z + UTIL) * ESCALA (o "raio" da Costa de Teralume a que cada z corresponde).
const R0 := 58.0
const ESCALA := 0.55
## Poças de maré no recife: (x, z, raio, profundidade). A primeira é a funda do Abissarca.
const POCAS: Array[Vector4] = [Vector4(30.0, 70.0, 7.5, 2.4), Vector4(-22.0, 64.0, 4.0, 1.1),
	Vector4(-40.0, 82.0, 3.5, 1.0), Vector4(8.0, 88.0, 3.2, 0.9), Vector4(56.0, 80.0, 3.0, 0.9)]
## Ilhota da anciã e o píer no recife (o vão entre eles é o da Costa de Teralume: só a ponte cruza).
const ILHOTA := Vector2(-60.0, 44.0)
const PIER := Vector2(-60.0, 58.1)
## Portal da Rede e passagem para o Bosque (x, z).
const PORTAL := Vector2(16.0, -88.0)
const PASSAGEM := Vector2(0.0, -112.0)
const CORREDOR := 7.0


func id() -> StringName:
	return &"mares"


func lado() -> float:
	return MEIO * 2.0


## "Raio" da Costa de Teralume que corresponde ao ponto (cresce do Norte para o Sul).
func r_virtual(_x: float, z: float) -> float:
	return R0 + (z + UTIL) * ESCALA


func altura(x: float, z: float) -> float:
	var r := r_virtual(x, z)
	var h := -1.6 * smoothstep(70.0, 135.0, r) - 0.65 * smoothstep(124.0, 140.0, r)
	h += MapaTeralume._ruido(&"praia", 4, 1.0 / 14.0, 2).get_noise_2d(x, z) * 0.28 * (1.0 - smoothstep(110.0, 125.0, r))
	# Recife: sobe depois da lagoa, faz um platô de pedra e cai no mar aberto.
	var recife := smoothstep(141.0, 151.0, r)
	h += recife * (3.9 + MapaTeralume._ruido(&"recife", 5, 1.0 / 11.0, 2).get_noise_2d(x, z) * 0.9)
	h -= 10.0 * smoothstep(168.0, 182.0, r)
	for p: Vector4 in POCAS:
		var d := Vector2(x, z).distance_to(Vector2(p.x, p.y))
		h -= p.w * (1.0 - smoothstep(p.z * 0.45, p.z + 1.2, d))
	# Praia mais alta perto da entrada (chão seco em volta do Portal).
	h += 1.2 * smoothstep(-60.0, -100.0, z)
	# Costão nas bordas Norte, Oeste e Leste (o Sul é o mar), menos no corredor da passagem.
	var corredor := (1.0 - smoothstep(CORREDOR, CORREDOR + 5.0, absf(x - PASSAGEM.x))) * smoothstep(-74.0, -92.0, z)
	var borda := smoothstep(UTIL - 4.0, UTIL + 14.0, maxf(absf(x), -z)) * (1.0 - corredor)
	h += borda * (26.0 + MapaTeralume._ruido(&"serra", 3, 1.0 / 30.0, 3).get_noise_2d(x, z) * 9.0)
	return h


func pesos(_x: float, _z: float) -> PackedFloat32Array:
	return PackedFloat32Array([0.0, 0.0, 1.0, 0.0, 0.0])


func regiao_em(_x: float, _z: float) -> Dictionary:
	return {"id": MapaTeralume.MARES, "peso": 1.0}


func superficie_em(x: float, z: float, h: float) -> StringName:
	if h < MapaTeralume.MAR_NIVEL - 0.05 or _em_poca(x, z, 0.4):
		return &"agua"
	return &"pedra" if r_virtual(x, z) > 141.0 else &"areia"


func nivel_mar() -> float:
	return MapaTeralume.MAR_NIVEL


func em_liquido(x: float, z: float, folga := 0.0) -> bool:
	return _em_poca(x, z, folga) or altura(x, z) < MapaTeralume.MAR_NIVEL + 0.15


func ocupado(x: float, z: float, raio: float) -> bool:
	var p := Vector2(x, z)
	return LugarHistoria.ocupa(id(), p, raio) or p.distance_to((ILHOTA + PIER) * 0.5) < 14.0 + raio \
			or p.distance_to(PORTAL) < 9.0 + raio \
			or (absf(x) < CORREDOR + 3.0 + raio and z < -92.0)


## Criaturas e pontos de rotina em cima da ilhota (a anciã), não no fundo da lagoa.
func topo_estrutura(x: float, z: float, altura_fn: Callable) -> float:
	if Vector2(x, z).distance_to(ILHOTA) <= SegredosTeralume.ILHOTA_RAIO:
		return float(altura_fn.call(ILHOTA.x, ILHOTA.y)) + SegredosTeralume.ILHOTA_ALTURA + SegredosTeralume.ILHOTA_DEGRAU
	return NAN


## Água da cena: a lagoa e o mar até a borda, o mar aberto além dela e as poças de maré.
func agua() -> Dictionary:
	return {"nivel": MapaTeralume.MAR_NIVEL, "area": Rect2(-MEIO, -20.0, MEIO * 2.0, MEIO + 20.0), "mar_aberto_z": MEIO,
		"pocas": POCAS}


func meio_util() -> float:
	return UTIL


func densidade() -> float:
	return 1.6


func cor_do_chao(x: float, z: float, h: float, nm: Vector3, w: PackedFloat32Array, regioes: Array[BiomaDados],
		semente: int) -> Color:
	var cor := TerrenoTeralume.cor_base(h, nm, w, regioes, semente)
	# Recife de pedra cinza; areia molhada perto da água.
	if r_virtual(x, z) > 141.0:
		cor = cor.lerp(Color(0.44, 0.46, 0.44), smoothstep(141.0, 148.0, r_virtual(x, z)))
	cor = cor.lerp(Color(0.52, 0.47, 0.36), (1.0 - smoothstep(MapaTeralume.MAR_NIVEL, MapaTeralume.MAR_NIVEL + 0.6, h)) * 0.4)
	return cor


func _em_poca(x: float, z: float, folga: float) -> bool:
	for p: Vector4 in POCAS:
		if Vector2(x, z).distance_to(Vector2(p.x, p.y)) < p.z + folga:
			return true
	return false
