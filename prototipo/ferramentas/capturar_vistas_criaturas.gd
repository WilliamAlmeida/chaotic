extends Node
## Folha de referência das criaturas: para cada espécie do catálogo, salva a vista de frente, do lado (direito)
## e de costas em câmera ortográfica, com a mesma luz nas três (o modelo gira, a câmera fica parada), e uma
## foto do elenco inteiro lado a lado na mesma escala. Usada por design/conteudo/criaturas-modelos.md.
## Rodar sem --headless (o renderer GL Compatibility precisa de janela):
##   godot --path prototipo res://ferramentas/capturar_vistas_criaturas.tscn -- --pasta=C:/.../criaturas
## Sem --pasta, salva em res://capturas/criaturas. Com --id=<id>, só aquela espécie (sem o elenco). Com --silhueta,
## tudo em preto chapado (confere se cada silhueta se reconhece sozinha); use outra --pasta, os nomes são os mesmos.

const TAMANHO := Vector2i(720, 720)
const FUNDO := Color("#2b3442")
## Nome do arquivo → rotação do modelo em Y (a frente do modelo aponta para -Z, para a câmera).
const VISTAS := {"frente": 0.0, "lado": 90.0, "costas": 180.0}
## Folga em volta do modelo no enquadramento.
const MARGEM := 1.18

var _pasta := ""
var _so_id := ""
var _silhueta := false
var _vp: SubViewport
var _camera: Camera3D
var _pivo: Node3D


func _ready() -> void:
	_pasta = ProjectSettings.globalize_path("res://capturas/criaturas")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pasta="):
			_pasta = arg.get_slice("=", 1)
		elif arg.begins_with("--id="):
			_so_id = arg.get_slice("=", 1)
		elif arg == "--silhueta":
			_silhueta = true
	DirAccess.make_dir_recursive_absolute(_pasta)
	_montar_estudio()
	var lista: Array = Dados.catalogo.monstros.duplicate()
	lista.sort_custom(func(a: MonstroDados, b: MonstroDados) -> bool: return a.id < b.id)
	if _so_id != "":
		lista = lista.filter(func(m: MonstroDados) -> bool: return String(m.id) == _so_id)
	for m: MonstroDados in lista:
		await _capturar(m)
	if _so_id == "":
		await _capturar_elenco(lista)
	print("[vistas] %d criaturas salvas em %s" % [lista.size(), _pasta])
	get_tree().quit()


func _montar_estudio() -> void:
	_vp = SubViewport.new()
	_vp.size = TAMANHO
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
	# Mesma luz do retrato das cartas (retrato_monstro.tscn): vem da frente, um pouco de cima e da esquerda.
	var luz := DirectionalLight3D.new()
	luz.transform = Transform3D(Basis(Vector3(-0.9396926, 0.19617471, -0.2801665), Vector3(0, 0.81915206, 0.57357645),
		Vector3(0.34202015, 0.53898555, -0.76975113)), Vector3.ZERO)
	luz.light_energy = 1.15
	_vp.add_child(luz)
	_pivo = Node3D.new()
	_vp.add_child(_pivo)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_vp.add_child(_camera)


func _capturar(m: MonstroDados) -> void:
	var modelo: ModeloMonstro = m.cena.instantiate()
	modelo.escala_base = m.escala
	_pivo.add_child(modelo)
	_pintar_silhueta(modelo)
	modelo.set_process(false)  # pose parada: sem órbita nem bater de asas entre as vistas
	await _quadros(3)
	var caixa := _caixa(modelo)
	var largura := maxf(caixa.size.x, caixa.size.z)
	_enquadrar(caixa.get_center(), maxf(caixa.size.y, largura) * MARGEM, 20.0)
	# Tira com as três vistas lado a lado (frente | lado | costas), além de cada vista em arquivo próprio.
	var tira := Image.create(TAMANHO.x * VISTAS.size(), TAMANHO.y, false, Image.FORMAT_RGBA8)
	var i := 0
	for nome: String in VISTAS:
		_pivo.rotation_degrees.y = VISTAS[nome]
		await _quadros(4)
		var imagem := _salvar("%s-%s.png" % [m.id, nome])
		imagem.convert(Image.FORMAT_RGBA8)
		tira.blit_rect(imagem, Rect2i(Vector2i.ZERO, TAMANHO), Vector2i(TAMANHO.x * i, 0))
		i += 1
	tira.save_webp(Captura.webp(_pasta.path_join("%s-vistas.png" % m.id)), true, Captura.QUALIDADE)
	_pivo.rotation_degrees.y = 0.0
	modelo.queue_free()
	await _quadros(1)


## Todas as espécies de frente, lado a lado e na mesma escala (compara tamanho e silhueta).
func _capturar_elenco(lista: Array) -> void:
	_vp.size = Vector2i(2400, 380)
	var x := 0.0
	var total := AABB()
	for i in lista.size():
		var m: MonstroDados = lista[lista.size() - 1 - i]  # a câmera olha de frente: +X fica à esquerda
		var modelo: ModeloMonstro = m.cena.instantiate()
		modelo.escala_base = m.escala
		_pivo.add_child(modelo)
		_pintar_silhueta(modelo)
		modelo.set_process(false)
		await _quadros(1)
		var caixa := _caixa(modelo)
		modelo.position.x = x - caixa.position.x
		x += caixa.size.x + 0.5
		await _quadros(1)
		total = _caixa(modelo) if i == 0 else total.merge(_caixa(modelo))
	var altura := maxf(total.size.y * MARGEM, total.size.x * MARGEM * float(_vp.size.y) / float(_vp.size.x))
	_enquadrar(total.get_center(), altura, 40.0)
	await _quadros(4)
	_salvar("elenco-frente.png")


## Com --silhueta: todas as malhas em preto chapado (depois do _ready do modelo, que põe o material toon).
func _pintar_silhueta(modelo: Node) -> void:
	if not _silhueta:
		return
	var preto := StandardMaterial3D.new()
	preto.albedo_color = Color.BLACK
	preto.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for no: Node in modelo.find_children("*", "MeshInstance3D", true, false):
		(no as MeshInstance3D).material_override = preto


func _enquadrar(centro: Vector3, tamanho: float, distancia: float) -> void:
	_camera.size = tamanho
	_camera.position = centro + Vector3(0, 0, -distancia)
	_camera.look_at(centro, Vector3.UP)
	_camera.far = distancia * 3.0


## Caixa global de todas as malhas do nó.
func _caixa(raiz: Node3D) -> AABB:
	var caixa := AABB()
	var primeira := true
	for no: Node in raiz.find_children("*", "VisualInstance3D", true, false):
		var v := no as VisualInstance3D
		if not v.visible:
			continue
		var global := v.global_transform * v.get_aabb()
		caixa = global if primeira else caixa.merge(global)
		primeira = false
	return caixa


func _quadros(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw


func _salvar(arquivo: String) -> Image:
	var caminho := _pasta.path_join(arquivo)
	var imagem := _vp.get_texture().get_image()
	imagem.save_webp(Captura.webp(caminho), true, Captura.QUALIDADE)
	print("[vistas] ", caminho)
	return imagem
