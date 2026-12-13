class_name CenarioTeralume
extends Node3D
## Cenário do mundo de Teralume (mundo-de-teralume.md, "Regiões"): enfeites de cada região, os 5 marcos altos,
## água, lava e a paisagem atrás da borda. Usa as formas e materiais das arenas (FormasCenario, Liquido), sem
## editá-los, para a região parecer o lugar de onde a arena do Local foi tirada.
## Tudo é montado no _ready a partir das tabelas abaixo, com geradores de semente fixa (o mundo é sempre igual):
## as formas repetidas viram MultiMeshInstance3D por pedaço do mapa (o que está atrás da câmera é descartado), os
## enfeites grandes ganham colisão num StaticBody3D (pilares finos no grupo `fino`) e entram na malha de
## navegação assada por ferramentas/mundo_gerar_terreno. Contorno só nas peças grandes; sombra em nenhuma.

const SHADER_AGUA := preload("res://shaders/mundo_agua.gdshader")
const SHADER_MARCO := preload("res://shaders/mundo_marco.gdshader")
## Distância da grade da água (m): a mesma do chão, para a profundidade por vértice acompanhar o relevo.
const PASSO_AGUA := 2.0
## Raio (m) onde a malha da lagoa acaba e começa o mar aberto (água funda até o horizonte).
const RAIO_MAR_ABERTO := 205.0

## Materiais dos marcos (shaders/mundo_marco.gdshader); o ClimaTeralume pinta a atmosfera deles com a cor da névoa.
var materiais_marco: Array[ShaderMaterial] = []

## Lado (m) do pedaço do mapa em que cada camada é dividida (cada pedaço é um MultiMesh).
const PEDACO := 64.0
## Folga (m) em volta de cada Nó sem enfeites.
const FOLGA_NO := 8.0
## Largura (m) das trilhas da Clareira até os Nós (sem árvores; chão de terra no Bosque).
const LARGURA_TRILHA := 3.2

## Direções (graus de atan2(z, x)) dos marcos das facções vistos da Clareira: vulcão, farol, espigão, arco.
const VISTAS: Array[float] = [-87.8, 85.2, -176.3, 2.7]
## Meia abertura (graus) do corredor de vista sem árvores altas no Bosque.
const MEIA_VISTA := 11.0

