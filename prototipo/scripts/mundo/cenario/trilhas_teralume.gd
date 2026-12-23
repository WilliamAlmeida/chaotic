class_name TrilhasTeralume
extends RefCounted
## Trilhas da Clareira até os Nós e corredores de vista da Clareira para os marcos das facções: onde o cenário não
## planta árvores (EnfeitesTeralume, MarcosTeralume) e onde o chão do Bosque vira terra (TerrenoTeralume).

## Largura (m) das trilhas da Clareira até os Nós (sem árvores; chão de terra no Bosque).
const LARGURA_TRILHA := 3.2
## Direções (graus de atan2(z, x)) dos marcos das facções vistos da Clareira: vulcão, farol, espigão, arco.
const VISTAS: Array[float] = [-87.8, 85.2, -176.3, 2.7]
## Meia abertura (graus) do corredor de vista sem árvores altas no Bosque.
const MEIA_VISTA := 11.0


## true se o ponto está no corredor de vista da Clareira para um dos marcos das facções (sem árvore alta ali).
static func na_vista(x: float, z: float) -> bool:
	var r := sqrt(x * x + z * z)
	if r > 80.0 or r < 1.0:
		return false
	var ang := atan2(z, x)
	for v: float in VISTAS:
		if absf(angle_difference(ang, deg_to_rad(v))) < deg_to_rad(MEIA_VISTA) + 4.0 / r:
			return true
	return false


## true se o ponto está a menos de `folga` + LARGURA_TRILHA da trilha da Clareira até algum Nó.
static func na_trilha(x: float, z: float, folga: float) -> bool:
	return distancia_trilha(x, z) < LARGURA_TRILHA + folga


## Distância (m) do ponto à trilha mais perto (segmentos da origem até cada Nó das facções e às passagens).
static func distancia_trilha(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var menor := INF
	var alvos: Array[Vector2] = [MapaTeralume.PASSAGEM_CINZAS, MapaTeralume.PASSAGEM_MARES,
			MapaTeralume.PASSAGEM_DUNAS]
	for id: StringName in MapaTeralume.NOS:
		if id == &"central":
			continue
		var no: Vector3 = MapaTeralume.NOS[id]
		alvos.append(Vector2(no.x, no.z))
	for b: Vector2 in alvos:
		var t := clampf(p.dot(b) / b.length_squared(), 0.0, 1.0)
		menor = minf(menor, p.distance_to(b * t))
	return menor
