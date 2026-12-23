class_name VidaBosque
extends Node
## A vida de todo dia no Bosque, depois da história das três criaturas (design/conteudo/roteiro-bosque.md): sorteia um
## momento por período (RegrasMomentos) e o encena quando o jogador está perto para ver.

## Espera (s) desde a chegada ou a virada do período e distância (m) em que o jogador vê.
const ESPERA := 10.0
const PERTO := 24.0

var mundo: MundoTeralume
var posto: PostoLeitores
## Momento deste período, ainda não encenado (&"" = nenhum).
var momento: StringName = &""

var _t := 0.0


static func criar(p_mundo: MundoTeralume, p_posto: PostoLeitores) -> VidaBosque:
	var v := VidaBosque.new()
	v.name = "VidaBosque"
	v.mundo = p_mundo
	v.posto = p_posto
	p_mundo.add_child(v)
	if p_mundo.relogio != null:
		p_mundo.relogio.periodo_mudou.connect(v._ao_virar_periodo)
	v.sortear()
	return v


func _ao_virar_periodo(_periodo: StringName) -> void:
	sortear()


func sortear() -> void:
	_t = 0.0
	momento = &""
	if mundo.relogio == null:
		return
	var prontas: Array[StringName] = []
	for h in mundo.historias:
		if h.fase() == RegrasPosto.Fase.VIDA_NOVA:
			prontas.append(h.especie())
	momento = RegrasMomentos.sortear(RegrasMomentos.possiveis(mundo.relogio.periodo(), mundo.relogio.clima(&"bosque"),
		prontas, Jogo.estado.ultimo_momento), hash("%d:momento:%d" % [Jogo.estado.semente_mundo, Jogo.estado.viradas]))


func _process(delta: float) -> void:
	if momento == &"":
		return
	_t += delta
	if _t >= ESPERA and pode_encenar():
		encenar()


## Todos os do momento estão livres e o jogador está perto de quem começa.
func pode_encenar() -> bool:
	var quem: Array = RegrasMomentos.TABELA[momento][0]
	for q: StringName in quem:
		if historia(q) == null or not historia(q).disponivel():
			return false
	return historia(quem[0])._longe_do_jogador() <= PERTO


func historia(especie: StringName) -> HistoriaCriatura:
	for h in mundo.historias:
		if h.especie() == especie:
			return h
	return null


func encenar() -> void:
	var m := momento
	momento = &""
	Jogo.estado.ultimo_momento = m
	match m:
		RegrasMomentos.ESCORREGA:
			_escorregar(historia(&"craguil"))
		RegrasMomentos.RONCA:
			_roncar(historia(&"craguil"))
		RegrasMomentos.ATRAVESSA:
			_atravessar(historia(&"fumarel") as HistoriaFumarel)
		RegrasMomentos.ENCARAM:
			_encarar(historia(&"fumarel"), historia(&"velamar"))
		RegrasMomentos.CHEIRA:
			_cheirar(historia(&"craguil") as HistoriaCraguil, historia(&"velamar"))
		RegrasMomentos.OS_TRES:
			_reunir(historia(&"velamar"))