## Camadas de enfeites. Chaves: forma, regiao, n, semente, escala [min,max], alto [min,max], cores [a,b,c],
## contorno, emissao, raio_col (raio da colisão em escala 1; 0 = sem), alto_col, fino, peso (peso mínimo da
## região), r [min,max], afundar (m, em escala 1), inclinacao (normal.y mínima), trilha (evita as trilhas),
## alcance (m; some mais longe), nevoa, opacidade, y_extra [min,max], canion (&"fora"|&"dentro"), tombo (graus).
const CAMADAS: Array[Dictionary] = [
	# --- Bosque Sussurrante ------------------------------------------------------------------------------------
	{"forma": "arvore", "regiao": &"bosque", "n": 120, "semente": 11, "escala": [1.3, 2.0], "alto": [1.0, 1.3],
		"cores": [Color(0.36, 0.25, 0.17), Color(0.2, 0.46, 0.22), Color(0.45, 0.68, 0.28)], "raio_col": 0.5,
		"alto_col": 6.0, "peso": 0.55, "r": [25.0, 66.0], "trilha": true, "vista": true, "inclinacao": 0.8},
	{"forma": "arvore", "regiao": &"bosque", "n": 40, "semente": 12, "escala": [1.5, 2.2], "alto": [1.1, 1.4],
		"cores": [Color(0.32, 0.22, 0.16), Color(0.16, 0.4, 0.3), Color(0.35, 0.66, 0.5)], "raio_col": 0.5,
		"alto_col": 6.0, "peso": 0.55, "r": [28.0, 64.0], "trilha": true, "vista": true, "inclinacao": 0.8},
	{"forma": "pinheiro", "regiao": &"bosque", "n": 34, "semente": 13, "escala": [1.2, 1.8], "alto": [1.0, 1.4],
		"cores": [Color(0.34, 0.24, 0.16), Color(0.14, 0.34, 0.2), Color(0.3, 0.52, 0.3)], "raio_col": 0.45,
		"alto_col": 5.0, "peso": 0.4, "r": [36.0, 66.0], "trilha": true, "vista": true, "inclinacao": 0.8},
	{"forma": "arbusto", "regiao": &"bosque", "n": 110, "semente": 14, "escala": [0.7, 1.4],
		"cores": [Color(0.3, 0.3, 0.2), Color(0.24, 0.48, 0.22), Color(0.42, 0.66, 0.3)], "contorno": false,
		"peso": 0.5, "r": [12.0, 64.0], "trilha": true, "alcance": 110.0},
	{"forma": "cogumelo", "regiao": &"bosque", "n": 46, "semente": 15, "escala": [0.45, 1.1],
		"cores": [Color(0.86, 0.83, 0.72), Color(0.22, 0.6, 0.62), Color(0.55, 1.0, 0.9)], "emissao": 2.5,
		"contorno": false, "peso": 0.6, "r": [14.0, 60.0], "trilha": true, "alcance": 90.0},
	{"forma": "tufo", "regiao": &"bosque", "n": 520, "semente": 16, "escala": [0.8, 1.6],
		"cores": [Color(0, 0, 0), Color(0.24, 0.45, 0.2), Color(0.52, 0.76, 0.3)], "contorno": false,
		"peso": 0.35, "r": [6.0, 66.0], "alcance": 70.0},
	{"forma": "raiz", "regiao": &"bosque", "n": 22, "semente": 17, "escala": [1.0, 1.6],
		"cores": [Color(0.36, 0.25, 0.17), Color(0.3, 0.5, 0.24), Color(0, 0, 0)], "peso": 0.6, "r": [18.0, 60.0],
		"trilha": true, "afundar": -0.2, "alcance": 100.0},
	{"forma": "toco", "regiao": &"bosque", "n": 14, "semente": 18, "escala": [0.8, 1.2],
		"cores": [Color(0.4, 0.29, 0.19), Color(0.72, 0.6, 0.42), Color(0, 0, 0)], "raio_col": 0.7, "alto_col": 1.0,
		"peso": 0.6, "r": [16.0, 58.0], "trilha": true, "alcance": 100.0},
	{"forma": "rocha", "regiao": &"bosque", "n": 26, "semente": 19, "escala": [0.6, 1.5],
		"cores": [Color(0.42, 0.45, 0.38), Color(0, 0, 0), Color(0, 0, 0)], "raio_col": 0.9, "alto_col": 1.2,
		"peso": 0.6, "r": [16.0, 62.0], "trilha": true, "afundar": -0.15, "alcance": 110.0},
	{"forma": "nuvem", "regiao": &"bosque", "n": 26, "semente": 20, "escala": [0.7, 1.2], "alto": [0.5, 0.7],
		"cores": [Color(0.86, 0.95, 0.9), Color(0.75, 0.88, 0.82), Color(0, 0, 0)], "nevoa": true,
		"opacidade": 0.22, "peso": 0.6, "r": [20.0, 62.0], "afundar": -0.4, "alcance": 120.0},
	# --- Encostas de Cinza --------------------------------------------------------------------------------------
	{"forma": "basalto", "regiao": &"cinzas", "n": 46, "semente": 31, "escala": [1.0, 2.0], "alto": [1.0, 1.9],
		"cores": [Color(0.36, 0.27, 0.29), Color(0, 0, 0), Color(0, 0, 0)], "raio_col": 1.45, "alto_col": 4.0,
		"peso": 0.75, "r": [68.0, 158.0], "inclinacao": 0.75},
	{"forma": "rocha_pontuda", "regiao": &"cinzas", "n": 40, "semente": 32, "escala": [0.8, 1.7],
		"cores": [Color(0.33, 0.24, 0.26), Color(0, 0, 0), Color(0, 0, 0)], "raio_col": 0.7, "alto_col": 3.0,
		"peso": 0.7, "r": [64.0, 160.0]},
	{"forma": "fumarola", "regiao": &"cinzas", "n": 20, "semente": 33, "escala": [0.8, 1.4],
		"cores": [Color(0.4, 0.27, 0.24), Color(0, 0, 0), Color(1.0, 0.5, 0.1)], "emissao": 3.0,
		"raio_col": 1.5, "alto_col": 1.4, "peso": 0.75, "r": [66.0, 156.0], "inclinacao": 0.85},
	{"forma": "rocha", "regiao": &"cinzas", "n": 70, "semente": 34, "escala": [0.4, 1.0],
		"cores": [Color(0.25, 0.2, 0.21), Color(0, 0, 0), Color(0, 0, 0)], "contorno": false, "col_grande": [0.9, 1.3, 0.75], "peso": 0.6,
		"r": [60.0, 160.0], "afundar": -0.15, "alcance": 90.0},
	{"forma": "nuvem", "regiao": &"cinzas", "n": 24, "semente": 35, "escala": [0.9, 1.6], "alto": [0.7, 1.0],
		"cores": [Color(0.3, 0.22, 0.22), Color(0.5, 0.32, 0.26), Color(0, 0, 0)], "nevoa": true,
		"opacidade": 0.3, "peso": 0.75, "r": [70.0, 160.0], "y_extra": [3.0, 9.0]},
	# --- Costa das Marés ----------------------------------------------------------------------------------------
	{"forma": "coluna_coral", "regiao": &"mares", "n": 14, "semente": 41, "escala": [0.8, 1.2],
		"cores": [Color(0.6, 0.62, 0.6), Color(0.95, 0.5, 0.5), Color(1.0, 0.75, 0.4)], "raio_col": 0.85,
		"alto_col": 6.0, "peso": 0.7, "r": [68.0, 138.0], "inclinacao": 0.85},
	{"forma": "coral", "regiao": &"mares", "n": 46, "semente": 42, "escala": [0.7, 1.4],
		"cores": [Color(0.5, 0.5, 0.48), Color(0.95, 0.45, 0.5), Color(1.0, 0.8, 0.5)], "contorno": false,
		"peso": 0.7, "r": [72.0, 146.0], "alcance": 110.0},
	{"forma": "coral", "regiao": &"mares", "n": 40, "semente": 43, "escala": [0.7, 1.3],
		"cores": [Color(0.5, 0.5, 0.48), Color(0.6, 0.4, 0.9), Color(0.5, 0.95, 0.9)], "contorno": false,
		"peso": 0.7, "r": [72.0, 146.0], "alcance": 110.0},
	{"forma": "rochedo", "regiao": &"mares", "n": 10, "semente": 44, "escala": [0.4, 0.7],
		"cores": [Color(0.56, 0.57, 0.58), Color(0.38, 0.62, 0.38), Color(0, 0, 0)], "raio_col": 2.6, "alto_col": 8.0,
		"peso": 0.75, "r": [84.0, 138.0], "afundar": -0.6},
	{"forma": "rocha", "regiao": &"mares", "n": 40, "semente": 45, "escala": [0.5, 1.2],
		"cores": [Color(0.5, 0.52, 0.5), Color(0, 0, 0), Color(0, 0, 0)], "contorno": false, "col_grande": [0.9, 1.3, 0.75], "peso": 0.6,
		"r": [64.0, 150.0], "afundar": -0.2, "alcance": 100.0},
	{"forma": "tufo", "regiao": &"mares", "n": 160, "semente": 46, "escala": [0.6, 1.2],
		"cores": [Color(0, 0, 0), Color(0.45, 0.6, 0.35), Color(0.75, 0.82, 0.5)], "contorno": false,
		"peso": 0.5, "r": [58.0, 105.0], "alcance": 70.0},
	# --- Colmeia de Rocha ---------------------------------------------------------------------------------------
	{"forma": "bloco", "regiao": &"rocha", "n": 50, "semente": 51, "escala": [0.8, 1.6],
		"cores": [Color(0.62, 0.58, 0.5), Color(0, 0, 0), Color(0, 0, 0)], "raio_col": 1.1, "alto_col": 2.0,
		"peso": 0.7, "r": [64.0, 158.0], "inclinacao": 0.8, "canion": &"fora"},
	{"forma": "cristal", "regiao": &"rocha", "n": 42, "semente": 52, "escala": [0.8, 1.8],
		"cores": [Color(0.42, 0.28, 0.66), Color(0.72, 0.52, 0.95), Color(1.0, 0.86, 1.0)], "emissao": 2.2,
		"raio_col": 0.6, "alto_col": 3.0, "peso": 0.7, "r": [66.0, 158.0], "tombo": 12.0},
	{"forma": "coluna", "regiao": &"rocha", "n": 14, "semente": 53, "escala": [0.8, 1.1], "alto": [0.8, 1.3],
		"cores": [Color(0.72, 0.68, 0.6), Color(0, 0, 0), Color(0, 0, 0)], "raio_col": 0.55, "alto_col": 7.0,
		"fino": true, "peso": 0.75, "r": [70.0, 150.0], "inclinacao": 0.9, "canion": &"fora"},
	{"forma": "andaime", "regiao": &"rocha", "n": 9, "semente": 54, "escala": [0.9, 1.2],
		"cores": [Color(0.45, 0.33, 0.2), Color(0.7, 0.55, 0.35), Color(0, 0, 0)], "peso": 0.8,
		"r": [76.0, 150.0], "inclinacao": 0.9, "canion": &"fora"},
	{"forma": "rocha", "regiao": &"rocha", "n": 50, "semente": 55, "escala": [0.4, 1.1],
		"cores": [Color(0.6, 0.56, 0.5), Color(0, 0, 0), Color(0, 0, 0)], "contorno": false, "col_grande": [0.9, 1.3, 0.75], "peso": 0.6,
		"r": [60.0, 160.0], "afundar": -0.15, "alcance": 90.0},
	{"forma": "cristal", "regiao": &"rocha", "n": 16, "semente": 56, "escala": [0.5, 1.0],
		"cores": [Color(0.42, 0.28, 0.66), Color(0.72, 0.52, 0.95), Color(1.0, 0.86, 1.0)], "emissao": 2.5,
		"contorno": false, "peso": 0.7, "r": [80.0, 160.0], "canion": &"dentro", "alcance": 100.0},
	# --- Mar de Dunas -------------------------------------------------------------------------------------------
	{"forma": "cristal", "regiao": &"dunas", "n": 26, "semente": 61, "escala": [0.9, 2.0], "semente_forma": 3,
		"cores": [Color(0.25, 0.6, 0.68), Color(0.55, 0.88, 0.92), Color(0.9, 1.0, 1.0)], "emissao": 1.8,
		"raio_col": 0.6, "alto_col": 3.0, "peso": 0.7, "r": [66.0, 158.0], "tombo": 20.0},
	{"forma": "caco", "regiao": &"dunas", "n": 60, "semente": 62, "escala": [0.7, 1.4],
		"cores": [Color(0.4, 0.75, 0.8), Color(0.8, 1.0, 1.0), Color(0, 0, 0)], "contorno": false, "peso": 0.6,
		"r": [62.0, 158.0], "alcance": 100.0},
	{"forma": "coluna_quebrada", "regiao": &"dunas", "n": 18, "semente": 63, "escala": [0.9, 1.4],
		"cores": [Color(0.78, 0.66, 0.48), Color(0, 0, 0), Color(0, 0, 0)], "raio_col": 0.75, "alto_col": 4.0,
		"peso": 0.75, "r": [70.0, 156.0], "afundar": -0.8, "tombo": 8.0},
	{"forma": "arco_ruina", "regiao": &"dunas", "n": 5, "semente": 64, "escala": [0.9, 1.2],
		"cores": [Color(0.78, 0.66, 0.48), Color(0, 0, 0), Color(0, 0, 0)], "peso": 0.8, "r": [90.0, 150.0],
		"afundar": -1.2, "inclinacao": 0.9},
	{"forma": "muro_ruina", "regiao": &"dunas", "n": 7, "semente": 65, "escala": [0.8, 1.1],
		"cores": [Color(0.74, 0.62, 0.45), Color(0, 0, 0), Color(0, 0, 0)], "peso": 0.8, "r": [84.0, 150.0],
		"afundar": -0.7, "inclinacao": 0.9},
	{"forma": "ossada", "regiao": &"dunas", "n": 9, "semente": 66, "escala": [0.8, 1.3],
		"cores": [Color(0.9, 0.87, 0.76), Color(0, 0, 0), Color(0, 0, 0)], "peso": 0.75, "r": [70.0, 156.0],
		"afundar": -0.4, "alcance": 140.0},
	{"forma": "rocha", "regiao": &"dunas", "n": 30, "semente": 67, "escala": [0.5, 1.3],
		"cores": [Color(0.7, 0.55, 0.36), Color(0, 0, 0), Color(0, 0, 0)], "contorno": false, "col_grande": [0.9, 1.3, 0.75], "peso": 0.6,
		"r": [60.0, 160.0], "afundar": -0.3, "alcance": 100.0},
]

