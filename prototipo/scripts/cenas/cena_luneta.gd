class_name CenaLuneta
extends CenaAParte
## Cena vista pela luneta grande do Salão (a virada do Vigia): o céu das ilhas (PalcoTelescopio) atrás da mesma lente da
## TelaTelescopio. Alvos: &"ilha_1" a &"ilha_5", da esquerda para a direita; quem olha está no meio do céu.

const LENTE := preload("res://shaders/telescopio_lente.gdshader")
const EVENTO_FIOS: StringName = &"fios"
## Raio da lente (fração da altura da tela): maior que o da luneta de sempre, para a cena respirar.
const RAIO := 0.5

var palco: PalcoTelescopio

var _lente: ShaderMaterial


static func criar(salao: Salao, cena: CenaDados) -> CenaLuneta:
	return CenaLuneta.new()._abrir(salao, cena)


func _abrir(salao: Salao, cena: CenaDados) -> CenaLuneta:
	name = "CenaLuneta"
	abrir = 0.8
	palco = (load("res://cenas/salao/telescopio/palco_telescopio.tscn") as PackedScene).instantiate() as PalcoTelescopio
	comecar(salao, cena, palco, _alvos(), Color.BLACK, -1000.0)
	return self


## Abertura da íris (fração da altura da tela; RAIO = toda aberta).
func abertura(raio: float) -> void:
	_lente.set_shader_parameter(&"abertura", maxf(raio, 0.0))


func _alvos() -> Dictionary:
	var r := {}
	for i in palco.get_node(^"Ilhas").get_child_count():
		var no := palco.get_node(^"Ilhas").get_child(i) as Node3D
		# O pé fica na altura de quem olha: assim a altura da lente nos planos é sempre 0.
		var pe := Vector3(no.position.x, 0.0, no.position.z)
		r[StringName("ilha_%d" % (i + 1))] = func() -> Array: return [pe, OuvinteCenas.rumo(pe, Vector3.ZERO)]
	return r


func _enfeitar() -> void:
	var lente := ColorRect.new()
	lente.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lente.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	_lente = m
	m.shader = LENTE
	m.set_shader_parameter(&"abertura", RAIO)
	lente.material = m
	add_child(lente)
	lente.resized.connect(func() -> void: m.set_shader_parameter(&"tamanho", lente.size))
	m.set_shader_parameter(&"tamanho", get_viewport().get_visible_rect().size)


func _ao_evento(nome: StringName) -> void:
	if nome == EVENTO_FIOS:
		palco.fios().crescer()
