extends Node
## Migração única: transforma os JSON de res://data e as construções em código do protótipo
## original em Resources (.tres) e cenas (.tscn) editáveis no Godot.
##
## Roda como cena (os scripts do jogo usam o autoload Dados, que não existe no modo --script):
##   godot --headless --path prototipo --import
##   godot --headless --path prototipo res://ferramentas/gerar_cenas.tscn
##
## Depois de gerado, o conteúdo vive nas cenas e nos .tres; este script fica só como
## registro de como eles nasceram (rodar de novo sobrescreve as edições feitas no editor).

const DATA := "res://data/"

var _contornos: Dictionary = {}


func _ready() -> void:
	_salvar_recurso(Catalogo.new(), "res://dados/catalogo.tres")  # o autoload Dados precisa existir
	_gerar_tema()
	_gerar_controles()
	_gerar_efeitos()
	_gerar_basicas()
	_gerar_cenario()
	var monstros := _ler("monstros")
	for m in monstros:
		_gerar_monstro(m)
	for e in _ler("equipamentos"):
		_gerar_equipamento(e)
	var locais := _ler("locais")
	for l in locais:
		_gerar_arena(l)
	_gerar_dados()
	_gerar_ui()
	_gerar_batalha()
	print("Migração concluída.")
	get_tree().quit()


# =====================================================================
# Utilitários
# =====================================================================

func _ler(nome: String) -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(DATA + nome + ".json"))


func _pascal(id: String) -> String:
	return id.to_pascal_case()


func _salvar_cena(raiz: Node, caminho: String) -> void:
	_possuir(raiz, raiz)
	var cena := PackedScene.new()
	var erro := cena.pack(raiz)
	assert(erro == OK, "pack falhou: " + caminho)
	_salvar_recurso(cena, caminho)
	raiz.free()


## Define o dono de todos os nós (sem entrar em cenas instanciadas, que já têm o seu).
func _possuir(no: Node, raiz: Node) -> void:
	for filho in no.get_children():
		if filho.owner == null:
			filho.owner = raiz
		if filho.scene_file_path == "":
			_possuir(filho, raiz)


func _salvar_recurso(recurso: Resource, caminho: String) -> void:
	DirAccess.make_dir_recursive_absolute(caminho.get_base_dir())
	var erro := ResourceSaver.save(recurso, caminho)
	assert(erro == OK, "falha ao salvar " + caminho)
	recurso.take_over_path(caminho)


func _no(tipo: Object, nome: String, pai: Node = null) -> Node:
	var no := tipo as Node
	no.name = nome
	if pai:
		pai.add_child(no)
	return no


## Material toon local à cena: cada instância ganha uma cópia (o flash de dano é individual).
func _toon(cor: Color, emissao := 0.0, contorno := true) -> ShaderMaterial:
	var mat := Efeitos.material_toon(cor, emissao, false)
	mat.resource_local_to_scene = true
	if contorno:
		mat.next_pass = _contorno()
	return mat


func _contorno(espessura := 2.2) -> ShaderMaterial:
	return Efeitos.material_contorno(espessura)


# =====================================================================
# Tema e controles (project.godot)
# =====================================================================

func _gerar_tema() -> void:
	var t := Theme.new()
	t.default_font = Tema.fonte("texto")
	t.default_font_size = 18
	t.set_color("font_color", "Label", Tema.TEXTO)
	var normal := Tema.caixa(Color(Tema.PAINEL, 0.92), Tema.MEDIO, 2, 8)
	normal.set_content_margin_all(10)
	var foco := Tema.caixa(Color(Tema.PAINEL.lightened(0.08), 0.95), Tema.OURO, 2, 8, Color(Tema.OURO, 0.35), 6)
	foco.set_content_margin_all(10)
	var pressionado := Tema.caixa(Tema.CARVAO, Tema.OURO, 2, 8)
	pressionado.set_content_margin_all(10)
	var desabilitado := Tema.caixa(Color(Tema.PAINEL, 0.5), Color(Tema.MEDIO, 0.5), 2, 8)
	desabilitado.set_content_margin_all(10)
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", foco)
	t.set_stylebox("focus", "Button", foco)
	t.set_stylebox("pressed", "Button", pressionado)
	t.set_stylebox("disabled", "Button", desabilitado)
	t.set_color("font_color", "Button", Tema.TEXTO)
	t.set_color("font_hover_color", "Button", Tema.OURO_CLARO)
	t.set_color("font_pressed_color", "Button", Tema.OURO)
	t.set_color("font_disabled_color", "Button", Color(Tema.TEXTO, 0.4))
	t.set_font("font", "Button", Tema.fonte("texto_negrito"))
	var trilho := Tema.caixa(Color(Tema.CARVAO, 0.6), Color(0, 0, 0, 0), 0, 4)
	var pegador := Tema.caixa(Tema.MEDIO, Color(0, 0, 0, 0), 0, 4)
	var pegador_foco := Tema.caixa(Tema.OURO_ESCURO, Color(0, 0, 0, 0), 0, 4)
	for barra in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", barra, trilho)
		t.set_stylebox("grabber", barra, pegador)
		t.set_stylebox("grabber_highlight", barra, pegador_foco)
		t.set_stylebox("grabber_pressed", barra, pegador_foco)

	# Variações usadas pelas cenas.
	t.set_type_variation("Banner", "Label")
	t.set_font("font", "Banner", Tema.fonte("titulo"))
	t.set_font_size("font_size", "Banner", 64)
	t.set_color("font_color", "Banner", Tema.OURO_CLARO)
	t.set_constant("outline_size", "Banner", 14)
	t.set_color("font_outline_color", "Banner", Color(0.08, 0.04, 0.02, 0.95))

	t.set_type_variation("BotaoLutar", "Button")
	var vermelho := Color("#8a1a14")
	t.set_font("font", "BotaoLutar", Tema.fonte("titulo"))
	t.set_font_size("font_size", "BotaoLutar", 50)
	t.set_stylebox("normal", "BotaoLutar", Tema.caixa(vermelho, Tema.OURO, 3, 16, Color(1.0, 0.3, 0.15, 0.45), 14))
	t.set_stylebox("hover", "BotaoLutar", Tema.caixa(vermelho.lightened(0.15), Tema.OURO_CLARO, 3, 16, Color(1.0, 0.45, 0.2, 0.7), 22))
	t.set_stylebox("pressed", "BotaoLutar", Tema.caixa(vermelho.darkened(0.3), Tema.OURO, 3, 16))
	t.set_stylebox("focus", "BotaoLutar", Tema.caixa(vermelho, Tema.OURO_CLARO, 3, 16))
	t.set_stylebox("disabled", "BotaoLutar", Tema.caixa(Color("#3a3a40"), Color("#6a6a70"), 3, 16))
	t.set_color("font_color", "BotaoLutar", Tema.OURO_CLARO)
	t.set_color("font_hover_color", "BotaoLutar", Color.WHITE)

	t.set_type_variation("Seta", "Button")
	t.set_font("font", "Seta", Tema.fonte("titulo"))
	t.set_font_size("font_size", "Seta", 64)
	t.set_color("font_color", "Seta", Tema.TEXTO)
	t.set_color("font_hover_color", "Seta", Tema.OURO)

	t.set_type_variation("PainelResultado", "PanelContainer")
	t.set_stylebox("panel", "PainelResultado", Tema.caixa(Color(Tema.CARVAO, 0.96), Tema.OURO, 3, 14, Color(Tema.OURO, 0.3), 18))
	_salvar_recurso(t, "res://ui/tema.tres")
	ProjectSettings.set_setting("gui/theme/custom", "res://ui/tema.tres")


