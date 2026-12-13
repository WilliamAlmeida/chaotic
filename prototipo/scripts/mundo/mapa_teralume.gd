class_name MapaTeralume
extends RefCounted
## Geografia do mundo de Teralume (design/conteudo/mundo-de-teralume.md): em qual região fica cada ponto do mapa,
## quanto de mistura há nas faixas de transição e a altura do relevo. Funções puras e estáticas (testáveis sem
## cena): o terreno (TerrenoTeralume), o cenário, o clima e o HUD consultam daqui.
##
## Eixos: Norte = -Z, Leste = +X, Sul = +Z, Oeste = -X. A Clareira da Rede fica na origem. O Bosque ocupa o
## centro até RAIO_BOSQUE; cada facção ocupa um setor de 90° a partir daí. Entre duas regiões há uma faixa de
## FAIXA metros em que os pesos vão de uma à outra. Origem dos números: decisão de conteúdo de 2026-11-22.

const BOSQUE: StringName = &"bosque"
const CINZAS: StringName = &"cinzas"
const MARES: StringName = &"mares"
const ROCHA: StringName = &"rocha"
const DUNAS: StringName = &"dunas"
## Regiões na ordem dos pesos devolvidos por pesos().
const IDS: Array[StringName] = [BOSQUE, CINZAS, MARES, ROCHA, DUNAS]
## Direção do centro de cada setor de facção (graus de atan2(z, x)): Leste 0, Sul 90, Oeste 180, Norte -90.
const ANGULOS := {CINZAS: -90.0, MARES: 90.0, ROCHA: 180.0, DUNAS: 0.0}

## Raio do Bosque (m) e largura das faixas de transição (m).
const RAIO_BOSQUE := 55.0
const FAIXA := 15.0
## Quanto as bordas ondulam: no raio do Bosque (m) e no ângulo dos setores (rad).
const ONDULACAO_RAIO := 6.0
const ONDULACAO_ANGULO := 0.12
## Raio da Clareira da Rede (chão plano em volta do Nó central).
const RAIO_CLAREIRA := 14.0
## Raio útil do mundo (m): daqui para fora sobe a borda (paredão, recife, duna alta).
const RAIO_UTIL := 160.0
## Raio do anel de colisão que segura o jogador dentro do mundo (atrás da borda).
const RAIO_LIMITE := 166.0

## Lago do Bosque: centro (x, z), raio da bacia e nível da água.
const LAGO := Vector2(18.0, 30.0)
const LAGO_RAIO := 13.0
const LAGO_NIVEL := -0.55
## Nível do mar da Costa (lagoa e mar aberto) e o arco do mar (graus).
const MAR_NIVEL := -1.25
const MAR_ANGULO_INICIO := 22.0
const MAR_ANGULO_FIM := 158.0
## Poças de maré da Costa: (x, z, raio, profundidade). A primeira é a poça funda do Abissarca.
const POCAS: Array[Vector4] = [Vector4(30.0, 104.0, 7.5, 2.4), Vector4(-22.0, 96.0, 4.0, 1.1),
	Vector4(-44.0, 112.0, 3.5, 1.0), Vector4(8.0, 90.0, 3.2, 0.9), Vector4(52.0, 96.0, 3.0, 0.9)]
## Setor das Encostas de Cinza (Norte): desde o plano de regiões (E2, 2026-12-13) as Cinzas têm cena própria
## (GeografiaCinzas); aqui o setor é uma serra íngreme com um desfiladeiro no meio, onde fica a passagem.
## Raio onde a serra começa a subir, quanto sobe por metro e o fim do desfiladeiro.
const SERRA_INICIO := 58.0
const SERRA_SUBIDA := 1.4
const DESFILADEIRO_LARGURA := 6.0
const DESFILADEIRO_FIM := 90.0
## Passagem para as Cinzas, no fundo do desfiladeiro (x, z).
const PASSAGEM_CINZAS := Vector2(0.0, -80.0)
## Cânion da Colmeia: começa em CANION_INICIO (x), termina em CANION_FIM; meia largura do fundo.
const CANION_INICIO := -82.0
const CANION_FIM := -154.0
const CANION_LARGURA := 6.5

## Ponto de cada Nó (x, z) e para onde o portal olha (graus de yaw).
const NOS := {
	&"central": Vector3(0.0, 0.0, 9.0),
	&"mares": Vector3(-8.0, 0.0, 100.0),
	&"rocha": Vector3(-90.0, 0.0, 21.0),
	&"dunas": Vector3(100.0, 0.0, -6.0),
}

static var _ruidos: Dictionary = {}


