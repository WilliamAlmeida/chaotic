class_name Criatura
extends CharacterBody3D
## Criatura selvagem (ADR-0010 §1, §6, §8; ia-de-criatura.md; story exploracao-e-scan/002).
## Composição: Modelo (cena da espécie) + CerebroCriatura + NavigationAgent3D + ExecutorPoder (perfil CRIATURA) +
## Aviso (telégrafo legível do anúncio). Não decide nada no próprio _process: o CerebroCriatura decide no tick do
## AgendadorIA e a criatura só segue o caminho no _physics_process. Comportamento por dados (MonstroDados), sem
## script por espécie. Marco A: estado normal fixo, sem Percepção e sem ataque ao Explorador.

## Emitido no início do anúncio de um poder (o Scan conta a partir daqui, A3).
signal poder_anunciado(poder: PoderDados, criatura: Criatura)
## Um estímulo da Provocação foi avaliado; faixa = RegrasProvocacao.NOTAR/INVESTIGAR/REAGIR/DESCARTADO.
signal estimulo_recebido(criatura: Criatura, tipo: StringName, faixa: StringName)
## A criatura vai usar um poder em `segundos` (a HUD mostra o indicador).
signal preparando_poder(criatura: Criatura, segundos: float)
## Marco B (Arisca fora de cena).
signal saiu_de_cena(criatura: Criatura)

const TELEGRAFO := preload("res://cenas/efeitos/telegrafo.tscn")

## Espécie (dado); a Região passa este valor a configurar().
@export var especie: MonstroDados
## Tempo que o clipe do poder fica depois do anúncio (s; só visual).
@export var duracao_clipe_poder := 0.6

var ajustes: AjustesCriatura
## Ponto de origem do renascimento (ponto da Região).
var origem := Vector3.ZERO
var ferida := false

var _parado := true
var _clipe_t := 0.0
var _clipe := ""
var _modelo_especie: Node3D
var _olhar := Vector3.ZERO
var _tem_olhar := false

@onready var cerebro: CerebroCriatura = $CerebroCriatura
@onready var agente: NavigationAgent3D = $NavigationAgent3D
@onready var executor: ExecutorPoder = $ExecutorPoder
@onready var modelo: Node3D = $Modelo
@onready var aviso: Label3D = $Aviso


func _ready() -> void:
	collision_layer = Camadas.CRIATURAS
	collision_mask = Camadas.TERRENO | Camadas.OBSTACULOS | Camadas.ATORES
	agente.avoidance_enabled = false
	aviso.visible = false


## Chamado pela raiz da Região no _ready() dela. relogio (RelogioMundo) e canal (CanalEstimulos) são null no
## Marco A: estado fixo normal e nenhum estímulo (poderes de criatura nunca emitem, A5). rng é o gerador próprio
## da criatura, derivado de semente_mundo e do índice (renascimento semeado, ADR-0005). ajustes_poderes: null usa
## Dados.ajustes(&"poderes").
func configurar(p_especie: MonstroDados, p_origem: Vector3, pontos: PackedVector3Array, _relogio: Object,
		canal: Object, rng: RandomNumberGenerator, p_ajustes: AjustesCriatura, agendador: AgendadorIA,
		ajustes_poderes: AjustesPoderes = null) -> void:
	especie = p_especie
	ajustes = p_ajustes
	origem = p_origem
	ferida = false
	global_position = origem
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	agente.navigation_layers = ajustes.camada_nav_voo if especie.voa else ajustes.camada_nav_chao
	_montar_modelo()
	var ap: AjustesPoderes = ajustes_poderes if ajustes_poderes else Dados.ajustes(&"poderes") as AjustesPoderes
	# Gerador próprio do executor, derivado do da criatura (nunca dois consumidores no mesmo gerador).
	var rng_poder := RandomNumberGenerator.new()
	rng_poder.seed = rng.randi()
	executor.configurar(self, ap, rng_poder, canal, null)
	executor.definir_assinaturas(especie.poderes_assinatura, float(especie.mente))
	if not executor.poder_anunciado.is_connected(_ao_anunciar):
		executor.poder_anunciado.connect(_ao_anunciar)
		executor.poder_executado.connect(_ao_executar)
		executor.poder_interrompido.connect(_ao_interromper)
	if not cerebro.estimulo_avaliado.is_connected(_ao_avaliar_estimulo):
		cerebro.estimulo_avaliado.connect(_ao_avaliar_estimulo)
		cerebro.preparando_poder.connect(_ao_preparar_poder)
	cerebro.configurar(self, executor, ajustes, rng, pontos)
	if agendador:
		agendador.registrar(self)


