class_name PecasEfeito
extends RefCounted
## Biblioteca de peças dos efeitos de poder: malhas geradas por código (lança, lasca, agulha, pena, pérola,
## âncora, cometa, feixe, prisma, pilar, leque, anel, redemoinho, gota, raio, nota, concha...), materiais
## (energia, chão, cel shading) e partículas. Cada malha nasce com tamanho 1 e o chamador escala; a cor vem
## do material. Tudo aqui é só visual: nenhuma peça tem colisão nem usa o gerador da luta.

const SHADER_ENERGIA := preload("res://shaders/efeito_energia.gdshader")
const SHADER_CHAO := preload("res://shaders/efeito_chao.gdshader")
## Estilos do desenho no chão (índice do uniform `estilo` do efeito_chao.gdshader).
const ESTILOS_CHAO: Dictionary = {
	&"padrao": 0, &"ondas": 1, &"rachaduras": 2, &"chamas": 3, &"espiral": 4, &"runa": 5, &"alvo": 6,
	&"pauta": 7, &"placas": 8, &"fumaca": 9, &"sol": 10, &"setas": 11, &"queimado": 12, &"molhado": 13,
	&"eletrico": 14,
}
## Ordem de desenho da marca no chão: antes do aviso (prioridade 0), que nunca fica escondido por ela.
const PRIORIDADE_MARCA := -1
## Giro que leva o eixo +Y das malhas de revolução para a frente (-Z) do projétil.
const DEITAR := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))

static var _malhas: Dictionary = {}
static var _mat_particula: StandardMaterial3D


# =====================================================================
# Materiais
# =====================================================================

