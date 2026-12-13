class_name EfeitoScanner
extends Node3D
## Luz do scanner no mundo (direção "2 + 4" escolhida no playtest de 2026-12-13; docs/gui-conceito/
## scanner-feixe-conceitos.jpg; scan-por-observacao.md, Visual/Audio). Enquanto marca, um feixe fino sai do aparelho
## do pulso até a criatura e um anel holográfico com marcas sobe pelo corpo dela conforme a barra enche; ao marcar, o
## anel pulsa; a cada habilidade registrada, partículas voltam da criatura para o aparelho; ao concluir, o aparelho
## dá um clarão. Ao perder ou zerar, tudo apaga. Só apresentação: lê os sinais do Scan, não muda nada nele.
## Renderer GL Compatibility: sem luzes, só materiais aditivos/emissivos.

const P := preload("res://scripts/efeitos/pecas_efeito.gd")
const CIANO := Color(0.35, 0.95, 1.0)
const CIANO_CLARO := Color(0.85, 1.0, 1.0)
## Altura (m) de uma criatura de escala 1 (a mesma do HUD) e o raio do anel por escala.
const ALTURA_BASE := 2.0
const RAIO_BASE := 0.95
## Marcas do anel holográfico.
const MARCAS := 18
## Partículas que voltam ao aparelho por habilidade registrada, e o tempo de viagem (s).
const PARTICULAS_REGISTRO := 14
const VIAGEM := 0.55

var scan: Scan
var explorador: Explorador

var _feixe: MeshInstance3D
var _brilho: MeshInstance3D
var _anel: Node3D
var _mat_feixe: StandardMaterial3D
var _mat_brilho: StandardMaterial3D
var _mat_anel: StandardMaterial3D
var _alvo: Criatura
var _progresso := 0.0
var _intensidade := 0.0
var _t := 0.0
## Partículas voando para o aparelho: {no, de, atraso, t, desvio}.
var _voando: Array[Dictionary] = []


## Liga ao Scan e ao Explorador (a Região chama em _configurar_scan).
func ligar(p_scan: Scan, p_explorador: Explorador) -> void:
	scan = p_scan
	explorador = p_explorador
	if not scan.marcacao_mudou.is_connected(_ao_marcacao):
		scan.marcacao_mudou.connect(_ao_marcacao)
		scan.criatura_marcada.connect(_ao_marcar)
		scan.poder_registrado.connect(_ao_registrar)
		scan.carta_concluida.connect(_ao_concluir)
		scan.progresso_zerado.connect(_apagar)
		scan.marca_perdida.connect(func(_c: Criatura) -> void: _apagar())


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	_mat_feixe = _material(CIANO_CLARO, 0.95)
	_mat_brilho = _material(CIANO, 0.3)
	_mat_anel = _material(CIANO, 0.85)
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 1.0
	cilindro.bottom_radius = 1.0
	cilindro.height = 1.0
	cilindro.radial_segments = 8
	cilindro.rings = 1
	_feixe = _peca(cilindro, _mat_feixe)
	_brilho = _peca(cilindro, _mat_brilho)
	# Anel holográfico: o aro fino e as marcas em volta (como uma régua).
	_anel = Node3D.new()
	add_child(_anel)
	var aro := MeshInstance3D.new()
	aro.mesh = P.anel_plano(0.9)
	aro.material_override = _mat_anel
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_anel.add_child(aro)
	var marca := BoxMesh.new()
	marca.size = Vector3(0.03, 0.16, 0.03)
	for i: int in MARCAS:
		var a := TAU * i / MARCAS
		var m := MeshInstance3D.new()
		m.mesh = marca
		m.material_override = _mat_anel
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(cos(a), 0.08 if i % 3 == 0 else 0.04, sin(a)) * Vector3(1.04, 1.0, 1.04)
		m.scale = Vector3.ONE if i % 3 == 0 else Vector3(1.0, 0.5, 1.0)
		_anel.add_child(m)
	_esconder()