## Fileiras de paisagem atrás da borda (sem colisão): forma, ângulo inicial e final (graus de atan2(z, x)),
## raio [min,max], escala [min,max] (x/z) e alto [min,max] (y), cores e quantidade.
const PAISAGEM: Array[Dictionary] = [
	{"forma": "montanha", "angulos": [-160.0, -20.0], "r": [215.0, 250.0], "escala": [34.0, 52.0], "alto": [26.0, 46.0],
		"cores": [Color(0.2, 0.11, 0.13), Color(0.3, 0.14, 0.13), Color(0.42, 0.17, 0.12)], "n": 16, "semente": 71},
	{"forma": "montanha", "angulos": [150.0, 215.0], "r": [215.0, 250.0], "escala": [30.0, 46.0], "alto": [24.0, 40.0],
		"cores": [Color(0.5, 0.46, 0.4), Color(0.62, 0.58, 0.5), Color(0.75, 0.72, 0.66)], "n": 10, "semente": 72},
	{"forma": "montanha", "angulos": [-30.0, 30.0], "r": [220.0, 255.0], "escala": [34.0, 50.0], "alto": [14.0, 26.0],
		"cores": [Color(0.7, 0.47, 0.32), Color(0.82, 0.58, 0.38), Color(0.9, 0.7, 0.48)], "n": 10, "semente": 73},
	{"forma": "ilha", "angulos": [60.0, 120.0], "r": [255.0, 330.0], "escala": [0.7, 1.1], "alto": [0.7, 1.0],
		"cores": [Color(0.9, 0.85, 0.65), Color(0.4, 0.62, 0.35), Color(0.3, 0.55, 0.3)], "n": 4, "semente": 74,
		"y": -3.0},
	{"forma": "rochedo", "angulos": [32.0, 148.0], "r": [159.0, 168.0], "escala": [0.8, 1.3], "alto": [0.7, 1.2],
		"cores": [Color(0.45, 0.45, 0.48), Color(0.35, 0.6, 0.35), Color(0, 0, 0)], "n": 34, "semente": 75,
		"y_relevo": true, "contorno": true},
]

## Árvore-mãe (x, z), ao lado da Clareira.
const ARVORE_MAE := Vector2(-26, -20)

## Moitas de capim alto do Bosque (esconderijos): (x, z, raio).
const MOITAS: Array[Vector3] = [Vector3(9, -9, 2.8), Vector3(19, -21, 3.0), Vector3(16, 14, 2.6), Vector3(-22, 9, 3.0),
	Vector3(25, 6, 2.6), Vector3(-6, 24, 2.8), Vector3(31, -30, 3.2), Vector3(-38, -2, 3.0), Vector3(-17, -34, 2.8),
	Vector3(6, -40, 3.0), Vector3(40, 18, 2.8), Vector3(-30, 30, 3.0)]

