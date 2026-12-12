class_name MoitaCapim
extends MultiMeshInstance3D
## Moita de capim alto feita de primitivas (sem arte): lâminas finas num MultiMesh, espalhadas num círculo.
## Só visual (sem colisão): dá referência e lugar para se posicionar na Região. A posição das lâminas vem de um
## gerador semeado pelo nome do nó (ADR-0005: sem aleatoriedade global). É capim ALTO: agachado dentro dele, o
## explorador fica escondido (percepcao-e-furtividade.md, regra 3); a raiz da Região lê o grupo GRUPO.

## Grupo das moitas de capim alto (zonas de esconderijo).
const GRUPO: StringName = &"capim_alto"

## Raio da moita (m).
@export var raio := 2.6
## Quantidade de lâminas.
@export var quantidade := 70
## Altura média das lâminas (m).
@export var altura := 1.25
@export var cor := Color(0.36, 0.5, 0.3, 1)


func _ready() -> void:
	add_to_group(GRUPO)
	var rng: RandomNumberGenerator = Sorteio.gerador(0, StringName("capim:%s" % name))
	var lamina := BoxMesh.new()
	lamina.size = Vector3(0.09, 1.0, 0.03)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	lamina.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = lamina
	mm.instance_count = quantidade
	for i: int in quantidade:
		var ang: float = rng.randf_range(0.0, TAU)
		var dist: float = raio * sqrt(rng.randf())
		var h: float = altura * rng.randf_range(0.7, 1.25)
		var base: Basis = Basis(Vector3.UP, rng.randf_range(0.0, TAU)) \
				* Basis(Vector3.RIGHT, rng.randf_range(-0.18, 0.18))
		base = base * Basis.from_scale(Vector3(1.0, h, 1.0))
		mm.set_instance_transform(i, Transform3D(base, Vector3(cos(ang) * dist, h * 0.5, sin(ang) * dist)))
	multimesh = mm
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Zona de esconderijo: Vector4(x, y, z, raio) no mundo.
func zona() -> Vector4:
	var p := global_position
	return Vector4(p.x, p.y, p.z, raio)
