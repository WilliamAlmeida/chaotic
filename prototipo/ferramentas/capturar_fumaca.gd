extends Node
## Evidência da fumaça viva (shaders/onda_fumaca.gdshaderinc): o Fumarel tocando "parado" e 6 quadros seguidos a cada
## 0,2 s, de três quartos e de perto (juba e chama da cauda), numa tira <id>-fumaca-parado.webp; também salva os
## quadros soltos (<id>-fumaca-N.png) para montar um GIF. Rodar sem --headless:
##   godot --path prototipo res://ferramentas/capturar_fumaca.tscn -- --id=fumarel --pasta=C:/.../evidence

const CELULA := Vector2i(640, 520)
const QUADROS := 6
const INTERVALO := 0.2
const FUNDO := Color("#2b3442")

var _pasta := ""
var _id := "fumarel"
var _vp: SubViewport


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--id="):
			_id = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(_pasta)
	var m: MonstroDados = Dados.monstro(StringName(_id))
	var modelo := m.cena.instantiate() as ModeloGlb
	_montar_estudio(m.escala)
	modelo.escala_base = m.escala
	_vp.add_child(modelo)
	modelo.arvore.active = false
	# Pose congelada no "parado": o que mexe entre os quadros é só a fumaça (shader), não o clipe.
	modelo.animacoes.play(&"parado")
	modelo.animacoes.seek(0.0, true)
	modelo.animacoes.pause()
	for _k in 10:
		await RenderingServer.frame_post_draw
	var tira := Image.create(CELULA.x * QUADROS, CELULA.y, false, Image.FORMAT_RGBA8)
	for q in QUADROS:
		await get_tree().create_timer(INTERVALO).timeout
		await RenderingServer.frame_post_draw
		var imagem := _vp.get_texture().get_image()
		imagem.convert(Image.FORMAT_RGBA8)
		imagem.save_png(_pasta.path_join("%s-fumaca-%d.png" % [_id, q + 1]))
		tira.blit_rect(imagem, Rect2i(Vector2i.ZERO, CELULA), Vector2i(CELULA.x * q, 0))
	var caminho := _pasta.path_join("%s-fumaca-parado.png" % _id)
	tira.save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
	print("[fumaca] ", caminho)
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
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.9 * escala
	_vp.add_child(camera)
	camera.position = Vector3(-6, 2.8, -2.5) * escala
	camera.look_at(Vector3(0, 0.95, 0.15) * escala, Vector3.UP)
