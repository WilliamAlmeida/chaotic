class_name AguaTeralume
extends RefCounted
## Água e lava do cenário (nó `Liquidos`): o lago do Bosque em Teralume; nas cenas de região, o mar, o mar aberto e
## as poças de maré da geografia; e, onde a geografia tem, o rio e as poças de lava, que não se atravessam (colisão
## nas margens e lugar ocupado para os enfeites).

var _ctx: ContextoCenario


func _init(contexto: ContextoCenario) -> void:
	_ctx = contexto


## Lago do Bosque de Teralume: água esverdeada, rasa na beira.
func montar_teralume() -> void:
	var l := MapaTeralume.LAGO
	var r_lago := MapaTeralume.LAGO_RAIO + 2.0
	_agua(_liquidos(), "Lago", MapaTeralume.LAGO_NIVEL, Rect2(l.x - r_lago, l.y - r_lago, 2.0 * r_lago, 2.0 * r_lago),
			Color(0.36, 0.66, 0.56), Color(0.06, 0.27, 0.3), 1.4)
	# O mar e as poças da Costa foram com as Marés para a cena própria delas (plano de regiões, E4).


## Água de uma cena de região (GeografiaRegiao.agua()): lagoa e mar perto (a malha segue o chão até a borda), mar
## aberto até o horizonte e as poças de maré (a primeira é a funda do Abissarca).
func montar_regiao(d: Dictionary) -> void:
	if d.is_empty():
		return
	var agua := _liquidos()
	var nivel: float = d["nivel"]
	_agua(agua, "Mar", nivel, d["area"], Color(0.3, 0.7, 0.72), Color(0.06, 0.28, 0.52), 3.5)
	var z0: float = d.get("mar_aberto_z", 0.0)
	if z0 > 0.0:
		var aberto := MeshInstance3D.new()
		aberto.name = "MarAberto"
		var plano := PlaneMesh.new()
		plano.size = Vector2(1600.0, 900.0)
		aberto.mesh = plano
		aberto.position = Vector3(0.0, nivel, z0 + 450.0)
		aberto.material_override = MalhaAgua.material(Color(0.22, 0.64, 0.68), Color(0.06, 0.28, 0.52), 2.0)
		aberto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		agua.add_child(aberto)
	var pocas: Array = d.get("pocas", [])
	for i: int in pocas.size():
		var p: Vector4 = pocas[i]
		var nivel_poca := _ctx.menor_altura_em_volta(p.x, p.y, p.z + 0.8) - 0.22
		var lado := p.z + 2.5
		_agua(agua, "Poca%d" % i, nivel_poca, Rect2(p.x - lado, p.y - lado, 2.0 * lado, 2.0 * lado),
				Color(0.24, 0.64, 0.7), Color(0.04, 0.2, 0.36) if i == 0 else Color(0.1, 0.38, 0.52), 1.8)


## Rio e poças de lava da geografia (não se atravessa: colisão nas margens). `l` vem de GeografiaRegiao.lava().
func montar_lava(l: Dictionary) -> void:
	if l.is_empty():
		return
	var agua := _liquidos()
	var c: Vector2 = l["centro"]
	var r: float = l["raio"]
	var lg: float = float(l["largura"]) + 0.8
	var ang0: float = l["ang0"]
	var ang1: float = l["ang1"]
	var nivel: float = l["nivel"]
	var rio := MeshInstance3D.new()
	rio.name = "RioLava"
	rio.mesh = MalhaAgua.setor(r - lg, r + lg, ang0 - 3.0, ang1 + 3.0, 40, 2)
	rio.position = Vector3(c.x, nivel, c.y)
	rio.material_override = FormasCenario.material_liquido("lava", 0.0, Color(0.44, 0.31, 0.44))
	rio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	agua.add_child(rio)
	var passos := 18
	for k: int in passos + 1:
		var ang := deg_to_rad(lerpf(ang0 - 1.5, ang1 + 1.5, float(k) / passos))
		var centro := Vector3(c.x + cos(ang) * r, 0, c.y + sin(ang) * r)
		var trecho := deg_to_rad(ang1 - ang0 + 3.0) * r / passos * 1.3
		ContextoCenario.caixa_col(_ctx.obstaculos, centro + Vector3(0, nivel, 0), Vector3(2.0 * lg, 8.0, trecho), -ang)
	var pocas: Array = l["pocas"]
	for i: int in pocas.size():
		var p: Vector3 = pocas[i]
		var nivel_poca := _ctx.menor_altura_em_volta(p.x, p.y, p.z + 1.6) - 0.35
		_liquido(agua, "PocaLava%d" % i, "lava", Vector3(p.x, nivel_poca, p.y), p.z + 2.0)
		ContextoCenario.cilindro(_ctx.obstaculos, Vector3(p.x, nivel_poca - 0.5, p.y), p.z + 0.6, 6.0)
		_ctx.ocupados.append(Vector3(p.x, p.y, p.z + 2.0))


## O nó `Liquidos` (criado na primeira vez).
func _liquidos() -> Node3D:
	var agua := _ctx.raiz.get_node_or_null(^"Liquidos") as Node3D
	if agua == null:
		agua = Node3D.new()
		agua.name = "Liquidos"
		_ctx.raiz.add_child(agua)
	return agua


## Água (MalhaAgua.grade) no nível dado; sem célula molhada, fica só o nó vazio.
func _agua(pai: Node3D, nome: String, nivel: float, area: Rect2, rasa: Color, funda: Color,
		profundidade_funda: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = nome
	var malha := MalhaAgua.grade(_ctx.grade, nivel, area, 0.0)
	if malha == null:
		pai.add_child(m)
		return m
	m.mesh = malha
	m.position.y = nivel
	m.material_override = MalhaAgua.material(rasa, funda, profundidade_funda)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(m)
	return m


func _liquido(pai: Node3D, nome: String, tipo: String, pos: Vector3, raio: float) -> Liquido:
	var l := Liquido.new()
	l.name = nome
	l.tipo = tipo
	l.raio_interno = 0.05
	l.raio_externo = raio
	l.position = pos
	pai.add_child(l)
	return l
