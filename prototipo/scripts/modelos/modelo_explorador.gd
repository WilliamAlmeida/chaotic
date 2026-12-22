class_name ModeloExplorador
extends Node3D
## Boneco do Explorador (primitivas com cel shading; nó `Malha` de explorador.tscn) e sua animação procedural:
## passada com joelho e cotovelo, quique e inclinação ao correr, braço do scanner erguido ao mirar, pernas
## recolhidas no ar e a pose agachada. Lê a velocidade do pai (CharacterBody3D) a cada quadro de física;
## sem um pai desse tipo fica parado (capturas e retratos chamam animar() à mão).

@export_group("Passada")
## Fase da passada (rad) por metro andado; TAU = um ciclo de dois passos.
@export var fase_por_metro: float = 2.7
## Abertura das pernas (rad) andando e correndo.
@export var abertura_andar: float = 0.5
@export var abertura_correr: float = 0.9
## Velocidade (m/s) a partir da qual o boneco começa a correr e em que a corrida está inteira.
@export var velocidade_andar: float = 3.6
@export var velocidade_correr: float = 6.0
## Quanto o quadril desce no meio de cada passo (m).
@export var quique: float = 0.045
## Inclinação do tronco para a frente (rad) andando e correndo.
@export var inclinacao_andar: float = 0.05
@export var inclinacao_correr: float = 0.28

@export_group("Poses")
## Quanto o quadril desce agachado (m).
@export var descida_agachado: float = 0.3
## Rapidez (1/s) com que o boneco passa de uma pose para outra.
@export var rapidez: float = 12.0
## Sentado no banco: quanto o quadril desce (m, no espaço do boneco), o ângulo da coxa à frente e o do joelho (rad).
@export var descida_sentado: float = 0.236
@export var coxa_sentado: float = 1.3
@export var joelho_sentado: float = 1.3

## Agachado: pose pronta para o Marco B (o movimento ainda não agacha). Também lê `agachado` do pai, se existir.
var agachado: bool = false
## Sentado: pose do banco. Também lê `sentado` do pai, se existir.
var sentado: bool = false

var _corpo: CharacterBody3D
var _altura_quadril: float = 0.0
var _fase: float = 0.0
var _t: float = 0.0
var _andar: float = 0.0
var _correr: float = 0.0
var _ar: float = 0.0
var _mira: float = 0.0
var _agachar: float = 0.0
var _sentar: float = 0.0
var _lado: float = 0.0
## Gesto de disparo do eco (1 = começo; cai a 0 em ~0,45 s): o braço do scanner sobe e dá um tranco.
var _disparo: float = 0.0

@onready var _quadril: Node3D = $Quadril
@onready var _tronco: Node3D = $Quadril/Tronco
@onready var _cabeca: Node3D = $Quadril/Tronco/Cabeca
@onready var _braco_esq: Node3D = $Quadril/Tronco/BracoEsq
@onready var _antebraco_esq: Node3D = $Quadril/Tronco/BracoEsq/Antebraco
@onready var _braco_dir: Node3D = $Quadril/Tronco/BracoDir
@onready var _antebraco_dir: Node3D = $Quadril/Tronco/BracoDir/Antebraco
@onready var _perna_esq: Node3D = $Quadril/PernaEsq
@onready var _canela_esq: Node3D = $Quadril/PernaEsq/Canela
@onready var _perna_dir: Node3D = $Quadril/PernaDir
@onready var _canela_dir: Node3D = $Quadril/PernaDir/Canela
@onready var _antena: Node3D = $Quadril/Tronco/Mochila/Antena
@onready var _cachecol: Node3D = $Quadril/Tronco/Cachecol


func _ready() -> void:
	_corpo = get_parent() as CharacterBody3D
	_altura_quadril = _quadril.position.y
	set_physics_process(_corpo != null)


func _physics_process(delta: float) -> void:
	var local: Vector3 = _corpo.global_basis.inverse() * _corpo.velocity
	var mirando: bool = bool(_corpo.get(&"mirando")) if &"mirando" in _corpo else false
	var abaixado: bool = agachado or (bool(_corpo.get(&"agachado")) if &"agachado" in _corpo else false)
	var no_banco: bool = sentado or (bool(_corpo.get(&"sentado")) if &"sentado" in _corpo else false)
	animar(delta, local, _corpo.is_on_floor() or no_banco, mirando, abaixado, no_banco)