## Energia: núcleo na cor, borda clara, sem luz. brilho > 1 alimenta o glow da arena.
static func mat_energia(cor: Color, borda: Color, alfa := 1.0, brilho := 1.4, faixas := 0.0,
		nucleo_branco := 0.0, miolo_vazado := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_ENERGIA
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("cor_borda", borda)
	m.set_shader_parameter("alfa", alfa)
	# O chão das arenas é claro e o glow já soma: brilho alto lava a cor para branco.
	m.set_shader_parameter("brilho", 1.0 + (brilho - 1.0) * 0.45)
	m.set_shader_parameter("faixas", faixas)
	m.set_shader_parameter("nucleo_branco", nucleo_branco)
	m.set_shader_parameter("miolo_vazado", miolo_vazado)
	return m


## Sólido em cel shading com contorno (pedra, âncora, prisma): lê bem em chão claro e escuro.
static func mat_solido(cor: Color, emissao := 0.0, contorno := true) -> ShaderMaterial:
	return Efeitos.material_toon(cor, emissao, contorno, 2.4)


## Desenho no chão (aviso ou marca). forma 0 = círculo, 1 = faixa.
static func mat_chao(cor: Color, borda: Color, estilo: StringName, forma := 0, marca := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER_CHAO
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("cor_borda", borda)
	m.set_shader_parameter("cor_escura", escurecer(cor, 0.78))
	m.set_shader_parameter("estilo", int(ESTILOS_CHAO.get(estilo, 0)))
	m.set_shader_parameter("forma", forma)
	m.set_shader_parameter("marca", marca)
	return m


## Material das partículas: cor de vértice (CPUParticles3D.color e color_ramp), sem luz.
static func mat_particula() -> StandardMaterial3D:
	if _mat_particula == null:
		_mat_particula = StandardMaterial3D.new()
		_mat_particula.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_particula.vertex_color_use_as_albedo = true
		_mat_particula.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_particula.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat_particula


## Tom escuro saturado da mesma cor (contorno de chão claro, fumaça, crosta).
static func escurecer(cor: Color, quanto := 0.6) -> Color:
	return Color.from_hsv(cor.h, minf(1.0, cor.s * 1.1 + 0.1), cor.v * (1.0 - quanto))


# =====================================================================
# Nós
# =====================================================================

## Nó raiz de um efeito: some sozinho depois de `vida` segundos (e junto com o pai, se ele sumir antes).
static func raiz(pai: Node, pos: Vector3, vida: float, nome := "Efeito") -> Node3D:
	var r := Node3D.new()
	r.name = nome
	r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pai.add_child(r)
	r.global_position = pos
	r.create_tween().tween_interval(maxf(vida, 0.05)).finished.connect(r.queue_free)
	return r


## MeshInstance3D sem sombra, filho de `pai`, na posição local `pos`.
static func malha_em(pai: Node3D, malha_: Mesh, mat: Material, pos := Vector3.ZERO, escala := Vector3.ONE,
		base := Basis.IDENTITY) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malha_
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pai.add_child(m)
	# Escala no referencial da própria peça (Basis.scaled escalaria nos eixos do mundo, depois do giro).
	m.transform = Transform3D(base * Basis.from_scale(escala), pos)
	return m


## Some o material (alfa → 0) em `duracao`, depois de `atraso`. Funciona com efeito_energia e efeito_chao.
static func esmaecer(no: Node, mat: ShaderMaterial, duracao: float, atraso := 0.0, de := 1.0) -> void:
	var tw := no.create_tween()
	tw.tween_method(func(a: float) -> void: mat.set_shader_parameter("alfa", a), de, 0.0, maxf(duracao, 0.01)) \
		.set_delay(atraso)


## Desenho no chão (círculo de raio `raio`) com a vida dada; esmaece no último terço. `chao_y`: altura do chão
## (0 na arena; no mundo, a do terreno no ponto). `alfa`: opacidade máxima (a marca leve do elemento usa menos).
static func marca(pai: Node, pos: Vector3, raio: float, estilo: StringName, cor: Color, borda: Color,
		vida: float, chao_y := 0.0, alfa := 1.0) -> void:
	if estilo == &"nenhuma" or estilo == &"" or vida <= 0.0:
		return
	var r := raiz(pai, Vector3(pos.x, chao_y + 0.035, pos.z), vida, "Marca")
	var mat := mat_chao(cor, borda, estilo, 0, true)
	mat.render_priority = PRIORIDADE_MARCA
	mat.set_shader_parameter("semente", fmod(absf(pos.x * 3.1 + pos.z * 1.7), 10.0))
	mat.set_shader_parameter("alfa", alfa)
	malha_em(r, malha(&"plano"), mat, Vector3.ZERO, Vector3(raio, 1.0, raio))
	esmaecer(r, mat, vida * 0.4, vida * 0.6, alfa)


# =====================================================================
# Partículas
# =====================================================================

## Estouro ou fluxo de partículas (CPUParticles3D: o renderer é GL Compatibility). Opções:
## quantidade, cor, cor_fim, malha (esfera, fagulha, lasca, pena, gota, fumaca, seixo, bolha, cristal, brasa,
## nota, areia, chama), tamanho, vida, vel_min, vel_max, direcao, abertura (graus), gravidade, forma ("ponto",
## "esfera", "anel", "disco"), raio_forma, continuo, amortecer, radial, tangencial, crescer, girar, alinhar.
static func particulas(pai: Node, pos: Vector3, o: Dictionary) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.local_coords = false
	var tipo: StringName = o.get("malha", &"esfera")
	var tam: float = o.get("tamanho", 0.12)
	p.mesh = malha_particula(tipo, tam)
	p.amount = clampi(int(o.get("quantidade", 16)), 1, VisualPoder.MAX_PARTICULAS)
	var vida: float = o.get("vida", 0.5)
	p.lifetime = vida
	var continuo: bool = o.get("continuo", false)
	p.one_shot = not continuo
	p.explosiveness = 0.0 if continuo else float(o.get("explosividade", 1.0))
	p.direction = o.get("direcao", Vector3.UP)
	p.spread = o.get("abertura", 180.0)
	p.initial_velocity_min = o.get("vel_min", 2.0)
	p.initial_velocity_max = o.get("vel_max", 6.0)
	p.gravity = o.get("gravidade", Vector3(0, -9.8, 0))
	p.damping_min = o.get("amortecer", 0.0)
	p.damping_max = o.get("amortecer", 0.0)
	p.radial_accel_min = o.get("radial", 0.0)
	p.radial_accel_max = o.get("radial", 0.0)
	p.tangential_accel_min = o.get("tangencial", 0.0)
	p.tangential_accel_max = o.get("tangencial", 0.0)
	p.particle_flag_align_y = o.get("alinhar", tipo == &"fagulha")
	if o.get("girar", 0.0) != 0.0:
		p.particle_flag_rotate_y = true
		p.angle_min = 0.0
		p.angle_max = 360.0
		p.angular_velocity_min = -float(o["girar"])
		p.angular_velocity_max = float(o["girar"])
	match String(o.get("forma", "ponto")):
		"esfera":
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = o.get("raio_forma", 0.5)
		"anel":
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			p.emission_ring_axis = Vector3.UP
			p.emission_ring_radius = o.get("raio_forma", 1.0)
			p.emission_ring_inner_radius = float(o.get("raio_forma", 1.0)) * 0.85
			p.emission_ring_height = 0.1
		"disco":
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			p.emission_ring_axis = Vector3.UP
			p.emission_ring_radius = o.get("raio_forma", 1.0)
			p.emission_ring_inner_radius = 0.0
			p.emission_ring_height = 0.1
	var cor: Color = o.get("cor", Color.WHITE)
	var cor_fim: Color = o.get("cor_fim", cor)
	p.color = Color.WHITE
	var rampa := Gradient.new()
	rampa.set_color(0, cor)
	rampa.set_color(1, Color(cor_fim.r, cor_fim.g, cor_fim.b, 0.0))
	if tipo == &"fumaca":
		rampa.add_point(0.25, Color(cor.r, cor.g, cor.b, cor.a * 0.8))
	p.color_ramp = rampa
	var curva := Curve.new()
	if o.get("crescer", tipo == &"fumaca"):
		curva.add_point(Vector2(0.0, 0.45))
		curva.add_point(Vector2(1.0, 1.0))
	else:
		curva.add_point(Vector2(0.0, 1.0))
		curva.add_point(Vector2(1.0, 0.15))
	p.scale_amount_curve = curva
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	pai.add_child(p)
	p.global_position = pos
	p.emitting = true
	if not continuo:
		p.create_tween().tween_interval(vida + 0.3).finished.connect(p.queue_free)
	return p


## Malha (já com material de partícula) de cada tipo de partícula, no tamanho dado.
static func malha_particula(tipo: StringName, tam: float) -> Mesh:
	var chave := "part:%s:%.3f" % [tipo, tam]
	if _malhas.has(chave):
		return _malhas[chave]
	var m: Mesh
	match tipo:
		&"fagulha":
			var b := BoxMesh.new()
			b.size = Vector3(tam * 0.35, tam * 3.2, tam * 0.35)
			m = b
		&"chama":
			# Língua de fogo (base larga, ponta fina, eixo +Y): com "alinhar", aponta para onde a partícula vai.
			m = _copiar_escalado(torno([Vector2(0, -0.4), Vector2(0.22, -0.3), Vector2(0.2, 0.05), Vector2(0.1, 0.42),
				Vector2(0, 0.8)], 6), tam * 2.0)
		&"lasca", &"seixo", &"cristal", &"pena", &"nota", &"brasa":
			var base_nome: StringName = {&"lasca": &"lasca", &"seixo": &"seixo", &"cristal": &"cristal",
				&"pena": &"pena", &"nota": &"nota", &"brasa": &"cristal"}[tipo]
			m = _copiar_escalado(malha(base_nome), tam * 2.0)
		&"fumaca":
			var s := SphereMesh.new()
			s.radius = tam
			s.height = tam * 2.0
			s.radial_segments = 10
			s.rings = 5
			m = s
		&"gota":
			m = _copiar_escalado(malha(&"gota"), tam * 1.6)
		&"bolha":
			var s := SphereMesh.new()
			s.radius = tam
			s.height = tam * 2.0
			s.radial_segments = 10
			s.rings = 6
			m = s
		&"areia":
			var b := BoxMesh.new()
			b.size = Vector3.ONE * tam * 0.6
			m = b
		_:
			var s := SphereMesh.new()
			s.radius = tam * 0.6
			s.height = tam * 1.2
			s.radial_segments = 8
			s.rings = 4
			m = s
	if m is PrimitiveMesh:
		(m as PrimitiveMesh).material = mat_particula()
	else:
		(m as ArrayMesh).surface_set_material(0, mat_particula())
	_malhas[chave] = m
	return m


static func _copiar_escalado(origem: Mesh, fator: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(origem, 0, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * fator), Vector3.ZERO))
	return st.commit()


# =====================================================================
# Malhas (tamanho 1; cache por nome)
# =====================================================================

## Malha da biblioteca pelo nome. Formas de revolução ficam em pé (eixo +Y); planas, no plano XZ.
static func malha(nome: StringName) -> Mesh:
	if _malhas.has(nome):
		return _malhas[nome]
	var m: Mesh
	match nome:
		&"esfera":
			var s := SphereMesh.new()
			s.radial_segments = 16
			s.rings = 8
			s.radius = 1.0
			s.height = 2.0
			m = s
		&"plano":
			var pl := PlaneMesh.new()
			pl.size = Vector2(2.0, 2.0)
			m = pl
		&"faixa":
			var pl := PlaneMesh.new()
			pl.size = Vector2(1.0, 1.0)
			m = pl
		&"agulha":
			m = torno([Vector2(0, -0.5), Vector2(0.07, -0.3), Vector2(0.05, 0.3), Vector2(0, 0.5)], 6)
		&"lanca":
			m = torno([Vector2(0, -0.5), Vector2(0.09, -0.15), Vector2(0.13, 0.12), Vector2(0, 0.5)], 4)
		&"cometa":
			m = torno([Vector2(0, -1.0), Vector2(0.2, -0.55), Vector2(0.45, -0.1), Vector2(0.5, 0.1),
				Vector2(0.38, 0.35), Vector2(0, 0.5)], 12)
		&"gota":
			m = torno([Vector2(0, 0.75), Vector2(0.18, 0.4), Vector2(0.42, 0.05), Vector2(0.45, -0.15),
				Vector2(0.32, -0.4), Vector2(0, -0.5)], 12)
		&"pilar":
			m = torno([Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.82), Vector2(0.55, 1.0), Vector2(0, 1.05)], 6)
		&"prisma":
			m = torno([Vector2(0, 0), Vector2(1, 0), Vector2(0.9, 0.78), Vector2(0, 1.2)], 3)
		&"cristal":
			m = torno([Vector2(0, -0.5), Vector2(0.32, -0.12), Vector2(0.3, 0.2), Vector2(0, 0.5)], 6)
		&"cone":
			m = torno([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)], 14)
		&"coluna":
			m = torno([Vector2(0, 0), Vector2(1, 0), Vector2(0.8, 1), Vector2(0, 1)], 12, true)
		&"seixo":
			m = torno([Vector2(0, -0.5), Vector2(0.4, -0.35), Vector2(0.5, 0.0), Vector2(0.38, 0.32),
				Vector2(0, 0.45)], 6, false, 0.22)
		&"onda":
			m = torno([Vector2(1.0, 0.0), Vector2(1.0, 0.45), Vector2(0.94, 0.8), Vector2(0.82, 0.95),
				Vector2(0.74, 0.9)], 40, true)
		&"funil":
			m = torno([Vector2(0.12, 0.0), Vector2(0.28, 0.5), Vector2(0.55, 1.2), Vector2(1.0, 2.0)], 18, true)
		&"cupula":
			m = torno([Vector2(1.0, 0.0), Vector2(0.92, 0.4), Vector2(0.7, 0.72), Vector2(0.38, 0.93),
				Vector2(0.0, 1.0)], 18, true)
		&"coroa":
			# Coroa de respingo: parede que abre para fora e termina em pontas.
			m = _coroa(12)
		&"anel":
			m = anel_plano(0.82)
		&"anel_fino":
			m = anel_plano(0.93)
		&"disco":
			m = anel_plano(0.0)
		&"leque":
			m = setor(deg_to_rad(80.0), 0.12)
		&"seta":
			# Triângulo achatado no XZ com a ponta na origem, abrindo para -Z (gire 180° para apontar para -Z).
			m = setor(deg_to_rad(55.0), 0.0, 4)
		&"mira":
			# Mira de frente (plano XY): quatro traços em volta do centro.
			var st := SurfaceTool.new()
			for i in 4:
				var b := Basis(Vector3.BACK, PI / 2.0 * i)
				st.append_from(_caixa(Vector3(0.12, 0.42, 0.04)), 0, Transform3D(b, b * Vector3(0, 0.62, 0)))
			st.append_from(_caixa(Vector3(0.22, 0.22, 0.04)), 0, Transform3D(Basis(Vector3.BACK, PI / 4.0), Vector3.ZERO))
			m = st.commit()
		&"divisa":
			# Duas divisas "V" empilhadas, de frente (plano XY): investida vindo.
			var st := SurfaceTool.new()
			for k in 2:
				for lado in [-1.0, 1.0]:
					st.append_from(_caixa(Vector3(0.62, 0.16, 0.04)), 0,
						Transform3D(Basis(Vector3.BACK, 0.7 * lado), Vector3(0.24 * lado, 0.25 - k * 0.42, 0)))
			m = st.commit()
		&"seta_cima":
			# Seta para cima, de frente (plano XY): salto.
			var st := SurfaceTool.new()
			st.append_from(extrudar([Vector2(0, 0.7), Vector2(0.5, 0.1), Vector2(-0.5, 0.1)], 0.05), 0, Transform3D.IDENTITY)
			st.append_from(_caixa(Vector3(0.24, 0.6, 0.05)), 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.2, 0)))
			m = st.commit()
		&"espiral":
			m = _espiral(3, 1.6)
		&"meia_lua":
			m = meia_lua(1.25, 0.42)
		&"lamina":
			m = meia_lua(1.5, 0.3)
		&"garra":
			var st := SurfaceTool.new()
			for i in 3:
				st.append_from(meia_lua(0.85, 0.22), 0,
					Transform3D(Basis.IDENTITY, Vector3((i - 1) * 0.42, 0, (absf(i - 1.0)) * 0.12)))
			m = st.commit()
		&"lasca":
			m = extrudar([Vector2(-0.3, -0.5), Vector2(0.22, -0.38), Vector2(0.36, 0.12), Vector2(0.02, 0.55),
				Vector2(-0.32, 0.12)], 0.14)
		&"estilhaco":
			var st := SurfaceTool.new()
			st.append_from(malha(&"lasca"), 0, Transform3D(Basis(Vector3.FORWARD, 0.3), Vector3(0, 0.1, 0)))
			st.append_from(malha(&"lasca"), 0, Transform3D(Basis(Vector3.UP, 1.4).scaled(Vector3.ONE * 0.75),
				Vector3(0.22, -0.15, 0.1)))
			st.append_from(malha(&"lasca"), 0, Transform3D(Basis(Vector3.RIGHT, 1.2).scaled(Vector3.ONE * 0.6),
				Vector3(-0.2, -0.2, -0.1)))
			m = st.commit()
		&"pena":
			m = _pena()
		&"nota":
			m = _nota()
		&"concha":
			m = _concha()
		&"ancora":
			m = _ancora()
		&"dardo":
			var st := SurfaceTool.new()
			st.append_from(malha(&"agulha"), 0, Transform3D.IDENTITY)
			for i in 3:
				var b := Basis(Vector3.UP, TAU * i / 3.0)
				st.append_from(extrudar([Vector2(0, -0.5), Vector2(0.18, -0.5), Vector2(0, -0.2)], 0.02), 0,
					Transform3D(b * Basis(Vector3.RIGHT, PI / 2.0) , Vector3.ZERO))
			m = st.commit()
		&"sol":
			m = _sol(10)
		&"estrela":
			m = _sol(6)
		&"punho":
			m = _punho()
		&"placa":
			var b := BoxMesh.new()
			b.size = Vector3(1.0, 1.0, 0.28)
			m = b
		&"caixa":
			var b := BoxMesh.new()
			b.size = Vector3.ONE
			m = b
		&"cilindro":
			var c := CylinderMesh.new()
			c.top_radius = 1.0
			c.bottom_radius = 1.0
			c.height = 1.0
			c.radial_segments = 12
			c.rings = 1
			m = c
		&"toro":
			var t := TorusMesh.new()
			t.inner_radius = 0.8
			t.outer_radius = 1.0
			t.rings = 36
			t.ring_segments = 8
			m = t
		_:
			m = malha(&"esfera")
	_malhas[nome] = m
	return m


