class_name CabecaNoChao
extends SkeletonModifier3D
## Baixa a cabeça de uma criatura de quatro patas até o chão e a faz mastigar, por cima da animação que estiver tocando: as
## espécies não têm um clipe de comer. `forca` vai de 0 (nada) a 1 (focinho no chão).

## Giro (graus) de cada osso com a força toda (os modelos olham para +Z no esqueleto: positivo baixa a cabeça).
const OSSOS := {"Neck": 40.0, "Head": 22.0}
const MASTIGA := 7.0

var forca := 0.0

var _t := 0.0


static func em(modelo: Node3D) -> CabecaNoChao:
	var e := modelo.find_children("*", "Skeleton3D", true, false)
	if e.is_empty():
		return null
	var c := CabecaNoChao.new()
	c.name = "CabecaNoChao"
	e[0].add_child(c)
	return c


func _process_modification_with_delta(delta: float) -> void:
	if forca <= 0.001:
		return
	_t += delta
	var sk := get_skeleton()
	for osso: String in OSSOS:
		var i := sk.find_bone(osso)
		if i < 0:
			continue
		var graus: float = OSSOS[osso] + (MASTIGA * sin(_t * 11.0) if osso == "Head" else 0.0)
		# Em volta do eixo dos lados da criatura, no espaço do esqueleto.
		var pose := sk.get_bone_global_pose(i)
		pose.basis = Basis(Vector3.RIGHT, deg_to_rad(graus) * forca) * pose.basis
		sk.set_bone_global_pose(i, pose)