## &"ferida" | &"normal" | &"auge" (Marco A: sempre normal).
func estado_momento() -> StringName:
	return RegrasCriatura.estado_mundo(ferida, 0)


func esta_enfurecida() -> bool:
	return cerebro.enfurecida


## Entrega um estímulo da Provocação ao cérebro e devolve a faixa da reação. Nunca fere (regra 14).
func receber_estimulo(e: Estimulo) -> StringName:
	return cerebro.receber_estimulo(e)


## Comando do cérebro: parada, virar o corpo para o ponto (origem da pedra, ponto do barulho).
func olhar_para(ponto: Vector3) -> void:
	_olhar = ponto
	_tem_olhar = true


## Comando do cérebro: andar até o ponto pelo navmesh.
func ir_para(ponto: Vector3) -> void:
	agente.target_position = ponto
	_parado = false
	_tem_olhar = false


func parar() -> void:
	_parado = true
	velocity.x = 0.0
	velocity.z = 0.0


## true quando o caminho acabou ou o ponto está a menos de raio_chegada no plano.
func chegou() -> bool:
	var d := agente.target_position - global_position
	d.y = 0.0
	return d.length() <= ajustes.raio_chegada or agente.is_navigation_finished()


func _physics_process(delta: float) -> void:
	if ajustes == null:
		return
	var h := Vector3.ZERO
	var prox := global_position
	if not _parado and not agente.is_navigation_finished():
		prox = agente.get_next_path_position()
		var d := prox - global_position
		d.y = 0.0
		if d.length() > 0.05:
			h = d.normalized() * ajustes.velocidade_rotina
	velocity.x = h.x
	velocity.z = h.z
	if especie.voa:
		velocity.y = (prox.y + ajustes.altura_voo - global_position.y) * 4.0
	elif is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= ajustes.gravidade * delta
	move_and_slide()
	if h.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-h.x, -h.z), 1.0 - exp(-ajustes.giro * delta))
	elif _tem_olhar:
		var para: Vector3 = _olhar - global_position
		if Vector2(para.x, para.z).length() > 0.2:
			rotation.y = lerp_angle(rotation.y, atan2(-para.x, -para.z), 1.0 - exp(-ajustes.giro * delta))
	_clipe_t = maxf(0.0, _clipe_t - delta)
	if _clipe_t <= 0.0 and not executor.ocupado():
		_clipe = ""
	if _modelo_especie and _modelo_especie.has_method(&"animar_mundo"):
		_modelo_especie.call(&"animar_mundo", h, _clipe)


func _montar_modelo() -> void:
	if _modelo_especie:
		_modelo_especie.free()
		_modelo_especie = null
	if especie.cena == null:
		return
	_modelo_especie = especie.cena.instantiate() as Node3D
	modelo.add_child(_modelo_especie)
	if "escala_base" in _modelo_especie:
		_modelo_especie.set(&"escala_base", especie.escala)


func _ao_anunciar(poder: PoderDados, _ator: Node3D) -> void:
	aviso.text = poder.nome
	aviso.modulate = especie.cor
	aviso.visible = true
	_clipe = poder.arquetipo
	var t := TELEGRAFO.instantiate() as Telegrafo
	var pai: Node = get_parent() if get_parent() else self
	pai.add_child(t)
	t.global_position = Vector3(global_position.x, global_position.y + 0.03, global_position.z)
	t.iniciar(especie.cor, poder.raio(), executor.duracao_anuncio())
	poder_anunciado.emit(poder, self)


func _ao_avaliar_estimulo(tipo: StringName, _percebida: float, faixa: StringName) -> void:
	estimulo_recebido.emit(self, tipo, faixa)


func _ao_preparar_poder(segundos: float) -> void:
	preparando_poder.emit(self, segundos)


func _ao_executar(_poder: PoderDados, _ator: Node3D, _ponto: Vector3) -> void:
	aviso.visible = false
	_clipe_t = duracao_clipe_poder


func _ao_interromper(_poder: PoderDados, _ator: Node3D) -> void:
	aviso.visible = false
	_clipe = ""
