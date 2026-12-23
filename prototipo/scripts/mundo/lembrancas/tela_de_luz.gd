class_name TelaDeLuz
extends Node3D
## Onde uma lembrança aparece no mundo: um retângulo de luz no ar ou numa parede, com o desenho de uma FigurasDeLuz.
## Origem no meio do retângulo, virada para +Z. Começa apagada.

const SHADER := preload("res://shaders/tela_de_luz.gdshader")

var figuras: FigurasDeLuz
## Quanto da imagem aparece (0 a 1) e quanto ela treme.
var forca := 0.0: set = _definir_forca

var _material := ShaderMaterial.new()
var _luz := OmniLight3D.new()
var _tween: Tween


static func criar(p_figuras: FigurasDeLuz, largura: float) -> TelaDeLuz:
	var t := TelaDeLuz.new()
	t.name = "TelaDeLuz"
	t.figuras = p_figuras
	t._montar(largura)
	return t


func _montar(largura: float) -> void:
	var vista := SubViewport.new()
	vista.size = Vector2i(FigurasDeLuz.TAMANHO)
	vista.disable_3d = true
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vista)
	vista.add_child(figuras)
	var malha := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(largura, largura * FigurasDeLuz.TAMANHO.y / FigurasDeLuz.TAMANHO.x)
	malha.mesh = q
	malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shader = SHADER
	_material.set_shader_parameter(&"imagem", vista.get_texture())
	malha.material_override = _material
	add_child(malha)
	_luz.light_color = FigurasDeLuz.CLARO
	_luz.omni_range = 4.5
	_luz.position = Vector3(0, 0, 0.9)
	add_child(_luz)
	forca = 0.0


func mostrar(quadro: StringName) -> void:
	figuras.mudar(quadro)


## Longe e de dia (a miragem das Dunas): sem escurecer o céu atrás nem iluminar em volta.
func no_horizonte() -> void:
	_material.set_shader_parameter(&"sombra", 0.12)
	_luz.visible = false


## Vai até `quanto` em `segundos`.
func clarear(quanto: float, segundos: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"forca", quanto, segundos)


func tremer(quanto: float) -> void:
	_material.set_shader_parameter(&"tremor", quanto)


func _definir_forca(v: float) -> void:
	forca = v
	_material.set_shader_parameter(&"forca", v)
	_luz.light_energy = 0.7 * v
	visible = v > 0.001
