class_name MiudezasChao
extends Node3D
## Miudezas do chão perto do jogador (frente G5: "o chão grande e sem detalhe"): seixos, flores, conchas, brasas,
## ossinhos e lascas de cristal, conforme a região (TabelaMiudezas em res://dados/enfeites/miudezas.tres). Um
## MultiMesh por kit (uma chamada de desenho cada, sem sombra e sem contorno); o mapa é dividido em pedaços sorteados
## uma vez (semente fixa pela posição: o mesmo lugar tem sempre as mesmas pedrinhas) e o MultiMesh é refeito só com os
## pedaços perto e na frente da câmera quando o jogador troca de pedaço ou gira a câmera.
## Só visual: sem colisão; nada passa de ~0,35 m (não esconde criatura nem tapa a mira do scan); nada na água.

const TABELA := preload("res://dados/enfeites/miudezas.tres")

## Quem as miudezas seguem (o Explorador); sem ele, procura a Regiao ancestral.
var alvo: Node3D
var tabela: TabelaMiudezas = TABELA

var _geo: GeografiaRegiao
var _grade: GradeAltura
var _malhas: Array[MultiMeshInstance3D] = []
## Pedaços já sorteados: {Vector2i: [PackedFloat32Array por kit]}.
var _pedacos: Dictionary = {}
## Pedaços na fila para sortear (os mais perto primeiro).
var _fila: Array[Vector2i] = []
var _ultimo_pedaco := Vector2i(1 << 20, 0)
var _ultima_frente := Vector2.ZERO
var _sujo := true


## `geo` e `grade`: a geografia e o relevo da cena (ContextoCenario).
func configurar(geo: GeografiaRegiao, grade: GradeAltura) -> void:
	_geo = geo
	_grade = grade


func _ready() -> void:
	name = "Miudezas"
	if DisplayServer.get_name() == "headless":
		# Testes e simulação: nada para ver, nada a sortear.
		set_process(false)
	for k: KitMiudezas in tabela.kits:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = FormasMiudezas.malha(k.forma, k.cor_a, k.cor_b, k.cor_c)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "%s_%s" % [k.regiao, k.forma]
		mmi.multimesh = mm
		mmi.material_override = FormasCenario.material(false, k.emissao, ContextoCenario.sombra(k.regiao))
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.top_level = true
		add_child(mmi)
		_malhas.append(mmi)


func _process(_delta: float) -> void:
	if _geo == null or _grade == null:
		return
	if alvo == null or not is_instance_valid(alvo):
		alvo = _procurar_alvo()
		if alvo == null:
			return
	var cam := get_viewport().get_camera_3d()
	var p := alvo.global_position
	var frente := Vector2(0, -1)
	if cam != null:
		var f := -cam.global_basis.z
		frente = Vector2(f.x, f.z).normalized() if Vector2(f.x, f.z).length() > 0.01 else frente
	var aqui := Vector2i(int(floorf(p.x / tabela.pedaco)), int(floorf(p.z / tabela.pedaco)))
	if aqui != _ultimo_pedaco:
		_ultimo_pedaco = aqui
		_enfileirar(p)
		_sujo = true
	if rad_to_deg(absf(frente.angle_to(_ultima_frente))) > tabela.giro_refazer:
		_sujo = true
	var sorteados := 0
	while not _fila.is_empty() and sorteados < tabela.pedacos_por_quadro:
		var ch: Vector2i = _fila.pop_front()
		if not _pedacos.has(ch):
			_pedacos[ch] = _sortear(ch)
			sorteados += 1
			_sujo = true
	if _sujo:
		_sujo = false
		_ultima_frente = frente
		_refazer(p, frente)


## Pedaços sorteados até agora (para testes e medição).
func n_pedacos() -> int:
	return _pedacos.size()


## Instâncias desenhadas agora em cada kit (para testes e medição).
func instancias() -> PackedInt32Array:
	var r := PackedInt32Array()
	for mmi: MultiMeshInstance3D in _malhas:
		r.append(mmi.multimesh.instance_count)
	return r


func _procurar_alvo() -> Node3D:
	var n: Node = get_parent()
	while n != null and not (n is Regiao):
		n = n.get_parent()
	return (n as Regiao).explorador if n != null else null


