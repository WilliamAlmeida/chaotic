class_name SonarRuido
extends MeshInstance3D
## Anéis do ruído no chão em volta do Explorador (filho dele em explorador.tscn). Saiu da HUD 2D para o mundo 3D
## para respeitar a profundidade: a metade de trás do anel passa atrás das pernas (playtest 2026-12-12).
## Ciano normal, verde quando o Explorador está escondido no capim. Só faz sentido no mapa, onde há criaturas
## ouvindo: o Salão desliga (`ligado = false`, playtest de 2026-12-19).

const CIANO := ConstrutorTema.CIANO
const VERDE := Color("#1ee891")
## Metade do lado do plano (m); o maior anel (2,8 m) cabe dentro.
const MEIO_LADO := 2.9

## false = nunca aparece (Salão da Rede: ninguém está ouvindo os passos).
var ligado := true

var _material: ShaderMaterial
var _tempo := 0.0


func _ready() -> void:
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * MEIO_LADO * 2.0
	mesh = plano
	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/sonar_ruido.gdshader")
	_material.set_shader_parameter(&"meio_lado", MEIO_LADO)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position = Vector3(0.0, 0.06, 0.0)


## Nível de ruído (0..1) do ritmo atual; 0 esconde.
func nivel() -> float:
	var e := get_parent() as Explorador
	if e == null or e.ajustes == null:
		return 0.0
	return RegrasMovimento.nivel_ruido(e.ritmo, e.ajustes)


func _process(delta: float) -> void:
	_tempo += delta
	var n: float = nivel() if ligado else 0.0
	visible = n > 0.0
	if not visible:
		return
	var e := get_parent() as Explorador
	_material.set_shader_parameter(&"nivel", n)
	_material.set_shader_parameter(&"tempo", _tempo)
	_material.set_shader_parameter(&"cor", (VERDE if e.escondido() else CIANO).lightened(0.3))
