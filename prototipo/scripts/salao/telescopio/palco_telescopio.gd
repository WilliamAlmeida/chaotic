class_name PalcoTelescopio
extends Node3D
## O que se vê pela luneta (cena palco_telescopio.tscn, de ferramentas/gerar_telescopio.py): um céu fundo com as ilhas
## esquecidas (IlhaTelescopio) em volta da câmera, que só gira. Sem comando, a luneta escorrega até centralizar a ilha que está quase no
## meio, e fecha um pouco a lente nela. Só gira e responde onde as ilhas estão; quem lê a entrada é a TelaTelescopio.

@export_group("Movimento")
## Até onde a luneta vira para cada lado, para baixo e para cima (graus).
@export var limite_lado := 74.0
@export var limite_baixo := -13.0
@export var limite_cima := 15.0
## Velocidade com o direcional todo empurrado (graus por segundo) e rapidez (1/s) com que ela chega lá e para.
@export var velocidade := 27.0
@export var rapidez := 5.0
@export_group("Lente")
## Abertura vertical da câmera (graus) procurando e com uma ilha no centro.
@export var campo_livre := 23.0
@export var campo_perto := 18.0
## Uma ilha a menos disto (graus) do meio está centralizada.
@export var raio_centro := 3.2
## Sem comando, a luneta puxa para a ilha a menos disto (graus) do meio, com esta rapidez (1/s).
@export var raio_ima := 5.5
@export var rapidez_ima := 2.2

## Meio de uma ilha acima do chão dela (m, na escala 1): o que há em cima conta mais que a rocha embaixo.
const MEIO := 0.27

## Lembrança que acorda cada ilha, da esquerda para a direita (a partida só acende no final).
const LEMBRANCAS: Array[StringName] = [&"cinzas", &"mares", &"rocha", &"dunas"]

## Para onde a luneta olha (graus): x para a direita, y para cima. Começa quase numa ilha: o ímã leva até ela.
var mira := Vector2(-1.0, 3.5)

var _vel := Vector2.ZERO
var _fios: FiosDeLuz

@onready var _camera: Camera3D = $Camera
@onready var _ilhas: Node3D = $Ilhas


func _ready() -> void:
	_camera.fov = campo_livre
	_fios = FiosDeLuz.new()
	add_child(_fios)
	var meios := PackedVector3Array()
	for i in quantas():
		meios.append(_meio(i))
	_fios.montar(meios)
	for i in LEMBRANCAS.size():
		ilha(i).definir_acesa(Lembranca.vista(LEMBRANCAS[i]))
	_aplicar()


## Passa `delta` s com o direcional em `comando` (cada eixo de -1 a 1; y para cima).
func mover(comando: Vector2, delta: float) -> void:
	_vel = _vel.lerp(comando.limit_length(1.0) * velocidade, 1.0 - exp(-rapidez * delta))
	if comando.is_zero_approx():
		var i := _mais_perto(raio_ima)
		if i >= 0:
			_vel = _vel.lerp(Vector2.ZERO, 1.0 - exp(-rapidez * delta))
			mira += desvio(i) * (1.0 - exp(-rapidez_ima * delta))
	var perto := centralizada() >= 0
	_camera.fov = lerpf(_camera.fov, campo_perto if perto else campo_livre, 1.0 - exp(-3.0 * delta))
	girar(_vel * delta)


## Vira a luneta `graus` (x para a direita, y para cima), dentro dos limites.
func girar(graus: Vector2) -> void:
	mira = (mira + graus).clamp(Vector2(-limite_lado, limite_baixo), Vector2(limite_lado, limite_cima))
	_aplicar()


func quantas() -> int:
	return _ilhas.get_child_count()


## Fios de luz que chegam às ilhas (escondidos até a virada do Vigia).
func fios() -> FiosDeLuz:
	return _fios


## A ilha `i` (da esquerda para a direita).
func ilha(i: int) -> IlhaTelescopio:
	return _ilhas.get_child(i) as IlhaTelescopio


## Quanto falta (graus) para a ilha `i` ficar no meio da lente.
func desvio(i: int) -> Vector2:
	return direcao(i) - mira


## Direção da ilha `i` vista da luneta (graus).
func direcao(i: int) -> Vector2:
	var p := _meio(i)
	return Vector2(rad_to_deg(atan2(p.x, -p.z)), rad_to_deg(asin(p.y / p.length())))


## Ilha no meio da lente (-1 se nenhuma).
func centralizada() -> int:
	return _mais_perto(raio_centro)


## Ponto da tela logo acima da ilha `i`; só vale se ela está na frente da câmera.
func ponto_acima(i: int) -> Vector2:
	var no := _ilhas.get_child(i) as Node3D
	return _camera.unproject_position(no.position + Vector3.UP * 1.75 * no.scale.y)


## Ponto da tela no meio da ilha `i`; só vale se ela está na frente da câmera.
func ponto(i: int) -> Vector2:
	return _camera.unproject_position(_meio(i))


## A ilha `i` está na frente da câmera?
func na_frente(i: int) -> bool:
	return not _camera.is_position_behind((_ilhas.get_child(i) as Node3D).position)


func _meio(i: int) -> Vector3:
	var no := _ilhas.get_child(i) as Node3D
	return no.position + Vector3.UP * MEIO * no.scale.y


func _mais_perto(raio: float) -> int:
	var melhor := -1
	var menor := raio
	for i in quantas():
		var d := desvio(i).length()
		if d <= menor:
			menor = d
			melhor = i
	return melhor


func _aplicar() -> void:
	_camera.rotation = Vector3(deg_to_rad(mira.y), -deg_to_rad(mira.x), 0.0)
