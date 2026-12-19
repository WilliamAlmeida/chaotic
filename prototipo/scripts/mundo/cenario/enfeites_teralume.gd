class_name EnfeitesTeralume
extends RefCounted
## Camadas de enfeites das regiões (tabelas em res://dados/enfeites/<regiao>.tres). Cada camada é sorteada com
## semente fixa (o mundo é sempre igual) e vira um nó `<regiao>_<forma>_<semente>` com um MultiMeshInstance3D por
## pedaço do mapa (o que está atrás da câmera é descartado). Os enfeites grandes ganham colisão (pilares finos no
## corpo `Finos`) e ocupam o lugar para as camadas seguintes; a malha de navegação assada por
## ferramentas/mundo_gerar_terreno os inclui. Contorno só nas peças grandes; sombra em nenhuma.

## Tabelas na ordem em que são montadas (a ordem muda o mapa: os lugares ocupados passam de uma para a outra).
const TABELAS: Array[TabelaEnfeites] = [
	preload("res://dados/enfeites/bosque.tres"),
	preload("res://dados/enfeites/cinzas.tres"),
	preload("res://dados/enfeites/mares.tres"),
	preload("res://dados/enfeites/rocha.tres"),
	preload("res://dados/enfeites/dunas.tres"),
]
## Lado (m) do pedaço do mapa em que cada camada é dividida (cada pedaço é um MultiMesh).
const PEDACO := 64.0
## Folga (m) em volta de cada Nó sem enfeites.
const FOLGA_NO := 8.0
## Tentativas de sorteio por instância pedida antes de desistir da camada.
const TENTATIVAS := 14

var _ctx: ContextoCenario


func _init(contexto: ContextoCenario) -> void:
	_ctx = contexto


## Monta todas as camadas de todas as tabelas, em ordem.
func montar() -> void:
	for t: TabelaEnfeites in TABELAS:
		for camada: CamadaEnfeite in t.camadas:
			montar_camada(t.regiao, camada)


## Sorteia os lugares da camada e monta o nó dela.
func montar_camada(regiao: StringName, c: CamadaEnfeite) -> void:
	var geo := _ctx.geo
	var ir := MapaTeralume.indice(regiao)
	var no_canion := c.canion != "qualquer"
	# Camada de outra região, ou presa ao cânion da Colmeia, numa cena que não é Teralume: nada a montar.
	if not _ctx.e_teralume() and (no_canion or geo.pesos(0.0, 0.0)[ir] <= 0.0):
		return
	var por_pedaco := _sortear(ir, c)
	# Formas de porte médio da frente G5 (capim de duna, pedra de vento...) vêm de FormasMiudezas.
	var malha := FormasMiudezas.malha(c.forma, c.cor_a, c.cor_b, c.cor_c) if FormasMiudezas.FORMAS_MEDIAS.has(c.forma) \
			else FormasCenario.malha(c.forma, c.cor_a, c.cor_b, c.cor_c, c.semente_forma)
	var mat: Material
	if c.nevoa:
		mat = FormasCenario.material_nevoa(c.cor_a, c.opacidade)
	else:
		mat = FormasCenario.material(c.contorno, c.emissao, ContextoCenario.sombra(regiao))
	var grupo := Node3D.new()
	grupo.name = "%s_%s_%d" % [regiao, c.forma, c.semente]
	_ctx.raiz.add_child(grupo)
	for chave: Vector2i in por_pedaco:
		var itens: Array = por_pedaco[chave]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = malha
		mm.instance_count = itens.size()
		for i: int in itens.size():
			mm.set_instance_transform(i, itens[i][0])
			mm.set_instance_color(i, itens[i][1])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Pedaco_%d_%d" % [chave.x, chave.y]
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if c.alcance > 0.0:
			mmi.visibility_range_end = c.alcance + PEDACO * 0.5
		grupo.add_child(mmi)


