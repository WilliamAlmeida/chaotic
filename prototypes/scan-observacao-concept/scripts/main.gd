# PROTOTYPE - NOT FOR PRODUCTION
# Question: escanear por observação (aproximar, provocar, ver os poderes) é divertido ou vira espera?
# Date: 2026-11-15
# Iteração 2 (playtest de 2026-11-15): scan em 2 passos (marcar segurando, depois o scanner acompanha
# sozinho), barra de progresso, feedback de pedra/eco/reação, obstáculos transparentes, mira mais alta.
extends Node3D

const Explorador := preload("res://scripts/explorador.gd")
const Criatura := preload("res://scripts/criatura.gd")
const Toque := preload("res://scripts/toque.gd")
const Mira := preload("res://scripts/mira.gd")

const MOMENTOS := [
	{"periodo": "noite", "clima": "limpo", "nome": "Noite, céu limpo"},
	{"periodo": "noite", "clima": "chuva", "nome": "Noite, chuva"},
	{"periodo": "dia", "clima": "limpo", "nome": "Dia, céu limpo"},
]
const INICIO_JOGADOR := Vector3(0, 0, 22)
const INICIO_CRIATURA := Vector3(0, 0, -4)
const MIRA_Y := 0.40            # mira a 40% da altura da tela
const TEMPO_MARCAR := 1.2       # segundos segurando na mira para marcar
const ANGULO_MIRA := 12.0       # graus em volta da mira
const ALCANCE_MARCAR := 30.0
const ALCANCE_ACOMPANHAR := 35.0
const ALCANCE_PEDRA := 15.0
const ALCANCE_ECO := 12.0

var periodo := "noite"
var clima := "limpo"
var _momento_i := 0

var jogador: CharacterBody3D
var criatura: CharacterBody3D
var _pivo: Node3D
var _braco: SpringArm3D
var _camera: Camera3D
var _yaw := 0.0
var _pitch := -0.30
var _sol: DirectionalLight3D
var _ambiente: Environment
var _chuva: CPUParticles3D
var _capins: Array = []
var _obstaculos: Array = []   # {corpo: StaticBody3D, mat: StandardMaterial3D}
var _alvo_marcador: MeshInstance3D

# Scan
var _vistos := {}
var _marca_prog := 0.0
var _marcado := false
var _longe_t := 0.0
var _carta_aberta := false
var _status_scan := ""
var _t_inicio := -1.0
var _t_scan_ativo := 0.0
var _t_total := 0.0
var _n_pedras := 0
var _n_ecos := 0
var _n_alertas := 0
var _n_derrotas := 0
var _pedra_t := 0.0
var _eco_t := 0.0
var _escaneando := false

# HUD
var _hud: CanvasLayer
var _lbl_debug: Label
var _painel_scan: PanelContainer
var _barra_marca: ProgressBar
var _seg: Array = []          # Labels: Marca, Rajada, Investida
var _lbl_status: Label
var _lbl_dica: Label
var _barra_folego: ProgressBar
var _painel_carta: PanelContainer
var _lbl_carta: Label
var _painel_ajuda: PanelContainer
var _mira
var toque: Control


func _init() -> void:
	_mapa_entrada()


func _ready() -> void:
	randomize()
	_montar_mundo()
	_montar_hud()
	_aplicar_momento()
	_reiniciar(false)


# =====================================================================
# Entrada
# =====================================================================

func _acao(nome: String, teclas: Array, botoes := [], eixo := -1, eixo_val := 0.0) -> void:
	if not InputMap.has_action(nome):
		InputMap.add_action(nome, 0.3)
	for k in teclas:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(nome, e)
	for b in botoes:
		var j := InputEventJoypadButton.new()
		j.button_index = b
		InputMap.action_add_event(nome, j)
	if eixo >= 0:
		var m := InputEventJoypadMotion.new()
		m.axis = eixo
		m.axis_value = eixo_val
		InputMap.action_add_event(nome, m)


