@tool
class_name PropCenario
extends MeshInstance3D
## Peça única de cenário (vulcão, farol, guindaste, estádio...): monta a forma pedida de
## FormasCenario com as cores dadas. Sem colisão; por padrão não projeta sombra (fundo).

@export_tool_button("Regerar", "Reload") var _botao_regerar: Callable = montar
## Nome da forma em FormasCenario.FORMAS.
@export var forma := "rocha"
@export var semente := 0
@export var cor_a := Color(0.5, 0.5, 0.5)
@export var cor_b := Color(0.3, 0.5, 0.3)
@export var cor_c := Color(1.0, 0.9, 0.5)
@export var contorno := true
@export var forca_emissao := 2.0
@export var cor_sombra := Color(0.5, 0.47, 0.66)
## Tufo macio e transparente (névoa baixa, fumaça) na cor A, em vez do cel shading.
@export var nevoa := false
@export_range(0.0, 1.0) var opacidade_nevoa := 0.4


func _ready() -> void:
	montar()


func _validate_property(propriedade: Dictionary) -> void:
	if propriedade.name == "forma":
		propriedade.hint = PROPERTY_HINT_ENUM
		propriedade.hint_string = ",".join(FormasCenario.FORMAS)


## Monta a malha e o material (chamado no _ready e pelo botão do inspetor).
func montar() -> void:
	mesh = FormasCenario.malha(forma, cor_a, cor_b, cor_c, semente)
	if nevoa:
		material_override = FormasCenario.material_nevoa(cor_a, opacidade_nevoa)
	else:
		material_override = FormasCenario.material(contorno, forca_emissao, cor_sombra)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
