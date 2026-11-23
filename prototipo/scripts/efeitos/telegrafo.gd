class_name Telegrafo
extends Node3D
## Aviso no chão (cena telegrafo.tscn): um disco do tamanho exato do golpe, com borda clara e filete escuro, que
## enche do centro até a borda no tempo do aviso. O desenho dentro (ondas, rachaduras, chamas, runa...) vem do
## VisualPoder; sem ele, o estilo padrão. Com `queda`, uma esfera desce do alto até o centro (área lançada sem
## VisualPoder; com ele, quem desenha a queda é o EfeitoPoder).

@onready var _disco: MeshInstance3D = $Disco


## raio e duracao são os do golpe e nunca mudam com o estilo.
func iniciar(cor: Color, raio: float, duracao: float, queda := false, vis: VisualPoder = null) -> void:
	var cores: Array[Color] = EfeitoPoder.cores_aviso(vis.cor1(cor) if vis else cor,
		vis.cor2(cor) if vis else cor.lightened(0.35))
	var c1: Color = cores[0]
	var c2: Color = cores[1]
	var estilo: StringName = vis.aviso if vis else &"padrao"
	var mat := PecasEfeito.mat_chao(c1, c2, estilo, 0)
	mat.set_shader_parameter("preenchimento", 0.02)
	mat.set_shader_parameter("largura_borda", clampf(0.22 / maxf(raio, 0.5), 0.035, 0.12))
	_disco.material_override = mat
	_disco.scale = Vector3(raio, 1.0, raio)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_method(func(f: float) -> void: mat.set_shader_parameter("preenchimento", f), 0.02, 1.0, maxf(duracao, 0.05))
	if queda and vis == null:
		var esfera: MeshInstance3D = MeshInstance3D.new()
		var malha: SphereMesh = SphereMesh.new()
		malha.radius = 0.45
		malha.height = 0.9
		esfera.mesh = malha
		esfera.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		esfera.material_override = Efeitos.material(cor.lightened(0.4), 3.0, 1.0, true)
		esfera.position = Vector3(0.0, 11.0, 0.0)
		add_child(esfera)
		tw.tween_property(esfera, "position:y", 0.3, duracao).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)
