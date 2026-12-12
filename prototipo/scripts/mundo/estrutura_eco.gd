class_name EstruturaEco
extends StaticBody3D
## Estrutura temporária criada por um eco (poderes-assinatura.md, regras 5–6; travessia-e-bloqueios.md, regra 5):
## a ponte (passarela sobre água funda ou vão, 8 s) e o pilar de pedra do erguer (2 m, 8 s). Some sozinha no fim do
## tempo; quem estiver em cima cai normalmente (Edge Cases).

## A estrutura sumiu.
signal sumiu(estrutura: EstruturaEco)

const PONTE: StringName = &"ponte"
const PILAR: StringName = &"pilar"

var tipo: StringName = PONTE
## Segundos até sumir.
var restante := 0.0
var _material: StandardMaterial3D


## Passarela de `de` até `ate` (pontos no nível do piso), com `largura` m e `duracao` s.
static func ponte(de: Vector3, ate: Vector3, largura: float, duracao: float) -> EstruturaEco:
	var e := EstruturaEco.new()
	e.tipo = PONTE
	e.restante = duracao
	var plano := Vector3(ate.x - de.x, 0.0, ate.z - de.z)
	var comprimento := maxf(plano.length(), 0.5)
	e.position = (de + ate) * 0.5
	e.rotation.y = atan2(plano.x, plano.z)
	e._montar(Vector3(largura, 0.25, comprimento), Vector3(0, -0.125, 0), Color(0.55, 0.85, 0.95, 0.85))
	return e


## Pilar com a base em `base`, `altura` m e `raio` m, por `duracao` s.
static func pilar(base: Vector3, altura: float, raio: float, duracao: float) -> EstruturaEco:
	var e := EstruturaEco.new()
	e.tipo = PILAR
	e.restante = duracao
	e.position = base
	e._montar(Vector3(raio * 2.0, altura, raio * 2.0), Vector3(0, altura * 0.5, 0), Color(0.62, 0.58, 0.5, 1.0))
	return e


func _montar(tamanho: Vector3, centro: Vector3, cor: Color) -> void:
	collision_layer = Camadas.OBSTACULOS
	collision_mask = 0
	var forma := BoxShape3D.new()
	forma.size = tamanho
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.position = centro
	add_child(cs)
	var malha := BoxMesh.new()
	malha.size = tamanho
	_material = StandardMaterial3D.new()
	_material.albedo_color = cor
	_material.emission_enabled = true
	_material.emission = Color(cor.r, cor.g, cor.b) * 0.35
	if cor.a < 1.0:
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	malha.material = _material
	var m := MeshInstance3D.new()
	m.mesh = malha
	m.position = centro
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Um passo do tempo (o _physics_process chama; os testes podem chamar direto). Devolve true quando sumiu.
func passo(delta: float) -> bool:
	if restante <= 0.0:
		return true
	restante -= delta
	if restante <= 0.0:
		sumiu.emit(self)
		queue_free()
		return true
	# Pisca no último segundo para avisar.
	if _material != null and restante < 1.0:
		_material.albedo_color.a = 0.45 + 0.4 * absf(sin(restante * 14.0))
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return false


func _physics_process(delta: float) -> void:
	passo(delta)