## Pose de campeão (tela Final), no lugar de `animar`: parado, com o braço direito ao alto e o punho batendo no ar, a
## outra mão na cintura e um quique leve.
func festejar(delta: float) -> void:
	animar(delta, Vector3.ZERO)
	var soco := absf(sin(_t * 2.6))
	_quadril.position.y += 0.03 * soco
	_braco_dir.rotation = Vector3(2.75 + 0.2 * soco, 0.0, 0.18)
	_antebraco_dir.rotation.x = 0.5 - 0.4 * soco
	_braco_esq.rotation = Vector3(-0.25, 0.0, -0.75)
	_antebraco_esq.rotation = Vector3(0.5, 0.0, 1.35)
	_cabeca.rotation.x = 0.1


## Dispara o gesto do eco (Explorador.gesto_disparo).
func gesto_disparo() -> void:
	_disparo = 1.0


## Avança a animação um quadro. `velocidade` no espaço do boneco (-Z é a frente), em m/s.
func animar(delta: float, velocidade: Vector3, no_chao: bool = true, mirando: bool = false,
		abaixado: bool = false, no_banco: bool = false) -> void:
	_t += delta
	var plana: float = Vector2(velocidade.x, velocidade.z).length()
	# Andando de costas (mirando e recuando) a passada roda ao contrário.
	var sentido: float = -1.0 if velocidade.z > 0.5 else 1.0
	_fase = fposmod(_fase + delta * plana * fase_por_metro * sentido, TAU)

	var k: float = 1.0 - exp(-rapidez * delta)
	_andar = lerpf(_andar, clampf(plana / 1.2, 0.0, 1.0) if no_chao else 0.0, k)
	_correr = lerpf(_correr, clampf((plana - velocidade_andar) / maxf(velocidade_correr - velocidade_andar, 0.1),
			0.0, 1.0), k)
	_ar = lerpf(_ar, 0.0 if no_chao else 1.0, k)
	_mira = lerpf(_mira, 1.0 if mirando else 0.0, k)
	_agachar = lerpf(_agachar, 1.0 if abaixado else 0.0, k)
	_sentar = lerpf(_sentar, 1.0 if no_banco else 0.0, k)
	_lado = lerpf(_lado, clampf(velocidade.x / velocidade_correr, -1.0, 1.0), k)
	_disparo = maxf(0.0, _disparo - delta * 2.2)

	var s: float = sin(_fase)
	var c: float = cos(_fase)
	var abertura: float = lerpf(abertura_andar, abertura_correr, _correr) * _andar * (1.0 - 0.5 * _agachar)
	var respiro: float = sin(_t * 2.1)

	# Quadril: quique da passada e descida do agachar.
	_quadril.position.y = _altura_quadril - quique * absf(s) * _andar * (1.0 + _correr) \
			- descida_agachado * _agachar + 0.05 * _ar
	_quadril.rotation.y = s * 0.1 * _andar
	_quadril.rotation.z = -_lado * 0.12

	# Pernas: a esquerda vai à frente com s > 0; o joelho dobra enquanto a perna avança.
	var coxa_fixa: float = 1.0 * _agachar + 0.35 * _ar
	var joelho_fixo: float = 0.06 + 1.7 * _agachar + 0.7 * _ar
	var dobra: float = (0.85 + 0.6 * _correr) * _andar
	_perna_esq.rotation.x = s * abertura + coxa_fixa + 0.25 * _ar
	_perna_dir.rotation.x = -s * abertura + coxa_fixa - 0.3 * _ar
	_canela_esq.rotation.x = -(joelho_fixo + maxf(c, 0.0) * dobra)
	_canela_dir.rotation.x = -(joelho_fixo + maxf(-c, 0.0) * dobra)

	# Tronco: inclina para a frente com a velocidade, torce contra as pernas e respira parado.
	var inclinacao: float = lerpf(inclinacao_andar, inclinacao_correr, _correr) * _andar + 0.38 * _agachar
	_tronco.rotation.x = -inclinacao + respiro * 0.012 * (1.0 - _andar)
	_tronco.rotation.y = -s * 0.16 * _andar
	_tronco.position.y = respiro * 0.006 * (1.0 - _andar)
	_cabeca.rotation.x = inclinacao * 0.7 - 0.12 * _mira
	_cabeca.rotation.y = s * 0.1 * _andar + sin(_t * 0.6) * 0.14 * (1.0 - _andar) * (1.0 - _mira)

	# Braços: contrários às pernas; cotovelo mais dobrado na corrida; abertos no ar.
	var balanco: float = abertura * 0.85
	var cotovelo: float = 0.22 + 1.05 * _correr * _andar + 0.5 * _agachar
	var esq_x: float = -s * balanco - 0.25 * _ar
	var esq_cotovelo: float = cotovelo + maxf(-s, 0.0) * 0.35 * _andar
	# Mirando, o braço do scanner (esquerdo) sobe à frente do rosto; no disparo do eco, sobe também e dá um tranco
	# para cima (recuo).
	var ergue: float = maxf(_mira, minf(1.0, _disparo * 2.5))
	var tranco: float = 0.35 * sin(PI * clampf(1.0 - _disparo, 0.0, 1.0)) if _disparo > 0.0 else 0.0
	_braco_esq.rotation.x = lerpf(esq_x, 1.3 + inclinacao, ergue) + tranco
	_braco_esq.rotation.z = lerpf(-0.1 - 0.75 * _ar, 0.3, ergue)
	_antebraco_esq.rotation.x = lerpf(esq_cotovelo, 0.55, ergue) - tranco * 0.6
	_braco_dir.rotation.x = s * balanco - 0.25 * _ar
	_braco_dir.rotation.z = 0.1 + 0.75 * _ar
	_antebraco_dir.rotation.x = cotovelo + maxf(s, 0.0) * 0.35 * _andar

	# Antena e cachecol: ficam para trás com a velocidade e tremem na passada.
	_antena.rotation.x = lerpf(_antena.rotation.x, plana * 0.05 + sin(_fase * 2.0) * 0.07 * _andar
			+ respiro * 0.02, k)
	_antena.rotation.z = lerpf(_antena.rotation.z, _lado * 0.25, k)
	_cachecol.rotation.x = lerpf(_cachecol.rotation.x, -(0.12 + plana * 0.15) + sin(_t * 8.0) * 0.07 * _andar
			+ respiro * 0.03, k)
	_cachecol.rotation.z = lerpf(_cachecol.rotation.z, _lado * 0.4 + s * 0.1 * _andar, k)

	# Joelhos um pouco abertos sentado (fora do banco as pernas não giram em Z).
	_perna_esq.rotation.z = 0.06 * _sentar
	_perna_dir.rotation.z = -0.06 * _sentar
	# Sentado no banco: quadril no assento, coxas à frente, canelas para baixo e mãos nos joelhos.
	if _sentar > 0.001:
		var w: float = _sentar
		_quadril.position.y = lerpf(_quadril.position.y, _altura_quadril - descida_sentado, w)
		_quadril.rotation.z = lerpf(_quadril.rotation.z, 0.0, w)
		for perna: Node3D in [_perna_esq, _perna_dir]:
			perna.rotation.x = lerpf(perna.rotation.x, coxa_sentado, w)
		for canela: Node3D in [_canela_esq, _canela_dir]:
			canela.rotation.x = lerpf(canela.rotation.x, -joelho_sentado, w)
		_tronco.rotation.x = lerpf(_tronco.rotation.x, 0.04 + respiro * 0.01, w)
		for braco: Node3D in [_braco_esq, _braco_dir]:
			braco.rotation.x = lerpf(braco.rotation.x, 0.55, w)
		_braco_esq.rotation.z = lerpf(_braco_esq.rotation.z, -0.12, w)
		_braco_dir.rotation.z = lerpf(_braco_dir.rotation.z, 0.12, w)
		for antebraco: Node3D in [_antebraco_esq, _antebraco_dir]:
			antebraco.rotation.x = lerpf(antebraco.rotation.x, 0.7, w)