## Põe na fila os pedaços do raio que ainda não foram sorteados (os mais perto primeiro).
func _enfileirar(p: Vector3) -> void:
	_fila.clear()
	var lado := tabela.pedaco
	var r := int(ceilf((tabela.raio + lado) / lado))
	var centro := Vector2(p.x, p.z)
	var lista: Array = []
	for dz: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			var ch := _ultimo_pedaco + Vector2i(dx, dz)
			if _pedacos.has(ch):
				continue
			var meio := (Vector2(ch) + Vector2(0.5, 0.5)) * lado
			var d := meio.distance_to(centro)
			if d <= tabela.raio + lado * 0.75:
				lista.append([d, ch])
	lista.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for item: Array in lista:
		_fila.append(item[1])


## Sorteia as miudezas do pedaço `ch`: uma lista (12 floats de transformação + 4 de cor por instância) por kit.
func _sortear(ch: Vector2i) -> Array:
	var lado := tabela.pedaco
	var por_kit: Array = []
	var x0 := ch.x * lado
	var z0 := ch.y * lado
	# Pesos das regiões nos cantos e no meio: um kit que não aparece em nenhum deles fica de fora do pedaço.
	var amostras := [_geo.pesos(x0 + lado * 0.5, z0 + lado * 0.5), _geo.pesos(x0, z0), _geo.pesos(x0 + lado, z0),
		_geo.pesos(x0, z0 + lado), _geo.pesos(x0 + lado, z0 + lado)]
	for ik: int in tabela.kits.size():
		var k: KitMiudezas = tabela.kits[ik]
		var buf := PackedFloat32Array()
		var ir := MapaTeralume.indice(k.regiao)
		var algum := false
		for w: PackedFloat32Array in amostras:
			if w[ir] >= k.peso_min * 0.5:
				algum = true
		if not algum:
			por_kit.append(buf)
			continue
		var g := RandomNumberGenerator.new()
		g.seed = hash(Vector3i(ch.x, ch.y, ik * 7 + 3))
		var n := int(round(lado * lado * k.densidade))
		for i: int in n:
			var x := x0 + g.randf() * lado
			var z := z0 + g.randf() * lado
			var escala := g.randf_range(k.escala_min, k.escala_max)
			var giro := g.randf() * TAU
			var tinta: Color = k.tintas[g.randi() % k.tintas.size()] if not k.tintas.is_empty() else Color.WHITE
			var tom := 1.0 - g.randf() * 0.15
			if _geo.pesos(x, z)[ir] < k.peso_min:
				continue
			if _geo.em_liquido(x, z, 0.6):
				continue
			var nrm := _grade.normal_em(x, z)
			if nrm.y < k.inclinacao:
				continue
			var base := Basis(Quaternion(Vector3.UP, nrm.normalized())) * Basis(Vector3.UP, giro) * Basis.from_scale(Vector3.ONE * escala)
			var o := Vector3(x, _grade.altura_em(x, z) - 0.02, z)
			buf.append_array(PackedFloat32Array([base.x.x, base.y.x, base.z.x, o.x, base.x.y, base.y.y, base.z.y, o.y,
				base.x.z, base.y.z, base.z.z, o.z, tinta.r * tom, tinta.g * tom, tinta.b * tom, 1.0]))
		por_kit.append(buf)
	return por_kit


## Refaz os MultiMesh com os pedaços perto de `p` e na frente de `frente` (ou logo atrás do jogador).
func _refazer(p: Vector3, frente: Vector2) -> void:
	var centro := Vector2(p.x, p.z)
	var lado := tabela.pedaco
	var escolhidos: Array[Vector2i] = []
	for ch: Vector2i in _pedacos:
		var meio := (Vector2(ch) + Vector2(0.5, 0.5)) * lado
		var rel := meio - centro
		if rel.length() > tabela.raio + lado * 0.71:
			continue
		if rel.dot(frente) < -(tabela.atras + lado * 0.71):
			continue
		escolhidos.append(ch)
	for ik: int in _malhas.size():
		var buf := PackedFloat32Array()
		for ch: Vector2i in escolhidos:
			buf.append_array((_pedacos[ch] as Array)[ik])
		var mm := _malhas[ik].multimesh
		mm.instance_count = buf.size() / 16
		if buf.size() > 0:
			mm.buffer = buf
		_malhas[ik].visible = buf.size() > 0
	# Pedaços longe demais saem da memória (o mapa todo de pedrinhas não fica guardado).
	for ch: Vector2i in _pedacos.keys():
		var meio := (Vector2(ch) + Vector2(0.5, 0.5)) * lado
		if meio.distance_to(centro) > tabela.raio * 3.0:
			_pedacos.erase(ch)
