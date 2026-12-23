class_name NucleoRede
extends Node3D
## Núcleo da Rede, no centro do átrio (nucleo_rede.tscn, gerado por gerar_salao.py): dorme quase apagado até a primeira
## carta e, acordado, tem seis luzes em volta, uma por degrau da escada vencido (design/conteudo/historia-e-cenas.md).
## Só visual: quem diz o estado é a CenasSalao.

const LUZES := 6
## Força do brilho: dormindo, recém-acordado e o que cada luz acrescenta (com as seis chega a 1).
const DORMINDO := 0.12
const ACORDADO := 0.64
const POR_LUZ := 0.06
## Duração (s) de acordar e de acender uma luz.
const TEMPO_ACORDAR := 2.6
const TEMPO_ACENDER := 1.1
const TEMPO_SETIMA := 2.4
## Da 3ª à 5ª, as luzes acesas tremem: quanto do brilho cada quantidade perde. Com as seis, param.
const TREMOR := {3: 0.16, 4: 0.28, 5: 0.46}

var acordado := false
## A sétima luz nasceu e o nome do mundo está no piso (final da história).
var completo := false
## Luzes acesas, na ordem da escada.
var acesas: Array[bool] = []

var _forca := DORMINDO
## Clarão do momento em que ele acorda (0 a 1, some sozinho).
var _clarao := 0.0
var _brilho: Array[float] = []
var _tween: Tween
var _tempo := 0.0

@onready var _sigilo: BrilhoAtivavel = $Sigilo
@onready var _emblema: Node3D = $Emblema
@onready var _setima: Node3D = $Setima
@onready var _anel: AnelAetheris = $Anel


func _init() -> void:
	acesas.resize(LUZES)
	_brilho.resize(LUZES)


func _ready() -> void:
	_aplicar()


## As luzes acesas estão tremendo?
func tremendo() -> bool:
	return TREMOR.has(quantas())


## Brilho da luz `i` no instante `t`, de 1 (cheio) até 1 - `forca`: vaivém lento e sem pisca, cada uma no seu tempo.
static func tremor(i: int, t: float, forca: float) -> float:
	var onda := sin(t * 5.1 + i * 2.3) * 0.5 + sin(t * 8.7 + i * 4.1) * 0.5
	return 1.0 - forca * (0.5 + 0.5 * onda)


func _process(delta: float) -> void:
	if tremendo() and is_visible_in_tree():
		_tempo += delta
		_aplicar_luzes()


## Mostra um estado de uma vez, sem animação.
func definir(p_acordado: bool, p_acesas: Array[bool], p_completo := false) -> void:
	completo = p_completo
	_setima.visible = completo
	_setima.scale = Vector3.ONE
	_anel.mostrar(1.0 if completo else 0.0)
	if _tween != null:
		_tween.kill()
	acordado = p_acordado
	for i in LUZES:
		acesas[i] = acordado and i < p_acesas.size() and p_acesas[i]
		_brilho[i] = 1.0 if acesas[i] else 0.0
	_forca = forca_alvo()
	_clarao = 0.0
	_sigilo.definir_ativa(false)
	_aplicar()


## Acorda o Núcleo: o brilho sobe e o emblema abre no alto.
func acordar() -> void:
	if acordado:
		return
	acordado = true
	_sigilo.definir_ativa(true)
	_animar(TEMPO_ACORDAR, -1)


## Acende a luz `i` (0 a 5), com um pulso.
func acender(i: int) -> void:
	if i < 0 or i >= LUZES or acesas[i]:
		return
	acesas[i] = true
	_sigilo.definir_ativa(true)
	_animar(TEMPO_ACENDER, i)


## Os riscos do piso viram o nome do mundo.
func revelar_nome() -> void:
	_sigilo.definir_ativa(true)
	_anel.revelar()


## A sétima luz nasce acima das outras. Ninguém a acendeu.
func nascer_setima() -> void:
	completo = true
	_setima.visible = true
	_setima.scale = Vector3.ONE * 0.01
	create_tween().tween_property(_setima, ^"scale", Vector3.ONE, TEMPO_SETIMA).set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_OUT)


## Quantas luzes estão acesas.
func quantas() -> int:
	return acesas.count(true)


## Força do brilho a que o estado atual leva.
func forca_alvo() -> float:
	return ACORDADO + POR_LUZ * quantas() if acordado else DORMINDO


func _animar(tempo: float, luz: int) -> void:
	if _tween != null:
		_tween.kill()
	var de := _forca
	var ate := forca_alvo()
	_tween = create_tween()
	_tween.tween_method(func(u: float) -> void:
		_forca = lerpf(de, ate, u)
		if luz >= 0:
			_brilho[luz] = u
		_clarao = sin(PI * u) * (1.0 if luz < 0 else 0.25)
		_aplicar()
		if luz >= 0:
			# Abre maior do que fica e assenta.
			_luz(luz).scale = Vector3.ONE * (1.0 + 1.3 * sin(PI * u)), 0.0, 1.0, tempo) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_interval(1.2)
	_tween.tween_callback(func() -> void: _sigilo.definir_ativa(false))


func _luz(i: int) -> Node3D:
	return get_node("Luzes/Luz%d" % (i + 1)) as Node3D


func _aplicar() -> void:
	if not is_node_ready():
		return
	var aberto := clampf(inverse_lerp(DORMINDO, ACORDADO, _forca), 0.0, 1.0)
	_parametro($Cristal/Gema, &"presenca", clampf(lerpf(0.22, 1.0, aberto), 0.0, 1.0))
	_parametro($Cristal/Gema, &"energia", 0.95 + 0.25 * _forca + 0.9 * _clarao)
	_parametro($Cristal/Gema, &"opacidade", 0.42 + 0.45 * _clarao)
	_parametro($Feixe, &"intensidade", 0.2 * _forca + 1.2 * _clarao)
	_parametro($Lente, &"forca_emissao", 0.75 * _forca)
	_parametro($Emblema/Estrela, &"forca_emissao", 0.65 * _forca)
	_emblema.visible = aberto > 0.01
	_emblema.scale = Vector3.ONE * maxf(aberto, 0.01)
	_aplicar_luzes()


func _aplicar_luzes() -> void:
	var forca: float = TREMOR.get(quantas(), 0.0)
	for i in LUZES:
		var b := _brilho[i] * tremor(i, _tempo, forca)
		var gema := _luz(i).get_node(^"Gema") as MeshInstance3D
		_parametro(gema, &"opacidade", lerpf(0.30, 0.95, b))
		_parametro(gema, &"energia", lerpf(1.0, 1.7, b))
		_parametro(gema, &"presenca", lerpf(0.28, 1.0, b))
		var raio := _luz(i).get_node(^"Raio") as MeshInstance3D
		raio.visible = b > 0.01
		_parametro(raio, &"intensidade", 0.55 * b)


static func _parametro(no: Node, nome: StringName, valor: float) -> void:
	((no as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(nome, valor)
