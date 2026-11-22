@tool
class_name Liquido
extends MeshInstance3D
## Plano de líquido animado da paisagem (mar, lago, campo de lava): um anel chato em volta da
## arena, na altura deste nó. O Relevo que passa por baixo dele fica submerso; o que passa por
## cima vira margem, ilha ou rocha. Só visual: não é um Perigo e não tem colisão.

@export_tool_button("Regerar", "Reload") var _botao_regerar: Callable = montar
@export_enum("lava", "agua") var tipo := "agua"
@export var raio_interno := 21.8
@export var raio_externo := 320.0
@export_group("Cores (alfa 0 = padrão do tipo)")
@export var cor_funda := Color(0, 0, 0, 0)
@export var cor_rasa := Color(0, 0, 0, 0)
@export var cor_veio := Color(0, 0, 0, 0)
@export_group("Desenho (0 = padrão do tipo)")
@export var escala := 0.0
@export var velocidade := 0.0
@export var emissao := -1.0
@export var emissao_veio := -1.0
@export var cor_sombra := Color(0.5, 0.47, 0.66)

const SETORES := 48
const ANEIS := 4


func _ready() -> void:
	montar()


## Monta o anel e o material (chamado no _ready e pelo botão do inspetor).
func montar() -> void:
	var c := ConstrutorMalha.new()
	for k in ANEIS + 1:
		var raio := lerpf(raio_interno, raio_externo, pow(float(k) / ANEIS, 2.0))
		for i in SETORES:
			var ang := TAU * i / SETORES
			c.vertice(Vector3(cos(ang) * raio, 0.0, sin(ang) * raio), Vector3.UP, Color.WHITE)
	for k in ANEIS:
		for i in SETORES:
			var j := (i + 1) % SETORES
			c.quad(k * SETORES + i, k * SETORES + j, (k + 1) * SETORES + j, (k + 1) * SETORES + i, Vector3.UP)
	mesh = c.malha()
	var mat := FormasCenario.material_liquido(tipo, 0.0, cor_sombra)
	if cor_funda.a > 0.0:
		mat.set_shader_parameter("cor_funda", cor_funda)
	if cor_rasa.a > 0.0:
		mat.set_shader_parameter("cor_rasa", cor_rasa)
	if cor_veio.a > 0.0:
		mat.set_shader_parameter("cor_veio", cor_veio)
	if escala > 0.0:
		mat.set_shader_parameter("escala", escala)
	if velocidade > 0.0:
		mat.set_shader_parameter("velocidade", velocidade)
	if emissao >= 0.0:
		mat.set_shader_parameter("emissao", emissao)
	if emissao_veio >= 0.0:
		mat.set_shader_parameter("emissao_veio", emissao_veio)
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
