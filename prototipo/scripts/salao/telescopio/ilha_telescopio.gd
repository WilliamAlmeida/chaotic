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

var acesa := false

## Material de cada malha: [malha, o dela, o apagado].
var _materiais: Array[Array] = []
var _t := -ESPERA_INICIAL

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


func _process(delta: float) -> void:
	_t += delta
	var ciclo := PISCA_ACESO + PISCA_APAGADO
	_sinal.visible = _t >= 0.0 and _t < ciclo * PISCADAS and fmod(_t, ciclo) < PISCA_ACESO
	if _t >= ciclo * PISCADAS + ESPERA:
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