func _mapa_entrada() -> void:
	_acao("mover_frente", [KEY_W, KEY_UP], [], JOY_AXIS_LEFT_Y, -1.0)
	_acao("mover_tras", [KEY_S, KEY_DOWN], [], JOY_AXIS_LEFT_Y, 1.0)
	_acao("mover_esq", [KEY_A, KEY_LEFT], [], JOY_AXIS_LEFT_X, -1.0)
	_acao("mover_dir", [KEY_D, KEY_RIGHT], [], JOY_AXIS_LEFT_X, 1.0)
	_acao("correr", [KEY_SHIFT], [JOY_BUTTON_LEFT_STICK])
	_acao("agachar", [KEY_C], [JOY_BUTTON_B])
	_acao("pedra", [KEY_F], [JOY_BUTTON_Y])
	_acao("eco", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_acao("escanear", [KEY_E], [], JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_acao("momento", [KEY_T], [JOY_BUTTON_BACK])
	_acao("reiniciar", [KEY_R], [JOY_BUTTON_START])
	_acao("ajuda", [KEY_H, KEY_F1], [])
	_acao("cam_esq", [], [], JOY_AXIS_RIGHT_X, -1.0)
	_acao("cam_dir", [], [], JOY_AXIS_RIGHT_X, 1.0)
	_acao("cam_cima", [], [], JOY_AXIS_RIGHT_Y, -1.0)
	_acao("cam_baixo", [], [], JOY_AXIS_RIGHT_Y, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if _painel_ajuda.visible and (event is InputEventMouseButton or event is InputEventKey) and event.pressed and not event.is_action_pressed("ajuda"):
		_painel_ajuda.visible = false
		return
	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and event.button_index == MOUSE_BUTTON_LEFT and not _carta_aberta and not (toque and toque.ativo):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		girar_camera(event.relative * 0.004)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event.is_action_pressed("agachar"):
		alternar_agachar()
	if event.is_action_pressed("pedra"):
		arremessar_pedra()
	if event.is_action_pressed("eco"):
		usar_eco()
	if event.is_action_pressed("momento"):
		trocar_momento()
	if event.is_action_pressed("reiniciar"):
		_reiniciar(false)
	if event.is_action_pressed("ajuda"):
		alternar_ajuda()


func girar_camera(delta: Vector2) -> void:
	_yaw -= delta.x
	_pitch = clampf(_pitch - delta.y, -1.1, 0.25)


func alternar_correr() -> void:
	jogador.correr_fixo = not jogador.correr_fixo
	if jogador.correr_fixo:
		jogador.agachado = false
	texto_flutuante(jogador.global_position + Vector3(0, 2.0, 0), "Correndo (barulhento)" if jogador.correr_fixo else "Andando", Color(1, 0.8, 0.5), 64)


func alternar_agachar() -> void:
	jogador.agachado = not jogador.agachado
	if jogador.agachado:
		jogador.correr_fixo = false
	texto_flutuante(jogador.global_position + Vector3(0, 2.0, 0), "Agachado (silencioso)" if jogador.agachado else "De pé", Color(0.9, 0.9, 1.0), 64)


func alternar_ajuda() -> void:
	_painel_ajuda.visible = not _painel_ajuda.visible


func segurando_scan() -> bool:
	if Input.is_action_pressed("escanear"):
		return true
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return true
	return toque != null and toque.escanear


# =====================================================================
# Mundo
# =====================================================================

func _mat(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	return m


func _estatico(malha: Mesh, forma: Shape3D, pos: Vector3, cor: Color, camada := 1) -> StaticBody3D:
	var c := StaticBody3D.new()
	c.collision_layer = camada
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	var m := _mat(cor)
	mi.material_override = m
	c.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = forma
	c.add_child(cs)
	add_child(c)
	c.global_position = pos
	if camada == 2:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_obstaculos.append({"corpo": c, "mat": m})
	return c


func _montar_mundo() -> void:
	_ambiente = Environment.new()
	_ambiente.background_mode = Environment.BG_COLOR
	_ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_ambiente.fog_enabled = true
	var we := WorldEnvironment.new()
	we.environment = _ambiente
	add_child(we)
	_sol = DirectionalLight3D.new()
	_sol.rotation_degrees = Vector3(-50, 30, 0)
	add_child(_sol)

	var chao := BoxMesh.new()
	chao.size = Vector3(80, 1, 80)
	var chao_f := BoxShape3D.new()
	chao_f.size = Vector3(80, 1, 80)
	_estatico(chao, chao_f, Vector3(0, -0.5, 0), Color("#3b5a2e"), 1)

	for lado in [Vector3(0, 0, -36), Vector3(0, 0, 36), Vector3(-36, 0, 0), Vector3(36, 0, 0)]:
		var parede := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(72, 6, 1) if lado.x == 0 else Vector3(1, 6, 72)
		forma.shape = caixa
		parede.add_child(forma)
		add_child(parede)
		parede.global_position = lado + Vector3(0, 3, 0)
	var borda := MeshInstance3D.new()
	var anel := TorusMesh.new()
	anel.inner_radius = 35.0
	anel.outer_radius = 35.6
	borda.mesh = anel
	var mborda := _mat(Color(0.9, 0.75, 0.35, 0.5))
	mborda.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mborda.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	borda.material_override = mborda
	add_child(borda)
	borda.global_position = Vector3(0, 0.05, 0)
	for p in [Vector3(-6, 0, 6), Vector3(5, 0, 9), Vector3(-3, 0, -12), Vector3(9, 0, -3)]:
		var bm := BoxMesh.new()
		bm.size = Vector3(2.5, 2.0, 2.0)
		var bs := BoxShape3D.new()
		bs.size = bm.size
		_estatico(bm, bs, p + Vector3(0, 1.0, 0), Color("#8a8174"), 2)
	for p in [Vector3(-10, 0, -6), Vector3(11, 0, 12), Vector3(-12, 0, 14), Vector3(3, 0, -16), Vector3(14, 0, -10)]:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.5
		cm.bottom_radius = 0.6
		cm.height = 5.0
		var cs := CylinderShape3D.new()
		cs.radius = 0.6
		cs.height = 5.0
		_estatico(cm, cs, p + Vector3(0, 2.5, 0), Color("#6b4528"), 2)

	for c in [[Vector3(0, 0, 12), 4.0], [Vector3(-8, 0, 0), 3.5], [Vector3(7, 0, 3), 3.0], [Vector3(-4, 0, -6), 2.5]]:
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = c[1]
		cyl.bottom_radius = c[1]
		cyl.height = 1.1
		mi.mesh = cyl
		var m := _mat(Color(0.35, 0.7, 0.25, 0.6))
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = m
		add_child(mi)
		mi.global_position = c[0] + Vector3(0, 0.55, 0)
		_capins.append({"pos": c[0], "raio": c[1], "malha": mi, "queimado_t": 0.0})

	_chuva = CPUParticles3D.new()
	_chuva.amount = 600
	_chuva.lifetime = 1.2
	_chuva.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_chuva.emission_box_extents = Vector3(20, 1, 20)
	_chuva.direction = Vector3(0, -1, 0)
	_chuva.spread = 4.0
	_chuva.gravity = Vector3(0, -30, 0)
	_chuva.initial_velocity_min = 12.0
	_chuva.initial_velocity_max = 16.0
	var gota := BoxMesh.new()
	gota.size = Vector3(0.03, 0.5, 0.03)
	_chuva.mesh = gota
	_chuva.material_override = _mat(Color(0.7, 0.8, 1.0))
	add_child(_chuva)

	# Marcador de onde a pedra/eco vai cair.
	_alvo_marcador = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.45
	tm.outer_radius = 0.6
	_alvo_marcador.mesh = tm
	var mm := _mat(Color(1, 1, 1, 0.55))
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.no_depth_test = true
	_alvo_marcador.material_override = mm
	add_child(_alvo_marcador)

	jogador = Explorador.new()
	jogador.main = self
	add_child(jogador)
	criatura = Criatura.new()
	criatura.main = self
	criatura.jogador = jogador
	add_child(criatura)
	criatura.anunciou.connect(_on_anunciou)
	criatura.entrou_alerta.connect(_on_alerta)
	criatura.reagiu.connect(func(t: String, c: Color): texto_flutuante(criatura.global_position + Vector3(0, 3.0, 0), t, c, 80))

	_pivo = Node3D.new()
	add_child(_pivo)
	_braco = SpringArm3D.new()
	_braco.spring_length = 5.0
	_braco.margin = 0.25
	_braco.collision_mask = 1     # só o chão empurra a câmera; obstáculos ficam transparentes
	_pivo.add_child(_braco)
	_camera = Camera3D.new()
	_camera.fov = 70.0
	_braco.add_child(_camera)


func em_capim(pos: Vector3) -> bool:
	for c in _capins:
		if c.queimado_t > 0.0:
			continue
		if Vector2(pos.x - c.pos.x, pos.z - c.pos.z).length() <= c.raio:
			return true
	return false


func incendiar(pos: Vector3, raio: float) -> void:
	var queimou := false
	for c in _capins:
		if c.queimado_t <= 0.0 and Vector2(pos.x - c.pos.x, pos.z - c.pos.z).length() <= c.raio + raio:
			c.queimado_t = 20.0
			c.malha.material_override.albedo_color = Color(1.0, 0.45, 0.1, 0.85)
			queimou = true
	if queimou:
		texto_flutuante(pos + Vector3(0, 1.5, 0), "o capim pegou fogo!", Color(1, 0.6, 0.2), 64)


func efeito_fogo(pos: Vector3) -> void:
	_bolha(pos, Color(1.0, 0.5, 0.1), 3.0)


func _bolha(pos: Vector3, cor: Color, tam: float, altura := 1.0) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	mi.mesh = s
	var m := _mat(cor)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	add_child(mi)
	mi.global_position = pos + Vector3(0, 0.5, 0)
	mi.scale = Vector3(1, altura, 1)
	var tw := create_tween()
	tw.tween_property(mi, "scale", Vector3(tam, tam * altura, tam), 0.4)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.8)
	tw.tween_callback(mi.queue_free)


func _anel(pos: Vector3, cor: Color, raio_final: float) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.0
	mi.mesh = tm
	var m := _mat(cor)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	add_child(mi)
	mi.global_position = pos + Vector3(0, 0.05, 0)
	mi.scale = Vector3.ONE * 0.3
	var tw := create_tween()
	tw.tween_property(mi, "scale", Vector3(raio_final, 1, raio_final), 0.7)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.9)
	tw.tween_callback(mi.queue_free)


func texto_flutuante(pos: Vector3, texto: String, cor: Color, tamanho := 96) -> void:
	var l := Label3D.new()
	l.text = texto
	l.modulate = cor
	l.font_size = tamanho
	l.outline_size = 18
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	add_child(l)
	l.global_position = pos
	var tw := create_tween()
	tw.tween_property(l, "global_position", pos + Vector3(0, 1.2, 0), 1.6)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.6).set_delay(0.6)
	tw.tween_callback(l.queue_free)


# =====================================================================
# Momento (tempo-e-clima.md, simplificado: botão MOMENTO / tecla T)
# =====================================================================

func trocar_momento() -> void:
	_momento_i = (_momento_i + 1) % MOMENTOS.size()
	_aplicar_momento()
	texto_flutuante(jogador.global_position + Vector3(0, 2.4, 0), MOMENTOS[_momento_i].nome, Color(0.8, 0.9, 1.0), 72)


func _aplicar_momento() -> void:
	var m: Dictionary = MOMENTOS[_momento_i]
	periodo = m.periodo
	clima = m.clima
	if periodo == "noite":
		_ambiente.background_color = Color("#0d1530")
		_ambiente.ambient_light_color = Color("#4a5a90")
		_ambiente.ambient_light_energy = 0.7
		_sol.light_color = Color("#9fb4ff")
		_sol.light_energy = 0.4
	else:
		_ambiente.background_color = Color("#8fc4ff")
		_ambiente.ambient_light_color = Color("#ffffff")
		_ambiente.ambient_light_energy = 0.5
		_sol.light_color = Color("#fff2d6")
		_sol.light_energy = 1.1
	_ambiente.fog_light_color = _ambiente.background_color
	_ambiente.fog_density = 0.03 if clima == "chuva" else 0.008
	_chuva.emitting = clima == "chuva"
	if criatura:
		criatura.atualizar_estado()


# =====================================================================
# Mira e provocação
# =====================================================================

func _ponto_tela_mira() -> Vector2:
	var t := get_viewport().get_visible_rect().size
	return Vector2(t.x * 0.5, t.y * MIRA_Y)


func _raio_mira() -> Array:
	var p := _ponto_tela_mira()
	return [_camera.project_ray_origin(p), _camera.project_ray_normal(p)]


func _ponto_mira(alcance: float) -> Dictionary:
	var r0: Array = _raio_mira()
	var origem: Vector3 = r0[0]
	var dir: Vector3 = r0[1]
	var q := PhysicsRayQueryParameters3D.create(origem, origem + dir * (alcance + 8.0))
	q.exclude = [jogador.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	var ponto: Vector3 = r.position if not r.is_empty() else origem + dir * (alcance + 8.0)
	var plano := ponto - jogador.global_position
	plano.y = 0
	var acertou: bool = not r.is_empty() and r.collider == criatura and plano.length() <= alcance
	if plano.length() > alcance:
		ponto = jogador.global_position + plano.normalized() * alcance
		ponto.y = 0
	if r.is_empty() or r.collider != criatura:
		ponto.y = 0.0
	return {"ponto": ponto, "acertou": acertou}


func ruido(pos: Vector3, raio: float, _forte: bool) -> void:
	criatura.ouvir(pos, raio)


func arremessar_pedra() -> void:
	if _carta_aberta:
		return
	if _pedra_t > 0.0:
		texto_flutuante(jogador.global_position + Vector3(0, 2.2, 0), "pedra recarregando", Color(0.8, 0.8, 0.8), 56)
		return
	_pedra_t = 1.5
	_n_pedras += 1
	_marcar_inicio()
	jogador.revelado_t = 1.0
	ruido(jogador.global_position, 3.0, false)
	var mira := _ponto_mira(ALCANCE_PEDRA)
	var destino: Vector3 = mira.ponto
	var pedra := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.18
	s.height = 0.36
	pedra.mesh = s
	pedra.material_override = _mat(Color("#f0e6d0"))
	add_child(pedra)
	var inicio := jogador.global_position + Vector3(0, 1.4, 0)
	pedra.global_position = inicio
	var dist := Vector2(destino.x - inicio.x, destino.z - inicio.z).length()
	var dur := clampf(dist / 13.6, 0.2, 1.2)
	var tw := create_tween()
	tw.tween_method(func(t: float):
		var p := inicio.lerp(destino, t)
		p.y += sin(t * PI) * dist * 0.25
		pedra.global_position = p, 0.0, 1.0, dur)
	tw.tween_callback(func():
		pedra.queue_free()
		_anel(destino, Color(1, 1, 0.8), 3.0)
		if mira.acertou:
			texto_flutuante(destino + Vector3(0, 1.0, 0), "ACERTOU!", Color(1, 1, 1), 96)
			criatura.estimulo("impacto_direto", destino, 1.0, 1.0, "", inicio)
			criatura.estimulo("som", destino, 0.2, 10.0)
		else:
			texto_flutuante(destino + Vector3(0, 0.8, 0), "toc!", Color(1, 1, 0.8), 64)
			criatura.estimulo("som", destino, 0.4, 10.0))


func usar_eco() -> void:
	if _carta_aberta:
		return
	if _eco_t > 0.0:
		texto_flutuante(jogador.global_position + Vector3(0, 2.2, 0), "eco recarregando", Color(0.8, 0.8, 0.8), 56)
		return
	_eco_t = 3.0
	_n_ecos += 1
	_marcar_inicio()
	jogador.revelado_t = 1.0
	var ponto: Vector3 = _ponto_mira(ALCANCE_ECO).ponto
	ponto.y = 0.0
	_bolha(ponto, Color(0.3, 0.6, 1.0, 0.9), 3.0, 3.0)
	_anel(ponto, Color(0.4, 0.7, 1.0), 6.0)
	texto_flutuante(ponto + Vector3(0, 2.5, 0), "ECO DE ÁGUA", Color(0.5, 0.8, 1.0), 80)
	for c in _capins:
		if c.queimado_t > 0.0 and Vector2(ponto.x - c.pos.x, ponto.z - c.pos.z).length() <= c.raio + 2.0:
			c.queimado_t = 0.0
			c.malha.material_override.albedo_color = Color(0.35, 0.7, 0.25, 0.6)
			texto_flutuante(ponto + Vector3(0, 1.5, 0), "apagou o fogo", Color(0.6, 0.9, 1.0), 64)
	if criatura.global_position.distance_to(ponto) >= 12.0:
		texto_flutuante(ponto + Vector3(0, 1.4, 0), "longe demais da criatura (12 m)", Color(0.8, 0.8, 0.8), 56)
	criatura.estimulo("elemento", ponto, 0.8, 12.0, "mare")


func registrar_estimulo(_tipo: String, _perc: float) -> void:
	pass


# =====================================================================
# Scan: marcar (segurando na mira) e acompanhar (poderes vistos na tela)
# =====================================================================

func _marcar_inicio() -> void:
	if _t_inicio < 0.0:
		_t_inicio = _t_total


func _linha_livre(de: Vector3) -> bool:
	var alvo := criatura.global_position + Vector3(0, 0.6, 0)
	var q := PhysicsRayQueryParameters3D.create(de, alvo)
	q.exclude = [jogador.get_rid()]
	q.collision_mask = 1 | 2
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return not r.is_empty() and r.collider == criatura


func _criatura_na_mira() -> bool:
	var r0: Array = _raio_mira()
	var para: Vector3 = criatura.global_position + Vector3(0, 0.6, 0) - r0[0]
	if jogador.global_position.distance_to(criatura.global_position) > ALCANCE_MARCAR:
		return false
	if (r0[1] as Vector3).angle_to(para.normalized()) > deg_to_rad(ANGULO_MIRA):
		return false
	return _linha_livre(_camera.global_position)


func _criatura_na_tela() -> bool:
	var pos := criatura.global_position + Vector3(0, 0.6, 0)
	if jogador.global_position.distance_to(criatura.global_position) > ALCANCE_ACOMPANHAR:
		return false
	if not _camera.is_position_in_frustum(pos):
		return false
	return _linha_livre(_camera.global_position) or _linha_livre(jogador.global_position + Vector3(0, 1.4, 0))


func _atualizar_scan(delta: float) -> void:
	_escaneando = segurando_scan() and not _carta_aberta
	if _escaneando:
		_marcar_inicio()
		_t_scan_ativo += delta
	if not _marcado:
		if _escaneando and _criatura_na_mira():
			_marca_prog = minf(1.0, _marca_prog + delta / TEMPO_MARCAR)
			_status_scan = "MARCANDO... %d%%" % roundi(_marca_prog * 100.0)
			if _marca_prog >= 1.0:
				_marcado = true
				_longe_t = 0.0
				texto_flutuante(criatura.global_position + Vector3(0, 3.4, 0), "MARCADA!", Color(0.4, 1, 0.6), 110)
		else:
			_marca_prog = maxf(0.0, _marca_prog - delta * 0.5)
			if _escaneando:
				_status_scan = "Mire na criatura (até %d m, sem nada na frente)" % roundi(ALCANCE_MARCAR)
			else:
				_status_scan = "Mire na criatura e SEGURE Escanear para marcar"
	else:
		var d := jogador.global_position.distance_to(criatura.global_position)
		if d > ALCANCE_ACOMPANHAR:
			_longe_t += delta
			_status_scan = "Longe demais! Volte em %.0f s ou perde a marca" % maxf(0.0, 5.0 - _longe_t)
			if _longe_t >= 5.0:
				_marcado = false
				_marca_prog = 0.0
				texto_flutuante(jogador.global_position + Vector3(0, 2.4, 0), "marca perdida (poderes vistos continuam)", Color(1, 0.6, 0.4), 60)
		else:
			_longe_t = 0.0
			var faltam := 2 - _vistos.size()
			if _criatura_na_tela():
				_status_scan = "Marcada e na tela: falta ver %d poder(es). Provoque!" % faltam
			else:
				_status_scan = "Marcada, mas FORA DA TELA: poder usado agora não conta"


func _on_anunciou(poder: String) -> void:
	if _carta_aberta:
		return
	var nome: String = criatura.PODERES[poder].nome
	if _marcado and _criatura_na_tela():
		if not _vistos.has(poder):
			_vistos[poder] = true
			texto_flutuante(criatura.global_position + Vector3(0, 3.8, 0), "REGISTRADO: " + nome, Color(0.4, 1, 0.6), 96)
			if _vistos.size() >= 2:
				_concluir_scan()
		else:
			texto_flutuante(criatura.global_position + Vector3(0, 3.8, 0), nome + " (já registrado)", Color(0.7, 0.9, 0.7), 64)
	elif _marcado:
		texto_flutuante(jogador.global_position + Vector3(0, 2.6, 0), nome + " fora da tela: não contou", Color(1, 0.7, 0.4), 60)
	else:
		texto_flutuante(jogador.global_position + Vector3(0, 2.6, 0), nome + "! Marque a criatura para registrar", Color(1, 0.85, 0.4), 60)


func _on_alerta() -> void:
	_n_alertas += 1
	texto_flutuante(jogador.global_position + Vector3(0, 2.6, 0), "Ela te viu! Ao atacar, usa poderes: deixe-a na tela", Color(1, 0.5, 0.4), 60)


func _concluir_scan() -> void:
	_carta_aberta = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var est: String = criatura.estado
	var f := 0.7 if est == "ferida" else (1.1 if est == "auge" else 1.0)
	var linhas := []
	for k in criatura.ATRIBUTOS:
		linhas.append("%s %d" % [k.capitalize(), mini(100, roundi(criatura.ATRIBUTOS[k] * f))])
	var porque := {
		"ferida": "ela já estava ferida (atributos x0,7)",
		"auge": "ela estava no auge: noite com chuva, ou enfurecida (atributos x1,1)",
		"normal": "ela estava normal (atributos de base)",
	}
	var tempo_tent := _t_total - _t_inicio if _t_inicio >= 0.0 else _t_total
	_lbl_carta.text = "CARTA ESCANEADA: BRASAURIO\nEstado: %s — %s\nMomento: %s\n%s\n\nMedições: %.0f s desde a 1ª ação · %.0f s segurando Escanear\nPedras %d · Ecos %d · Vezes notado %d · Derrotas %d\n\nToque NOVA (ou R) para tentar de novo. Tente pegar a versão AUGE!" % [
		est.to_upper(), porque[est], MOMENTOS[_momento_i].nome, "   ".join(linhas), tempo_tent, _t_scan_ativo, _n_pedras, _n_ecos, _n_alertas, _n_derrotas]
	_painel_carta.visible = true


func derrota() -> void:
	_n_derrotas += 1
	texto_flutuante(jogador.global_position + Vector3(0, 2, 0), "DERROTADO — volta ao início", Color(1, 0.3, 0.3))
	_reiniciar(true)


func _reiniciar(manter_metricas: bool) -> void:
	_vistos.clear()
	_marcado = false
	_marca_prog = 0.0
	_carta_aberta = false
	if _painel_carta:
		_painel_carta.visible = false
	if not manter_metricas:
		_t_inicio = -1.0
		_t_scan_ativo = 0.0
		_n_pedras = 0
		_n_ecos = 0
		_n_alertas = 0
		_n_derrotas = 0
		_t_total = 0.0
	jogador.global_position = INICIO_JOGADOR
	jogador.velocity = Vector3.ZERO
	jogador.folego = 100.0
	jogador.agachado = false
	_yaw = 0.0
	_pitch = -0.30
	var pontos: Array[Vector3] = [Vector3(0, 0, -4), Vector3(-6, 0, -8), Vector3(6, 0, -9), Vector3(4, 0, 2)]
	criatura.nascer(INICIO_CRIATURA, pontos)


# =====================================================================
# Loop
# =====================================================================

func _process(delta: float) -> void:
	_t_total += delta
	_pedra_t = maxf(0.0, _pedra_t - delta)
	if criatura.global_position.y < -5.0:
		criatura.global_position = INICIO_CRIATURA
		criatura.velocity = Vector3.ZERO
	if jogador.global_position.y < -5.0:
		jogador.global_position = INICIO_JOGADOR
		jogador.velocity = Vector3.ZERO
	_eco_t = maxf(0.0, _eco_t - delta)
	for c in _capins:
		if c.queimado_t > 0.0:
			c.queimado_t -= delta
			if c.queimado_t <= 0.0:
				c.malha.material_override.albedo_color = Color(0.35, 0.7, 0.25, 0.6)

	var cam := Vector2(Input.get_axis("cam_esq", "cam_dir"), Input.get_axis("cam_cima", "cam_baixo"))
	if cam.length() > 0.2:
		girar_camera(Vector2(sign(cam.x) * cam.x * cam.x * 3.0, sign(cam.y) * cam.y * cam.y * 2.0) * delta)
	_pivo.global_position = _pivo.global_position.lerp(jogador.global_position + Vector3(0, 1.6, 0), 1.0 - exp(-10.0 * delta))
	_pivo.rotation = Vector3(_pitch, _yaw, 0)
	_braco.position = Vector3(0.6, 0, 0)
	jogador.yaw_camera = _yaw
	_chuva.global_position = jogador.global_position + Vector3(0, 12, 0)

	_atualizar_transparencia()
	_assistencia_mira(delta)
	_atualizar_scan(delta)
	var alvo: Vector3 = _ponto_mira(ALCANCE_PEDRA).ponto
	_alvo_marcador.global_position = Vector3(alvo.x, 0.08, alvo.z)
	_atualizar_hud()


# Assistência de mira: segurando Escanear antes de marcar, com a criatura até 20° da mira,
# a câmera puxa suavemente para ela (compensa a criatura andando).
func _assistencia_mira(delta: float) -> void:
	if _marcado or _carta_aberta or not segurando_scan():
		return
	if jogador.global_position.distance_to(criatura.global_position) > ALCANCE_MARCAR:
		return
	var r0: Array = _raio_mira()
	var dir: Vector3 = r0[1]
	var para: Vector3 = (criatura.global_position + Vector3(0, 0.6, 0) - r0[0]).normalized()
	if dir.angle_to(para) > deg_to_rad(20) or not _linha_livre(_camera.global_position):
		return
	var k := minf(1.0, 4.0 * delta)
	var erro_yaw := wrapf(atan2(-para.x, -para.z) - atan2(-dir.x, -dir.z), -PI, PI)
	_yaw += erro_yaw * k
	_pitch = clampf(_pitch + (asin(clampf(para.y, -1, 1)) - asin(clampf(dir.y, -1, 1))) * k, -1.1, 0.25)


func _atualizar_transparencia() -> void:
	var tapando := {}
	var de := _camera.global_position
	var ate := jogador.global_position + Vector3(0, 1.0, 0)
	var excluir: Array[RID] = []
	for i in 4:
		var q := PhysicsRayQueryParameters3D.create(de, ate)
		q.collision_mask = 2
		q.exclude = excluir
		var r := get_world_3d().direct_space_state.intersect_ray(q)
		if r.is_empty():
			break
		tapando[r.collider] = true
		excluir.append(r.rid)
	for o in _obstaculos:
		var alvo_a := 0.22 if tapando.has(o.corpo) else 1.0
		o.mat.albedo_color.a = move_toward(o.mat.albedo_color.a, alvo_a, 0.15)


func _atualizar_hud() -> void:
	var est: String = criatura.estado
	_lbl_debug.text = "%s · criatura %s (%s) · alerta %d" % [MOMENTOS[_momento_i].nome, est.to_upper(), criatura.modo, roundi(criatura.medidor)]
	_barra_marca.value = 100.0 if _marcado else _marca_prog * 100.0
	var cores_ok := Color(0.4, 1, 0.6)
	var cor_nao := Color(0.6, 0.6, 0.6)
	_seg[0].text = "[OK] Marca" if _marcado else "[  ] Marca"
	_seg[0].modulate = cores_ok if _marcado else cor_nao
	var chaves := ["rajada", "investida"]
	for i in 2:
		var ok := _vistos.has(chaves[i])
		_seg[i + 1].text = ("[OK] " if ok else "[  ] ") + criatura.PODERES[chaves[i]].nome
		_seg[i + 1].modulate = cores_ok if ok else cor_nao
	_lbl_status.text = _status_scan
	_barra_folego.value = jogador.folego
	_barra_folego.visible = jogador.folego < 99.5
	# Dica de contexto
	var dica := ""
	if criatura.modo == "dormindo":
		dica = "Ela está DORMINDO (é de noite que ela age). Troque o MOMENTO ou acerte uma pedra para acordá-la."
	elif criatura.alerta:
		dica = "Ela te viu! Quando atacar vai usar poderes — se estiver marcada e na tela, eles contam."
	elif not _marcado:
		dica = "Chegue perto (agachado é silencioso), enquadre a criatura no visor [ ] e SEGURE Escanear."
	else:
		dica = "Provoque para ela usar poderes: PEDRA perto (barulho) ou NELA (reação forte), ou ECO de água."
	if jogador.escondido():
		dica = "[Escondido no capim] " + dica
	_lbl_dica.text = dica
	var na_mira := _criatura_na_mira()
	_mira.cor = Color(0.4, 1, 0.6) if (na_mira or _marcado) else Color(1, 1, 1, 0.85)
	_mira.progresso = _marca_prog
	_mira.marcado = _marcado
	_mira.position = _ponto_tela_mira() - Vector2(_mira.LARGURA, _mira.ALTURA) * 0.5


func _rotulo(texto: String, tam: int) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	return l


func _montar_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(raiz)

	_lbl_debug = _rotulo("", 14)
	_lbl_debug.position = Vector2(12, 8)
	_lbl_debug.modulate = Color(1, 1, 1, 0.7)
	raiz.add_child(_lbl_debug)

	# Painel do scan no topo, centralizado.
	_painel_scan = PanelContainer.new()
	_painel_scan.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_painel_scan.custom_minimum_size = Vector2(620, 0)
	_painel_scan.position = Vector2(-310, 30)
	_painel_scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caixa := VBoxContainer.new()
	_painel_scan.add_child(caixa)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 28)
	caixa.add_child(linha)
	var titulo := _rotulo("SCAN", 22)
	linha.add_child(titulo)
	for i in 3:
		var l := _rotulo("", 22)
		linha.add_child(l)
		_seg.append(l)
	_barra_marca = ProgressBar.new()
	_barra_marca.custom_minimum_size = Vector2(600, 14)
	_barra_marca.show_percentage = false
	caixa.add_child(_barra_marca)
	_lbl_status = _rotulo("", 18)
	_lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(_lbl_status)
	raiz.add_child(_painel_scan)

	_lbl_dica = _rotulo("", 18)
	_lbl_dica.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_lbl_dica.custom_minimum_size = Vector2(700, 0)
	_lbl_dica.position = Vector2(-350, 118)
	_lbl_dica.autowrap_mode = TextServer.AUTOWRAP_WORD
	_lbl_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	raiz.add_child(_lbl_dica)

	_barra_folego = ProgressBar.new()
	_barra_folego.max_value = 100
	_barra_folego.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_barra_folego.position = Vector2(-130, 176)
	_barra_folego.size = Vector2(260, 16)
	_barra_folego.show_percentage = false
	raiz.add_child(_barra_folego)

	_mira = Mira.new()
	raiz.add_child(_mira)

	_painel_carta = PanelContainer.new()
	_painel_carta.set_anchors_preset(Control.PRESET_CENTER)
	_painel_carta.custom_minimum_size = Vector2(780, 320)
	_painel_carta.position = Vector2(-390, -160)
	_painel_carta.visible = false
	_lbl_carta = _rotulo("", 20)
	_lbl_carta.autowrap_mode = TextServer.AUTOWRAP_WORD
	_painel_carta.add_child(_lbl_carta)
	raiz.add_child(_painel_carta)

	_painel_ajuda = PanelContainer.new()
	_painel_ajuda.set_anchors_preset(Control.PRESET_CENTER)
	_painel_ajuda.custom_minimum_size = Vector2(900, 460)
	_painel_ajuda.position = Vector2(-450, -230)
	_painel_ajuda.visible = false
	_painel_ajuda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ajuda := _rotulo("""COMO ESCANEAR (2 passos)
1. MARCAR: enquadre a criatura no visor [ ] e SEGURE Escanear ~1 s (a barra enche).
   Segurando, arraste o mesmo dedo para acompanhar a criatura; a mira também puxa um pouco para ela.
2. ACOMPANHAR: depois de marcada, cada poder que ela usar COM ELA NA TELA é registrado sozinho.
   Com os 2 poderes, sai a carta — com o estado do momento (ferida / normal / AUGE).

COMO FAZER ELA USAR PODERES
· Espere: ela usa um poder sozinha a cada 20–35 s.
· PEDRA perto dela = barulho (ela investiga). PEDRA NELA = reação forte (usa poder), mas ela vira para você.
· ECO = água no ponto da mira: como ela é de fogo, reage forte.
· Repetir o mesmo truque cansa: ela se acostuma. Varie.
· Se ela te VIR, ela ataca — e atacando também usa poderes.

A CRIATURA (Brasaurio): de fogo, da NOITE e da CHUVA. De dia dorme. Noite + chuva = AUGE (carta mais forte).
Provocada 2x em 30 s ela fica ENFURECIDA (auge por 60 s, se for noite).

PC: WASD · mouse · Shift correr · C agachar · F pedra · Q eco · segurar E/clique escanear · T momento · R recomeçar · H ajuda
(toque em qualquer lugar para fechar)""", 18)
	ajuda.autowrap_mode = TextServer.AUTOWRAP_WORD
	_painel_ajuda.add_child(ajuda)
	raiz.add_child(_painel_ajuda)

	toque = Toque.new()
	toque.main = self
	toque.set_anchors_preset(Control.PRESET_FULL_RECT)
	toque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(toque)
	_painel_ajuda.visible = true   # abre a ajuda na primeira vez
