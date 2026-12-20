extends SceneTree
## Abissarca v2: captura no Godot com o toon + contorno do jogo (mesmo material que ModeloGlb liga: cor de vértice,
## brilho pelo alfa x1,8). Da esquerda para a direita: atual (abissarca.glb) de 3/4, v2 de frente, de lado, de 3/4 e de
## costas, todos no quadro 20 do clipe "parado". Rodar SEM --headless, de dentro de prototipo/:
##   godot --path . -s C:/.../assets/criaturas/abissarca/v2/build/06_godot.gd -- <saida.webp>

const FUNDO := Color("#2b3442")
const TAMANHO := Vector2i(3600, 800)

var _vp: SubViewport
var _quadro := 0
var _saida := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_saida = args[0] if args.size() > 0 else ProjectSettings.globalize_path("res://../production/qa/evidence/abissarca-v2-godot.webp")
	_vp = SubViewport.new()
	_vp.size = TAMANHO
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	var amb := Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = FUNDO
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.55, 0.55, 0.6)
	var we := WorldEnvironment.new()
	we.environment = amb
	_vp.add_child(we)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-40, 25, 0)
	_vp.add_child(luz)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.9
	cam.position = Vector3(0, 1.05, 8)
	_vp.add_child(cam)
	cam.current = true
	var atual := "res://modelos/abissarca/abissarca.glb"
	var v2 := "res://modelos/abissarca_v2/abissarca_v2.glb"
	for item in [[atual, -5.4, -35.0], [v2, -3.05, 0.0], [v2, -0.05, -90.0], [v2, 3.0, -35.0], [v2, 5.45, 180.0]]:
		_colocar(item[0], item[1], item[2])


## Cópia do material que Efeitos.material_toon(Color.WHITE, 0, true, 2.0, true) monta e ModeloGlb usa (brilho x1,8).
## Sem referenciar Efeitos/ModeloGlb: com -s os autoloads não sobem e os scripts que dependem deles não compilam.
func _material_toon() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/toon.gdshader")
	mat.set_shader_parameter("cor", Color.WHITE)
	var frio := Color(0.42, 0.4, 0.68)
	mat.set_shader_parameter("cor_sombra", Color(lerpf(0.55, frio.r, 0.5), lerpf(0.55, frio.g, 0.5),
		lerpf(0.6, frio.b, 0.5)).lerp(Color.WHITE, 0.15))
	mat.set_shader_parameter("usar_cor_vertice", true)
	mat.set_shader_parameter("forca_brilho_vertice", 1.8)
	var contorno := ShaderMaterial.new()
	contorno.shader = load("res://shaders/contorno.gdshader")
	contorno.set_shader_parameter("espessura_px", 2.0)
	mat.next_pass = contorno
	return mat


func _colocar(caminho: String, x: float, giro: float) -> void:
	var no := (load(caminho) as PackedScene).instantiate() as Node3D
	no.position = Vector3(x, 0, 0)
	no.rotation_degrees.y = giro
	_vp.add_child(no)
	for m in no.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = _material_toon()
	var ap := no.find_children("*", "AnimationPlayer", true, false)
	if ap.size() > 0:
		var anim := ap[0] as AnimationPlayer
		anim.play(&"parado")
		anim.seek(20.0 / 30.0, true)
		anim.pause()


func _process(_delta: float) -> bool:
	_quadro += 1
	if _quadro == 12:
		var img := _vp.get_texture().get_image()
		print("salvo: ", img.save_webp(_saida, true, 0.9), " ", _saida)
		return true
	return false