## Sólido de revolução em torno de +Y a partir do perfil (x = raio, y = altura). `aberto` não fecha as pontas;
## `irregular` > 0 deforma o raio de cada vértice (pedra), sem sorteio. UV.y = altura relativa.
static func torno(perfil: Array, lados: int, aberto := false, irregular := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0: float = (perfil[0] as Vector2).y
	var y1: float = (perfil[perfil.size() - 1] as Vector2).y
	var faixa_y: float = maxf(absf(y1 - y0), 0.001)
	for i in perfil.size() - 1:
		var a: Vector2 = perfil[i]
		var b: Vector2 = perfil[i + 1]
		for j in lados:
			var t0: float = TAU * j / lados
			var t1: float = TAU * (j + 1) / lados
			var ra0: float = a.x * (1.0 + irregular * _ruido(i, j))
			var ra1: float = a.x * (1.0 + irregular * _ruido(i, j + 1))
			var rb0: float = b.x * (1.0 + irregular * _ruido(i + 1, j))
			var rb1: float = b.x * (1.0 + irregular * _ruido(i + 1, j + 1))
			var p00 := Vector3(cos(t0) * ra0, a.y, sin(t0) * ra0)
			var p01 := Vector3(cos(t1) * ra1, a.y, sin(t1) * ra1)
			var p10 := Vector3(cos(t0) * rb0, b.y, sin(t0) * rb0)
			var p11 := Vector3(cos(t1) * rb1, b.y, sin(t1) * rb1)
			var va: float = (a.y - y0) / faixa_y
			var vb: float = (b.y - y0) / faixa_y
			var u0: float = float(j) / lados
			var u1: float = float(j + 1) / lados
			_tri(st, p00, p11, p10, Vector2(u0, va), Vector2(u1, vb), Vector2(u0, vb))
			_tri(st, p00, p01, p11, Vector2(u0, va), Vector2(u1, va), Vector2(u1, vb))
	if aberto:
		pass
	st.generate_normals()
	return st.commit()


## Pseudo-ruído fixo em -1..1 (forma de pedra sempre igual, sem gerador).
static func _ruido(i: int, j: int) -> float:
	return sin(float(i) * 12.9898 + float(posmod(j, 6)) * 78.233) * 0.5 + sin(float(posmod(j, 6)) * 3.7 + i) * 0.5


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ua := Vector2.ZERO, ub := Vector2.ZERO,
		uc := Vector2.ZERO) -> void:
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_uv(uc)
	st.add_vertex(c)