## Na lama, a pata foge: o corpo aderna, desliza de lado, e ele se sacode.
func _escorregar(h: HistoriaCriatura) -> void:
	var c := h.criatura
	h.encenar([["gesto", &"recuo", 0.7], ["faz", func() -> void:
		var lado := c.global_basis.x * 1.3
		var t := c.create_tween().set_parallel()
		if not c.test_move(c.global_transform, lado + Vector3.UP * 0.2):
			t.tween_property(c, ^"global_position", c.global_position + lado, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_property(c.modelo, ^"rotation:z", -0.42, 0.3)
		t.chain().tween_interval(0.5)
		t.chain().tween_property(c.modelo, ^"rotation:z", 0.0, 0.4)
		Som.tocar(&"passo_agua", c.global_position)
		_lama(c.global_position)], ["espera", 1.3], ["gesto", &"espera_sacudir", 1.6]])


## Ronca: a cada ronco, uma pedrinha perto do focinho rola para longe e volta.
func _roncar(h: HistoriaCriatura) -> void:
	var c := h.criatura
	var p := VeioMinerio.pedrinha()
	mundo.add_child(p)
	p.scale = Vector3.ONE * 0.8
	# Na palha ele fica de cara para o canto: a pedra rola para o meio da sala.
	var frente := -c.global_basis.z
	if posto.dentro(c.global_position):
		frente = c.global_position.direction_to(posto.sala())
		frente = Vector3(frente.x, 0, frente.z).normalized()
	var perto := c.global_position + frente * 1.35 + Vector3.UP * 0.08
	p.global_position = perto
	var t := p.create_tween()
	for i in 5:
		t.tween_callback(Som.tocar.bind(&"impacto_area_pedra", perto, -0.2, -20.0))
		t.tween_property(p, ^"global_position", perto + frente * 0.5, 1.5).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(p, ^"rotation:x", -3.0, 1.5)
		t.tween_property(p, ^"global_position", perto, 1.7).set_trans(Tween.TRANS_SINE)
		t.parallel().tween_property(p, ^"rotation:x", 0.0, 1.7)
	t.tween_callback(p.queue_free)


## Some na própria fumaça e sai do outro lado: já não tem medo dela.
func _atravessar(h: HistoriaFumarel) -> void:
	var c := h.criatura
	var destino := c.global_position - c.global_basis.z * 3.2
	destino.y = maxf(mundo.altura_chao(destino.x, destino.z), c.global_position.y - 0.4)
	var livre := not c.test_move(c.global_transform, destino - c.global_position + Vector3.UP * 0.25)
	h.encenar([["gesto", &"espera_sacudir", 0.6], ["faz", func() -> void:
		h._fumaca()
		h._fumaca()], ["espera", 0.7], ["faz", func() -> void: c.modelo.visible = false], ["espera", 1.1], ["faz", func() -> void:
		if livre:
			h._por_em(destino)
		h._fumaca()
		c.modelo.visible = true], ["gesto", &"espera_olhar", 1.4]])


## Bebe perto do Velamar; os dois se encaram e se ignoram.
func _encarar(f: HistoriaCriatura, v: HistoriaCriatura) -> void:
	var margem := f._chao(HistoriaVelamar.MARGEM[0])
	var ao_lado := f._chao(HistoriaVelamar.MARGEM[0] + Vector2(-2.6, 0.2))
	var lago := f._chao(MapaTeralume.LAGO)
	v.encenar([["ir", margem], ["olhar", lago], ["espera", 5.0], ["olhar", ao_lado], ["espera", 3.0], ["olhar", lago], ["espera", 2.5]])
	f.encenar([["ir", ao_lado, HistoriaCriatura.VELOCIDADE], ["olhar", lago], ["gesto", &"atacar", 0.9], ["espera", 1.0], ["olhar", margem], ["espera", 3.0],
		["gesto", &"espera_sacudir", 1.2], ["olhar", lago], ["espera", 1.0]])


## Chega perto do Velamar dormindo, cheira e desiste.
func _cheirar(h: HistoriaCraguil, v: HistoriaCriatura) -> void:
	var ele := v.criatura.global_position
	var d := ele.direction_to(h.criatura.global_position)
	var perto := ele + Vector3(d.x, 0, d.z).normalized() * 2.6
	perto.y = mundo.altura_chao(perto.x, perto.z)
	h.encenar([["ir", perto], ["olhar", ele], ["faz", h._baixar_cabeca.bind(0.7)], ["espera", 2.0], ["faz", h._baixar_cabeca.bind(0.0)],
		["espera", 0.8], ["gesto", &"espera_sacudir", 1.4]])


## Noite de chuva: o Velamar sobe à varanda, e os três ficam no Posto, em silêncio.
func _reunir(v: HistoriaCriatura) -> void:
	v.encenar([["ir", posto.frente_da_porta()], ["reto", posto.to_global(Vector3(0.9, 0, 3.1))], ["olhar", posto.to_global(Vector3(0, 0, 12))],
		["espera", 45.0], ["reto", posto.frente_da_porta()], ["ir", v._chao(HistoriaVelamar.MARGEM[0])]])


func _lama(em: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 18
	p.lifetime = 0.8
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.6
	var m := SphereMesh.new()
	m.radius = 0.06
	m.height = 0.12
	m.radial_segments = 6
	m.rings = 3
	p.mesh = m
	p.material_override = VeioMinerio.material_liso(Color(0.3, 0.21, 0.13))
	mundo.add_child(p)
	p.global_position = em + Vector3.UP * 0.1
	p.emitting = true
	p.finished.connect(p.queue_free)
