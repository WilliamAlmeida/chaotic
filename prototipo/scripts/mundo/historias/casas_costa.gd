class_name CasasCosta
extends LugarHistoria
## Três casas sobre estacas, na Costa das Marés, com a mesa posta para quem não veio e um barco pronto para sair. A concha guarda a
## resposta que nunca chegou às Encostas. Depois da lembrança, o farol acende e aponta para o horizonte.

const CONCHA := Vector3(5.6, 0.8, 1.7)
## O farol (mundo) e o facho dele.
const FAROL := Vector3(18, 28.5, 190)
const FACHO := 150.0


func _fala_de_chegada() -> StringName:
	return &"costa_chega"


func _preparar() -> void:
	leitura(Vector3(-0.3, 0.5, 1.6), "Olhar a mesa", "Mesa posta", "Seis pratos, seis almofadas. A comida virou areia, e ninguém tirou nada do lugar.")
	leitura(Vector3(-6.6, 0.2, 0.6), "Olhar o barco", "Barco pronto para sair", "Remos, vela enrolada, cobertas dobradas. Alguém ia buscar os convidados.")
	acao_em(CONCHA, "Encostar o ouvido na concha", lembrar, virou)


func atualizar() -> void:
	($Concha/Brilho as Node3D).visible = virou()
	_acender_farol(vista())


func acordar_concha() -> void:
	($Concha/Brilho as Node3D).visible = true
	Som.tocar(&"scan_concluido", to_global(CONCHA))
	falas.dizer(&"costa_concha", true)


func _acender_farol(sim: bool) -> void:
	var f := $Facho as Node3D
	f.visible = sim
	if not sim:
		return
	f.global_transform = Transform3D(Basis.IDENTITY, FAROL)
	if f.has_node(^"Cone"):
		return
	var cone := MeshInstance3D.new()
	cone.name = "Cone"
	var c := CylinderMesh.new()
	c.top_radius = 26.0
	c.bottom_radius = 1.6
	c.height = FACHO
	c.cap_top = false
	c.cap_bottom = false
	cone.mesh = c
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/salao_feixe.gdshader")
	m.set_shader_parameter(&"cor", Color(1.0, 0.93, 0.7))
	m.set_shader_parameter(&"altura", FACHO)
	m.set_shader_parameter(&"intensidade", 0.7)
	cone.material_override = m
	f.add_child(cone)
	# Deitado, para o mar aberto, um pouco de lado para ser visto da praia.
	cone.rotation = Vector3(0, 0, deg_to_rad(-82))
	cone.position = Vector3(FACHO * 0.5, 9.0, 12.0)


func _figuras() -> FigurasDeLuz:
	return FigurasRegioes.new()


func _tela_de_luz() -> Array:
	return [Vector3(0, 1.95, -1.3), 3.7, Vector3(-0.4, 0, 2.4), Vector3(0.8, 1.5, 2.2)]


func _alvos() -> Dictionary:
	var c := to_global(CONCHA)
	var rumo := atan2(-global_basis.z.x, -global_basis.z.z)
	return {&"objeto": func() -> Array: return [c, rumo]}