## Anel plano no XZ (raio externo 1, interno `interno`). UV.y = 0 dentro, 1 fora.
static func anel_plano(interno: float, lados := 48) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in lados:
		var t0: float = TAU * j / lados
		var t1: float = TAU * (j + 1) / lados
		var i0 := Vector3(cos(t0), 0, sin(t0)) * interno
		var i1 := Vector3(cos(t1), 0, sin(t1)) * interno
		var e0 := Vector3(cos(t0), 0, sin(t0))
		var e1 := Vector3(cos(t1), 0, sin(t1))
		var u0: float = float(j) / lados
		var u1: float = float(j + 1) / lados
		_tri(st, i0, e0, e1, Vector2(u0, 0), Vector2(u0, 1), Vector2(u1, 1))
		_tri(st, i0, e1, i1, Vector2(u0, 0), Vector2(u1, 1), Vector2(u1, 0))
	st.generate_normals()
	return st.commit()


## Setor (leque) no XZ aberto para -Z, de `angulo` total, do raio `interno` a 1. UV.y = radial.
static func setor(angulo: float, interno: float, passos := 18) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in passos:
		var t0: float = -angulo / 2.0 + angulo * j / passos
		var t1: float = -angulo / 2.0 + angulo * (j + 1) / passos
		var d0 := Vector3(sin(t0), 0, -cos(t0))
		var d1 := Vector3(sin(t1), 0, -cos(t1))
		var u0: float = float(j) / passos
		var u1: float = float(j + 1) / passos
		_tri(st, d0 * interno, d0, d1, Vector2(u0, 0), Vector2(u0, 1), Vector2(u1, 1))
		_tri(st, d0 * interno, d1, d1 * interno, Vector2(u0, 0), Vector2(u1, 1), Vector2(u1, 0))
	st.generate_normals()
	return st.commit()


