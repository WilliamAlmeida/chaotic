class_name IlhaTelescopio
extends Node3D
## Uma ilha vista pela luneta (cenas de ferramentas/gerar_telescopio.py): a terra de um povo esquecido, que se soltou
## (design/conteudo/historia-completa.md). Começa apagada e parada, só a silhueta; `definir_acesa` devolve as cores, as
## luzes e o movimento. A que tem o nó `Sinal` pisca três vezes de tempos em tempos, mesmo apagada: tem alguém lá.

## Cor da ilha apagada (multiplica a dela), brilho que sobra no clarão de trás e a cor dele.
const TINTA := Color(0.2, 0.21, 0.32)
const CLARAO := 0.26
const COR_CLARAO := Color(0.3, 0.32, 0.5)
## Sinal: piscadas por vez, segundos aceso e apagado em cada uma, e a espera antes da primeira vez e entre as outras.
const PISCADAS := 3
const PISCA_ACESO := 0.34
const PISCA_APAGADO := 0.36
const ESPERA_INICIAL := 6.0
const ESPERA := 15.0
## Festa (alguém respondeu): segundos aceso e apagado, tamanho da luz e altura dos pulos.
## De propósito (a cena do final), a luz é maior: é para o jogador ver.
const TAMANHO_CENA := 2.0
const FESTA_ACESO := 0.24
const FESTA_APAGADO := 0.2
const FESTA_TAMANHO := 2.4
const FESTA_PULO := 0.11

## Sozinha = pisca de tempos em tempos; uma vez = só quando mandam; festa = sem parar, pulando.
enum Sinal {SOZINHO, UMA_VEZ, FESTA}

var acesa := false

## Material de cada malha: [malha, o dela, o apagado].
var _materiais: Array[Array] = []
var _t := -ESPERA_INICIAL
var _modo := Sinal.SOZINHO
var _pe := Vector3.ZERO

@onready var _sinal: Node3D = get_node_or_null(^"Sinal") as Node3D


func _ready() -> void:
	var feitos := {}
	for no in find_children("*", "GeometryInstance3D", true, false):
		var g := no as GeometryInstance3D
		var m := g.material_override as ShaderMaterial
		if m == null or (_sinal != null and _sinal.is_ancestor_of(g)):
			continue
		if not feitos.has(m):
			feitos[m] = _apagado(m)
		_materiais.append([g, m, feitos[m]])
	definir_acesa(false)
	set_process(_sinal != null)
	if _sinal != null:
		_pe = _sinal.position


## Acende (cores, luzes e movimento) ou apaga a ilha.
func definir_acesa(sim: bool) -> void:
	acesa = sim
	for par in _materiais:
		(par[0] as GeometryInstance3D).material_override = par[1] if sim else par[2]
	($Vivo as Node3D).visible = sim
	for no in find_children("*", "", true, false):
		if no is EnfeiteAnimado:
			no.set_process(sim)


## O sinal está aceso agora?
func piscando() -> bool:
	return _sinal != null and _sinal.visible


## Pisca três vezes agora, e só.
func sinalizar() -> void:
	_modo = Sinal.UMA_VEZ
	_t = 0.0
	_sinal.scale = Vector3.ONE * TAMANHO_CENA


## Para de piscar.
func calar() -> void:
	_modo = Sinal.UMA_VEZ
	_t = INF
	if _sinal != null:
		_sinal.visible = false


## Pisca sem parar, como quem pula de alegria.
func festejar() -> void:
	_modo = Sinal.FESTA
	_t = 0.0


## Volta a piscar sozinha de tempos em tempos.
func sossegar() -> void:
	_modo = Sinal.SOZINHO
	_t = -ESPERA_INICIAL
	_sinal.scale = Vector3.ONE
	_sinal.position = _pe


## A luz das três piscadas está acesa `t` segundos depois do começo?
static func aceso_em(t: float) -> bool:
	var ciclo := PISCA_ACESO + PISCA_APAGADO
	return t >= 0.0 and t < ciclo * PISCADAS and fmod(t, ciclo) < PISCA_ACESO


func _process(delta: float) -> void:
	_t += delta
	if _modo == Sinal.FESTA:
		var passo := FESTA_ACESO + FESTA_APAGADO
		_sinal.visible = fmod(_t, passo) < FESTA_ACESO
		_sinal.scale = Vector3.ONE * FESTA_TAMANHO
		_sinal.position = _pe + Vector3.UP * FESTA_PULO * absf(sin(PI * _t / passo / 2.0))
		return
	_sinal.visible = aceso_em(_t)
	var ciclo := PISCA_ACESO + PISCA_APAGADO
	if _modo == Sinal.SOZINHO and _t >= ciclo * PISCADAS + ESPERA:
		_t = 0.0


## Cópia do material sem luz própria e puxada para o escuro.
static func _apagado(m: ShaderMaterial) -> ShaderMaterial:
	var r := m.duplicate() as ShaderMaterial
	if m.get_shader_parameter(&"intensidade") != null:
		r.set_shader_parameter(&"cor", COR_CLARAO)
		r.set_shader_parameter(&"intensidade", CLARAO)
		return r
	var cor: Variant = m.get_shader_parameter(&"cor")
	var base: Color = cor if cor is Color else Color.WHITE
	# Quase sem cor própria: as cinco parecem a mesma pedra esquecida.
	var cinza := base.get_luminance()
	r.set_shader_parameter(&"cor", base.lerp(Color(cinza, cinza, cinza), 0.6) * TINTA * 1.6)
	r.set_shader_parameter(&"forca_emissao", 0.0)
	return r
