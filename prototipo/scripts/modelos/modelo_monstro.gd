class_name ModeloMonstro
extends Node3D
## Raiz da cena de um monstro (res://cenas/monstros/<id>.tscn). Feita de primitivas com
## cel shading; a animação é procedural (balanço, achatamento, asas). Modelos importados
## com esqueleto usam ModeloGlb, que troca a animação procedural por uma AnimationTree.
##
## O Lutador chama animar() a cada quadro de física; o retrato das cartas só instancia a cena.

## Forma do corpo: muda o balanço (místicos flutuam).
@export_enum("agil", "robusto", "mistico") var forma := "agil"
## Gira devagar (ornamentos e cristais em órbita).
@export var orbita: Node3D
## Pivôs das asas (batem enquanto o monstro está vivo).
@export var asas: Array[Node3D] = []

@export_group("Encaixes do equipamento")
@export var encaixe_mao_dir: Node3D
@export var encaixe_mao_esq: Node3D
@export var encaixe_peito: Node3D

@export_group("Retrato")
## Multiplica a distância da câmera do retrato (modelos esguios ficam mais perto).
@export var distancia_retrato := 1.0
## Multiplica a altura do foco do retrato.
@export var altura_retrato := 1.0

## Escala do monstro (MonstroDados.escala); o achatamento das ações é aplicado sobre ela.
var escala_base := 1.0:
	set(valor):
		escala_base = valor
		scale = Vector3.ONE * valor

var _materiais: Array[ShaderMaterial] = []
var _flash_t := 0.0
var _t := 0.0


func _ready() -> void:
	_coletar_materiais(self)


## Prende um nó (o equipamento) num encaixe; ele passa a piscar junto com o monstro.
func anexar(no: Node3D, nome_encaixe: String) -> void:
	encaixe(nome_encaixe).add_child(no)
	_coletar_materiais(no)


func _coletar_materiais(raiz: Node) -> void:
	for no in raiz.find_children("*", "MeshInstance3D", true, false):
		var mat := (no as MeshInstance3D).material_override as ShaderMaterial
		if mat and mat.shader == Efeitos.SHADER_TOON:
			_materiais.append(mat)


func _process(delta: float) -> void:
	if _flash_t <= 0.0:
		return
	_flash_t = maxf(0.0, _flash_t - delta)
	for mat in _materiais:
		mat.set_shader_parameter("flash", _flash_t / 0.12)


func encaixe(nome: String) -> Node3D:
	match nome:
		"mao_esq":
			return encaixe_mao_esq
		"peito":
			return encaixe_peito
	return encaixe_mao_dir


## Pisca em branco (dano). 0,12 s é o flash inteiro.
func piscar(duracao := 0.12) -> void:
	_flash_t = duracao


## Chamado quando o monstro leva dano (modelos animados tocam a reação).
func reagir_dano() -> void:
	pass


func animar(delta: float, l: Lutador, horizontal: Vector3) -> void:
	_t += delta
	if not l.vivo():
		_animar_asas(l, false)
		return
	if orbita:
		orbita.rotation.y += delta * 0.8
	_animar_asas(l, true)
	var mov := Vector2(horizontal.x, horizontal.z).length()
	var alvo_y := 0.0
	if l.dados.voa:
		alvo_y = sin(_t * 3.0) * 0.12
	elif forma == "mistico":
		alvo_y = 0.15 + sin(_t * 2.5) * 0.12
	elif mov > 0.5 and l.is_on_floor():
		alvo_y = absf(sin(_t * 12.0)) * 0.12
	position.y = lerpf(position.y, alvo_y, 1.0 - exp(-15.0 * delta))

	var escala_alvo := Vector3.ONE * escala_base
	if l.acao_atual() != "" and l.tempo_acao() < 0.2:
		escala_alvo = Vector3(1.12, 0.88, 1.12) * escala_base
	elif l.esquivando():
		escala_alvo = Vector3(0.85, 1.1, 0.85) * escala_base
	scale = scale.lerp(escala_alvo, 1.0 - exp(-14.0 * delta))

	if l.atordoado():
		rotation.z = sin(_t * 25.0) * 0.12
	else:
		rotation.z = lerpf(rotation.z, 0.0, 1.0 - exp(-10.0 * delta))
	if l.cantando():
		rotation.y = sin(_t * 5.0) * 0.5
	else:
		rotation.y = lerpf(rotation.y, 0.0, 1.0 - exp(-10.0 * delta))


func derrotar() -> void:
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.set_parallel(true)
	tw.tween_property(self, "rotation_degrees:x", 85.0, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position:y", 0.3, 0.6)


func _animar_asas(l: Lutador, vivo: bool) -> void:
	var ritmo := 14.0 if l.subindo() else 9.0
	for asa in asas:
		var lado := signf(asa.position.x)
		var abertura := 0.15 if not vivo else 0.35 + 0.5 * sin(_t * ritmo)
		asa.rotation.z = lado * abertura


## Animação no mundo (criatura selvagem, sem Lutador). Base procedural: só gira a órbita; ModeloGlb usa os clipes.
func animar_mundo(_horizontal: Vector3, _acao: String) -> void:
	if orbita:
		orbita.rotation.y += get_physics_process_delta_time() * 0.8