## Meia-lua no XZ virada para -Z: grossa no meio, fina nas pontas (corte, lâmina de vento, garra).
static func meia_lua(abertura: float, grossura: float, passos := 16) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in passos:
		var a0: float = lerpf(-abertura, abertura, float(i) / passos)
		var a1: float = lerpf(-abertura, abertura, float(i + 1) / passos)
		var e0 := Vector3(sin(a0), 0, -cos(a0))
		var e1 := Vector3(sin(a1), 0, -cos(a1))
		var i0 := e0 * (1.0 - grossura * cos(a0 / abertura * PI / 2.0))
		var i1 := e1 * (1.0 - grossura * cos(a1 / abertura * PI / 2.0))
		var u0: float = float(i) / passos
		var u1: float = float(i + 1) / passos
		_tri(st, e0, e1, i1, Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0))
		_tri(st, e0, i1, i0, Vector2(u0, 1), Vector2(u1, 0), Vector2(u0, 0))
	st.generate_normals()
	return st.commit()


## Polígono 2D (XY) extrudado em Z com a espessura dada (lasca, barbatana).
static func extrudar(pontos: Array, espessura: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = pontos.size()
	var h: float = espessura / 2.0
	var centro := Vector2.ZERO
	for p: Vector2 in pontos:
		centro += p / n
	for i in n:
		var a: Vector2 = pontos[i]
		var b: Vector2 = pontos[(i + 1) % n]
		_tri(st, Vector3(centro.x, centro.y, h), Vector3(b.x, b.y, h), Vector3(a.x, a.y, h))
		_tri(st, Vector3(centro.x, centro.y, -h), Vector3(a.x, a.y, -h), Vector3(b.x, b.y, -h))
		_tri(st, Vector3(a.x, a.y, h), Vector3(b.x, b.y, -h), Vector3(a.x, a.y, -h))
		_tri(st, Vector3(a.x, a.y, h), Vector3(b.x, b.y, h), Vector3(b.x, b.y, -h))
	st.generate_normals()
	return st.commit()


## Raio em zigue-zague (duas fitas em cruz, vistas de qualquer lado) de comprimento 1 ao longo de +Y.
## Cada chamada sai diferente pelo gerador visual dado (nunca o da luta).
static func raio(rng: RandomNumberGenerator, segmentos := 7, largura := 0.06) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pontos: Array[Vector3] = []
	for i in segmentos + 1:
		var t: float = float(i) / segmentos
		var desvio: float = 0.0 if i == 0 or i == segmentos else 0.16
		pontos.append(Vector3(rng.randf_range(-desvio, desvio), t, rng.randf_range(-desvio, desvio)))
	for lado: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		for i in segmentos:
			var a: Vector3 = pontos[i]
			var b: Vector3 = pontos[i + 1]
			var w: float = largura * (1.0 - 0.5 * float(i) / segmentos)
			_tri(st, a - lado * w, a + lado * w, b + lado * w, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1))
			_tri(st, a - lado * w, b + lado * w, b - lado * w, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1))
	st.generate_normals()
	return st.commit()


