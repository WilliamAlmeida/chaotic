class_name GeografiaCinzas
extends GeografiaRegiao
## Geografia da cena das Encostas de Cinza (plano de regiões, E2, 2026-12-13): um quadrado de 250 m com a área
## jogável de 216 m cercada por serra. Eixos como em Teralume (Norte = -Z, Leste = +X).
## - Sul: corredor na serra com a passagem para o Bosque (PASSAGEM) e o Portal da Rede (PORTAL) perto dela.
## - Centro: planalto de basalto em degraus em volta de CENTRO (mesmo degrau de Teralume: 2,4 m em 16 m, com rampa).
## - Leste: o rio de lava em arco em volta de CENTRO e duas poças de lava.
## - Oeste: campo de cinzas, baixo e mais aberto.
## - Norte: a fenda da fumaça (FENDA) com a câmara da anciã atrás dela.

## Meio lado do quadrado do relevo (m) e da área jogável (m).
const MEIO := 125.0
const UTIL := 108.0
## Centro do planalto e do arco de lava.
const CENTRO := Vector2(0.0, -10.0)
## Raio do planalto (m): o degrau mais alto fica no centro, o chão baixo a partir daqui.
const RAIO_PLANALTO := 80.0
## Rio de lava: raio do arco em volta de CENTRO, meia largura e ângulos (graus de atan2(z, x)).
const LAVA_RAIO := 74.0
const LAVA_LARGURA := 2.6
const LAVA_INICIO := -50.0
const LAVA_FIM := 40.0
## Nível da lava do rio (m).
const LAVA_NIVEL := -0.7
## Poças de lava: (x, z, raio).
const LAVA_POCAS: Array[Vector3] = [Vector3(62.0, -70.0, 5.5), Vector3(88.0, 32.0, 6.0)]
## Começo do campo de cinzas (x; daqui para o Oeste o chão desce e alisa).
const CAMPO_X := -25.0
## Entrada da fenda da fumaça (x, z); o corredor vai para o Norte e a câmara fica no fim dele.
const FENDA := Vector2(0.0, -84.0)
## Portal da Rede (x, z) e passagem para o Bosque (x, z).
const PORTAL := Vector2(16.0, 86.0)
const PASSAGEM := Vector2(0.0, 112.0)
## Meia largura (m) do corredor da serra ao Sul, até a passagem.
const CORREDOR := 7.0


func id() -> StringName:
	return &"cinzas"


func lado() -> float:
	return MEIO * 2.0


func altura(x: float, z: float) -> float:
	var d := Vector2(x, z).distance_to(CENTRO)
	var h := MapaTeralume._degraus(maxf(0.0, RAIO_PLANALTO - d), 0.0, 16.0, 2.4, 0.62)
	h += MapaTeralume._ruido(&"basalto", 2, 1.0 / 16.0, 2).get_noise_2d(x, z) * 0.55
	# Campo de cinzas a Oeste: baixo e liso.
	var campo := smoothstep(CAMPO_X, CAMPO_X - 30.0, x)
	h = lerpf(h, 0.6 + MapaTeralume._ruido(&"cinzas_campo", 21, 1.0 / 40.0, 2).get_noise_2d(x, z) * 0.7, campo * 0.85)
	# Rio de lava: canal raso ao longo do arco.
	var canal := _canal_lava(x, z)
	h = lerpf(h, LAVA_NIVEL - 0.8, canal)
	for p: Vector3 in LAVA_POCAS:
		var dp := Vector2(x, z).distance_to(Vector2(p.x, p.y))
		h -= 1.4 * (1.0 - smoothstep(p.z - 0.5, p.z + 1.8, dp))
	# Chão plano na fenda e na câmara (os paredões são montados pelos segredos) e no corredor do Sul.
	var fenda := _zona_fenda(x, z)
	var corredor := _zona_corredor(x, z)
	h = lerpf(h, 0.4, maxf(fenda, corredor))
	# Serra na borda do quadrado (menos no corredor do Sul e atrás da câmara da fenda).
	var borda := smoothstep(UTIL - 4.0, UTIL + 14.0, maxf(absf(x), absf(z)))
	borda *= (1.0 - corredor) * (1.0 - fenda)
	h += borda * (26.0 + MapaTeralume._ruido(&"serra", 3, 1.0 / 30.0, 3).get_noise_2d(x, z) * 9.0)
	return h


