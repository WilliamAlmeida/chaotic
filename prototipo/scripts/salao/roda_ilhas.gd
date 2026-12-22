class_name RodaIlhas
extends Node3D
## O mundo 3D da tela "Para onde?" (cena roda_ilhas.tscn): o portal no meio e uma ilha flutuante por região em volta,
## ligada a ele por um fio de luz. A escolhida sobe, cresce e ganha o anel ciano; a travada fica na sombra. Até
## MAXIMO_PARADA ilhas a roda fica parada (cada uma no seu lugar, a primeira no fundo); com mais, ela gira e traz a
## escolhida para a frente. Só desenha e responde onde as ilhas estão na tela; quem decide é o MapaDestinos.

const MAXIMO_PARADA := 7
const SHADER_FIO: Shader = preload("res://shaders/salao_linha.gdshader")
const COR_TRAVADA := Color(0.3, 0.32, 0.45)
const VEU_TRAVADA := Color(0.1, 0.1, 0.24, 0.74)

@export_group("Roda")
## Raios da roda (m, x e z) com poucas ilhas e com a roda cheia (N_CHEIA ilhas).
@export var raio_poucas := Vector2(4.1, 3.7)
@export var raio_cheia := Vector2(4.6, 4.1)
## Tamanho das ilhas com a roda cheia.
@export var escala_cheia := 0.72
## Quanto a escolhida cresce e sobe (m).
@export var escala_escolhida := 1.28
@export var subida_escolhida := 0.55
@export_group("Câmera")
@export var posicao_camera := Vector3(0, 8.6, 12.4)
@export var alvo_camera := Vector3(0, 0.05, 0)
## Desvio lateral (m): o painel ocupa a direita da tela.
@export var desvio_camera := 2.35
## A tela abre com a câmera debruçada no portal e recua neste tempo (s).
@export var tempo_abertura := 0.7

const N_POUCAS := 5
const N_CHEIA := 10
## Raio (m) de uma ilha, igual ao das cenas geradas, e o do portal já na escala da roda.
const RAIO_ILHA := 1.0
const RAIO_PORTAL := 1.3

var _ilhas: Array[Node3D] = []
var _fios: Array[MeshInstance3D] = []
var _escolhida := 0
var _giro := 0.0
var _tempo := 0.0
## A próxima atualização põe tudo no lugar sem transição.
var _saltar := true

@onready var _camera: Camera3D = $Camera
@onready var _anel: Node3D = $Anel
@onready var _raiz: Node3D = $Ilhas


func _ready() -> void:
	_camera.h_offset = desvio_camera
	_posicionar_camera()


## Monta a roda: uma cena de ilha por região, a cor do fio e se ela está liberada, na mesma ordem.
func montar(cenas: Array[PackedScene], cores: Array[Color], livres: Array[bool]) -> void:
	for no in _raiz.get_children():
		_raiz.remove_child(no)
		no.queue_free()
	_ilhas.clear()
	_fios.clear()
	for i in cenas.size():
		var ilha := cenas[i].instantiate() as Node3D
		_raiz.add_child(ilha)
		if not livres[i]:
			_sombrear(ilha)
		_ilhas.append(ilha)
		_fios.append(_criar_fio(cores[i] if livres[i] else COR_TRAVADA, 0.34 if livres[i] else 0.2))
	_escolhida = clampi(_escolhida, 0, maxi(0, _ilhas.size() - 1))
	_saltar = true
	_atualizar(0.0)


## Troca a ilha escolhida (a roda e as ilhas vão até lá suavemente).
func escolher(i: int) -> void:
	_escolhida = clampi(i, 0, maxi(0, _ilhas.size() - 1))


func quantas() -> int:
	return _ilhas.size()


## A roda gira (muitas ilhas)?
func girando() -> bool:
	return _ilhas.size() > MAXIMO_PARADA


## Vizinha da ilha `de` na direção `dir` da tela (-1 se não há). Roda girando: só esquerda e direita.
func vizinha(de: int, dir: Vector2) -> int:
	var n := _ilhas.size()
	if girando():
		return posmod(de - int(signf(dir.x)), n) if dir.x != 0.0 else -1
	var daqui := _projetar(_lugar(de))
	var melhor := -1
	var menor := INF
	for k in n:
		var v := _projetar(_lugar(k)) - daqui
		var frente := v.dot(dir)
		if k == de or frente < 20.0:
			continue
		var custo := frente + absf(v.dot(dir.orthogonal())) * 1.6
		if custo < menor:
			menor = custo
			melhor = k
	return melhor


## Onde a placa da ilha `i` fica na tela (o meio do alto dela): na beira da frente da ilha.
func ponto_placa(i: int) -> Vector2:
	var no := _ilhas[i]
	return _projetar(no.position - _camera.basis.y * 0.12 * no.scale.x + Vector3(0, 0, RAIO_ILHA) * no.scale.x)