## Pesos das 5 regiões (ordem de IDS) no ponto (x, z); somam 1. Nas faixas de transição dois pesos dividem o ponto.
static func pesos(x: float, z: float) -> PackedFloat32Array:
	var r := sqrt(x * x + z * z)
	# Bordas orgânicas: o raio do Bosque e o ângulo dos setores ondulam com um ruído lento (sem cara de pizza).
	var ondula := _ruido(&"borda_r", 8, 1.0 / 60.0, 2).get_noise_2d(x, z)
	var torce := _ruido(&"borda_a", 9, 1.0 / 75.0, 2).get_noise_2d(x, z)
	var w_bosque := 1.0 - smoothstep(RAIO_BOSQUE - FAIXA * 0.5, RAIO_BOSQUE + FAIXA * 0.5, r + ondula * ONDULACAO_RAIO)
	var ang := atan2(z, x) + torce * ONDULACAO_ANGULO * smoothstep(20.0, 70.0, r)
	var s := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var soma := 0.0
	for k: int in 4:
		var centro := deg_to_rad(float(ANGULOS[IDS[k + 1]]))
		var desvio := absf(angle_difference(ang, centro))
		# Distância (com sinal) até o raio mais próximo que limita o setor: positiva dentro dele.
		var dist := r * sin(PI * 0.25 - minf(desvio, PI * 0.75))
		var v := smoothstep(0.0, 1.0, clampf(0.5 + dist / FAIXA, 0.0, 1.0))
		s[k] = v
		soma += v
	var w := PackedFloat32Array([w_bosque, 0.0, 0.0, 0.0, 0.0])
	for k: int in 4:
		w[k + 1] = (1.0 - w_bosque) * (s[k] / soma if soma > 0.0 else 0.25)
	return w


## Região do ponto: {"id": região de maior peso, "peso": esse peso, "segunda": a região vizinha de maior peso,
## "mistura": 1 - peso (0 no meio de uma região, até 0,5 na linha entre duas)}.
static func regiao_em(x: float, z: float) -> Dictionary:
	var w := pesos(x, z)
	var i1 := 0
	for i: int in w.size():
		if w[i] > w[i1]:
			i1 = i
	var i2 := 1 if i1 == 0 else 0
	for i: int in w.size():
		if i != i1 and w[i] > w[i2]:
			i2 = i
	return {"id": IDS[i1], "peso": w[i1], "segunda": IDS[i2], "mistura": 1.0 - w[i1]}


## Índice da região em IDS (-1 se não existir).
static func indice(id: StringName) -> int:
	return IDS.find(id)


## Altura do relevo no ponto (x, z), em metros. Contínua: nas faixas, mistura as alturas das regiões vizinhas.
static func altura(x: float, z: float) -> float:
	var w := pesos(x, z)
	var r := sqrt(x * x + z * z)
	var h := 0.0
	if w[0] > 0.0001:
		h += w[0] * _h_bosque(x, z, r)
	if w[1] > 0.0001:
		h += w[1] * _h_cinzas(x, z, r)
	if w[2] > 0.0001:
		h += w[2] * _h_mares(x, z, r)
	if w[3] > 0.0001:
		h += w[3] * _h_rocha(x, z, r)
	if w[4] > 0.0001:
		h += w[4] * _h_dunas(x, z, r)
	return h


## Normal do relevo no ponto (diferenças centrais com passo `e`).
static func normal(x: float, z: float, e := 0.75) -> Vector3:
	return Vector3(altura(x - e, z) - altura(x + e, z), 2.0 * e, altura(x, z - e) - altura(x, z + e)).normalized()


## Distância (m) do ponto ao eixo do cânion da Colmeia (INF fora do trecho do cânion).
static func distancia_canion(x: float, z: float) -> float:
	if x > CANION_INICIO + 6.0 or x < CANION_FIM - 6.0:
		return INF
	return absf(z - eixo_canion(x))


## z do eixo do cânion na coordenada x (o cânion serpenteia de leve).
static func eixo_canion(x: float) -> float:
	return 7.0 * sin((x - CANION_INICIO) / 21.0)


## true se o ponto está dentro de um líquido (lago, poça, mar): o cenário não planta nada aí.
static func em_liquido(x: float, z: float, folga := 0.0) -> bool:
	if Vector2(x, z).distance_to(LAGO) < LAGO_RAIO * 0.62 + folga:
		return true
	for p: Vector4 in POCAS:
		if Vector2(x, z).distance_to(Vector2(p.x, p.y)) < p.z + folga:
			return true
	return altura(x, z) < MAR_NIVEL + 0.15 and pesos(x, z)[2] > 0.3


# --- Relevo de cada região ------------------------------------------------------------------------

static func _h_bosque(x: float, z: float, r: float) -> float:
	var colinas := _ruido(&"colinas", 1, 1.0 / 42.0, 3).get_noise_2d(x, z) * 2.6 + 0.8
	var h := colinas * smoothstep(RAIO_CLAREIRA - 2.0, RAIO_CLAREIRA + 16.0, r)
	var d := Vector2(x, z).distance_to(LAGO)
	var bacia := 1.0 - smoothstep(LAGO_RAIO * 0.35, LAGO_RAIO, d)
	return lerpf(h, -1.55, bacia)