static func _espiral(bracos: int, voltas: float, passos := 40) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in bracos:
		var fase: float = TAU * k / bracos
		for i in passos:
			var t0: float = float(i) / passos
			var t1: float = float(i + 1) / passos
			var a0: float = fase + t0 * voltas * TAU
			var a1: float = fase + t1 * voltas * TAU
			var r0: float = lerpf(0.08, 1.0, t0)
			var r1: float = lerpf(0.08, 1.0, t1)
			var w0: float = 0.02 + 0.12 * t0
			var w1: float = 0.02 + 0.12 * t1
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			_tri(st, d0 * (r0 - w0), d0 * (r0 + w0), d1 * (r1 + w1), Vector2(0, t0), Vector2(1, t0), Vector2(1, t1))
			_tri(st, d0 * (r0 - w0), d1 * (r1 + w1), d1 * (r1 - w1), Vector2(0, t0), Vector2(1, t1), Vector2(0, t1))
	st.generate_normals()
	return st.commit()


static func _coroa(pontas: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados: int = pontas * 2
	for j in lados:
		var t0: float = TAU * j / lados
		var t1: float = TAU * (j + 1) / lados
		var alto0: float = 1.0 if j % 2 == 0 else 0.55
		var alto1: float = 1.0 if (j + 1) % 2 == 0 else 0.55
		var b0 := Vector3(cos(t0), 0, sin(t0)) * 0.7
		var b1 := Vector3(cos(t1), 0, sin(t1)) * 0.7
		var c0 := Vector3(cos(t0), alto0, sin(t0)) * Vector3(1.0, 1.0, 1.0)
		var c1 := Vector3(cos(t1), alto1, sin(t1))
		_tri(st, b0, c0, c1, Vector2(0, 0), Vector2(0, 1), Vector2(1, 1))
		_tri(st, b0, c1, b1, Vector2(0, 0), Vector2(1, 1), Vector2(1, 0))
	st.generate_normals()
	return st.commit()


## Pena: haste fina e palheta em gota achatada, no plano XY, ponta em +Y.
static func _pena() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passos := 10
	for i in passos:
		var y0: float = lerpf(-0.35, 0.5, float(i) / passos)
		var y1: float = lerpf(-0.35, 0.5, float(i + 1) / passos)
		var w0: float = 0.2 * sin(PI * float(i) / passos) + 0.02
		var w1: float = 0.2 * sin(PI * float(i + 1) / passos) + 0.02
		# Entalhes alternados dão o desenho de barbas.
		var e0: float = 0.75 if i % 3 == 1 else 1.0
		_tri(st, Vector3(0, y0, 0), Vector3(-w0 * e0, y0 + 0.04, 0), Vector3(-w1, y1 + 0.04, 0))
		_tri(st, Vector3(0, y0, 0), Vector3(-w1, y1 + 0.04, 0), Vector3(0, y1, 0))
		_tri(st, Vector3(0, y0, 0), Vector3(0, y1, 0), Vector3(w1, y1 + 0.04, 0))
		_tri(st, Vector3(0, y0, 0), Vector3(w1, y1 + 0.04, 0), Vector3(w0 * e0, y0 + 0.04, 0))
	st.append_from(_caixa(Vector3(0.025, 0.35, 0.025)), 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.45, 0)))
	st.generate_normals()
	return st.commit()