var _grade: GradeAltura
## Geografia da cena (a do Terreno irmão): o cenário serve ao mundo único de Teralume e às cenas próprias de cada
## região (plano de regiões, E2). O que é só de Teralume (marcos, lago, mar, paisagem, capim, trilhas, anel do
## limite) só entra com a geografia de Teralume; a lava e o limite quadrado vêm da geografia.
var _geo: GeografiaRegiao
var _obstaculos: StaticBody3D
var _finos: StaticBody3D
## Pontos (x, z, raio) já ocupados por enfeites com colisão (não deixar dois colados fecharem passagem).
var _ocupados: Array[Vector3] = []


func _ready() -> void:
	var terreno := get_node_or_null(^"../Terreno") as TerrenoTeralume
	_geo = terreno.geografia if terreno != null and terreno.geografia != null else GeografiaTeralume.new()
	_grade = terreno.grade if terreno != null and terreno.grade != null else TerrenoTeralume.carregar_grade(_geo)
	_obstaculos = StaticBody3D.new()
	_obstaculos.name = "Obstaculos"
	add_child(_obstaculos)
	_finos = StaticBody3D.new()
	_finos.name = "Finos"
	_finos.add_to_group(Regiao.GRUPO_FINO)
	add_child(_finos)
	var teralume := _e_teralume()
	if teralume:
		_montar_marcos()
		_montar_agua()
	else:
		_montar_marcos_regiao()
	_montar_lava(_geo.lava())
	if not teralume:
		_montar_agua_regiao(_geo.agua())
	for c: Dictionary in CAMADAS:
		_montar_camada(c)
	if teralume:
		for p: Dictionary in PAISAGEM:
			_montar_paisagem(p)
		_montar_moitas()
		_montar_limite()
	else:
		_montar_limite_quadrado(_geo.meio_util())


func _e_teralume() -> bool:
	return _geo == null or _geo.id() == &"teralume"


## Altura do chão (a mesma da malha).
func altura(x: float, z: float) -> float:
	return _grade.altura_em(x, z)


# --- Marcos -----------------------------------------------------------------------------------------------------

func _montar_marcos() -> void:
	var marcos := Node3D.new()
	marcos.name = "Marcos"
	add_child(marcos)
	# Árvore-mãe, ao lado da Clareira (Bosque).
	var am := ARVORE_MAE
	var arvore := _prop(marcos, "ArvoreMae", "arvore", Color(0.44, 0.31, 0.22), Color(0.22, 0.54, 0.4), Color(0.64, 0.92, 0.56),
			Vector3(am.x, 0, am.y), 5.5, 0.3, 2.0)
	arvore.position.y = altura(am.x, am.y) - 0.6
	_cilindro(_obstaculos, Vector3(am.x, altura(am.x, am.y), am.y), 2.6, 20.0)
	# Clareira própria em volta dela: o tronco aparece inteiro visto da Clareira da Rede.
	_ocupados.append(Vector3(am.x, am.y, 10.0))
	for i: int in 7:
		var ang := TAU * i / 7.0 + 0.3
		var p := Vector3(am.x + cos(ang) * 7.0, 0, am.y + sin(ang) * 7.0)
		var raiz := _prop(marcos, "RaizMae%d" % i, "raiz", Color(0.4, 0.28, 0.2), Color(0.3, 0.5, 0.24), Color(0, 0, 0),
				p, 2.6, -ang + PI * 0.5, 2.0)
		raiz.position.y = altura(p.x, p.z) - 0.5
	# Vulcão com lava escorrendo, atrás das Encostas (Norte).
	var vulcao := _prop(marcos, "Vulcao", "vulcao", Color(0.15, 0.09, 0.1), Color(0.27, 0.15, 0.13), Color(1, 0.42, 0.1),
			Vector3(10, -8, -268), 1.9, 0.4, 1.4, false, 0.4, true)
	vulcao.scale = Vector3(1.9, 2.3, 1.9)
	var fumaca := _prop(marcos, "FumacaVulcao", "nuvem", Color(0.3, 0.2, 0.2), Color(0.55, 0.3, 0.22), Color(0, 0, 0),
			Vector3(14, 112, -268), 4.0, 0.2, 0.0, true, 0.45)
	fumaca.scale = Vector3(4.0, 2.6, 4.0)
	# Círculo de pedras da Clareira da Rede, em volta do Nó central (as trilhas e a vista ficam abertas).
	for i: int in 10:
		var ang := TAU * i / 10.0 + 0.31
		var p := Vector3(cos(ang) * 15.5, 0, sin(ang) * 15.5)
		if _na_trilha(p.x, p.z, 1.5) or na_vista(p.x, p.z):
			continue
		var pedra := _prop(marcos, "PedraClareira%d" % i, "coluna_quebrada", Color(0.74, 0.74, 0.7), Color(0, 0, 0),
				Color(0, 0, 0), p, 0.9, -ang, 2.0)
		pedra.position.y = altura(p.x, p.z) - 0.3
		_cilindro(_obstaculos, Vector3(p.x, altura(p.x, p.z), p.z), 0.6, 3.0)
	# O farol da Costa foi com as Marés para a cena própria delas (plano de regiões, E4).
	# Espigão de cristal violeta, atrás da Colmeia (Oeste).
	var cor_a := Color(0.42, 0.28, 0.66)
	var cor_b := Color(0.72, 0.52, 0.95)
	var cor_c := Color(1.0, 0.86, 1.0)
	var espigao := _prop(marcos, "EspigaoCristal", "cristal", cor_a, cor_b, cor_c, Vector3(-214, 0, -14), 13.0, 0.2, 2.4, false, 0.4, true)
	espigao.position.y = altura(-214, -14) - 4.0
	espigao.scale = Vector3(11.0, 14.0, 11.0)
	for k: int in 3:
		var ang := 1.1 + k * 2.1
		var p := Vector3(-214 + cos(ang) * 22.0, 0, -14 + sin(ang) * 22.0)
		var menor := _prop(marcos, "EspigaoMenor%d" % k, "cristal", cor_a, cor_b, cor_c, p, 6.0 - k, ang, 2.4, false, 0.4, true)
		menor.position.y = altura(p.x, p.z) - 3.0
	# Arco de ossada gigante, no fundo do Mar de Dunas (Leste).
	var arco := _prop(marcos, "ArcoOssada", "ossada", Color(0.92, 0.88, 0.76), Color(0, 0, 0), Color(0, 0, 0),
			Vector3(214, 0, 10), 9.5, 0.35, 2.0, false, 0.4, true)
	arco.position.y = altura(214, 10) - 3.5