## Serra do setor Norte com o desfiladeiro que leva à passagem para as Cinzas (cena própria desde a E2): a encosta
## sobe SERRA_SUBIDA m por metro a partir de SERRA_INICIO (íngreme demais para andar ou pular por cima); o
## desfiladeiro, de chão baixo, corta a serra no eixo Norte até DESFILADEIRO_FIM.
static func _h_cinzas(x: float, z: float, r: float) -> float:
	var subida := maxf(0.0, r - SERRA_INICIO) * SERRA_SUBIDA
	var serra := minf(subida, 46.0) + _ruido(&"serra", 3, 1.0 / 30.0, 3).get_noise_2d(x, z) * 4.0 * smoothstep(0.0, 8.0, subida)
	var h := 0.4 + serra
	var vale := (1.0 - smoothstep(DESFILADEIRO_LARGURA, DESFILADEIRO_LARGURA + 4.0, absf(x))) \
			* (1.0 - smoothstep(DESFILADEIRO_FIM - 6.0, DESFILADEIRO_FIM, r)) * (1.0 if z < 0.0 else 0.0)
	return lerpf(h, 0.4 + _ruido(&"basalto", 2, 1.0 / 16.0, 2).get_noise_2d(x, z) * 0.3, vale)


static func _h_mares(x: float, z: float, r: float) -> float:
	var h := -1.6 * smoothstep(70.0, 135.0, r) - 0.65 * smoothstep(124.0, 140.0, r)
	h += _ruido(&"praia", 4, 1.0 / 14.0, 2).get_noise_2d(x, z) * 0.28 * (1.0 - smoothstep(110.0, 125.0, r))
	# Recife: sobe depois da lagoa, faz um platô de pedra e cai no mar aberto.
	var recife := smoothstep(141.0, 151.0, r)
	h += recife * (3.9 + _ruido(&"recife", 5, 1.0 / 11.0, 2).get_noise_2d(x, z) * 0.9)
	h -= 10.0 * smoothstep(168.0, 182.0, r)
	for p: Vector4 in POCAS:
		var d := Vector2(x, z).distance_to(Vector2(p.x, p.y))
		h -= p.w * (1.0 - smoothstep(p.z * 0.45, p.z + 1.2, d))
	return h


static func _h_rocha(x: float, z: float, r: float) -> float:
	var h := _degraus(_r_ondulado(x, z, r), 60.0, 22.0, 2.8, 0.7) + _ruido(&"lajes", 6, 1.0 / 20.0, 2).get_noise_2d(x, z) * 0.35
	# Cânion raso: o fundo desce de leve para oeste; as paredes são as bancadas em volta.
	var d := absf(z - eixo_canion(x))
	var trecho := smoothstep(CANION_INICIO + 6.0, CANION_INICIO - 8.0, x) * (1.0 - smoothstep(CANION_FIM + 6.0, CANION_FIM - 4.0, x))
	var fundo := -0.4 - 1.6 * smoothstep(CANION_INICIO, CANION_INICIO - 60.0, x)
	var dentro := (1.0 - smoothstep(CANION_LARGURA, CANION_LARGURA + 3.2, d)) * trecho
	h = lerpf(h, fundo, dentro)
	var borda := smoothstep(RAIO_UTIL - 2.0, RAIO_UTIL + 20.0, r)
	h += borda * (24.0 + _degraus(r, RAIO_UTIL, 5.0, 3.0, 0.75) * 0.5)
	return h


static func _h_dunas(x: float, z: float, r: float) -> float:
	var n := _ruido(&"dunas", 7, 1.0 / 52.0, 2).get_noise_2d(x * 1.0, z / 2.6)
	var crista := 1.0 - absf(n)
	var amplitude := 1.2 + 4.4 * smoothstep(64.0, 140.0, r)
	var h := amplitude * (crista * crista - 0.25) + 0.3
	var borda := smoothstep(RAIO_UTIL - 4.0, RAIO_UTIL + 22.0, r)
	h += borda * (20.0 + crista * 8.0)
	return h


## Distância ao centro com uma ondulação lenta (degraus e bancadas sem virar círculos perfeitos).
static func _r_ondulado(x: float, z: float, r: float) -> float:
	return r + _ruido(&"degraus", 10, 1.0 / 45.0, 2).get_noise_2d(x, z) * 7.0 * smoothstep(50.0, 70.0, r)


## Degraus suaves pela distância: começa em `inicio`, um degrau de `altura` a cada `passo` metros; a rampa ocupa a
## parte do passo depois de `plano` (0..1).
static func _degraus(r: float, inicio: float, passo: float, altura_degrau: float, plano: float) -> float:
	var t := maxf(0.0, r - inicio) / passo
	return altura_degrau * (floorf(t) + smoothstep(plano, 1.0, t - floorf(t)))


static func _ruido(nome: StringName, semente: int, frequencia: float, oitavas: int) -> FastNoiseLite:
	var r: FastNoiseLite = _ruidos.get(nome)
	if r == null:
		r = FastNoiseLite.new()
		r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		r.seed = 7700 + semente
		r.frequency = frequencia
		r.fractal_type = FastNoiseLite.FRACTAL_FBM
		r.fractal_octaves = oitavas
		_ruidos[nome] = r
	return r