## Ilha debaixo do ponto `p` da tela (-1 se nenhuma); se duas se cobrem, a mais perto da câmera.
func ilha_em(p: Vector2) -> int:
	var melhor := -1
	var perto := INF
	for i in _ilhas.size():
		var no := _ilhas[i]
		# O meio um pouco acima do chão pega também o que fica em cima da ilha (o vulcão, as árvores).
		var centro := no.position + Vector3.UP * 0.2 * no.scale.x
		var c := _projetar(centro)
		var raio := _projetar(centro + _camera.basis.x * RAIO_ILHA * no.scale.x).distance_to(c)
		var d := _camera.position.distance_to(no.position)
		if p.distance_to(c) <= raio and d < perto:
			perto = d
			melhor = i
	return melhor


func _process(delta: float) -> void:
	_tempo += delta
	if _tempo <= tempo_abertura + 0.1:
		_posicionar_camera()
	_atualizar(delta)


func _posicionar_camera() -> void:
	var t := ease(clampf(_tempo / maxf(tempo_abertura, 0.01), 0.0, 1.0), 0.25)
	_camera.look_at_from_position(alvo_camera.lerp(posicao_camera, lerpf(0.55, 1.0, t)), alvo_camera, Vector3.UP)


## 0 = poucas ilhas, 1 = roda cheia.
func _lotacao() -> float:
	return clampf(float(_ilhas.size() - N_POUCAS) / float(N_CHEIA - N_POUCAS), 0.0, 1.0)


func _giro_alvo() -> float:
	return PI - TAU * float(_escolhida) / float(_ilhas.size()) if girando() else 0.0


## Lugar da ilha `i` na roda (a primeira no fundo, no sentido horário).
func _lugar(i: int) -> Vector3:
	var a := TAU * float(i) / float(_ilhas.size()) + _giro
	var r := raio_poucas.lerp(raio_cheia, _lotacao())
	return Vector3(sin(a) * r.x, 0.0, -cos(a) * r.y)


func _atualizar(delta: float) -> void:
	if _ilhas.is_empty():
		return
	_giro = _giro_alvo() if _saltar else lerp_angle(_giro, _giro_alvo(), 1.0 - exp(-6.0 * delta))
	var peso := 1.0 if _saltar else 1.0 - exp(-9.0 * delta)
	_saltar = false
	var base := lerpf(1.0, escala_cheia, _lotacao())
	for i in _ilhas.size():
		var dela := i == _escolhida
		var alvo := _lugar(i) + Vector3.UP * ((subida_escolhida if dela else 0.0) + 0.06 * sin(_tempo * 1.1 + i * 1.7))
		_ilhas[i].position = _ilhas[i].position.lerp(alvo, peso)
		_ilhas[i].scale = _ilhas[i].scale.lerp(Vector3.ONE * base * (escala_escolhida if dela else 1.0), peso)
		_esticar_fio(_fios[i], _ilhas[i])
	_anel.position = _ilhas[_escolhida].position + Vector3.DOWN * 0.05
	_anel.scale = _ilhas[_escolhida].scale


func _projetar(p: Vector3) -> Vector2:
	return _camera.unproject_position(p)


## Região travada: véu escuro por cima dos materiais da ilha (a silhueta continua visível).
func _sombrear(ilha: Node3D) -> void:
	var veu := StandardMaterial3D.new()
	veu.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	veu.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	veu.albedo_color = VEU_TRAVADA
	for no in ilha.find_children("*", "GeometryInstance3D", true, false):
		(no as GeometryInstance3D).material_overlay = veu


func _criar_fio(cor: Color, largura: float) -> MeshInstance3D:
	var fio := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(largura, 1.0)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_FIO
	mat.set_shader_parameter(&"cor", cor)
	mat.set_shader_parameter(&"pulsos", 1.5)
	plano.material = mat
	fio.mesh = plano
	_raiz.add_child(fio)
	return fio


## Estica o fio da borda do portal até a beira da ilha.
func _esticar_fio(fio: MeshInstance3D, ilha: Node3D) -> void:
	var rumo := Vector3(ilha.position.x, 0.0, ilha.position.z).normalized()
	var de := rumo * RAIO_PORTAL + Vector3.UP * 0.12
	var ate := ilha.position - rumo * 0.95 * ilha.scale.x + Vector3.DOWN * 0.04
	var comp := de.distance_to(ate)
	fio.visible = comp > 0.05
	if fio.visible:
		fio.look_at_from_position((de + ate) * 0.5, ate, Vector3.UP)
		fio.scale = Vector3(1, 1, comp)
