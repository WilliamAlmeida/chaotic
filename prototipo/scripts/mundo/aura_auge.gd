class_name AuraAuge
extends Node3D
## Sinal de uma criatura no auge (período e clima favoritos; tempo-e-clima.md, regra 10), que é quando o scan dá a
## melhor carta. De perto: uma coluna larga de luz dourada que ENVOLVE a criatura (raio ~0,8× o tamanho dela, ~6 m,
## sumindo com a altura), um anel no chão do tamanho dela e faíscas subindo. De longe (além de `alcance_perto`), quando
## o modelo da criatura já pode ter sumido: um feixe alto e fino, virado para a câmera e com largura quase constante na
## tela, para achá-la. Sem luz pontual (no renderer Compatibility ela pesaria no chão inteiro); tudo aditivo, sem
## sombra e sem escrever profundidade.
##
## Orçamento (por criatura no auge): 4 draw calls (coluna, anel, faíscas instanciadas, feixe), ~28 faíscas; perto e
## longe se revezam pela distância (visibility_range), então só a faixa de transição desenha as duas partes.

const COR := Color(1.0, 0.82, 0.32)
## Cor da aura da criatura anciã (prateada, para não confundir com o auge).
const COR_ANCIA := Color(0.78, 0.9, 1.0)
const SHADER_COLUNA := preload("res://shaders/aura_auge_coluna.gdshader")
const SHADER_ANEL := preload("res://shaders/aura_auge_anel.gdshader")
const SHADER_FEIXE := preload("res://shaders/aura_auge_feixe.gdshader")
## Fração do raio do disco do anel em que fica a linha do anel (igual ao `raio_anel` do shader).
const FRACAO_ANEL := 0.78

## Altura mínima (m) da coluna de perto (cresce com criaturas muito altas).
@export var altura_coluna := 6.0
## Raio da coluna em múltiplos do tamanho da criatura.
@export var fator_raio := 0.8
## Raio do anel no chão em múltiplos do tamanho da criatura.
@export var fator_anel := 0.6
## Distância (m) da câmera em que a coluna, o anel e as faíscas dão lugar ao feixe de longe.
@export var alcance_perto := 40.0
## Faixa (m) em que as duas partes aparecem juntas na troca.
@export var margem_troca := 8.0
## Altura (m) do feixe de longe.
@export var altura_feixe := 30.0
## Até onde (m) o feixe de longe aparece.
@export var alcance_feixe := 400.0
## Quantas faíscas sobem ao mesmo tempo.
@export var faiscas := 28

## Tamanho (m) da criatura usado na montagem: o maior lado da pegada no chão (medido do modelo; ver `_medir`).
var tamanho := 0.0
## Altura (m) da criatura medida do modelo (0 se não houver modelo).
var altura_criatura := 0.0

var _escala := 1.0
## Cor da coluna, do anel, do feixe e das faíscas.
var cor := COR
var _montada := false


## Monta a aura para uma criatura da escala dada. `tamanho` em metros; negativo = medir o modelo do pai ao entrar na
## árvore (o caso normal, chamado por Criatura._mostrar_aura).
static func criar(escala: float, tamanho_criatura := -1.0, p_cor := COR) -> AuraAuge:
	var a := AuraAuge.new()
	a.name = "AuraAuge"
	a._escala = escala
	a.cor = p_cor
	if tamanho_criatura > 0.0:
		a.tamanho = tamanho_criatura
		a._montar()
	return a


func _ready() -> void:
	if not _montada:
		_medir()
		_montar()


## Raio (m) da coluna de perto.
func raio_coluna() -> float:
	return fator_raio * tamanho


## Raio (m) da linha do anel no chão.
func raio_anel() -> float:
	return fator_anel * tamanho


## Mede a pegada e a altura do modelo do pai (as malhas irmãs desta aura), no espaço local do pai. Sem malha, usa a
## escala da espécie como um tamanho de ~1,6 m.
func _medir() -> void:
	var pai := get_parent() as Node3D
	var caixa := AABB()
	var achou := false
	if pai != null and pai.is_inside_tree():
		var inv := pai.global_transform.affine_inverse()
		for n: Node in pai.find_children("*", "MeshInstance3D", true, false):
			if is_ancestor_of(n):
				continue
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			var c: AABB = (inv * mi.global_transform) * mi.get_aabb()
			caixa = c if not achou else caixa.merge(c)
			achou = true
	if achou:
		tamanho = clampf(maxf(caixa.size.x, caixa.size.z), 0.8, 8.0)
		altura_criatura = caixa.end.y
	else:
		tamanho = 1.6 * _escala