func pesos(_x: float, _z: float) -> PackedFloat32Array:
	return PackedFloat32Array([0.0, 1.0, 0.0, 0.0, 0.0])


func regiao_em(_x: float, _z: float) -> Dictionary:
	return {"id": MapaTeralume.CINZAS, "peso": 1.0}


func superficie_em(x: float, _z: float, _h: float) -> StringName:
	return &"areia" if x < CAMPO_X - 10.0 else &"pedra"


func cor_do_chao(x: float, z: float, h: float, nm: Vector3, w: PackedFloat32Array, regioes: Array[BiomaDados],
		semente: int) -> Color:
	var cor := TerrenoTeralume.cor_base(h, nm, w, regioes, semente)
	# Campo de cinzas um pouco mais claro; chão queimado perto da lava.
	cor = cor.lerp(Color(0.38, 0.36, 0.35), smoothstep(CAMPO_X, CAMPO_X - 30.0, x) * 0.35)
	if em_liquido(x, z, 2.5):
		cor = cor.lerp(Color(0.1, 0.06, 0.07), 0.7)
	return cor


func em_liquido(x: float, z: float, folga := 0.0) -> bool:
	for p: Vector3 in LAVA_POCAS:
		if Vector2(x, z).distance_to(Vector2(p.x, p.y)) < p.z + 1.0 + folga:
			return true
	var r := Vector2(x, z).distance_to(CENTRO)
	var ang := rad_to_deg(atan2(z - CENTRO.y, x - CENTRO.x))
	return absf(r - LAVA_RAIO) < LAVA_LARGURA + 1.0 + folga and ang > LAVA_INICIO - 1.0 and ang < LAVA_FIM + 1.0


func ocupado(x: float, z: float, raio: float) -> bool:
	var p := Vector2(x, z)
	return LugarHistoria.ocupa(id(), p, raio) or p.distance_to(Vector2(FENDA.x, FENDA.y - 18.0)) < 20.0 + raio \
			or p.distance_to(PORTAL) < 9.0 + raio \
			or (absf(x) < CORREDOR + 3.0 + raio and z > 92.0)


func lava() -> Dictionary:
	return {"centro": CENTRO, "raio": LAVA_RAIO, "largura": LAVA_LARGURA, "ang0": LAVA_INICIO, "ang1": LAVA_FIM,
		"nivel": LAVA_NIVEL, "pocas": LAVA_POCAS}


func meio_util() -> float:
	return UTIL


func densidade() -> float:
	return 2.2


func _canal_lava(x: float, z: float) -> float:
	var r := Vector2(x, z).distance_to(CENTRO)
	var ang := rad_to_deg(atan2(z - CENTRO.y, x - CENTRO.x))
	var no_arco := smoothstep(LAVA_INICIO - 4.0, LAVA_INICIO + 1.0, ang) * (1.0 - smoothstep(LAVA_FIM - 1.0, LAVA_FIM + 4.0, ang))
	return (1.0 - smoothstep(LAVA_LARGURA, LAVA_LARGURA + 2.2, absf(r - LAVA_RAIO))) * no_arco


## 1 na faixa da fenda e da câmara (do começo do corredor até o fim da câmara), 0 fora.
func _zona_fenda(x: float, z: float) -> float:
	var lateral := 1.0 - smoothstep(14.0, 20.0, absf(x - FENDA.x))
	var frente := smoothstep(FENDA.y + 8.0, FENDA.y + 2.0, z)
	var fundo := 1.0 - smoothstep(FENDA.y - 30.0, FENDA.y - 36.0, z)
	return lateral * frente * fundo


## 1 no corredor do Sul (do Portal até a passagem), 0 fora.
func _zona_corredor(x: float, z: float) -> float:
	return (1.0 - smoothstep(CORREDOR, CORREDOR + 5.0, absf(x - PASSAGEM.x))) * smoothstep(74.0, 92.0, z)