func _material(cor: Color, alfa: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.albedo_color = Color(cor, alfa)
	m.set_meta(&"alfa", alfa)
	return m


func _peca(malha: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malha
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## true enquanto o feixe aparece (testes e capturas).
func feixe_visivel() -> bool:
	return _feixe != null and _feixe.visible


## Altura relativa (0 a 1) do anel no corpo da criatura (testes).
func altura_anel() -> float:
	return _progresso


func _ao_marcacao(progresso: float, estado: StringName, criatura: Criatura) -> void:
	if estado == Scan.MARCANDO and is_instance_valid(criatura) and progresso > 0.0:
		_alvo = criatura
		_progresso = progresso
	elif estado != Scan.MARCANDO:
		_alvo = null


func _ao_marcar(c: Criatura, _total: int) -> void:
	_alvo = null
	if not is_instance_valid(c) or not is_inside_tree():
		return
	# Pulso: um anel que se abre nos pés da criatura e um clarão no aparelho.
	var escala := _escala(c)
	var r := P.raiz(get_parent(), c.global_position + Vector3.UP * 0.1, 0.6, "PulsoScan")
	var mat := P.mat_energia(CIANO, CIANO_CLARO, 0.9, 1.8)
	var anel := P.malha_em(r, P.malha(&"anel"), mat, Vector3.ZERO, Vector3.ONE * RAIO_BASE * escala)
	r.create_tween().tween_property(anel, "scale", Vector3.ONE * RAIO_BASE * escala * 2.2, 0.5) \
		.set_ease(Tween.EASE_OUT)
	P.esmaecer(r, mat, 0.5)
	EfeitoEco.clarao(get_parent(), explorador.ponto_scanner(), CIANO, 0.35)


func _ao_registrar(_poder: PoderDados, _n: int, _total: int) -> void:
	var c := scan.marcada if scan != null and is_instance_valid(scan.marcada) else null
	if c == null or not is_inside_tree():
		return
	var escala := _escala(c)
	var mat := _material(CIANO_CLARO, 1.0)
	var esfera := SphereMesh.new()
	esfera.radius = 0.06
	esfera.height = 0.12
	esfera.radial_segments = 6
	esfera.rings = 3
	for i: int in PARTICULAS_REGISTRO:
		var m := MeshInstance3D.new()
		m.mesh = esfera
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var de := c.global_position + Vector3(randf_range(-0.6, 0.6) * escala, randf_range(0.3, 1.6) * escala,
				randf_range(-0.6, 0.6) * escala)
		m.global_position = de
		_voando.append({"no": m, "de": de, "atraso": i * 0.025, "t": 0.0,
			"desvio": Vector3(randf_range(-1.0, 1.0), randf_range(0.4, 1.2), randf_range(-1.0, 1.0))})


func _ao_concluir(_s: ScanDados) -> void:
	_alvo = null
	if explorador == null or not is_inside_tree():
		return
	var aparelho := explorador.ponto_scanner()
	EfeitoEco.clarao(get_parent(), aparelho, CIANO_CLARO, 0.7)
	P.particulas(P.raiz(get_parent(), aparelho, 0.8, "ScanConcluido"), aparelho, {"quantidade": 30,
		"cor": CIANO_CLARO, "cor_fim": Color(CIANO, 0.0), "malha": &"fagulha", "tamanho": 0.07, "vida": 0.5,
		"vel_min": 1.5, "vel_max": 4.0, "gravidade": Vector3.ZERO, "amortecer": 3.0})


func _apagar() -> void:
	_alvo = null
	_progresso = 0.0


func _esconder() -> void:
	_feixe.visible = false
	_brilho.visible = false
	_anel.visible = false


func _escala(c: Criatura) -> float:
	return c.especie.escala if c.especie != null else 1.0


func _process(delta: float) -> void:
	_t += delta
	_voar(delta)
	var ativo := is_instance_valid(_alvo) and _alvo.is_inside_tree() and explorador != null
	_intensidade = move_toward(_intensidade, 1.0 if ativo else 0.0, delta * 6.0)
	if _intensidade <= 0.0 or not is_instance_valid(_alvo):
		_esconder()
		return
	var escala := _escala(_alvo)
	var de := explorador.ponto_scanner()
	var ate := _alvo.global_position + Vector3.UP * ALTURA_BASE * escala * (0.25 + 0.5 * _progresso)
	_alinhar(_feixe, de, ate, 0.012)
	_alinhar(_brilho, de, ate, 0.045 + 0.015 * sin(_t * 18.0))
	_anel.visible = true
	_anel.global_position = _alvo.global_position + Vector3.UP * ALTURA_BASE * escala * _progresso
	_anel.scale = Vector3.ONE * RAIO_BASE * escala * (1.0 + 0.04 * sin(_t * 9.0))
	_anel.rotation.y = _t * 1.2
	var piscar := 0.85 + 0.15 * sin(_t * 30.0)
	for m: StandardMaterial3D in [_mat_feixe, _mat_brilho, _mat_anel]:
		m.albedo_color.a = float(m.get_meta(&"alfa")) * _intensidade * piscar


## Cilindro de raio `raio` ligando `de` a `ate`.
func _alinhar(m: MeshInstance3D, de: Vector3, ate: Vector3, raio: float) -> void:
	var eixo := ate - de
	var comprimento := eixo.length()
	if comprimento < 0.05:
		m.visible = false
		return
	m.visible = true
	var y := eixo / comprimento
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	m.global_transform = Transform3D(Basis(x * raio, y * comprimento, z * raio), (de + ate) * 0.5)


## Partículas de dados voltando ao aparelho numa curva (o aparelho se move: o destino é lido a cada quadro).
func _voar(delta: float) -> void:
	if _voando.is_empty() or explorador == null:
		return
	var aparelho := explorador.ponto_scanner()
	for i: int in range(_voando.size() - 1, -1, -1):
		var v: Dictionary = _voando[i]
		var no := v["no"] as MeshInstance3D
		if not is_instance_valid(no):
			_voando.remove_at(i)
			continue
		if float(v["atraso"]) > 0.0:
			v["atraso"] = float(v["atraso"]) - delta
			continue
		v["t"] = float(v["t"]) + delta / VIAGEM
		var t := clampf(float(v["t"]), 0.0, 1.0)
		var de: Vector3 = v["de"]
		var meio := (de + aparelho) * 0.5 + (v["desvio"] as Vector3)
		no.global_position = de.lerp(meio, t).lerp(meio.lerp(aparelho, t), t)
		no.scale = Vector3.ONE * (1.0 - 0.6 * t)
		if t >= 1.0:
			no.queue_free()
			_voando.remove_at(i)
