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
## Escala relativa da animação procedural (esquiva); a deformação do juice multiplica por cima (deformar()).
var _escala_proc := Vector3.ONE
## Pouso (juice): segundos restantes do achatamento e a intensidade dele (0 a 1).
var _pouso_t := 0.0
var _pouso_forca := 0.0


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

	# O achatamento do golpe agora vem de deformar() (juice), que vale também para os modelos GLB.
	var escala_alvo := Vector3(0.85, 1.1, 0.85) if l.esquivando() else Vector3.ONE
	_escala_proc = _escala_proc.lerp(escala_alvo, 1.0 - exp(-14.0 * delta))

	if l.atordoado():
		rotation.z = sin(_t * 25.0) * 0.12
	else:
		rotation.z = lerpf(rotation.z, 0.0, 1.0 - exp(-10.0 * delta))
	if l.cantando():
		rotation.y = sin(_t * 5.0) * 0.5
	else:
		rotation.y = lerpf(rotation.y, 0.0, 1.0 - exp(-10.0 * delta))


## Squash & stretch (juice, AjustesJuice): o Lutador chama depois de animar(), a cada quadro de física. Aplica a
## escala final = escala_base × animação procedural × golpe (estica na preparação, achata ao soltar) × pouso.
func deformar(delta: float, l: Lutador) -> void:
	var aj := AjustesJuice.padrao()
	var f := _escala_proc
	if l.vivo() and l.acao_atual() != "":
		var poder := l.poder_atual()
		var preparo := l.tempo_preparo(poder) if poder != null else 0.0
		f *= fator_golpe(l.tempo_acao(), preparo, aj)
	_pouso_t = maxf(0.0, _pouso_t - delta)
	if _pouso_t > 0.0:
		f *= fator_pouso(_pouso_t / maxf(aj.pouso_duracao, 0.01), _pouso_forca, aj)
	scale = Vector3.ONE * escala_base * f


## Pousou caindo a `vel_queda` m/s: achata conforme AjustesJuice (pouso_vel_min a pouso_vel_max).
func pousar(vel_queda: float) -> void:
	var aj := AjustesJuice.padrao()
	var forca := clampf((vel_queda - aj.pouso_vel_min) / maxf(aj.pouso_vel_max - aj.pouso_vel_min, 0.01), 0.0, 1.0)
	if forca <= 0.0:
		return
	_pouso_forca = forca
	_pouso_t = aj.pouso_duracao


## Escala que estica a altura em `a` (fração; negativo achata) mantendo o volume: a largura vira 1/√(1 + a).
static func esticar(a: float) -> Vector3:
	var lado := 1.0 / sqrt(maxf(1.0 + a, 0.1))
	return Vector3(lado, 1.0 + a, lado)


## Deformação do golpe no instante `t` da ação: estica subindo até o fim da preparação e achata logo depois,
## voltando ao normal em achatar_golpe_duracao.
static func fator_golpe(t: float, preparo: float, aj: AjustesJuice) -> Vector3:
	var prep := maxf(preparo, aj.preparo_minimo)
	if t < prep:
		return esticar(aj.esticar_preparo * sin(t / prep * PI * 0.5))
	var depois := t - prep
	if depois >= aj.achatar_golpe_duracao:
		return Vector3.ONE
	return esticar(-aj.achatar_golpe * (1.0 - depois / aj.achatar_golpe_duracao))


## Deformação do pouso: `resto` vai de 1 (acabou de pousar) a 0; achata e volta com um leve repique.
static func fator_pouso(resto: float, forca: float, aj: AjustesJuice) -> Vector3:
	var r := clampf(resto, 0.0, 1.0)
	var curva := sin(r * PI * 0.5) - 0.25 * sin((1.0 - r) * PI) * r
	return esticar(-aj.achatar_pouso * forca * curva)


## Pontos do corpo (posições dos ossos, no espaço do modelo) ao longo do clipe, de `inicio` a 1 (frações). Vazio nos
## modelos sem esqueleto. Quem enquadra a criatura usa para caber na tela o movimento inteiro.
func pontos_do_clipe(_nome: StringName, _inicio := 0.0) -> PackedVector3Array:
	return PackedVector3Array()


## Pose de vitória (tela de Resultado). Sem clipe próprio, fica como está.
func comemorar() -> void:
	pass


## Vencida na tela de Resultado: de pé, cambaleando de cabeça baixa (a queda já apareceu no fim da luta).
func abater() -> void:
	pass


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