func _gerar_controles() -> void:
	_acao("mover_frente", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]])
	_acao("mover_tras", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]])
	_acao("mover_esq", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_acao("mover_dir", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_acao("pular", [KEY_SPACE], [JOY_BUTTON_A])
	_acao("esquivar", [KEY_SHIFT], [JOY_BUTTON_B])
	_acao("ataque_basico", [KEY_J], [JOY_BUTTON_X], [], MOUSE_BUTTON_LEFT)
	_acao("carta_1", [KEY_1], [JOY_BUTTON_LEFT_SHOULDER])
	_acao("carta_2", [KEY_2], [JOY_BUTTON_Y])
	_acao("carta_3", [KEY_3], [JOY_BUTTON_RIGHT_SHOULDER])
	_acao("cantico", [KEY_Q], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	_acao("travar_camera", [KEY_TAB], [JOY_BUTTON_RIGHT_STICK])
	ProjectSettings.save()


func _acao(nome: String, teclas: Array, botoes: Array = [], eixos: Array = [], mouse: int = 0) -> void:
	var eventos := []
	for tecla in teclas:
		var ev := InputEventKey.new()
		ev.physical_keycode = tecla
		eventos.append(ev)
	for botao in botoes:
		var ev := InputEventJoypadButton.new()
		ev.button_index = botao
		eventos.append(ev)
	for par in eixos:
		var ev := InputEventJoypadMotion.new()
		ev.axis = par[0]
		ev.axis_value = par[1]
		eventos.append(ev)
	if mouse != 0:
		var ev := InputEventMouseButton.new()
		ev.button_index = mouse
		eventos.append(ev)
	ProjectSettings.set_setting("input/" + nome, {"deadzone": 0.35, "events": eventos})


# =====================================================================
# Efeitos, projétil, câmera e lutador
# =====================================================================

func _malha(nome: String, malha: Mesh, pai: Node, sem_sombra := true) -> MeshInstance3D:
	var mi: MeshInstance3D = _no(MeshInstance3D.new(), nome, pai)
	mi.mesh = malha
	if sem_sombra:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _gerar_efeitos() -> void:
	var explosao: Node3D = _no(Explosao.new(), "Explosao")
	var esfera := SphereMesh.new()
	esfera.radius = 1.0
	esfera.height = 2.0
	esfera.radial_segments = 20
	esfera.rings = 10
	_malha("Esfera", esfera, explosao)
	var anel := TorusMesh.new()
	anel.inner_radius = 0.86
	anel.outer_radius = 1.0
	anel.rings = 40
	anel.ring_segments = 6
	_malha("Anel", anel, explosao)
	_salvar_cena(explosao, "res://cenas/efeitos/explosao.tscn")

	var telegrafo: Node3D = _no(Telegrafo.new(), "Telegrafo")
	var disco := CylinderMesh.new()
	disco.top_radius = 1.0
	disco.bottom_radius = 1.0
	disco.height = 0.02
	disco.radial_segments = 40
	_malha("Disco", disco, telegrafo)
	var aro := TorusMesh.new()
	aro.inner_radius = 0.94
	aro.outer_radius = 1.0
	aro.rings = 48
	_malha("Anel", aro, telegrafo)
	_salvar_cena(telegrafo, "res://cenas/efeitos/telegrafo.tscn")

	var fantasma: MeshInstance3D = _no(Fantasma.new(), "Fantasma")
	var capsula := CapsuleMesh.new()
	capsula.radius = 0.45
	capsula.height = 2.0
	fantasma.mesh = capsula
	fantasma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_salvar_cena(fantasma, "res://cenas/efeitos/fantasma.tscn")

	var texto: Label3D = _no(TextoFlutuante.new(), "TextoFlutuante")
	texto.pixel_size = 0.006
	texto.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	texto.no_depth_test = true
	texto.outline_size = 16
	texto.outline_modulate = Color(0.05, 0.03, 0.08, 0.9)
	_salvar_cena(texto, "res://cenas/efeitos/texto_flutuante.tscn")


func _gerar_basicas() -> void:
	var projetil: Node3D = _no(Projetil.new(), "Projetil")
	var esfera := SphereMesh.new()
	esfera.radius = 0.35
	esfera.height = 0.7
	_malha("Malha", esfera, projetil)
	var luz: OmniLight3D = _no(OmniLight3D.new(), "Luz", projetil)
	luz.light_energy = 1.5
	luz.omni_range = 3.0
	_salvar_cena(projetil, "res://cenas/projetil.tscn")

	var camera: Node3D = _no(CameraOrbita.new(), "CameraOrbita")
	var cam: Camera3D = _no(Camera3D.new(), "Camera", camera)
	cam.fov = 70.0
	cam.position = Vector3(0.8, 0.0, 7.5)
	_salvar_cena(camera, "res://cenas/camera_orbita.tscn")

	var lutador: CharacterBody3D = _no(Lutador.new(), "Lutador")
	lutador.collision_layer = 2
	lutador.collision_mask = 1 | 2
	var col: CollisionShape3D = _no(CollisionShape3D.new(), "Colisao", lutador)
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.6
	capsula.height = 2.0
	capsula.resource_local_to_scene = true
	col.shape = capsula
	col.position.y = 1.0
	_no(Energia.new(), "Energia", lutador)
	_no(MaoCartas.new(), "Mao", lutador)
	_no(Cantico.new(), "Cantico", lutador)
	_no(Passivas.new(), "Passivas", lutador)
	var estados: MaquinaEstados = _no(MaquinaEstados.new(), "Estados", lutador)
	for nome in ["Livre", "Esquiva", "Acao", "Cantando", "Atordoado", "Derrotado"]:
		var estado := Node.new()
		estado.set_script(load("res://scripts/estados/estado_%s.gd" % nome.to_snake_case()))
		_no(estado, nome, estados)
	estados.inicial = estados.get_node("Livre")
	var bolha := SphereMesh.new()
	bolha.radius = 1.0
	bolha.height = 2.0
	var escudo := _malha("EscudoVisual", bolha, lutador)
	escudo.visible = false
	_salvar_cena(lutador, "res://cenas/lutador.tscn")


# =====================================================================
# Monstros (porta do antigo Lutador._construir_visual)
# =====================================================================

var _raiz: ModeloMonstro
var _ancoras: Dictionary = {}


func _gerar_monstro(m: Dictionary) -> void:
	var id: String = m["id"]
	if m.has("modelo"):
		_gerar_monstro_glb(m)
		return
	_raiz = ModeloMonstro.new()
	_raiz.name = _pascal(id)
	_raiz.forma = m.get("forma", "agil")
	var orbita: Node3D = _no(Node3D.new(), "Orbita", _raiz)
	_raiz.orbita = orbita
	var cor := Color(m.get("cor", "#888888"))
	var detalhe := Color(m.get("cor_detalhe", "#ffffff"))
	var escura := cor.darkened(0.3)
	var cabeca := Vector3.ZERO
	var raio_cabeca := 0.3
	match _raiz.forma:
		"robusto":
			_peca("Tronco", _caixa(Vector3(1.3, 1.2, 0.9)), cor, Vector3(0, 1.05, 0))
			cabeca = Vector3(0, 1.9, -0.15)
			raio_cabeca = 0.38
			_peca("Cabeca", _esfera(raio_cabeca), cor.darkened(0.08), cabeca)
			_peca("BracoDir", _capsula(0.3, 1.3), escura, Vector3(0.9, 1.0, -0.05))
			_peca("BracoEsq", _capsula(0.3, 1.3), escura, Vector3(-0.9, 1.0, -0.05))
			_peca("PernaDir", _caixa(Vector3(0.42, 0.6, 0.48)), cor.darkened(0.4), Vector3(0.35, 0.3, 0))
			_peca("PernaEsq", _caixa(Vector3(0.42, 0.6, 0.48)), cor.darkened(0.4), Vector3(-0.35, 0.3, 0))
			_ancoras = {"ombro": Vector3(0.78, 1.62, 0.0), "costas": Vector3(0, 1.3, 0.47),
				"peito": Vector3(0, 1.3, -0.47), "mao": Vector3(0.92, 0.35, -0.1), "quadril": Vector3(0, 0.75, 0.45)}
			_encaixes(Vector3(0.95, 0.5, -0.35), Vector3(-1.0, 0.9, -0.4), Vector3(0, 1.3, -0.5))
		"mistico":
			_peca("Tronco", _esfera(0.6), cor, Vector3(0, 1.3, 0))
			cabeca = Vector3(0, 1.45, -0.2)
			raio_cabeca = 0.45
			_peca("Base", _cone(0.45, 0.9), escura, Vector3(0, 0.55, 0), Vector3(180, 0, 0))
			_peca("BracoDir", _capsula(0.1, 0.7), escura, Vector3(0.62, 1.15, -0.1), Vector3(0, 0, 25))
			_peca("BracoEsq", _capsula(0.1, 0.7), escura, Vector3(-0.62, 1.15, -0.1), Vector3(0, 0, -25))
			_ancoras = {"ombro": Vector3(0.55, 1.6, 0.0), "costas": Vector3(0, 1.35, 0.52),
				"peito": Vector3(0, 1.2, -0.56), "mao": Vector3(0.72, 0.85, -0.15), "quadril": Vector3(0, 0.8, 0.35)}
			_encaixes(Vector3(0.8, 0.9, -0.25), Vector3(-0.8, 0.9, -0.25), Vector3(0, 1.0, -0.6))
		_:
			_peca("Tronco", _capsula(0.4, 1.3), cor, Vector3(0, 1.0, 0), Vector3(-12, 0, 0))
			cabeca = Vector3(0, 1.8, -0.2)
			raio_cabeca = 0.34
			_peca("Cabeca", _esfera(raio_cabeca), cor, cabeca)
			_peca("PernaDir", _capsula(0.13, 0.7), cor.darkened(0.25), Vector3(0.25, 0.3, 0))
			_peca("PernaEsq", _capsula(0.13, 0.7), cor.darkened(0.25), Vector3(-0.25, 0.3, 0))
			_peca("BracoDir", _capsula(0.1, 0.65), cor.darkened(0.1), Vector3(0.5, 1.05, -0.15), Vector3(-30, 0, 15))
			_peca("BracoEsq", _capsula(0.1, 0.65), cor.darkened(0.1), Vector3(-0.5, 1.05, -0.15), Vector3(-30, 0, -15))
			_ancoras = {"ombro": Vector3(0.42, 1.45, -0.05), "costas": Vector3(0, 1.2, 0.38),
				"peito": Vector3(0, 1.25, -0.42), "mao": Vector3(0.58, 0.72, -0.3), "quadril": Vector3(0, 0.8, 0.35)}
			_encaixes(Vector3(0.55, 0.8, -0.4), Vector3(-0.6, 0.95, -0.45), Vector3(0, 1.25, -0.45))
	_ancoras["cabeca"] = cabeca
	_ancoras["raio_cabeca"] = raio_cabeca

	for peca in m.get("pecas", []):
		_acessorio(str(peca), cor, detalhe, escura)

	# Olhos grandes e brilhantes (estilo anime), olhando para -Z (a frente do Godot).
	for lado in [-1.0, 1.0]:
		var sufixo := "Esq" if lado < 0 else "Dir"
		var olho := cabeca + Vector3(lado * raio_cabeca * 0.42, raio_cabeca * 0.15, -raio_cabeca * 0.8)
		_peca("Olho" + sufixo, _esfera(raio_cabeca * 0.27), Color(1, 1, 1), olho, Vector3.ZERO, 0.0, null, false)
		_peca("Pupila" + sufixo, _esfera(raio_cabeca * 0.15), Color(0.08, 0.05, 0.12), olho + Vector3(0, -0.01, -raio_cabeca * 0.17), Vector3.ZERO, 0.0, null, false)
		_peca("Brilho" + sufixo, _esfera(raio_cabeca * 0.05), Color(1, 1, 1), olho + Vector3(lado * 0.02, 0.04, -raio_cabeca * 0.3), Vector3.ZERO, 2.0, null, false)
	if orbita.get_child_count() == 0:
		_raiz.orbita = null
		orbita.free()
	_salvar_cena(_raiz, "res://cenas/monstros/%s.tscn" % id)


func _encaixes(mao_dir: Vector3, mao_esq: Vector3, peito: Vector3) -> void:
	_raiz.encaixe_mao_dir = _marcador("EncaixeMaoDir", mao_dir)
	_raiz.encaixe_mao_esq = _marcador("EncaixeMaoEsq", mao_esq)
	_raiz.encaixe_peito = _marcador("EncaixePeito", peito)


func _marcador(nome: String, pos: Vector3, pai: Node = null) -> Marker3D:
	var marcador: Marker3D = _no(Marker3D.new(), nome, pai if pai else _raiz)
	marcador.position = pos
	return marcador


## Acessórios de silhueta (lista "pecas" do monstro).
func _acessorio(tipo: String, cor: Color, detalhe: Color, escura: Color) -> void:
	var cabeca: Vector3 = _ancoras["cabeca"]
	var rc: float = _ancoras["raio_cabeca"]
	var ombro: Vector3 = _ancoras["ombro"]
	var costas: Vector3 = _ancoras["costas"]
	var peito: Vector3 = _ancoras["peito"]
	var mao: Vector3 = _ancoras["mao"]
	var quadril: Vector3 = _ancoras["quadril"]
	var orbita := _raiz.get_node("Orbita") as Node3D
	match tipo:
		"chifres":
			for s in [-1.0, 1.0]:
				_peca("Chifre" + _lado(s), _cone(0.12, 0.55), detalhe, cabeca + Vector3(s * rc * 0.55, rc * 0.85, 0.05), Vector3(0, 0, -s * 22))
		"chifres_frente":
			for s in [-1.0, 1.0]:
				_peca("Chifre" + _lado(s), _cone(0.1, 0.6), detalhe, cabeca + Vector3(s * rc * 0.5, rc * 0.55, -rc * 0.6), Vector3(-65, 0, -s * 12))
		"crista":
			var c := _peca("Crista", _cone(0.28, 0.8), detalhe, cabeca + Vector3(0, rc * 0.9, rc * 0.35), Vector3(40, 0, 0))
			c.scale = Vector3(0.3, 1, 1)
		"cauda":
			_peca("Cauda", _capsula(0.12, 1.1), escura, quadril + Vector3(0, 0.1, 0.3), Vector3(60, 0, 0))
			_peca("PontaCauda", _cone(0.15, 0.4), detalhe, quadril + Vector3(0, 0.45, 0.8), Vector3(60, 0, 0), 1.5)
		"cauda_cones":
			for i in 3:
				var r := 0.22 - i * 0.05
				_peca("Cauda%d" % (i + 1), _cone(r, 0.45), detalhe if i == 2 else escura, quadril + Vector3(0, -0.05 * i, 0.25 + 0.32 * i), Vector3(100, 0, 0), 1.2 if i == 2 else 0.0)
		"barbatanas_ombro":
			for s in [-1.0, 1.0]:
				var b := _peca("BarbatanaOmbro" + _lado(s), _cone(0.2, 0.75), detalhe, ombro * Vector3(s, 1, 1) + Vector3(0, 0.1, 0.15), Vector3(55, 0, -s * 20), 1.0)
				b.scale = Vector3(0.35, 1, 1)
		"barbatanas_braco":
			for s in [-1.0, 1.0]:
				var b := _peca("BarbatanaBraco" + _lado(s), _cone(0.18, 0.6), detalhe, mao * Vector3(s, 1, 1) + Vector3(s * 0.12, 0.3, 0.15), Vector3(50, 0, -s * 35))
				b.scale = Vector3(0.3, 1, 1)
		"placas_costas":
			for i in 3:
				_peca("PlacaCostas%d" % (i + 1), _cone(0.24 - i * 0.03, 0.5), detalhe, costas + Vector3(0, 0.32 * i - 0.25, 0.05), Vector3(70, 0, 0), 1.2)
		"punhos":
			for s in [-1.0, 1.0]:
				_peca("Punho" + _lado(s), _caixa(Vector3(0.42, 0.42, 0.42)), escura.darkened(0.1), mao * Vector3(s, 1, 1))
		"casco":
			var casco := _peca("Casco", _esfera(0.78), escura, costas + Vector3(0, 0.05, 0.15))
			casco.scale = Vector3(1.0, 0.85, 0.5)
			_peca("AroCasco", _torus(0.62, 0.72), detalhe, costas + Vector3(0, 0.05, 0.32), Vector3(90, 0, 0), 1.0)
		"ombreiras_cone":
			for s in [-1.0, 1.0]:
				_peca("Ombreira" + _lado(s), _cone(0.35, 0.55), detalhe, ombro * Vector3(s, 1, 1) + Vector3(0, 0.12, 0), Vector3(0, 0, -s * 55))
		"ombreiras_bloco":
			for s in [-1.0, 1.0]:
				_peca("Ombreira" + _lado(s), _caixa(Vector3(0.6, 0.42, 0.65)), escura, ombro * Vector3(s, 1, 1) + Vector3(s * 0.05, 0.12, 0))
		"ombreiras_esfera":
			for s in [-1.0, 1.0]:
				_peca("Ombreira" + _lado(s), _esfera(0.34), detalhe.darkened(0.2), ombro * Vector3(s, 1, 1) + Vector3(0, 0.08, 0))
		"ombreiras_inclinadas":
			for s in [-1.0, 1.0]:
				_peca("Ombreira" + _lado(s), _caixa(Vector3(0.5, 0.12, 0.42)), detalhe, ombro * Vector3(s, 1, 1) + Vector3(s * 0.08, 0.12, 0.05), Vector3(0, 0, -s * 28))
		"nucleo":
			_peca("Nucleo", _esfera(0.17), detalhe, peito + Vector3(0, 0, -0.04), Vector3.ZERO, 1.2, null, false)
		"ornamentos":
			for i in 3:
				var ang := TAU * i / 3.0
				var pos := Vector3(cos(ang) * 0.95, 1.55 + 0.2 * sin(ang * 2.0), sin(ang) * 0.95)
				_peca("Ornamento%d" % (i + 1), _esfera(0.12), detalhe, pos, Vector3.ZERO, 0.5, orbita)
				_peca("PontaOrnamento%d" % (i + 1), _cone(0.08, 0.25), detalhe, pos + Vector3(0, 0.22, 0), Vector3.ZERO, 0.5, orbita)
		"nos_perola":
			var i := 0
			for p in [Vector3(0, 0.2, 0), Vector3(0.22, 0.0, 0.02), Vector3(-0.22, 0.0, 0.02), Vector3(0.14, -0.22, 0.04), Vector3(-0.14, -0.22, 0.04)]:
				i += 1
				_peca("Perola%d" % i, _esfera(0.08), detalhe, peito + p, Vector3.ZERO, 0.8, null, false)
		"cristais":
			for i in 4:
				var ang := TAU * i / 4.0 + PI / 4.0
				_peca("Cristal%d" % (i + 1), _cone(0.11, 0.5), detalhe, Vector3(cos(ang) * 0.85, 1.75, sin(ang) * 0.85), Vector3(0, 0, 0), 0.6, orbita)
		"laminas_laterais":
			for s in [-1.0, 1.0]:
				var l := _peca("Lamina" + _lado(s), _cone(0.22, 1.0), detalhe, Vector3(s * 0.8, 1.25, 0.1), Vector3(0, 0, -s * 70), 1.2)
				l.scale = Vector3(1, 1, 0.3)
		"aureola":
			_peca("Aureola", _torus(0.4, 0.5), detalhe, cabeca + Vector3(0, rc + 0.35, 0.1), Vector3(15, 0, 0), 0.8, null, false)
		"manto":
			_peca("Manto", _cone(0.75, 1.05), escura.darkened(0.15), Vector3(0, 0.75, 0.05), Vector3(180, 0, 0))
		"asas":
			for s in [-1.0, 1.0]:
				var pivo: Node3D = _no(Node3D.new(), "Asa" + _lado(s), _raiz)
				pivo.position = costas + Vector3(s * 0.18, 0.25, 0.05)
				_raiz.asas.append(pivo)
				var asa := _peca("Membrana", _cone(0.5, 1.5), detalhe, Vector3(s * 0.75, 0.05, 0.1), Vector3(0, 0, -s * 90), 0.4, pivo)
				asa.scale = Vector3(1, 1, 0.14)
				var pena := _peca("Pena", _cone(0.32, 1.1), cor, Vector3(s * 0.6, -0.25, 0.14), Vector3(0, 0, -s * 115), 0.0, pivo)
				pena.scale = Vector3(1, 1, 0.12)


func _lado(s: float) -> String:
	return "Esq" if s < 0.0 else "Dir"


func _peca(nome: String, malha: Mesh, cor: Color, pos: Vector3, rot_graus := Vector3.ZERO, emissao := 0.0, pai: Node3D = null, contorno := true) -> MeshInstance3D:
	var mi: MeshInstance3D = _no(MeshInstance3D.new(), nome, pai if pai else _raiz)
	mi.mesh = malha
	mi.material_override = _toon(cor, emissao, contorno)
	mi.position = pos
	mi.rotation_degrees = rot_graus
	return mi


func _esfera(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m


func _capsula(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = maxf(h, r * 2.0)
	return m


func _caixa(tamanho: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = tamanho
	return m


func _cone(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = r
	m.height = h
	return m


func _torus(interno: float, externo: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = interno
	m.outer_radius = externo
	return m


## Monstro com modelo importado: instancia o GLB, prende os encaixes nos ossos e monta a AnimationTree.
func _gerar_monstro_glb(m: Dictionary) -> void:
	var id: String = m["id"]
	var raiz := ModeloGlb.new()
	raiz.name = _pascal(id)
	raiz.forma = m.get("forma", "agil")
	# Modelos importados são mais esguios que os procedurais: o retrato enquadra mais perto.
	raiz.distancia_retrato = 0.72
	raiz.altura_retrato = 1.08
	var glb: Node3D = (load(m["modelo"]) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	glb.name = "Malha"
	# Os modelos olham para +Z (padrão glTF); no jogo a frente é -Z.
	glb.rotation.y = PI
	raiz.add_child(glb)
	glb.owner = raiz
	raiz.set_editable_instance(glb, true)

	var esqueleto: Skeleton3D = glb.find_children("*", "Skeleton3D", true, false)[0]
	var ossos: Dictionary = m.get("ossos", {})
	raiz.encaixe_mao_dir = _encaixe_osso(raiz, esqueleto, ossos.get("mao_dir", "Hand.R"), "EncaixeMaoDir", Vector3(0, -0.07, 0.02))
	raiz.encaixe_mao_esq = _encaixe_osso(raiz, esqueleto, ossos.get("mao_esq", "Hand.L"), "EncaixeMaoEsq", Vector3(0, -0.07, 0.02))
	raiz.encaixe_peito = _encaixe_osso(raiz, esqueleto, ossos.get("peito", "Chest"), "EncaixePeito", Vector3(0, 0.08, -0.16))

	var player: AnimationPlayer = glb.find_children("*", "AnimationPlayer", true, false)[0]
	raiz.animacoes = player
	var arvore: AnimationTree = _no(AnimationTree.new(), "Animacoes", raiz)
	arvore.anim_player = NodePath("../Malha/" + str(glb.get_path_to(player)))
	var blend := AnimationNodeBlendTree.new()
	var transicao := AnimationNodeTransition.new()
	transicao.xfade_time = 0.12
	transicao.allow_transition_to_self = true
	var nomes := ["parado"]
	for nome in player.get_animation_list():
		if nome != "parado" and nome != "RESET":
			nomes.append(nome)
	transicao.input_count = nomes.size()
	for i in nomes.size():
		transicao.set_input_name(i, nomes[i])
		var clipe := AnimationNodeAnimation.new()
		clipe.animation = nomes[i]
		blend.add_node(nomes[i], clipe, Vector2(0, i * 120))
	blend.add_node("estado", transicao, Vector2(400, 300))
	for i in nomes.size():
		blend.connect_node("estado", i, nomes[i])
	blend.add_node("velocidade", AnimationNodeTimeScale.new(), Vector2(650, 300))
	blend.connect_node("velocidade", 0, "estado")
	blend.connect_node("output", 0, "velocidade")
	arvore.tree_root = blend
	arvore.active = true
	raiz.arvore = arvore
	_salvar_cena(raiz, "res://cenas/monstros/%s.tscn" % id)


## Encaixe preso a um osso. A orientação é corrigida para que, na pose de descanso,
## o equipamento fique igual ao dos modelos procedurais (frente = -Z do monstro).
func _encaixe_osso(raiz: Node3D, esqueleto: Skeleton3D, osso: String, nome: String, deslocamento: Vector3) -> Node3D:
	var indice := esqueleto.find_bone(osso)
	assert(indice >= 0, "osso não encontrado: " + osso)
	var anexo: BoneAttachment3D = _no(BoneAttachment3D.new(), "Osso" + nome.trim_prefix("Encaixe"), esqueleto)
	anexo.bone_name = osso
	anexo.owner = raiz
	var do_esqueleto := Transform3D()
	var no: Node = esqueleto
	while no != null and no != raiz:
		do_esqueleto = (no as Node3D).transform * do_esqueleto
		no = no.get_parent()
	var base_osso := (do_esqueleto * esqueleto.get_bone_global_rest(indice)).basis
	var encaixe: Marker3D = _no(Marker3D.new(), nome, anexo)
	encaixe.owner = raiz
	encaixe.transform = Transform3D(base_osso.inverse(), base_osso.inverse() * deslocamento)
	return encaixe


# =====================================================================
# Equipamentos (porta do antigo Lutador._criar_equipamento)
# =====================================================================

func _gerar_equipamento(e: Dictionary) -> void:
	var raiz: Node3D = _no(Node3D.new(), _pascal(e["id"]))
	_raiz = null
	var cor := Color(e.get("cor", "#cccccc"))
	match str(e.get("modelo", "")):
		"espada":
			var espada: Node3D = _no(Node3D.new(), "Espada", raiz)
			espada.rotation_degrees = Vector3(-65, 0, 0)
			_peca_em("Lamina", _caixa(Vector3(0.1, 1.3, 0.22)), cor, Vector3(0, 0.8, 0), Vector3.ZERO, 1.0, espada)
			_peca_em("Guarda", _caixa(Vector3(0.5, 0.08, 0.14)), Color(0.85, 0.75, 0.3), Vector3(0, 0.12, 0), Vector3.ZERO, 0.0, espada)
			_peca_em("Cabo", _caixa(Vector3(0.08, 0.3, 0.08)), Color(0.25, 0.15, 0.1), Vector3(0, -0.08, 0), Vector3.ZERO, 0.0, espada)
		"escudo":
			var disco := CylinderMesh.new()
			disco.top_radius = 0.55
			disco.bottom_radius = 0.55
			disco.height = 0.1
			_peca_em("Disco", disco, cor, Vector3.ZERO, Vector3(90, 0, 0), 0.2, raiz)
			_peca_em("Umbo", _esfera(0.15), Color(0.95, 0.9, 0.8), Vector3(0, 0, -0.08), Vector3.ZERO, 0.5, raiz)
		"amuleto":
			_peca_em("Aro", _torus(0.12, 0.2), Color(0.9, 0.8, 0.4), Vector3.ZERO, Vector3(90, 0, 0), 0.0, raiz)
			_peca_em("Gema", _esfera(0.13), cor, Vector3(0, 0, -0.05), Vector3.ZERO, 2.5, raiz, false)
	_salvar_cena(raiz, "res://cenas/equipamentos/%s.tscn" % e["id"])


func _peca_em(nome: String, malha: Mesh, cor: Color, pos: Vector3, rot_graus: Vector3, emissao: float, pai: Node3D, contorno := true) -> MeshInstance3D:
	var mi: MeshInstance3D = _no(MeshInstance3D.new(), nome, pai)
	mi.mesh = malha
	mi.material_override = _toon(cor, emissao, contorno)
	mi.position = pos
	mi.rotation_degrees = rot_graus
	return mi


# =====================================================================
# Arenas (porta do antigo Batalha._criar_ambiente/_criar_arena)
# =====================================================================

## Obstáculo e perigo: cenas de um nó (@tool), instanciadas e configuradas nas arenas.
func _gerar_cenario() -> void:
	_salvar_cena(_no(Obstaculo.new(), "Obstaculo"), "res://cenas/cenario/obstaculo.tscn")
	_salvar_cena(_no(Perigo.new(), "Perigo"), "res://cenas/cenario/perigo.tscn")


func _gerar_arena(l: Dictionary) -> void:
	var raiz: Node3D = _no(Arena.new(), _pascal(l["id"]))
	var horizonte := Color(l["cor_ceu_horizonte"])
	var cor_chao := Color(l["cor_chao"])

	var ceu_mat := ProceduralSkyMaterial.new()
	ceu_mat.sky_top_color = Color(l["cor_ceu_topo"])
	ceu_mat.sky_horizon_color = horizonte
	ceu_mat.ground_horizon_color = horizonte
	ceu_mat.ground_bottom_color = cor_chao.darkened(0.6)
	var ceu := Sky.new()
	ceu.sky_material = ceu_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = horizonte
	env.fog_density = 0.004
	env.glow_enabled = true
	env.glow_intensity = 0.5
	var mundo: WorldEnvironment = _no(WorldEnvironment.new(), "Ambiente", raiz)
	mundo.environment = env
	var sol: DirectionalLight3D = _no(DirectionalLight3D.new(), "Sol", raiz)
	sol.light_color = Color(l["cor_luz"])
	sol.light_energy = 1.25
	sol.shadow_enabled = true
	sol.rotation_degrees = Vector3(-50, -35, 0)

	var chao: StaticBody3D = _no(StaticBody3D.new(), "Chao", raiz)
	var forma := CylinderShape3D.new()
	forma.radius = 21.5
	forma.height = 1.0
	var col: CollisionShape3D = _no(CollisionShape3D.new(), "Colisao", chao)
	col.shape = forma
	col.position.y = -0.5
	var malha := CylinderMesh.new()
	malha.top_radius = 21.5
	malha.bottom_radius = 22.5
	malha.height = 1.0
	malha.radial_segments = 64
	var mi := _malha("Malha", malha, chao, false)
	mi.material_override = Efeitos.material_toon(cor_chao, 0.0, false)
	mi.position.y = -0.5

	# Anel de pedras na borda (decoração).
	var borda: Node3D = _no(Node3D.new(), "Borda", raiz)
	var mat_borda := Efeitos.material_toon(cor_chao.lightened(0.25), 0.0, false)
	mat_borda.next_pass = _contorno()
	for i in 28:
		var ang := TAU * i / 28.0
		var bloco := BoxMesh.new()
		bloco.size = Vector3(1.0, 0.8 + 0.6 * absf(sin(i * 1.7)), 1.0)
		var b := _malha("Pedra%d" % (i + 1), bloco, borda, false)
		b.material_override = mat_borda
		b.position = Vector3(cos(ang) * 22.0, bloco.size.y / 2.0, sin(ang) * 22.0)
		b.rotation.y = -ang

	var obstaculos: Node3D = _no(Node3D.new(), "Obstaculos", raiz)
	var cena_obstaculo: PackedScene = load("res://cenas/cenario/obstaculo.tscn")
	var estilo := str(l.get("estilo_obstaculo", "rocha"))
	var n := 0
	for o in l.get("obstaculos", []):
		n += 1
		var obstaculo: Obstaculo = cena_obstaculo.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		obstaculo.name = "Obstaculo%d" % n
		obstaculo.position = Vector3(float(o[0]), 0.0, float(o[1]))
		obstaculo.raio = float(o[2])
		obstaculo.altura = float(o[3])
		obstaculo.estilo = estilo
		obstaculo.cor_rocha = cor_chao.lightened(0.15)
		obstaculos.add_child(obstaculo)

	var perigos: Node3D = _no(Node3D.new(), "Perigos", raiz)
	var cena_perigo: PackedScene = load("res://cenas/cenario/perigo.tscn")
	var contagem := {}
	for p in l.get("perigos", []):
		var tipo := str(p["tipo"])
		contagem[tipo] = int(contagem.get(tipo, 0)) + 1
		var x := float(p["x"])
		var z := float(p["z"])
		var perigo: Perigo = cena_perigo.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		perigo.name = "%s%d" % [_pascal(tipo), contagem[tipo]]
		perigo.position = Vector3(x, 0.0, z)
		perigo.tipo = tipo
		perigo.raio = float(p["raio"])
		perigo.cor_nevoa = horizonte.lightened(0.45)
		# Mesmas sementes do protótipo original (o capim e a névoa ficam iguais).
		perigo.semente = int(x * 1000 + z * 7) if tipo == "mato" else int(x * 31 + z * 17)
		perigos.add_child(perigo)
	_salvar_cena(raiz, "res://cenas/arenas/%s.tscn" % l["id"])


# =====================================================================
# Resources (.tres) e catálogo
# =====================================================================

func _gerar_dados() -> void:
	var catalogo := Catalogo.new()
	var faccoes := {}
	for f in _ler("faccoes"):
		var r := FaccaoDados.new()
		r.nome = f["nome"]
		r.lema = f["lema"]
		r.cor = Color(f["cor"])
		r.cor_escura = Color(f["cor_escura"])
		r.cor_clara = Color(f["cor_clara"])
		r.marca = f["marca"]
		_salvar_recurso(r, "res://dados/faccoes/%s.tres" % f["id"])
		faccoes[f["id"]] = r
		catalogo.faccoes.append(r)

	for a in _ler("ataques"):
		var r := AtaqueDados.new()
		r.nome = a["nome"]
		r.custo = int(a["custo"])
		r.arquetipo = a["arquetipo"]
		r.dano_base = float(a["dano_base"])
		var bonus: Dictionary[String, int] = {}
		for el in a.get("bonus_elemento", {}):
			bonus[el] = int(a["bonus_elemento"][el])
		r.bonus_elemento = bonus
		r.velocidade = float(a.get("velocidade", 0))
		r.tamanho = float(a.get("tamanho", 0))
		if a.has("condicao"):
			var c: Dictionary = a["condicao"]
			var cond := CondicaoDados.new()
			cond.tipo = c["tipo"]
			cond.atributo = c["atributo"]
			cond.valor = int(c.get("valor", 0))
			cond.margem = int(c.get("margem", 1))
			cond.efeito = c["efeito"]["tipo"]
			cond.efeito_valor = float(c["efeito"].get("valor", 0))
			r.condicao = cond
		_salvar_recurso(r, "res://dados/ataques/%s.tres" % a["id"])
		catalogo.ataques.append(r)

	for e in _ler("equipamentos"):
		var r := EquipamentoDados.new()
		r.nome = e["nome"]
		r.descricao = e["descricao"]
		r.cena = load("res://cenas/equipamentos/%s.tscn" % e["id"])
		r.modelo = e["modelo"]
		r.encaixe = e["socket"]
		r.cor = Color(e["cor"])
		var bonus: Dictionary[String, int] = {}
		for chave in e.get("passivo", {}):
			bonus[chave] = int(e["passivo"][chave])
		r.bonus_atributos = bonus
		r.elemento = e.get("elemento", "")
		_salvar_recurso(r, "res://dados/equipamentos/%s.tres" % e["id"])
		catalogo.equipamentos.append(r)

	for c in _ler("canticos"):
		var r := CanticoDados.new()
		r.nome = c["nome"]
		r.descricao = c["descricao"]
		r.faccao = faccoes[c["faccao"]]
		r.tipo = c["tipo"]
		r.valor = float(c["valor"])
		_salvar_recurso(r, "res://dados/canticos/%s.tres" % c["id"])
		catalogo.canticos.append(r)

	for m in _ler("monstros"):
		var r := MonstroDados.new()
		r.nome = m["nome"]
		r.descricao = m["descricao"]
		r.faccao = faccoes[m["faccao"]]
		r.cena = load("res://cenas/monstros/%s.tscn" % m["id"])
		r.escala = float(m.get("escala", 1.0))
		r.voa = bool(m.get("voa", false))
		r.cor = Color(m.get("cor", "#888888"))
		r.cor_detalhe = Color(m.get("cor_detalhe", "#ffffff"))
		for chave in ["agilidade", "forca", "mente", "animo"]:
			r.set(chave, int(m["atributos"][chave]))
		r.energia = int(m["energia"])
		var elementos: Array[String] = []
		elementos.assign(m["elementos"])
		r.elementos = elementos
		r.cargas_cantico = int(m.get("cargas_cantico", 0))
		r.passiva = m["passiva"]["tipo"]
		r.passiva_nome = m["passiva"]["nome"]
		r.passiva_descricao = m["passiva"]["descricao"]
		_salvar_recurso(r, "res://dados/monstros/%s.tres" % m["id"])
		catalogo.monstros.append(r)

	for l in _ler("locais"):
		var r := LocalDados.new()
		r.nome = l["nome"]
		r.descricao = l["descricao"]
		r.cena_arena = load("res://cenas/arenas/%s.tscn" % l["id"])
		r.iniciativa = l["iniciativa"]["atributo"]
		var mods: Dictionary[String, int] = {}
		for mod in l.get("modificadores", []):
			mods[mod["elemento"]] = int(mod["dano_bonus"])
		r.modificadores = mods
		r.vento = bool(l.get("vento", false))
		r.cor_chao = Color(l["cor_chao"])
		r.cor_ceu_topo = Color(l["cor_ceu_topo"])
		r.cor_ceu_horizonte = Color(l["cor_ceu_horizonte"])
		_salvar_recurso(r, "res://dados/locais/%s.tres" % l["id"])
		catalogo.locais.append(r)
	_salvar_recurso(catalogo, "res://dados/catalogo.tres")


# =====================================================================
# Interface
# =====================================================================

func _controle(nome: String, pai: Node, pos := Vector2.ZERO, tamanho := Vector2.ZERO, unico := false) -> Control:
	var c: Control = _no(Control.new(), nome, pai)
	c.position = pos
	c.size = tamanho
	c.custom_minimum_size = tamanho
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.unique_name_in_owner = unico
	return c


func _rotulo(nome: String, pai: Node, texto: String, fonte: String, tamanho: int, cor: Color, pos := Vector2.ZERO, unico := false) -> Label:
	var l: Label = _no(Label.new(), nome, pai)
	l.text = texto
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", Tema.fonte(fonte))
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.unique_name_in_owner = unico
	return l


## Posiciona um Control por âncora (0..1) + deslocamento em pixels da base 1920x1080.
func _ancorar(c: Control, ancora: Vector2, deslocamento: Vector2, tamanho: Vector2) -> void:
	c.anchor_left = ancora.x
	c.anchor_right = ancora.x
	c.anchor_top = ancora.y
	c.anchor_bottom = ancora.y
	c.offset_left = deslocamento.x
	c.offset_top = deslocamento.y
	c.offset_right = deslocamento.x + tamanho.x
	c.offset_bottom = deslocamento.y + tamanho.y


func _botao(nome: String, pai: Node, texto: String, pos: Vector2, tamanho: Vector2, unico := true) -> Button:
	var b: Button = _no(Button.new(), nome, pai)
	b.text = texto
	b.position = pos
	b.size = tamanho
	b.unique_name_in_owner = unico
	return b


func _gerar_ui() -> void:
	var carta: Control = _no(CartaVisual.new(), "Carta")
	carta.size = CartaVisual.BASE_RETRATO
	_salvar_cena(carta, "res://cenas/ui/carta.tscn")

	var retrato: SubViewport = _no(RetratoMonstro.new(), "RetratoMonstro")
	retrato.size = Vector2i(320, 320)
	retrato.transparent_bg = true
	retrato.own_world_3d = true
	retrato.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	retrato.msaa_3d = Viewport.MSAA_2X
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.6, 0.75)
	env.ambient_light_energy = 0.55
	var mundo: WorldEnvironment = _no(WorldEnvironment.new(), "Ambiente", retrato)
	mundo.environment = env
	var luz: DirectionalLight3D = _no(DirectionalLight3D.new(), "Luz", retrato)
	luz.rotation_degrees = Vector3(-35, 200, 0)
	luz.light_energy = 1.15
	_no(Node3D.new(), "Pivo", retrato)
	var cam: Camera3D = _no(Camera3D.new(), "Camera", retrato)
	cam.fov = 32.0
	_salvar_cena(retrato, "res://cenas/ui/retrato_monstro.tscn")

	var painel: Control = _no(PainelLutador.new(), "PainelLutador")
	painel.size = PainelLutador.TAMANHO
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r: RetratoMonstro = (load("res://cenas/ui/retrato_monstro.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	r.name = "Retrato"
	r.enquadramento = "rosto"
	r.size = Vector2i(256, 256)
	painel.add_child(r)
	_salvar_cena(painel, "res://cenas/ui/painel_lutador.tscn")

	_gerar_coluna()
	_gerar_hud()
	_gerar_loadout()


func _instancia(caminho: String, nome: String, pai: Node) -> Node:
	var no := (load(caminho) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	no.name = nome
	pai.add_child(no)
	return no


func _gerar_coluna() -> void:
	var largura := 298.0
	var raiz: Control = _no(ColunaLoadout.new(), "ColunaLoadout")
	raiz.size = Vector2(largura, 800)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_controle("Fundo", raiz, Vector2.ZERO, Vector2(largura, 800), true)
	_controle("Icone", raiz, Vector2(12, 14), Vector2(56, 56), true)
	_rotulo("Titulo", raiz, "", "titulo", 30, Tema.TEXTO, Vector2(76, 10), true)
	var sub := _rotulo("Subtitulo", raiz, "", "texto", 13, Tema.TEXTO_SUAVE, Vector2(76, 48), true)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(largura - 86, 0)
	sub.size = Vector2(largura - 86, 40)
	var carta: CartaVisual = _instancia("res://cenas/ui/carta.tscn", "Carta", raiz)
	carta.position = Vector2(9, 100)
	carta.size = Vector2(280, 420)
	carta.interativa = true
	carta.unique_name_in_owner = true
	for lado in [-1, 1]:
		var seta := _botao("SetaEsquerda" if lado < 0 else "SetaDireita", raiz, "‹" if lado < 0 else "›",
			Vector2(-14 if lado < 0 else largura - 26, 260), Vector2(40, 90))
		seta.flat = true
		seta.focus_mode = Control.FOCUS_NONE
		seta.theme_type_variation = "Seta"
	_controle("Simbolo", raiz, Vector2(29, 535), Vector2(240, 220), true)
	var legenda := _rotulo("Legenda", raiz, "", "titulo", 17, Tema.TEXTO_SUAVE, Vector2(0, 758), true)
	legenda.size = Vector2(largura, 30)
	legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_salvar_cena(raiz, "res://cenas/ui/coluna_loadout.tscn")


func _gerar_hud() -> void:
	var hud: CanvasLayer = _no(Hud.new(), "Hud")
	var raiz := _controle("Raiz", hud)
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var pj: PainelLutador = _instancia("res://cenas/ui/painel_lutador.tscn", "PainelJogador", raiz)
	pj.unique_name_in_owner = true
	_ancorar(pj, Vector2(0, 0), Vector2(18, 12), PainelLutador.TAMANHO)
	var pi: PainelLutador = _instancia("res://cenas/ui/painel_lutador.tscn", "PainelInimigo", raiz)
	pi.unique_name_in_owner = true
	pi.espelhado = true
	_ancorar(pi, Vector2(1, 0), Vector2(-18 - PainelLutador.TAMANHO.x, 12), PainelLutador.TAMANHO)

	_ancorar(_controle("Relogio", raiz, Vector2.ZERO, Vector2(220, 190), true), Vector2(0.5, 0), Vector2(-110, 6), Vector2(220, 190))
	_ancorar(_controle("PainelCantico", raiz, Vector2.ZERO, Vector2(430, 170), true), Vector2(0, 1), Vector2(40, -200), Vector2(430, 170))
	_ancorar(_controle("Ritmo", raiz, Vector2.ZERO, Vector2(440, 170), true), Vector2(1, 1), Vector2(-480, -200), Vector2(440, 170))

	# Mão de 3 cartas com abas de tecla.
	var largura_carta := 200.0
	var altura_carta := 250.0
	var largura_total := largura_carta * 3 + 28 * 2
	for i in 3:
		var x := -largura_total / 2.0 + i * (largura_carta + 28)
		var aba := _controle("Aba%d" % (i + 1), raiz, Vector2.ZERO, Vector2(44, 34), true)
		_ancorar(aba, Vector2(0.5, 1), Vector2(x + largura_carta / 2.0 - 22, -altura_carta - 54), Vector2(44, 34))
		var carta: CartaVisual = _instancia("res://cenas/ui/carta.tscn", "Carta%d" % (i + 1), raiz)
		carta.unique_name_in_owner = true
		carta.tipo = "ataque"
		_ancorar(carta, Vector2(0.5, 1), Vector2(x, -altura_carta - 18), Vector2(largura_carta, altura_carta))

	_ancorar(_controle("Status", raiz, Vector2.ZERO, Vector2(700, 30), true), Vector2(0.5, 1), Vector2(-350, -altura_carta - 92), Vector2(700, 30))
	_ancorar(_controle("Combo", raiz, Vector2.ZERO, Vector2(420, 170), true), Vector2(1, 0.5), Vector2(-460, -170), Vector2(420, 170))

	var banner: Label = _no(Label.new(), "Banner", raiz)
	banner.unique_name_in_owner = true
	banner.theme_type_variation = "Banner"
	banner.anchor_right = 1.0
	banner.anchor_top = 0.3
	banner.anchor_bottom = 0.3
	banner.offset_bottom = 90
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_ancorar(_rotulo("DicaControles", raiz, "F1  controles", "texto_negrito", 14, Tema.TEXTO_SUAVE), Vector2(0, 0), Vector2(30, 188), Vector2(200, 24))
	var ajuda := _rotulo("Ajuda", raiz, "WASD  mover\nMouse  câmera (Tab trava)\nEspaço  pular (voadores: subir)\nShift  esquivar\nClique / J  golpe básico\n1 2 3  cartas da mão\nQ  Cântico (depois WASD)\nEsc  soltar o mouse", "texto_negrito", 16, Tema.TEXTO, Vector2.ZERO, true)
	ajuda.add_theme_constant_override("outline_size", 6)
	ajuda.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_ancorar(ajuda, Vector2(0, 0), Vector2(30, 214), Vector2(300, 220))

	var resultado: PanelContainer = _no(PanelContainer.new(), "Resultado", raiz)
	resultado.unique_name_in_owner = true
	resultado.theme_type_variation = "PainelResultado"
	_ancorar(resultado, Vector2(0.5, 0.5), Vector2(-320, -170), Vector2(640, 340))
	var v: VBoxContainer = _no(VBoxContainer.new(), "Conteudo", resultado)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	var titulo := _rotulo("TituloResultado", v, "", "titulo", 64, Tema.OURO_CLARO, Vector2.ZERO, true)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _rotulo("SubtituloResultado", v, "", "texto_negrito", 18, Tema.TEXTO, Vector2.ZERO, true)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var botoes: HBoxContainer = _no(HBoxContainer.new(), "Botoes", v)
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	botoes.add_theme_constant_override("separation", 18)
	for par in [["Revanche", "LUTAR DE NOVO"], ["Menu", "VOLTAR AO LOADOUT"]]:
		var b := _botao(par[0], botoes, par[1], Vector2.ZERO, Vector2.ZERO)
		b.custom_minimum_size = Vector2(240, 54)
	_salvar_cena(hud, "res://cenas/hud.tscn")


func _gerar_loadout() -> void:
	var loadout: Control = _no(Loadout.new(), "Loadout")
	loadout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var palco := _controle("Palco", loadout)
	palco.anchor_left = 0.5
	palco.anchor_right = 0.5
	palco.anchor_top = 0.5
	palco.anchor_bottom = 0.5
	palco.offset_left = -960
	palco.offset_right = 960
	palco.offset_top = -540
	palco.offset_bottom = 540

	# Cabeçalho.
	_controle("RosaDosVentos", palco, Vector2(30, 18), Vector2(76, 76), true)
	_rotulo("Titulo", palco, "CARREGAMENTO DE COMBATE", "titulo", 52, Tema.TEXTO, Vector2(118, 16))
	_rotulo("Subtitulo", palco, "ESCOLHA SUAS CARTAS E PREPARE-SE PARA O DUELO.", "texto", 17, Tema.TEXTO_SUAVE, Vector2(122, 84))
	var nav: RichTextLabel = _no(RichTextLabel.new(), "Navegacao", palco)
	nav.bbcode_enabled = true
	nav.fit_content = true
	nav.scroll_active = false
	nav.position = Vector2(1130, 34)
	nav.size = Vector2(520, 30)
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav.add_theme_font_override("normal_font", Tema.fonte("texto_negrito"))
	nav.add_theme_font_size_override("normal_font_size", 15)
	nav.text = "[color=#a9b4c4]INÍCIO   •   [/color][color=#e8b75a]LOADOUT[/color][color=#a9b4c4]   •   ARENA   •   PERFIL   •   AJUSTES[/color]"
	_rotulo("Lema", palco, "MAGIA EM SINTONIA\nCOM UM MUNDO MAIOR.", "texto", 13, Tema.TEXTO_SUAVE, Vector2(1700, 22))
	_controle("Linha", palco, Vector2(118, 120), Vector2(1772, 2), true)

	# Colunas das 4 cartas de loadout.
	var tipos := ["monstro", "equipamento", "cantico", "local"]
	for i in tipos.size():
		var coluna: ColunaLoadout = _instancia("res://cenas/ui/coluna_loadout.tscn", "Coluna" + _pascal(tipos[i]), palco)
		coluna.unique_name_in_owner = true
		coluna.tipo = tipos[i]
		coluna.position = Vector2(32.0 + i * (298.0 + 14.0), 135.0)

	# Deck de ataques.
	var x := 1290.0
	var y := 135.0
	_controle("FundoDeck", palco, Vector2(x, y), Vector2(598, 800), true)
	_controle("IconeDeck", palco, Vector2(x + 14, y + 14), Vector2(60, 60), true)
	_rotulo("TituloDeck", palco, "Deck de Ataques", "titulo", 32, Tema.TEXTO, Vector2(x + 84, y + 12))
	_controle("BarraDeck", palco, Vector2(x + 86, y + 60), Vector2(300, 14), true)
	var custo := _rotulo("CustoTotal", palco, "0/20", "titulo", 50, Tema.OURO, Vector2(x + 400, y + 2), true)
	custo.size = Vector2(180, 60)
	custo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var legenda := _rotulo("LegendaCusto", palco, "CUSTO TOTAL", "texto", 13, Tema.TEXTO_SUAVE, Vector2(x + 400, y + 62))
	legenda.size = Vector2(180, 20)
	legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var rolagem: ScrollContainer = _no(ScrollContainer.new(), "Rolagem", palco)
	rolagem.position = Vector2(x + 10, y + 92)
	rolagem.size = Vector2(580, 698)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grade: GridContainer = _no(GridContainer.new(), "Grade", rolagem)
	grade.unique_name_in_owner = true
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 10)

	# Rodapé.
	y = 952.0
	_controle("Ajuda", palco, Vector2(32, y + 14), Vector2(44, 44), true)
	var dica := _rotulo("Dica", palco, "", "texto", 15, Tema.TEXTO_SUAVE, Vector2(90, y + 12), true)
	dica.size = Vector2(640, 60)
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rotulo("CustoRodape", palco, "", "titulo", 20, Tema.TEXTO, Vector2(760, y + 4), true)
	_controle("BarraRodape", palco, Vector2(760, y + 38), Vector2(300, 16), true)
	_rotulo("Contagem", palco, "", "texto", 14, Tema.TEXTO_SUAVE, Vector2(760, y + 60), true)
	_botao("Sugerir", palco, "SUGERIR DECK", Vector2(1090, y + 14), Vector2(200, 56))
	_botao("Limpar", palco, "✕  LIMPAR DECK", Vector2(1300, y + 14), Vector2(200, 56))
	var lutar := _botao("Lutar", palco, "LUTAR", Vector2(1530, y - 6), Vector2(360, 96))
	lutar.theme_type_variation = "BotaoLutar"
	_controle("IconeLutar", lutar, Vector2.ZERO, Vector2(80, 96), true)
	_salvar_cena(loadout, "res://cenas/loadout.tscn")


func _gerar_batalha() -> void:
	var batalha: Node3D = _no(Batalha.new(), "Batalha")
	var ij: Marker3D = _no(Marker3D.new(), "InicioJogador", batalha)
	ij.position = Vector3(0, 0.2, 9)
	var ii: Marker3D = _no(Marker3D.new(), "InicioInimigo", batalha)
	ii.position = Vector3(0, 0.2, -9)
	ii.rotation.y = PI
	_instancia("res://cenas/camera_orbita.tscn", "Camera", batalha)
	_instancia("res://cenas/hud.tscn", "Hud", batalha)
	_salvar_cena(batalha, "res://cenas/batalha.tscn")
