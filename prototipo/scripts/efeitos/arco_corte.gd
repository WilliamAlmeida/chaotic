class_name ArcoCorte
extends MeshInstance3D
## Arco de corte (cena arco_corte.tscn): meia-lua emissiva que abre e some. Golpe básico e investidas.

const ABERTURA := 1.25
const PASSOS := 14

static var _malha: ArrayMesh


## direcao: para onde o golpe vai. inclinacao: giro do arco em torno da direção (rad).
func iniciar(cor: Color, raio: float, direcao: Vector3, inclinacao: float, duracao: float) -> void:
	if _malha == null:
		_malha = _criar_malha()
	mesh = _malha
	var mat: StandardMaterial3D = Efeitos.material(cor.lightened(0.15), 2.5, 0.95, true)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat
	direcao.y = 0.0
	var giro: float = atan2(-direcao.x, -direcao.z) if direcao.length() > 0.01 else 0.0
	rotation = Vector3(0.0, giro + 0.5, inclinacao)
	scale = Vector3.ONE * raio * 0.55
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "scale", Vector3.ONE * raio, duracao).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "rotation:y", giro - 0.5, duracao)
	tw.tween_property(mat, "albedo_color:a", 0.0, duracao).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)


## Meia-lua no plano XZ, virada para -Z: grossa no meio, fina nas pontas.
static func _criar_malha() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in PASSOS:
		var a0: float = lerpf(-ABERTURA, ABERTURA, float(i) / PASSOS)
		var a1: float = lerpf(-ABERTURA, ABERTURA, float(i + 1) / PASSOS)
		var e0: Vector3 = _ponto(a0, 1.0)
		var e1: Vector3 = _ponto(a1, 1.0)
		var i0: Vector3 = _ponto(a0, 1.0 - 0.42 * cos(a0 / ABERTURA * PI / 2.0))
		var i1: Vector3 = _ponto(a1, 1.0 - 0.42 * cos(a1 / ABERTURA * PI / 2.0))
		for v: Vector3 in [e0, e1, i1, e0, i1, i0]:
			st.add_vertex(v)
	return st.commit()


static func _ponto(angulo: float, raio: float) -> Vector3:
	return Vector3(sin(angulo) * raio, 0.0, -cos(angulo) * raio)
