class_name TelegrafoLinha
extends Node3D
## Aviso em faixa no chão (cena telegrafo_linha.tscn): por onde a investida ou o projétil vai passar, com a largura
## e o comprimento exatos do golpe. Enche do começo ao fim até o golpe sair; o desenho (setas, pauta, ondas...)
## vem do VisualPoder. Com `ponta` >= 0 ganha um realce SÓ VISUAL para quem recebe o golpe (seta e anel pulsando
## onde a faixa chega no alvo, e um halo pulsante mais largo em volta da faixa): de frente, na câmera do alvo, a
## faixa fina do projétil quase some. A área de acerto continua sendo a largura e o comprimento do golpe; o halo não
## é área de acerto.

const P := preload("res://scripts/efeitos/pecas_efeito.gd")

@onready var _faixa: MeshInstance3D = $Faixa


func iniciar(direcao: Vector3, comprimento: float, largura: float, cor: Color, duracao: float,
		vis: VisualPoder = null, ponta := -1.0) -> void:
	direcao.y = 0.0
	if direcao.length() > 0.01:
		rotation.y = atan2(-direcao.x, -direcao.z)
	var cores: Array[Color] = EfeitoPoder.cores_aviso(vis.cor1(cor) if vis else cor,
		vis.cor2(cor) if vis else cor.lightened(0.35))
	var c1: Color = cores[0]
	var c2: Color = cores[1]
	var estilo: StringName = &"setas"
	if vis and vis.aviso in EfeitoPoder.ESTILOS_FAIXA:
		estilo = vis.aviso
	var mat := PecasEfeito.mat_chao(c1, c2, estilo, 1)
	mat.set_shader_parameter("metros", Vector2(largura, comprimento))
	mat.set_shader_parameter("preenchimento", 0.02)
	mat.set_shader_parameter("largura_borda", clampf(0.12 / maxf(largura * 0.5, 0.1), 0.06, 0.4))
	_faixa.material_override = mat
	_faixa.scale = Vector3(largura, 1.0, comprimento)
	_faixa.position = Vector3(0.0, 0.0, -comprimento / 2.0)
	if ponta >= 0.0:
		_realcar(minf(ponta, comprimento), largura, comprimento, c1, c2)
	var tw: Tween = create_tween()
	tw.tween_method(func(f: float) -> void: mat.set_shader_parameter("preenchimento", f), 0.02, 1.0, maxf(duracao, 0.05))
	tw.tween_callback(queue_free)


## Realce só visual (não muda a área de acerto): halo largo pulsante em volta da faixa e, a `ponta` metros do
## começo (onde está o alvo), uma seta apontando para ele e um anel que pulsa.
func _realcar(ponta: float, largura: float, comprimento: float, c1: Color, c2: Color) -> void:
	var halo_mat := P.mat_chao(c1, c2, &"padrao", 1)
	halo_mat.set_shader_parameter("metros", Vector2(largura + 1.0, comprimento))
	halo_mat.set_shader_parameter("preenchimento", 0.0)
	halo_mat.set_shader_parameter("largura_borda", 0.18)
	halo_mat.set_shader_parameter("alfa", 0.35)
	var halo := P.malha_em(self, P.malha(&"faixa"), halo_mat, Vector3(0, -0.01, -comprimento / 2.0),
		Vector3(largura + 1.0, 1.0, comprimento))
	halo.name = "HaloVisual"
	var pulso := create_tween().set_loops()
	pulso.tween_method(func(a: float) -> void: halo_mat.set_shader_parameter("alfa", a), 0.3, 0.85, 0.12)
	pulso.tween_method(func(a: float) -> void: halo_mat.set_shader_parameter("alfa", a), 0.85, 0.3, 0.12)
	var tam: float = maxf(1.3, largura * 2.5)
	var seta_mat := P.mat_energia(c1, Color.WHITE, 0.95, 1.4)
	seta_mat.next_pass = Efeitos.material_contorno(2.2)
	# A seta (leque estreito) tem a ponta no alvo e abre para trás, de onde o golpe vem.
	var seta := P.malha_em(self, P.malha(&"seta"), seta_mat, Vector3(0, 0.03, -ponta), Vector3.ONE * tam,
		Basis(Vector3.UP, PI))
	seta.name = "SetaVisual"
	var anel_mat := P.mat_energia(c2, c1, 0.95, 1.5)
	var anel := P.malha_em(self, P.malha(&"anel"), anel_mat, Vector3(0, 0.05, -ponta), Vector3.ONE * tam * 0.6)
	anel.name = "AnelVisual"
	var bate := create_tween().set_loops()
	bate.tween_property(anel, "scale", Vector3.ONE * tam * 0.95, 0.12)
	bate.tween_property(anel, "scale", Vector3.ONE * tam * 0.6, 0.12)
	var bate_seta := create_tween().set_loops()
	bate_seta.tween_property(seta, "position:y", 0.25, 0.12)
	bate_seta.tween_property(seta, "position:y", 0.03, 0.12)