## Nota musical (colcheia): cabeça oval, haste e bandeirola. Plano XY, de pé.
static func _nota() -> ArrayMesh:
	var st := SurfaceTool.new()
	var cabeca := SphereMesh.new()
	cabeca.radius = 0.22
	cabeca.height = 0.44
	cabeca.radial_segments = 12
	cabeca.rings = 6
	st.append_from(cabeca, 0, Transform3D(Basis(Vector3.BACK, 0.45).scaled(Vector3(1.3, 0.85, 0.7)),
		Vector3(0, -0.32, 0)))
	st.append_from(_caixa(Vector3(0.06, 0.8, 0.06)), 0, Transform3D(Basis.IDENTITY, Vector3(0.24, 0.06, 0)))
	st.append_from(extrudar([Vector2(0.21, 0.46), Vector2(0.5, 0.2), Vector2(0.44, 0.02), Vector2(0.27, 0.22)],
		0.06), 0, Transform3D.IDENTITY)
	return st.commit()


## Concha de vieira: leque com nervuras levantadas, aberto para -Z, no XZ.
static func _concha() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passos := 18
	var abertura := deg_to_rad(150.0)
	for j in passos:
		var t0: float = -abertura / 2.0 + abertura * j / passos
		var t1: float = -abertura / 2.0 + abertura * (j + 1) / passos
		var h0: float = 0.12 * absf(sin(float(j) * PI / 2.0))
		var h1: float = 0.12 * absf(sin(float(j + 1) * PI / 2.0))
		var e0 := Vector3(sin(t0), h0 + 0.12, -cos(t0))
		var e1 := Vector3(sin(t1), h1 + 0.12, -cos(t1))
		var m0 := Vector3(sin(t0) * 0.55, h0 * 0.6 + 0.2, -cos(t0) * 0.55)
		var m1 := Vector3(sin(t1) * 0.55, h1 * 0.6 + 0.2, -cos(t1) * 0.55)
		var c := Vector3(0, 0.05, 0.12)
		_tri(st, c, m0, m1)
		_tri(st, m0, e0, e1)
		_tri(st, m0, e1, m1)
	st.generate_normals()
	st.append_from(_caixa(Vector3(0.45, 0.12, 0.18)), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0.18)))
	return st.commit()


