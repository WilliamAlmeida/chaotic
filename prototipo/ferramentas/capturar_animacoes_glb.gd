extends Node
## Folha de poses das animações de uma criatura com modelo GLB (ModeloGlb): para cada clipe, quadros poses
## igualmente espaçadas, vistas de três quartos, numa grade (uma linha por clipe). Sai em duas folhas de
## 6 clipes: <id>-animacoes-1.webp, -2 e -3 (a terceira com os clipes de vida: recuo, vitória e esperas). Rodar sem
## --headless:
##   godot --path prototipo res://ferramentas/capturar_animacoes_glb.tscn -- --id=fumarel --pasta=C:/.../evidence
## Com --proprios, a folha é só dos clipes próprios de habilidade (clipe_NNN), em 8 poses: <id>-clipes-1.webp.

const CELULA := Vector2i(320, 250)
const QUADROS_PROPRIOS := 8
const CLIPES_POR_FOLHA := 6
const FUNDO := Color("#2b3442")
const ORDEM := ["parado", "andar", "correr", "atacar", "conjurar", "investida", "salto", "esquiva", "cantar", "dano",
	"atordoado", "derrota", "recuo", "vitoria", "espera_olhar", "espera_sacudir"]

var _pasta := ""
var _id := "fumarel"
var _proprios := false
var _vp: SubViewport


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--id="):
			_id = arg.get_slice("=", 1)
		elif arg == "--proprios":
			_proprios = true
	DirAccess.make_dir_recursive_absolute(_pasta)
	var m: MonstroDados = Dados.monstro(StringName(_id))
	var modelo := m.cena.instantiate() as ModeloGlb
	if modelo == null:
		push_error("a criatura %s não usa ModeloGlb" % _id)
		get_tree().quit(1)
		return
	_montar_estudio(m.escala)
	modelo.escala_base = m.escala
	_vp.add_child(modelo)
	modelo.arvore.active = false
	var clipes: Array = ORDEM.filter(func(n: String) -> bool: return modelo.animacoes.has_animation(n))
	var quadros := 6
	if _proprios:
		quadros = QUADROS_PROPRIOS
		clipes = Array(modelo.animacoes.get_animation_list()).filter(func(n: String) -> bool: return n.begins_with("clipe_"))
		clipes.sort()
	var folha: Image
	for i in clipes.size():
		if i % CLIPES_POR_FOLHA == 0:
			folha = Image.create(CELULA.x * quadros, CELULA.y * mini(CLIPES_POR_FOLHA, clipes.size() - i), false, Image.FORMAT_RGBA8)
			folha.fill(FUNDO)
		var nome: String = clipes[i]
		var duracao := modelo.animacoes.get_animation(nome).length
		for q in quadros:
			modelo.animacoes.play(nome)
			modelo.animacoes.seek(duracao * float(q) / float(quadros - 1) * 0.999, true)
			modelo.animacoes.pause()
			for _k in 3:
				await RenderingServer.frame_post_draw
			var imagem := _vp.get_texture().get_image()
			imagem.convert(Image.FORMAT_RGBA8)
			folha.blit_rect(imagem, Rect2i(Vector2i.ZERO, CELULA), Vector2i(CELULA.x * q, CELULA.y * (i % CLIPES_POR_FOLHA)))
		print("[animacoes] %s (%.2f s)" % [nome, duracao])
		if i % CLIPES_POR_FOLHA == CLIPES_POR_FOLHA - 1 or i == clipes.size() - 1:
			var caminho := _pasta.path_join("%s-%s-%d.png" % [_id, "clipes" if _proprios else "animacoes", i / CLIPES_POR_FOLHA + 1])
			folha.save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
			print("[animacoes] ", caminho)
	get_tree().quit()


func _montar_estudio(escala: float) -> void:
	_vp = SubViewport.new()
	_vp.size = CELULA
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = FUNDO
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.62, 0.6, 0.75)
	ambiente.ambient_light_energy = 0.55
	var mundo := WorldEnvironment.new()
	mundo.environment = ambiente
	_vp.add_child(mundo)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-40, 150, 0)
	luz.light_energy = 1.15
	_vp.add_child(luz)
	# Chão: uma linha fina para ver se as patas afundam ou flutuam.
	var chao := MeshInstance3D.new()
	var plano := BoxMesh.new()
	plano.size = Vector3(8, 0.01, 8) * escala
	chao.mesh = plano
	chao.position.y = -0.005
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#3b4656")
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	chao.material_override = mat
	_vp.add_child(chao)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.0 * escala
	_vp.add_child(camera)
	# De três quartos, pela frente-direita da criatura (a frente do jogo é -Z).
	camera.position = Vector3(-6, 2.2, -5) * escala
	camera.look_at(Vector3(0, 0.75, 0.1) * escala, Vector3.UP)