## Peça única de cenário (MeshInstance3D com uma forma de FormasCenario).
func _prop(pai: Node3D, nome: String, forma: String, a: Color, b: Color, c: Color, pos: Vector3, escala: float,
		giro: float, emissao := 2.0, nevoa := false, opacidade := 0.4, marco := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nome
	m.mesh = FormasCenario.malha(forma, a, b, c)
	if nevoa:
		m.material_override = FormasCenario.material_nevoa(a, opacidade)
	elif marco:
		var mat := ShaderMaterial.new()
		mat.shader = SHADER_MARCO
		mat.set_shader_parameter(&"forca_emissao", emissao)
		mat.set_shader_parameter(&"cor_sombra", _sombra_em(pos.x, pos.z))
		mat.next_pass = Efeitos.material_contorno()
		materiais_marco.append(mat)
		m.material_override = mat
	else:
		m.material_override = FormasCenario.material(true, emissao, _sombra_em(pos.x, pos.z))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = pos
	m.rotation.y = giro
	m.scale = Vector3.ONE * escala
	pai.add_child(m)
	return m


# --- Água e lava ------------------------------------------------------------------------------------------------

func _liquidos() -> Node3D:
	var agua := get_node_or_null(^"Liquidos") as Node3D
	if agua == null:
		agua = Node3D.new()
		agua.name = "Liquidos"
		add_child(agua)
	return agua


func _montar_agua() -> void:
	var agua := _liquidos()
	# Lago do Bosque: água esverdeada, rasa na beira.
	var l := MapaTeralume.LAGO
	var r_lago := MapaTeralume.LAGO_RAIO + 2.0
	_agua(agua, "Lago", MapaTeralume.LAGO_NIVEL, Rect2(l.x - r_lago, l.y - r_lago, 2.0 * r_lago, 2.0 * r_lago), 0.0,
			Color(0.36, 0.66, 0.56), Color(0.06, 0.27, 0.3), 1.4)
	# O mar e as poças da Costa foram com as Marés para a cena própria delas (plano de regiões, E4).


## Água de uma cena de região (GeografiaRegiao.agua()): lagoa e mar perto (a malha segue o chão até a borda), mar
## aberto até o horizonte e as poças de maré (a primeira é a funda do Abissarca).
func _montar_agua_regiao(d: Dictionary) -> void:
	if d.is_empty():
		return
	var agua := _liquidos()
	var nivel: float = d["nivel"]
	_agua(agua, "Mar", nivel, d["area"], 0.0, Color(0.3, 0.7, 0.72), Color(0.06, 0.28, 0.52), 3.5)
	var z0: float = d.get("mar_aberto_z", 0.0)
	if z0 > 0.0:
		var aberto := MeshInstance3D.new()
		aberto.name = "MarAberto"
		var plano := PlaneMesh.new()
		plano.size = Vector2(1600.0, 900.0)
		aberto.mesh = plano
		aberto.position = Vector3(0.0, nivel, z0 + 450.0)
		aberto.material_override = _material_agua(Color(0.22, 0.64, 0.68), Color(0.06, 0.28, 0.52), 2.0)
		aberto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		agua.add_child(aberto)
	var pocas: Array = d.get("pocas", [])
	for i: int in pocas.size():
		var p: Vector4 = pocas[i]
		var nivel_poca := _menor_altura_em_volta(p.x, p.y, p.z + 0.8) - 0.22
		var lado := p.z + 2.5
		_agua(agua, "Poca%d" % i, nivel_poca, Rect2(p.x - lado, p.y - lado, 2.0 * lado, 2.0 * lado), 0.0,
				Color(0.24, 0.64, 0.7), Color(0.04, 0.2, 0.36) if i == 0 else Color(0.1, 0.38, 0.52), 1.8)


## Rio e poças de lava da geografia (não se atravessa: colisão nas margens). `l` vem de GeografiaRegiao.lava().
func _montar_lava(l: Dictionary) -> void:
	if l.is_empty():
		return
	var agua := _liquidos()
	var c: Vector2 = l["centro"]
	var r: float = l["raio"]
	var lg: float = float(l["largura"]) + 0.8
	var ang0: float = l["ang0"]
	var ang1: float = l["ang1"]
	var nivel: float = l["nivel"]
	var rio := MeshInstance3D.new()
	rio.name = "RioLava"
	rio.mesh = _malha_setor(r - lg, r + lg, ang0 - 3.0, ang1 + 3.0, 40, 2)
	rio.position = Vector3(c.x, nivel, c.y)
	rio.material_override = FormasCenario.material_liquido("lava", 0.0, Color(0.44, 0.31, 0.44))
	rio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	agua.add_child(rio)
	var passos := 18
	for k: int in passos + 1:
		var ang := deg_to_rad(lerpf(ang0 - 1.5, ang1 + 1.5, float(k) / passos))
		var centro := Vector3(c.x + cos(ang) * r, 0, c.y + sin(ang) * r)
		var trecho := deg_to_rad(ang1 - ang0 + 3.0) * r / passos * 1.3
		_caixa_col(_obstaculos, centro + Vector3(0, nivel, 0), Vector3(2.0 * lg, 8.0, trecho), -ang)
	var pocas: Array = l["pocas"]
	for i: int in pocas.size():
		var p: Vector3 = pocas[i]
		var nivel_poca := _menor_altura_em_volta(p.x, p.y, p.z + 1.6) - 0.35
		_liquido(agua, "PocaLava%d" % i, "lava", Vector3(p.x, nivel_poca, p.y), p.z + 2.0)
		_cilindro(_obstaculos, Vector3(p.x, nivel_poca - 0.5, p.y), p.z + 0.6, 6.0)
		_ocupados.append(Vector3(p.x, p.y, p.z + 2.0))


## Água com profundidade por vértice (shaders/mundo_agua.gdshader): grade de PASSO_AGUA metros no retângulo, no
## nível dado; só entram as células que têm algum vértice abaixo d'água (e, com `raio_max` > 0, só até esse raio do
## centro do mapa). A profundidade (nível − chão) vai em UV.x e a distância (m) até a margem seca mais perto em UV.y
## (a espuma fica numa faixa de largura fixa na margem, mesmo na praia quase plana).
func _agua(pai: Node3D, nome: String, nivel: float, area: Rect2, raio_max: float, rasa: Color, funda: Color,
		profundidade_funda: float) -> MeshInstance3D:
	var nx := int(ceilf(area.size.x / PASSO_AGUA)) + 1
	var nz := int(ceilf(area.size.y / PASSO_AGUA)) + 1
	var prof := PackedFloat32Array()
	prof.resize(nx * nz)
	for j: int in nz:
		for i: int in nx:
			var x := area.position.x + i * PASSO_AGUA
			var z := area.position.y + j * PASSO_AGUA
			prof[j * nx + i] = nivel - altura(x, z)
	var margem := _distancia_margem(prof, nx, nz)
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var mapa := {}
	for j: int in nz - 1:
		for i: int in nx - 1:
			var cantos := [j * nx + i, j * nx + i + 1, (j + 1) * nx + i, (j + 1) * nx + i + 1]
			var molhado := false
			for k: int in cantos:
				if prof[k] > -0.05:
					molhado = true
			if not molhado:
				continue
			if raio_max > 0.0:
				var cx := area.position.x + (i + 0.5) * PASSO_AGUA
				var cz := area.position.y + (j + 0.5) * PASSO_AGUA
				if cx * cx + cz * cz > raio_max * raio_max:
					continue
			var ids: Array[int] = []
			for k: int in cantos:
				if not mapa.has(k):
					mapa[k] = vertices.size()
					var vi: int = k % nx
					var vj: int = floori(float(k) / float(nx))
					vertices.append(Vector3(area.position.x + vi * PASSO_AGUA, 0.0, area.position.y + vj * PASSO_AGUA))
					uvs.append(Vector2(prof[k], margem[k]))
				ids.append(mapa[k])
			indices.append_array(PackedInt32Array([ids[0], ids[1], ids[2], ids[1], ids[3], ids[2]]))
	var m := MeshInstance3D.new()
	m.name = nome
	if vertices.is_empty():
		pai.add_child(m)
		return m
	var normais := PackedVector3Array()
	normais.resize(vertices.size())
	normais.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normais
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.mesh = malha
	m.position.y = nivel
	m.material_override = _material_agua(rasa, funda, profundidade_funda)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(m)
	return m


## Distância (m, aproximação de chanfro com diagonais) de cada vértice até o vértice seco mais perto (0 nos secos).
static func _distancia_margem(prof: PackedFloat32Array, nx: int, nz: int) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(nx * nz)
	for k: int in prof.size():
		d[k] = 0.0 if prof[k] <= 0.0 else 1.0e9
	var reto := PASSO_AGUA
	var diag := PASSO_AGUA * 1.414
	# Passada de ida (vizinhos acima e à esquerda) e de volta (abaixo e à direita).
	for j: int in nz:
		for i: int in nx:
			var k := j * nx + i
			if i > 0:
				d[k] = minf(d[k], d[k - 1] + reto)
			if j > 0:
				d[k] = minf(d[k], d[k - nx] + reto)
				if i > 0:
					d[k] = minf(d[k], d[k - nx - 1] + diag)
				if i < nx - 1:
					d[k] = minf(d[k], d[k - nx + 1] + diag)
	for j: int in range(nz - 1, -1, -1):
		for i: int in range(nx - 1, -1, -1):
			var k := j * nx + i
			if i < nx - 1:
				d[k] = minf(d[k], d[k + 1] + reto)
			if j < nz - 1:
				d[k] = minf(d[k], d[k + nx] + reto)
				if i < nx - 1:
					d[k] = minf(d[k], d[k + nx + 1] + diag)
				if i > 0:
					d[k] = minf(d[k], d[k + nx - 1] + diag)
	for k: int in d.size():
		d[k] = minf(d[k], 50.0)
	return d


func _material_agua(rasa: Color, funda: Color, profundidade_funda: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_AGUA
	mat.set_shader_parameter(&"cor_rasa", rasa)
	mat.set_shader_parameter(&"cor_funda", funda)
	mat.set_shader_parameter(&"profundidade_funda", profundidade_funda)
	return mat


func _liquido(pai: Node3D, nome: String, tipo: String, pos: Vector3, raio: float) -> Liquido:
	var l := Liquido.new()
	l.name = nome
	l.tipo = tipo
	l.raio_interno = 0.05
	l.raio_externo = raio
	l.position = pos
	pai.add_child(l)
	return l


## Setor de anel plano (raio interno/externo, ângulos em graus de atan2(z, x)).
static func _malha_setor(raio_in: float, raio_out: float, ang0: float, ang1: float, setores: int, aneis: int,
		uv_x := 0.0, uv_y := 1.0) -> ArrayMesh:
	var c := ConstrutorMalha.new()
	for k: int in aneis + 1:
		var raio := lerpf(raio_in, raio_out, pow(float(k) / aneis, 2.0))
		for i: int in setores + 1:
			var a := deg_to_rad(lerpf(ang0, ang1, float(i) / setores))
			c.vertice(Vector3(cos(a) * raio, 0.0, sin(a) * raio), Vector3.UP, Color.WHITE, uv_x, uv_y)
	for k: int in aneis:
		for i: int in setores:
			var l := setores + 1
			c.quad(k * l + i, k * l + i + 1, (k + 1) * l + i + 1, (k + 1) * l + i, Vector3.UP)
	return c.malha()


func _menor_altura_em_volta(x: float, z: float, raio: float) -> float:
	var menor := INF
	for i: int in 16:
		var a := TAU * i / 16.0
		menor = minf(menor, altura(x + cos(a) * raio, z + sin(a) * raio))
	return menor


# --- Camadas de enfeites -----------------------------------------------------------------------------------------

func _montar_camada(c: Dictionary) -> void:
	var regiao: StringName = c["regiao"]
	var ir := MapaTeralume.indice(regiao)
	var canion: StringName = c.get("canion", &"")
	# Camada de outra região, ou presa ao cânion da Colmeia, numa cena que não é Teralume: nada a montar.
	if not _e_teralume() and (canion != &"" or _geo.pesos(0.0, 0.0)[ir] <= 0.0):
		return
	var g := RandomNumberGenerator.new()
	g.seed = int(c.get("semente", 1)) * 7919 + 13
	var n: int = int(round(int(c["n"]) * _geo.densidade()))
	var faixa_r: Array = c.get("r", [0.0, 170.0])
	var esc: Array = c.get("escala", [1.0, 1.0])
	var alto: Array = c.get("alto", [1.0, 1.0])
	var y_extra: Array = c.get("y_extra", [0.0, 0.0])
	var peso_min: float = c.get("peso", 0.7)
	var raio_col: float = c.get("raio_col", 0.0)
	# Colisão só nas instâncias grandes (playtest 2026-12-12: "a pedra no cenário a gente não deveria atravessar").
	# [raio, altura, escala mínima]; não entra na escolha dos lugares, então o mapa continua o mesmo.
	var col_grande: Array = c.get("col_grande", [])
	var incl: float = c.get("inclinacao", 0.0)
	var afundar: float = c.get("afundar", 0.0)
	var tombo: float = deg_to_rad(float(c.get("tombo", 0.0)))
	var por_pedaco: Dictionary = {}
	var postos := 0
	for tentativa: int in n * 14:
		if postos >= n:
			break
		var ang := g.randf() * TAU
		var raio := sqrt(lerpf(faixa_r[0] * faixa_r[0], faixa_r[1] * faixa_r[1], g.randf()))
		var x := cos(ang) * raio
		var z := sin(ang) * raio
		if not _e_teralume():
			# Cena de região: sorteia no quadrado dela; a faixa de raio da camada vale no "raio" do perfil
			# (GeografiaRegiao.r_virtual), para os enfeites caírem no mesmo trecho do perfil de Teralume.
			var meio := _geo.lado() * 0.5
			x = g.randf_range(-meio, meio)
			z = g.randf_range(-meio, meio)
			var rv := _geo.r_virtual(x, z)
			if rv < float(faixa_r[0]) or rv > float(faixa_r[1]):
				continue
			if not _geo.aceita_enfeite(String(c["forma"]), x, z):
				continue
		var escala := g.randf_range(esc[0], esc[1])
		var giro := g.randf() * TAU
		var alt := g.randf_range(alto[0], alto[1])
		var tom := 1.0 - g.randf() * 0.14
		var inclina := Vector2(g.randf_range(-1, 1), g.randf_range(-1, 1)) * tombo
		var subir := g.randf_range(y_extra[0], y_extra[1])
		if _geo.pesos(x, z)[ir] < peso_min:
			continue
		if not _livre(x, z, raio_col * escala, c):
			continue
		if incl > 0.0 and _grade.normal_em(x, z).y < incl:
			continue
		if canion != &"":
			var dentro := MapaTeralume.distancia_canion(x, z) < MapaTeralume.CANION_LARGURA - 0.5
			var perto := MapaTeralume.distancia_canion(x, z) < MapaTeralume.CANION_LARGURA + 5.0
			if (canion == &"dentro" and not dentro) or (canion == &"fora" and perto):
				continue
		var y := altura(x, z) + afundar * escala + subir
		var base := Basis.from_euler(Vector3(inclina.x, giro, inclina.y)) * Basis.from_scale(Vector3(escala, escala * alt, escala))
		var chave := Vector2i(int(floorf(x / PEDACO)), int(floorf(z / PEDACO)))
		if not por_pedaco.has(chave):
			por_pedaco[chave] = []
		(por_pedaco[chave] as Array).append([Transform3D(base, Vector3(x, y, z)), Color(tom, tom, tom)])
		if raio_col > 0.0:
			var alto_col: float = c.get("alto_col", 3.0)
			var corpo := _finos if bool(c.get("fino", false)) else _obstaculos
			_cilindro(corpo, Vector3(x, y - afundar * escala, z), raio_col * escala, alto_col * escala * alt)
			_ocupados.append(Vector3(x, z, raio_col * escala))
		elif not col_grande.is_empty() and escala >= float(col_grande[2]):
			_cilindro(_obstaculos, Vector3(x, y - afundar * escala, z), float(col_grande[0]) * escala,
					float(col_grande[1]) * escala * alt)
		postos += 1
	var cores: Array = c["cores"]
	var malha := FormasCenario.malha(c["forma"], cores[0], cores[1], cores[2], int(c.get("semente_forma", 0)))
	var mat: Material
	if bool(c.get("nevoa", false)):
		mat = FormasCenario.material_nevoa(cores[0], float(c.get("opacidade", 0.3)))
	else:
		mat = FormasCenario.material(bool(c.get("contorno", true)), float(c.get("emissao", 2.0)), _sombra(regiao))
	var grupo := Node3D.new()
	grupo.name = "%s_%s_%d" % [regiao, c["forma"], int(c.get("semente", 0))]
	add_child(grupo)
	for chave: Vector2i in por_pedaco:
		var itens: Array = por_pedaco[chave]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = malha
		mm.instance_count = itens.size()
		for i: int in itens.size():
			mm.set_instance_transform(i, itens[i][0])
			mm.set_instance_color(i, itens[i][1])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Pedaco_%d_%d" % [chave.x, chave.y]
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var alcance: float = c.get("alcance", 0.0)
		if alcance > 0.0:
			mmi.visibility_range_end = alcance + PEDACO * 0.5
		grupo.add_child(mmi)


## O ponto (x, z) aceita um enfeite com colisão de raio `raio`?
func _livre(x: float, z: float, raio: float, c: Dictionary) -> bool:
	if _geo.em_liquido(x, z, 1.0):
		return false
	# Os Nós (portais) da cena: os irmãos em ../Nos.
	var nos := get_node_or_null(^"../Nos")
	if nos != null:
		for no: Node in nos.get_children():
			var p := (no as Node3D).position
			if Vector2(x, z).distance_to(Vector2(p.x, p.z)) < FOLGA_NO + raio:
				return false
	var teralume := _e_teralume()
	if teralume and bool(c.get("trilha", false)) and _na_trilha(x, z, raio + 1.0):
		return false
	# Áreas reservadas da geografia (Grota Velha e segredos em Teralume; fenda, Portal e passagem nas Cinzas).
	if _geo.ocupado(x, z, raio):
		return false
	if teralume and bool(c.get("vista", false)) and na_vista(x, z):
		return false
	if raio > 0.0:
		for o: Vector3 in _ocupados:
			if Vector2(x, z).distance_to(Vector2(o.x, o.y)) < raio + o.z + 1.8:
				return false
	return true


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
static func _na_trilha(x: float, z: float, folga: float) -> bool:
	return distancia_trilha(x, z) < LARGURA_TRILHA + folga


## Distância (m) do ponto à trilha mais perto (segmentos da origem até cada Nó das facções).
static func distancia_trilha(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var menor := INF
	var alvos: Array[Vector2] = [MapaTeralume.PASSAGEM_CINZAS, MapaTeralume.PASSAGEM_DUNAS]
	for id: StringName in MapaTeralume.NOS:
		if id == &"central":
			continue
		var no: Vector3 = MapaTeralume.NOS[id]
		alvos.append(Vector2(no.x, no.z))
	for b: Vector2 in alvos:
		var t := clampf(p.dot(b) / b.length_squared(), 0.0, 1.0)
		menor = minf(menor, p.distance_to(b * t))
	return menor


# --- Paisagem, capim e limite -------------------------------------------------------------------------------------

func _montar_paisagem(p: Dictionary) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = int(p["semente"]) * 104729
	var angs: Array = p["angulos"]
	var faixa_r: Array = p["r"]
	var esc: Array = p["escala"]
	var alto: Array = p["alto"]
	var cores: Array = p["cores"]
	var n: int = p["n"]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = FormasCenario.malha(p["forma"], cores[0], cores[1], cores[2])
	mm.instance_count = n
	for i: int in n:
		var ang := deg_to_rad(lerpf(angs[0], angs[1], (i + 0.5 + g.randf_range(-0.3, 0.3)) / n))
		var raio := g.randf_range(faixa_r[0], faixa_r[1])
		var x := cos(ang) * raio
		var z := sin(ang) * raio
		var e := g.randf_range(esc[0], esc[1])
		var a := g.randf_range(alto[0], alto[1])
		var y: float = p.get("y", -4.0)
		if bool(p.get("y_relevo", false)):
			y = altura(x, z) - 1.0
		var base := Basis(Vector3.UP, g.randf() * TAU) * Basis.from_scale(Vector3(e, a if p["forma"] == "montanha" else e * a, e))
		mm.set_instance_transform(i, Transform3D(base, Vector3(x, y, z)))
		var tom := 1.0 - g.randf() * 0.12
		mm.set_instance_color(i, Color(tom, tom, tom))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Paisagem_%s_%d" % [p["forma"], int(p["semente"])]
	mmi.multimesh = mm
	var sombra := _sombra_em(cos(deg_to_rad(angs[0])) * 200.0, sin(deg_to_rad(angs[0])) * 200.0)
	mmi.material_override = FormasCenario.material(bool(p.get("contorno", false)), 2.0, sombra)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _montar_moitas() -> void:
	var grupo := Node3D.new()
	grupo.name = "Capim"
	add_child(grupo)
	for i: int in MOITAS.size():
		var m: Vector3 = MOITAS[i]
		var moita := MoitaCapim.new()
		moita.name = "Capim%d" % (i + 1)
		moita.raio = m.z
		moita.quantidade = int(70.0 * m.z * m.z / 6.8)
		moita.altura = 1.35
		moita.cor = Color(0.3, 0.5, 0.24)
		moita.position = Vector3(m.x, altura(m.x, m.y) - 0.05, m.y)
		moita.visibility_range_end = 90.0
		grupo.add_child(moita)


## Anel de colisão atrás da borda do mundo (o paredão, o recife e a duna alta já seguram a vista; isto segura o
## corpo). Fica em RAIO_LIMITE, onde a borda já é íngreme ou é o platô do recife.
func _montar_limite() -> void:
	var limite := StaticBody3D.new()
	limite.name = "Limite"
	add_child(limite)
	var lados := 72
	var r := MapaTeralume.RAIO_LIMITE
	var largura := TAU * r / lados * 1.15
	for i: int in lados:
		var ang := TAU * i / lados
		var centro := Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		centro.y = altura(centro.x, centro.z) + 10.0
		_caixa_col(limite, centro, Vector3(largura, 60.0, 2.0), -ang + PI * 0.5)


func _cilindro(corpo: StaticBody3D, base: Vector3, raio: float, alto: float) -> void:
	var forma := CylinderShape3D.new()
	forma.radius = raio
	forma.height = alto
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position = base + Vector3(0, alto * 0.5, 0)
	corpo.add_child(cs)


## Caixa de colisão centrada em `centro`, girada `giro` em Y (o lado X da caixa fica na direção do giro).
func _caixa_col(corpo: StaticBody3D, centro: Vector3, tamanho: Vector3, giro: float) -> void:
	var forma := BoxShape3D.new()
	forma.size = tamanho
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.transform = Transform3D(Basis(Vector3.UP, giro), centro)
	corpo.add_child(cs)


func _sombra(regiao: StringName) -> Color:
	var b := Dados.regiao(regiao)
	return b.cor_sombra if b != null else FormasCenario.SOMBRA_PADRAO


func _sombra_em(x: float, z: float) -> Color:
	return _sombra(MapaTeralume.regiao_em(x, z)["id"])


## Marcos de uma cena de região: o vulcão das Encostas atrás da serra do Norte (Cinzas); o farol numa ilha além do
## recife (Marés); o arco de ossada gigante atrás das dunas altas do Leste (Dunas).
func _montar_marcos_regiao() -> void:
	var marcos := Node3D.new()
	marcos.name = "Marcos"
	add_child(marcos)
	if _geo.id() == &"dunas":
		var arco := _prop(marcos, "ArcoOssada", "ossada", Color(0.92, 0.88, 0.76), Color(0, 0, 0), Color(0, 0, 0),
				Vector3(205, 0, -12), 9.5, 0.35, 2.0, false, 0.4, true)
		arco.position.y = _geo.altura(205.0, -12.0) - 3.5
		return
	if _geo.id() == &"mares":
		var ilha := _prop(marcos, "IlhaFarol", "ilha", Color(0.62, 0.6, 0.55), Color(0.42, 0.6, 0.38), Color(0.3, 0.52, 0.3),
				Vector3(18, MapaTeralume.MAR_NIVEL - 2.2, 190), 0.75, 0.0, 2.0, false, 0.4, true)
		ilha.scale = Vector3(0.75, 0.6, 0.75)
		_prop(marcos, "Farol", "farol", Color(0.95, 0.95, 0.92), Color(0.85, 0.25, 0.22), Color(0.45, 0.45, 0.48),
				Vector3(18, MapaTeralume.MAR_NIVEL + 0.4, 190), 1.3, 0.4, 3.0, false, 0.4, true)
		return
	if _geo.id() != &"cinzas":
		return
	var vulcao := _prop(marcos, "Vulcao", "vulcao", Color(0.15, 0.09, 0.1), Color(0.27, 0.15, 0.13), Color(1, 0.42, 0.1),
			Vector3(18, -8, -235), 1.9, 0.4, 1.4, false, 0.4, true)
	vulcao.scale = Vector3(1.9, 2.3, 1.9)
	var fumaca := _prop(marcos, "FumacaVulcao", "nuvem", Color(0.3, 0.2, 0.2), Color(0.55, 0.3, 0.22), Color(0, 0, 0),
			Vector3(22, 112, -235), 4.0, 0.2, 0.0, true, 0.45)
	fumaca.scale = Vector3(4.0, 2.6, 4.0)


## Limite quadrado de uma cena de região: paredes de colisão logo atrás da área jogável (a serra segura a vista).
func _montar_limite_quadrado(meio: float) -> void:
	if meio <= 0.0:
		return
	var limite := StaticBody3D.new()
	limite.name = "Limite"
	add_child(limite)
	var d := meio + 8.0
	for k: int in 4:
		var giro := PI * 0.5 * k
		var centro := Vector3(sin(giro) * d, 20.0, cos(giro) * d)
		_caixa_col(limite, centro, Vector3(2.0 * d + 4.0, 80.0, 2.0), giro)
