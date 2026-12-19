class_name PaisagemTeralume
extends RefCounted
## Paisagem atrás da borda de Teralume (sem colisão): serras, ilhas e rochedos em fileiras, um MultiMesh por fileira.

## Fileiras: forma, ângulo inicial e final (graus de atan2(z, x)), raio [min,max], escala [min,max] (x/z) e alto
## [min,max] (y), cores e quantidade. Opcionais: y (altura fixa, padrão -4), y_relevo (assenta no chão), contorno.
const PAISAGEM: Array[Dictionary] = [
	{"forma": "montanha", "angulos": [-160.0, -20.0], "r": [215.0, 250.0], "escala": [34.0, 52.0], "alto": [26.0, 46.0],
		"cores": [Color(0.2, 0.11, 0.13), Color(0.3, 0.14, 0.13), Color(0.42, 0.17, 0.12)], "n": 16, "semente": 71},
	{"forma": "montanha", "angulos": [150.0, 215.0], "r": [215.0, 250.0], "escala": [30.0, 46.0], "alto": [24.0, 40.0],
		"cores": [Color(0.5, 0.46, 0.4), Color(0.62, 0.58, 0.5), Color(0.75, 0.72, 0.66)], "n": 10, "semente": 72},
	{"forma": "montanha", "angulos": [-30.0, 30.0], "r": [220.0, 255.0], "escala": [34.0, 50.0], "alto": [14.0, 26.0],
		"cores": [Color(0.7, 0.47, 0.32), Color(0.82, 0.58, 0.38), Color(0.9, 0.7, 0.48)], "n": 10, "semente": 73},
	{"forma": "ilha", "angulos": [60.0, 120.0], "r": [255.0, 330.0], "escala": [0.7, 1.1], "alto": [0.7, 1.0],
		"cores": [Color(0.9, 0.85, 0.65), Color(0.4, 0.62, 0.35), Color(0.3, 0.55, 0.3)], "n": 4, "semente": 74,
		"y": -3.0},
	{"forma": "rochedo", "angulos": [32.0, 148.0], "r": [159.0, 168.0], "escala": [0.8, 1.3], "alto": [0.7, 1.2],
		"cores": [Color(0.45, 0.45, 0.48), Color(0.35, 0.6, 0.35), Color(0, 0, 0)], "n": 34, "semente": 75,
		"y_relevo": true, "contorno": true},
]

var _ctx: ContextoCenario


func _init(contexto: ContextoCenario) -> void:
	_ctx = contexto


## Monta todas as fileiras, em ordem.
func montar() -> void:
	for p: Dictionary in PAISAGEM:
		_montar_fileira(p)


func _montar_fileira(p: Dictionary) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = int(p["semente"]) * 104729
	var angs: Array = p["angulos"]
	var faixa_r: Array = p["r"]
	var esc: Array = p["escala"]
	var alto: Array = p["alto"]
	var cores: Array = p["cores"]
	var n: int = p["n"]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = FormasCenario.malha(p["forma"], cores[0], cores[1], cores[2])
	mm.instance_count = n
	for i: int in n:
		var ang := deg_to_rad(lerpf(angs[0], angs[1], (i + 0.5 + g.randf_range(-0.3, 0.3)) / n))
		var raio := g.randf_range(faixa_r[0], faixa_r[1])
		var x := cos(ang) * raio
		var z := sin(ang) * raio
		var e := g.randf_range(esc[0], esc[1])
		var a := g.randf_range(alto[0], alto[1])
		var y: float = p.get("y", -4.0)
		if bool(p.get("y_relevo", false)):
			y = _ctx.altura(x, z) - 1.0
		var base := Basis(Vector3.UP, g.randf() * TAU) * Basis.from_scale(Vector3(e, a if p["forma"] == "montanha" else e * a, e))
		mm.set_instance_transform(i, Transform3D(base, Vector3(x, y, z)))
		var tom := 1.0 - g.randf() * 0.12
		mm.set_instance_color(i, Color(tom, tom, tom))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Paisagem_%s_%d" % [p["forma"], int(p["semente"])]
	mmi.multimesh = mm
	var sombra := ContextoCenario.sombra_em(cos(deg_to_rad(angs[0])) * 200.0, sin(deg_to_rad(angs[0])) * 200.0)
	mmi.material_override = FormasCenario.material(bool(p.get("contorno", false)), 2.0, sombra)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ctx.raiz.add_child(mmi)
