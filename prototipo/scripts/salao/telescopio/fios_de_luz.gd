class_name FiosDeLuz
extends MeshInstance3D
## Registros indo embora: fios de luz que saem debaixo de quem olha pela luneta e chegam a cada ilha. Uma malha só. Ficam
## escondidos até a virada do Vigia (historia-completa.md, seção 7).

const SHADER := preload("res://shaders/fios_luz.gdshader")
## Fios por ilha, pontos por fio e meia largura (m) na ponta de cá e na de lá.
const POR_ILHA := 7
const PONTOS := 28
const LARGURA := Vector2(0.05, 0.12)
## Duração (s) do crescimento, na cena da virada.
const CRESCER := 3.2
## Cores dos povos: Colmeia, Nômades, Costa, Encostas e Bosque.
const CORES: Array[Color] = [Color(1.0, 0.72, 0.35), Color(1.0, 0.9, 0.6), Color(0.45, 0.7, 1.0), Color(1.0, 0.45, 0.3),
	Color(0.5, 1.0, 0.65)]

var _material := ShaderMaterial.new()


## Monta os fios até o meio de cada ilha (posições no espaço do palco; quem olha está na origem).
func montar(ilhas: PackedVector3Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ilha in ilhas:
		for k in POR_ILHA:
			_fio(st, rng, ilha)
	mesh = st.commit()
	_material.shader = SHADER
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mostrar(false)


func mostrar(sim: bool) -> void:
	visible = sim
	_material.set_shader_parameter(&"ate", 1.2)


## Aparecem crescendo daqui até as ilhas.
func crescer() -> void:
	visible = true
	create_tween().tween_method(func(v: float) -> void: _material.set_shader_parameter(&"ate", v), 0.0, 1.2, CRESCER)


func _fio(st: SurfaceTool, rng: RandomNumberGenerator, ilha: Vector3) -> void:
	var plano := Vector3(ilha.x, 0.0, ilha.z).normalized()
	var lado := plano.cross(Vector3.UP)
	var de := plano * rng.randf_range(13.0, 17.0) + lado * rng.randf_range(-7.0, 7.0) + Vector3.DOWN * rng.randf_range(6.5, 8.5)
	var ate := ilha + lado * rng.randf_range(-2.2, 2.2) + Vector3.DOWN * rng.randf_range(0.0, 1.4)
	var meio := de.lerp(ate, 0.55) + lado * rng.randf_range(-5.0, 5.0) + Vector3.UP * rng.randf_range(1.0, 5.0)
	var cor := CORES[rng.randi() % CORES.size()]
	var fase := rng.randf()
	var antes: Array[Vector3] = []
	for i in PONTOS:
		var t := float(i) / (PONTOS - 1)
		var p := de.lerp(meio, t).lerp(meio.lerp(ate, t), t)
		var rumo := (meio - de).lerp(ate - meio, t).normalized()
		var largo := rumo.cross(-p.normalized()).normalized() * lerpf(LARGURA.x, LARGURA.y, t)
		var par: Array[Vector3] = [p - largo, p + largo]
		if not antes.is_empty():
			var t0 := float(i - 1) / (PONTOS - 1)
			for v: Array in [[antes[0], t0, 0.0], [antes[1], t0, 1.0], [par[1], t, 1.0], [antes[0], t0, 0.0], [par[1], t, 1.0],
					[par[0], t, 0.0]]:
				st.set_color(cor)
				st.set_uv(Vector2(v[1], v[2]))
				st.set_uv2(Vector2(fase, 0.0))
				st.add_vertex(v[0])
		antes = par
