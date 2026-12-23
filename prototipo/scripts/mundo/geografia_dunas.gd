class_name GeografiaDunas
extends GeografiaRegiao
## Geografia da cena do Mar de Dunas (plano de regiões, E4, 2026-12-13): quadrado de 250 m com a entrada a Oeste. As
## dunas são as do Mar de Dunas de Teralume (cristas Norte-Sul, cada vez mais altas para o fundo), contadas pela
## distância à entrada Oeste em vez do raio do mundo (`r_virtual`): assim as camadas de enfeites das Dunas caem no
## mesmo trecho do perfil.
## - Oeste: corredor entre as dunas altas com a passagem para o Bosque (PASSAGEM) e o Portal da Rede (PORTAL).
## - Centro: o mar de dunas, com ondas de areia e vales entre elas.
## - Meio-Leste: a ruína do segredo do vento (RUINA), num chão plano, com o marco do Pátio no segundo cômodo.
## - Norte: o campo de cristais; Sul: as ossadas e os cacos de ruína (aceita_enfeite).
## - Leste: o arco de ossada gigante (marco), atrás das dunas altas da borda.

const MEIO := 125.0
const UTIL := 108.0
## Perfil: r_virtual = R0 + (x + UTIL) * ESCALA (o "raio" do Mar de Dunas de Teralume a que cada x corresponde).
const R0 := 60.0
const ESCALA := 0.46
## Canto sudoeste da ruína (os dois cômodos de SegredosTeralume.COMODO vão para o Leste e o Sul dele).
const RUINA := Vector2(30.0, -4.0)
## Raio do chão plano em volta da ruína (m) e onde ele já virou duna.
const RUINA_PLANO := 15.0
const RUINA_BORDA := 26.0
## Portal da Rede e passagem para o Bosque (x, z).
const PORTAL := Vector2(-88.0, 16.0)
const PASSAGEM := Vector2(-112.0, 0.0)
const CORREDOR := 7.0
## Formas de enfeite de cada canto: os cristais ao Norte, as ossadas e os restos de ruína ao Sul.
const FORMAS_NORTE: Array[String] = ["cristal", "caco"]
const FORMAS_SUL: Array[String] = ["ossada", "coluna_quebrada", "muro_ruina", "arco_ruina"]


func id() -> StringName:
	return &"dunas"


func lado() -> float:
	return MEIO * 2.0


## "Raio" do Mar de Dunas de Teralume que corresponde ao ponto (cresce do Oeste para o Leste).
func r_virtual(x: float, _z: float) -> float:
	return R0 + (x + UTIL) * ESCALA


func altura(x: float, z: float) -> float:
	var r := r_virtual(x, z)
	var crista := _crista(x, z)
	var amplitude := 1.2 + 4.4 * smoothstep(64.0, 140.0, r)
	var h := amplitude * (crista * crista - 0.25) + 0.3
	# Chão plano em volta da ruína (as paredes medem a altura pelo chão em volta).
	var plano := 1.0 - smoothstep(RUINA_PLANO, RUINA_BORDA, Vector2(x, z).distance_to(centro_ruina()))
	h = lerpf(h, 0.3 + MapaTeralume._ruido(&"praia", 4, 1.0 / 14.0, 2).get_noise_2d(x, z) * 0.15, plano)
	# Dunas altas nas bordas, menos no corredor da passagem.
	var corredor := _zona_corredor(x, z)
	h = lerpf(h, 0.4, corredor)
	var borda := smoothstep(UTIL - 4.0, UTIL + 14.0, maxf(absf(x), absf(z))) * (1.0 - corredor)
	h += borda * (22.0 + crista * 8.0 + MapaTeralume._ruido(&"serra", 3, 1.0 / 30.0, 3).get_noise_2d(x, z) * 4.0)
	return h


func pesos(_x: float, _z: float) -> PackedFloat32Array:
	return PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 1.0])


func regiao_em(_x: float, _z: float) -> Dictionary:
	return {"id": MapaTeralume.DUNAS, "peso": 1.0}


func superficie_em(_x: float, _z: float, _h: float) -> StringName:
	return &"areia"


func ocupado(x: float, z: float, raio: float) -> bool:
	var p := Vector2(x, z)
	return LugarHistoria.ocupa(id(), p, raio) or p.distance_to(centro_ruina()) < 13.0 + raio \
			or p.distance_to(PORTAL) < 9.0 + raio \
			or (absf(z - PASSAGEM.y) < CORREDOR + 3.0 + raio and x < -92.0)


func aceita_enfeite(forma: String, x: float, z: float) -> bool:
	# A linha entre os cantos ondula, para não virar uma régua.
	var linha := 8.0 * sin(x / 21.0)
	if FORMAS_NORTE.has(forma):
		return z < -10.0 + linha
	if FORMAS_SUL.has(forma):
		return z > 10.0 + linha
	return true


func meio_util() -> float:
	return UTIL


func densidade() -> float:
	return 2.0


func cor_do_chao(x: float, z: float, h: float, nm: Vector3, w: PackedFloat32Array, regioes: Array[BiomaDados],
		semente: int) -> Color:
	var cor := TerrenoTeralume.cor_base(h, nm, w, regioes, semente)
	# Cristas mais claras (areia seca ao sol), vales um pouco mais escuros.
	return cor.lerp(Color(0.93, 0.8, 0.58), (_crista(x, z) - 0.5) * 0.3)


## Centro dos dois cômodos da ruína.
func centro_ruina() -> Vector2:
	return RUINA + Vector2(SegredosTeralume.COMODO + 0.5, SegredosTeralume.COMODO * 0.5)


## 0 no vale, 1 na crista das dunas (cristas Norte-Sul: o ruído é esticado no eixo Z).
func _crista(x: float, z: float) -> float:
	return 1.0 - absf(MapaTeralume._ruido(&"dunas", 7, 1.0 / 52.0, 2).get_noise_2d(x, z / 2.6))


## 1 no corredor do Oeste (do Portal até a passagem), 0 fora.
func _zona_corredor(x: float, z: float) -> float:
	return (1.0 - smoothstep(CORREDOR, CORREDOR + 5.0, absf(z - PASSAGEM.y))) * smoothstep(-74.0, -92.0, x)