func _montar() -> void:
	_montada = true
	var raio := raio_coluna()
	var altura := maxf(altura_coluna, altura_criatura * 2.5)
	var fim_perto := alcance_perto + margem_troca

	var coluna := MeshInstance3D.new()
	coluna.name = "Coluna"
	var cil := CylinderMesh.new()
	cil.bottom_radius = raio
	cil.top_radius = raio * 0.85
	cil.height = altura
	cil.radial_segments = 24
	cil.rings = 1
	cil.cap_top = false
	cil.cap_bottom = false
	var mat_coluna := ShaderMaterial.new()
	mat_coluna.shader = SHADER_COLUNA
	mat_coluna.set_shader_parameter(&"cor", cor)
	mat_coluna.set_shader_parameter(&"altura", altura)
	cil.material = mat_coluna
	coluna.mesh = cil
	coluna.position.y = altura * 0.5
	_sem_sombra(coluna, 0.0, fim_perto)
	add_child(coluna)

	var anel := MeshInstance3D.new()
	anel.name = "Anel"
	var disco := PlaneMesh.new()
	var lado := 2.0 * raio_anel() / FRACAO_ANEL
	disco.size = Vector2(lado, lado)
	var mat_anel := ShaderMaterial.new()
	mat_anel.shader = SHADER_ANEL
	mat_anel.set_shader_parameter(&"cor", cor)
	mat_anel.set_shader_parameter(&"raio_anel", FRACAO_ANEL)
	disco.material = mat_anel
	anel.mesh = disco
	anel.position.y = 0.06
	_sem_sombra(anel, 0.0, fim_perto)
	add_child(anel)

	add_child(_criar_faiscas(raio, altura, fim_perto))

	var feixe := MeshInstance3D.new()
	feixe.name = "Feixe"
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, altura_feixe)
	var mat_feixe := ShaderMaterial.new()
	mat_feixe.shader = SHADER_FEIXE
	mat_feixe.set_shader_parameter(&"cor", cor)
	mat_feixe.set_shader_parameter(&"altura", altura_feixe)
	quad.material = mat_feixe
	feixe.mesh = quad
	feixe.position.y = altura_feixe * 0.5
	# O shader alarga o quad com a distância (até ~5 m a 400 m): a margem evita o corte pelo AABB original.
	feixe.extra_cull_margin = 6.0
	_sem_sombra(feixe, alcance_perto, alcance_feixe)
	add_child(feixe)


func _criar_faiscas(raio: float, altura: float, fim: float) -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.name = "Faiscas"
	var bola := SphereMesh.new()
	bola.radius = 0.05
	bola.height = 0.1
	bola.radial_segments = 6
	bola.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1.2, 1.1, 0.9, 1.0)
	bola.material = mat
	f.mesh = bola
	f.amount = faiscas
	# Sobem ~70% da coluna antes de apagar.
	f.lifetime = 3.0
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	f.emission_ring_axis = Vector3.UP
	f.emission_ring_radius = raio * 0.9
	f.emission_ring_inner_radius = raio * 0.25
	f.emission_ring_height = 0.3
	f.direction = Vector3.UP
	f.spread = 8.0
	f.initial_velocity_min = altura * 0.15
	f.initial_velocity_max = altura * 0.25
	f.gravity = Vector3(0, 0.15, 0)
	f.scale_amount_min = 0.6
	f.scale_amount_max = 1.5
	f.color = cor
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1, 1, 1, 0))
	rampa.set_color(1, Color(1, 1, 1, 0))
	rampa.add_point(0.12, Color(1, 1, 1, 1))
	rampa.add_point(0.6, Color(1, 1, 1, 0.8))
	f.color_ramp = rampa
	f.position.y = 0.2
	_sem_sombra(f, 0.0, fim)
	return f


func _sem_sombra(g: GeometryInstance3D, inicio: float, fim: float) -> void:
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_range_begin = inicio
	g.visibility_range_end = fim