## Sorteia as instâncias da camada (região de índice `ir`): {pedaço Vector2i: [[Transform3D, Color], ...]}. Cria as
## colisões e marca os lugares ocupados. Cada tentativa tira sempre os mesmos números do gerador, aceita ou não.
func _sortear(ir: int, c: CamadaEnfeite) -> Dictionary:
	var geo := _ctx.geo
	var teralume := _ctx.e_teralume()
	var g := RandomNumberGenerator.new()
	g.seed = c.semente * 7919 + 13
	var n: int = int(round(c.n * geo.densidade()))
	var tombo := deg_to_rad(c.tombo)
	var por_pedaco: Dictionary = {}
	var postos := 0
	for tentativa: int in n * TENTATIVAS:
		if postos >= n:
			break
		var ang := g.randf() * TAU
		var raio := sqrt(lerpf(c.r_min * c.r_min, c.r_max * c.r_max, g.randf()))
		var x := cos(ang) * raio
		var z := sin(ang) * raio
		if not teralume:
			# Cena de região: sorteia no quadrado dela; a faixa de raio da camada vale no "raio" do perfil
			# (GeografiaRegiao.r_virtual), para os enfeites caírem no mesmo trecho do perfil de Teralume.
			var meio := geo.lado() * 0.5
			x = g.randf_range(-meio, meio)
			z = g.randf_range(-meio, meio)
			var rv := geo.r_virtual(x, z)
			if rv < c.r_min or rv > c.r_max:
				continue
			if not geo.aceita_enfeite(c.forma, x, z):
				continue
		var escala := g.randf_range(c.escala_min, c.escala_max)
		var giro := g.randf() * TAU
		var alt := g.randf_range(c.alto_min, c.alto_max)
		var tom := 1.0 - g.randf() * 0.14
		var inclina := Vector2(g.randf_range(-1, 1), g.randf_range(-1, 1)) * tombo
		var subir := g.randf_range(c.y_extra_min, c.y_extra_max)
		if geo.pesos(x, z)[ir] < c.peso:
			continue
		if not _livre(x, z, c.raio_col * escala, c):
			continue
		if c.inclinacao > 0.0 and _ctx.grade.normal_em(x, z).y < c.inclinacao:
			continue
		if not _lado_do_canion(x, z, c.canion):
			continue
		var y := _ctx.altura(x, z) + c.afundar * escala + subir
		var base := Basis.from_euler(Vector3(inclina.x, giro, inclina.y)) * Basis.from_scale(Vector3(escala, escala * alt, escala))
		var chave := Vector2i(int(floorf(x / PEDACO)), int(floorf(z / PEDACO)))
		if not por_pedaco.has(chave):
			por_pedaco[chave] = []
		(por_pedaco[chave] as Array).append([Transform3D(base, Vector3(x, y, z)), Color(tom, tom, tom)])
		_colidir(c, Vector3(x, y - c.afundar * escala, z), escala, alt)
		postos += 1
	return por_pedaco


## Colisão do enfeite com a base em `base`: a da camada (ocupa o lugar) ou, sem ela, a das instâncias grandes
## (playtest 2026-12-12: "a pedra no cenário a gente não deveria atravessar"; não muda a escolha dos lugares).
func _colidir(c: CamadaEnfeite, base: Vector3, escala: float, alt: float) -> void:
	if c.raio_col > 0.0:
		var corpo := _ctx.finos if c.fino else _ctx.obstaculos
		ContextoCenario.cilindro(corpo, base, c.raio_col * escala, c.alto_col * escala * alt)
		_ctx.ocupados.append(Vector3(base.x, base.z, c.raio_col * escala))
	elif c.col_grande_raio > 0.0 and escala >= c.col_grande_escala_min:
		ContextoCenario.cilindro(_ctx.obstaculos, base, c.col_grande_raio * escala, c.col_grande_alto * escala * alt)


## true se (x, z) respeita a regra de cânion da camada ("qualquer", "fora" com folga ou "dentro").
static func _lado_do_canion(x: float, z: float, canion: String) -> bool:
	if canion == "qualquer":
		return true
	var dentro := MapaTeralume.distancia_canion(x, z) < MapaTeralume.CANION_LARGURA - 0.5
	var perto := MapaTeralume.distancia_canion(x, z) < MapaTeralume.CANION_LARGURA + 5.0
	return not ((canion == "dentro" and not dentro) or (canion == "fora" and perto))


## O ponto (x, z) aceita um enfeite da camada `c` com colisão de raio `raio`?
func _livre(x: float, z: float, raio: float, c: CamadaEnfeite) -> bool:
	var geo := _ctx.geo
	if geo.em_liquido(x, z, 1.0):
		return false
	# Os Nós (portais) da cena: os irmãos em ../Nos.
	var nos := _ctx.raiz.get_node_or_null(^"../Nos")
	if nos != null:
		for no: Node in nos.get_children():
			var p := (no as Node3D).position
			if Vector2(x, z).distance_to(Vector2(p.x, p.z)) < FOLGA_NO + raio:
				return false
	var teralume := _ctx.e_teralume()
	if teralume and c.trilha and TrilhasTeralume.na_trilha(x, z, raio + 1.0):
		return false
	# Áreas reservadas da geografia (Grota Velha e segredos em Teralume; fenda, Portal e passagem nas Cinzas).
	if geo.ocupado(x, z, raio):
		return false
	if teralume and c.vista and TrilhasTeralume.na_vista(x, z):
		return false
	if raio > 0.0:
		for o: Vector3 in _ctx.ocupados:
			if Vector2(x, z).distance_to(Vector2(o.x, o.y)) < raio + o.z + 1.8:
				return false
	return true