## Âncora em pé (+Y): haste, cepo, argola e braços curvos com patas.
static func _ancora() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(_caixa(Vector3(0.14, 1.5, 0.14)), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0.75, 0)))
	st.append_from(_caixa(Vector3(0.8, 0.12, 0.14)), 0, Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0)))
	var argola := TorusMesh.new()
	argola.inner_radius = 0.1
	argola.outer_radius = 0.2
	argola.rings = 14
	argola.ring_segments = 6
	st.append_from(argola, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 1.62, 0)))
	var passos := 7
	for i in passos:
		var a: float = lerpf(-PI * 0.42, PI * 0.42, (float(i) + 0.5) / passos)
		var pos := Vector3(sin(a) * 0.6, 0.62 - cos(a) * 0.6, 0)
		st.append_from(_caixa(Vector3(0.2, 0.15, 0.14)), 0, Transform3D(Basis(Vector3.BACK, a), pos))
	for lado in [-1.0, 1.0]:
		var a: float = PI * 0.44 * lado
		var ponta := Vector3(sin(a) * 0.62, 0.62 - cos(a) * 0.62, 0)
		st.append_from(extrudar([Vector2(0, 0.22), Vector2(-0.14 * lado, -0.05), Vector2(0.12 * lado, -0.02)],
			0.12), 0, Transform3D(Basis(Vector3.BACK, a * 0.6), ponta))
	return st.commit()


## Sol / estrela: disco com raios triangulares, no plano XY (de frente para Z).
static func _sol(raios: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados := 20
	for j in lados:
		var t0: float = TAU * j / lados
		var t1: float = TAU * (j + 1) / lados
		_tri(st, Vector3.ZERO, Vector3(cos(t0), sin(t0), 0) * 0.5, Vector3(cos(t1), sin(t1), 0) * 0.5,
			Vector2(0.5, 0.0), Vector2(0.5, 0.6), Vector2(0.5, 0.6))
	for k in raios:
		var a: float = TAU * k / raios
		var w: float = PI / raios * 0.55
		_tri(st, Vector3(cos(a - w), sin(a - w), 0) * 0.45, Vector3(cos(a), sin(a), 0),
			Vector3(cos(a + w), sin(a + w), 0) * 0.45, Vector2(0.5, 0.6), Vector2(0.5, 1.0), Vector2(0.5, 0.6))
	st.generate_normals()
	return st.commit()


## Punho fechado de blocos (o de magma): palma, quatro nós dos dedos e polegar; frente em -Z.
static func _punho() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(_caixa(Vector3(0.8, 0.62, 0.62)), 0, Transform3D.IDENTITY)
	for i in 4:
		st.append_from(_caixa(Vector3(0.18, 0.2, 0.26)), 0,
			Transform3D(Basis.IDENTITY, Vector3(-0.3 + i * 0.2, 0.12 - absf(i - 1.5) * 0.04, -0.36)))
	st.append_from(_caixa(Vector3(0.2, 0.36, 0.2)), 0, Transform3D(Basis(Vector3.BACK, 0.4), Vector3(0.45, -0.12, -0.18)))
	return st.commit()


static func _caixa(tamanho: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = tamanho
	return b
