class_name BrilhoAtivavel
extends MeshInstance3D
## Malha cujo material tem o uniform `aceso` (anel de estação: salao_anel.gdshader; linha de energia:
## salao_linha.gdshader). Acende e apaga suave quando o Salão avisa que o Explorador entrou ou saiu do alcance.

const PARAMETRO: StringName = &"aceso"

## Rapidez da transição (unidades de `aceso` por segundo).
@export var rapidez: float = 5.0
## Valor de `aceso` quando desligado (o ponto de chegada fica sempre um pouco aceso).
@export_range(0.0, 1.0) var aceso_minimo: float = 0.0

var _alvo: float = 0.0
var _aceso: float = 0.0
var _material: ShaderMaterial


func _ready() -> void:
	_material = material_override as ShaderMaterial
	_alvo = aceso_minimo
	_aceso = aceso_minimo
	_aplicar()
	set_process(false)


## Liga (Explorador no alcance) ou desliga o brilho.
func definir_ativa(ativa: bool) -> void:
	_alvo = 1.0 if ativa else aceso_minimo
	set_process(not is_equal_approx(_aceso, _alvo))


## Valor atual de `aceso` (0 a 1).
func aceso() -> float:
	return _aceso


func _process(delta: float) -> void:
	_aceso = move_toward(_aceso, _alvo, rapidez * delta)
	_aplicar()
	if is_equal_approx(_aceso, _alvo):
		set_process(false)


func _aplicar() -> void:
	if _material:
		_material.set_shader_parameter(PARAMETRO, _aceso)
