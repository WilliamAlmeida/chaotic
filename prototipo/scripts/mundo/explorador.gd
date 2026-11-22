class_name Explorador
extends CharacterBody3D
## Explorador do mundo (movimento-do-explorador.md; Marco A: andar, correr, pular e mirar; ADR-0007).
## Movido por move_and_slide() no _physics_process. O comando do quadro (direção, correr, mirar, pulo) é escrito
## pelo ControleExplorador (filho), que só roda no contexto EXPLORACAO; sem comando, o explorador para.

## Emitido ao sair do chão num pulo (ruído pontual, Marco B).
signal pulou()

## Escala do pivô da câmera (o explorador usa 1).
var escala := 1.0
## Comando do quadro: direção 2D já filtrada pela zona morta, no espaço da câmera.
var direcao := Vector2.ZERO
var correr := false
## Corrida alternada (Shift / L3 liga e desliga; playtest do Marco A). O ControleExplorador escreve; a HUD lê.
var corrida_ligada := false
var mirando := false
var pulo_pedido := false
## Giro da câmera; o movimento é relativo a ela.
var yaw_camera := 0.0
## Ritmo calculado no último quadro de física.
var ritmo: RegrasMovimento.Ritmo = RegrasMovimento.Ritmo.PARADO
var ajustes: AjustesExploracao

var _travado := 0.0

@onready var _malha: Node3D = $Malha


func _ready() -> void:
	ajustes = Dados.ajustes(&"exploracao") as AjustesExploracao
	collision_layer = Camadas.ATORES
	collision_mask = Camadas.TERRENO | Camadas.OBSTACULOS | Camadas.CRIATURAS
	floor_max_angle = deg_to_rad(ajustes.rampa_max_graus)


## Zera o comando (contexto fora da Exploração).
func zerar_comando() -> void:
	direcao = Vector2.ZERO
	correr = false
	mirando = false
	pulo_pedido = false


## Para o explorador por `segundos` (animação do arremesso; movimento-do-explorador.md, regra 12).
func travar(segundos: float) -> void:
	_travado = maxf(_travado, segundos)


## Velocidade no plano do chão (m/s).
func velocidade_plana() -> float:
	return Vector2(velocity.x, velocity.z).length()


## Opacidade do corpo quando a câmera chega perto demais (camera-terceira-pessoa.md, regra 7).
func definir_transparencia(t: float) -> void:
	for g in _malha.find_children("*", "MeshInstance3D", true, false):
		var m := g as MeshInstance3D
		if t <= 0.0:
			m.material_override = null
			continue
		var mat := StandardMaterial3D.new()
		mat.albedo_color = _cor_da_malha(m)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = 1.0 - t
		m.material_override = mat


## Cor de uma peça do boneco: o material é o toon do projeto (uniform `cor`) ou um StandardMaterial3D.
func _cor_da_malha(m: MeshInstance3D) -> Color:
	var base: Material = m.get_surface_override_material(0) if m.get_surface_override_material_count() > 0 else null
	if base == null and m.mesh and m.mesh.get_surface_count() > 0:
		base = m.mesh.surface_get_material(0)
	if base is StandardMaterial3D:
		return (base as StandardMaterial3D).albedo_color
	if base is ShaderMaterial:
		var valor: Variant = (base as ShaderMaterial).get_shader_parameter(&"cor")
		if valor is Color:
			return valor
	return Color.WHITE


## Coloca o explorador num ponto sem "risco" da interpolação (início de cena / reaparecer).
func teleportar(t: Transform3D) -> void:
	global_position = t.origin
	rotation = Vector3(0, t.basis.get_euler().y, 0)
	velocity = Vector3.ZERO
	zerar_comando()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_travado = maxf(0.0, _travado - delta)
	var comando: Vector2 = Vector2.ZERO if _travado > 0.0 else direcao
	var intensidade := comando.length()
	ritmo = RegrasMovimento.ritmo(intensidade, correr, mirando)
	var v := RegrasMovimento.velocidade_alvo(ritmo, intensidade, mirando, ajustes)
	var dir3 := RegrasMovimento.direcao_mundo(comando, yaw_camera)
	var plano := Vector2(dir3.x, dir3.z)
	var alvo := plano.normalized() * v if plano.length() > 0.0 else Vector2.ZERO
	var h := RegrasMovimento.acelerar(Vector2(velocity.x, velocity.z), alvo, delta, ajustes.aceleracao,
			ajustes.desaceleracao)
	velocity.x = h.x
	velocity.z = h.y
	if is_on_floor() and pulo_pedido:
		velocity.y = RegrasMovimento.velocidade_pulo(ajustes.altura_pulo, ajustes.gravidade)
		pulou.emit()
	else:
		velocity.y = maxf(velocity.y - ajustes.gravidade * delta, -ajustes.velocidade_queda_max)
	pulo_pedido = false
	move_and_slide()

	# Mirando fica de frente para a mira e anda de lado (regra 3); senão vira para onde anda.
	var peso := 1.0 - exp(-ajustes.k_giro * delta)
	if mirando:
		rotation.y = lerp_angle(rotation.y, yaw_camera, peso)
	elif plano.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-dir3.x, -dir3.z), peso)
