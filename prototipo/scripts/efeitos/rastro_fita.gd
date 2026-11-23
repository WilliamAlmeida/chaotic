class_name RastroFita
extends MeshInstance3D
## Rastro em fita (ImmediateMesh) que segue um nó: projétil, lutador em investida ou salto. Fica no mundo
## (top_level, filho da arena, nunca do nó seguido): quando o alvo some, a fita termina de esmaecer e se
## libera sozinha. Com `helice_raio` > 0 o ponto gira em volta do rumo (rastro em espiral).

enum Plano { CAMERA, CHAO, VERTICAL }

## Nó seguido; quando deixa de ser válido, a fita para de crescer.
var alvo: Node3D
var cor_a := Color.WHITE
var cor_b := Color.WHITE
var largura := 0.3
## Vida (s) de cada ponto.
var duracao := 0.35
var helice_raio := 0.0
## Voltas por segundo da hélice.
var helice_freq := 0.0
var fase := 0.0
## Deslocamento (no mundo) em relação ao alvo.
var deslocamento := Vector3.ZERO
## Segue por no máximo esse tempo (s); < 0 = enquanto o alvo existir.
var seguir_por := -1.0
var plano: Plano = Plano.CAMERA
## Borda da fita (alfa 0 = sem borda): o miolo fica em cor_a/cor_b e as beiradas nesta cor. Dá contraste a fitas
## claras (vento) em chão claro (areia).
var cor_borda := Color(0, 0, 0, 0)
## >= 0: a fita corre no chão nessa altura, seguindo só o x/z do alvo (sombra do rastro).
var chao_y := -1.0

var _pontos: Array[Vector3] = []
var _idades: Array[float] = []
var _t := 0.0
var _imesh := ImmediateMesh.new()
var _ultimo_rumo := Vector3.FORWARD
var _mat: StandardMaterial3D


## Cria a fita em `pai` (normalmente a arena) seguindo `alvo_`.
static func criar(pai: Node, alvo_: Node3D, cor_a_: Color, cor_b_: Color, largura_: float, duracao_: float) -> RastroFita:
	var f := RastroFita.new()
	f.alvo = alvo_
	f.cor_a = cor_a_
	f.cor_b = cor_b_
	f.largura = largura_
	f.duracao = maxf(duracao_, 0.05)
	pai.add_child(f)
	return f


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _imesh
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = true
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.no_depth_test = false
	material_override = _mat
	# Teto de segurança: nenhuma fita vive mais que isso, mesmo com alvo eterno.
	create_tween().tween_interval(8.0).finished.connect(queue_free)


func _process(delta: float) -> void:
	_t += delta
	for i in _idades.size():
		_idades[i] += delta
	while not _idades.is_empty() and _idades[0] > duracao:
		_idades.pop_front()
		_pontos.pop_front()
	var seguindo: bool = is_instance_valid(alvo) and alvo.is_inside_tree() and (seguir_por < 0.0 or _t <= seguir_por)
	if seguindo:
		var p: Vector3 = alvo.global_position + deslocamento
		if not _pontos.is_empty():
			var rumo: Vector3 = p - _base_anterior
			if rumo.length() > 0.001:
				_ultimo_rumo = rumo.normalized()
		_base_anterior = p
		if chao_y >= 0.0:
			p.y = chao_y
		if helice_raio > 0.0:
			var u: Vector3 = _ultimo_rumo.cross(Vector3.UP)
			if u.length() < 0.01:
				u = Vector3.RIGHT
			u = u.normalized()
			var v: Vector3 = _ultimo_rumo.cross(u).normalized()
			var a: float = fase + _t * helice_freq * TAU
			p += (u * cos(a) + v * sin(a)) * helice_raio
		_pontos.append(p)
		_idades.append(0.0)
	elif _pontos.is_empty():
		queue_free()
		return
	_desenhar()


var _base_anterior := Vector3.ZERO


func _desenhar() -> void:
	_imesh.clear_surfaces()
	var n: int = _pontos.size()
	if n < 2:
		return
	var cam: Camera3D = get_viewport().get_camera_3d() if get_viewport() else null
	var com_borda: bool = cor_borda.a > 0.0
	var esq: Array[Vector3] = []
	var dir: Array[Vector3] = []
	var meio_c: Array[Color] = []
	var borda_c: Array[Color] = []
	for i in n:
		var p: Vector3 = _pontos[i]
		var seg: Vector3 = (_pontos[mini(i + 1, n - 1)] - _pontos[maxi(i - 1, 0)])
		if seg.length() < 0.0001:
			seg = _ultimo_rumo
		seg = seg.normalized()
		var lado: Vector3
		match plano:
			Plano.CHAO:
				lado = seg.cross(Vector3.UP)
			Plano.VERTICAL:
				lado = Vector3.UP
			_:
				var olhar: Vector3 = (cam.global_position - p) if cam else Vector3.UP
				lado = seg.cross(olhar)
		if lado.length() < 0.0001:
			lado = Vector3.RIGHT
		lado = lado.normalized()
		var vida: float = 1.0 - clampf(_idades[i] / duracao, 0.0, 1.0)
		var w: float = largura * 0.5 * vida
		var c: Color = cor_b.lerp(cor_a, vida)
		c.a = vida * vida * cor_a.a
		var cb := Color(cor_borda.r, cor_borda.g, cor_borda.b, vida * cor_borda.a)
		esq.append(p - lado * w)
		dir.append(p + lado * w)
		meio_c.append(c)
		borda_c.append(cb if com_borda else c)
	# Triângulos (não strip): com borda, cada trecho tem duas metades, beirada -> miolo -> beirada.
	_imesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat)
	for i in n - 1:
		var m0: Vector3 = (esq[i] + dir[i]) * 0.5
		var m1: Vector3 = (esq[i + 1] + dir[i + 1]) * 0.5
		_quad(esq[i], m0, m1, esq[i + 1], borda_c[i], meio_c[i], meio_c[i + 1], borda_c[i + 1])
		_quad(m0, dir[i], dir[i + 1], m1, meio_c[i], borda_c[i], borda_c[i + 1], meio_c[i + 1])
	_imesh.surface_end()


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	for par: Array in [[a, ca], [b, cb], [c, cc], [a, ca], [c, cc], [d, cd]]:
		_imesh.surface_set_color(par[1])
		_imesh.surface_add_vertex(par[0])
