class_name Bloqueio
extends Node3D
## Um bloqueio do cenário (design/gdd/travessia-e-bloqueios.md): obstáculo que só um uso de terreno ou de movimento
## de um eco (ou da habilidade de uma criatura selvagem, regra 12) abre ou deixa atravessar. Cena
## cenas/mundo/bloqueio.tscn: Corpo (colisão na camada de obstáculos), Visual (montado por tipo), Marca (a marca
## dourada de acionável, regra 6) e Link (NavigationLink3D que liga os dois lados da malha quando ele abre; a malha
## pré-assada tem um buraco onde o bloqueio fechado está).
## Estados (States and Transitions): permanente Fechado → Aberto; temporário Fechado → Aberto (duracao_aberto) →
## Fechado. Quem grava o aberto permanente é a Travessia (Jogo.abrir_bloqueio), não o bloqueio.

## Abriu (com o efeito certo, a alternativa completa ou restaurado da gravação).
signal abriu(bloqueio: Bloqueio)
## Um bloqueio temporário voltou a fechar.
signal fechou(bloqueio: Bloqueio)
## Um efeito chegou: resultado = RegrasTravessia.ABRIU / PARCIAL / ATRAVESSA / NAO_SERVE / JA_ABERTO.
signal efeito_recebido(bloqueio: Bloqueio, efeito: StringName, resultado: StringName)

const GRUPO: StringName = &"bloqueios"
const COR_OURO := Color(1.0, 0.8, 0.28)
## Laje flutuante do poço (m): tamanho, altura do topo pousada no chão, tempo de subida (s) e velocidade de descida (m/s).
const LAJE_TAMANHO := Vector3(2.4, 0.5, 2.4)
const LAJE_POUSADA := 0.2
const LAJE_SUBIDA := 1.2
const LAJE_DESCIDA := 1.5

## Tipo do catálogo (dados/bloqueios/*.tres).
@export var dados: BloqueioDados
## Id único no mundo (gravado em EstadoJogo.bloqueios_abertos), ex.: &"teralume:espinheiro_grota".
@export var id_bloqueio: StringName = &""
## Caixa de colisão (m): largura (X), altura (Y), profundidade (Z), com a base na origem do nó.
@export var tamanho := Vector3(3.0, 2.4, 1.4)
## false: sem colisão própria (borda alta: o paredão é o cenário em volta).
@export var solido := true
## Medida do obstáculo para a validação de alcance (borda: altura; vão e água: largura), em metros.
@export var medida := 0.0
## Pontas do atalho de navegação (locais); iguais = sem atalho.
@export var link_a := Vector3.ZERO
@export var link_b := Vector3.ZERO
## Raio (m) em volta do centro em que a mira "pega" o bloqueio.
@export var raio_mira := 2.0
## Altura (m, local) da marca dourada.
@export var altura_marca := 3.2
## Desvio (m, local, só x e z) da marca dourada: com um arco ou uma pedra por cima do bloqueio, a marca fica na frente
## dele, do lado de quem chega (-Z é o lado de fora nos bloqueios de passagem).
@export var desvio_marca := Vector3.ZERO
## Poço seco: altura (m) do topo da plataforma flutuante quando o poço enche (0 = sem plataforma) e o desvio (local)
## do centro dela em relação ao poço. Cada Molhar vale uma subida: sem ninguém em cima por duracao_aberto s, o poço
## seca e ela desce (travessia-e-bloqueios.md, regras 9 e 14).
@export var altura_plataforma := 0.0
@export var alvo_plataforma := Vector3.ZERO

## Pilastra rachada (peça de puzzle, travessia-e-bloqueios.md, regra 9): ponto (local) onde o topo dela encosta ao
## tombar. Diferente de zero, o bloqueio é uma coluna em pé com base na origem; Quebrar a derruba e ela vira rampa
## (colisão de terreno) da origem até aqui. A altura da coluna em pé é o comprimento da rampa.
@export var rampa_ate := Vector3.ZERO
## Coluna da pilastra (em pé: obstáculo; tombada: rampa de terreno). null nos outros tipos.
var rampa: StaticBody3D
## Plataforma flutuante do poço (null nos outros tipos).
var plataforma: AnimatableBody3D
var _agua: MeshInstance3D
## Altura (local) do topo da laje agora e se ela deve estar no alto.
var _topo_laje := 0.0
var _laje_no_alto := false

## Só um eco do jogador abre: a habilidade de uma criatura selvagem não conta (o entulho do Posto, no Bosque).
@export var so_ecos := false

var aberto := false
## Usos da alternativa já recebidos (espinheiro com quebrar: abre no 2º).
var usos_alternativa := 0
## Segundos que faltam para um temporário fechar.
var tempo_aberto := 0.0

@onready var corpo: StaticBody3D = $Corpo
@onready var forma: CollisionShape3D = $Corpo/Forma
@onready var visual: Node3D = $Visual
@onready var marca: Node3D = $Marca
@onready var link: NavigationLink3D = $Link

var _partes: Array[MeshInstance3D] = []
var _materiais: Array[StandardMaterial3D] = []
var _giro := 0.0
## As pontas do atalho já foram encostadas na malha (o NavigationLink3D só liga se a ponta estiver na superfície
## da malha assada, que fica um pouco acima do chão).
var _link_ajustado := false


func _ready() -> void:
	add_to_group(GRUPO)
	var caixa := BoxShape3D.new()
	caixa.size = tamanho
	forma.shape = caixa
	forma.position = Vector3(0.0, tamanho.y * 0.5, 0.0)
	corpo.collision_layer = Camadas.OBSTACULOS if solido else 0
	corpo.collision_mask = 0
	forma.disabled = not solido
	link.navigation_layers = 1
	link.bidirectional = true
	link.start_position = link_a
	link.end_position = link_b
	link.enabled = false
	marca.position = Vector3(desvio_marca.x, altura_marca, desvio_marca.z)
	_montar_visual()
	if altura_plataforma > 0.0:
		_criar_plataforma()
	if aberto:
		_aplicar_aberto(false)


## Efeitos que abrem (ou atravessam) o bloqueio, o principal primeiro.
func efeitos() -> Array[StringName]:
	return dados.efeitos() if dados != null else ([] as Array[StringName])


## Ponto que a mira procura (meio do bloqueio).
func centro() -> Vector3:
	return global_position + global_basis.y * (tamanho.y * 0.5)


## Aplica um efeito (eco ou criatura selvagem). Não emite estímulo: o estímulo é só o do eco (A3), e o da criatura
## não existe (A5). Devolve o resultado (RegrasTravessia). `atraso` (s) adia só o que se vê (abrir ou tremer) até o
## projétil do eco chegar (melhorias P2, 2026-12-13); o estado muda na hora.
func receber_efeito(efeito: StringName, atraso := 0.0) -> StringName:
	if aberto and dados != null and dados.abre:
		efeito_recebido.emit(self, efeito, RegrasTravessia.JA_ABERTO)
		return RegrasTravessia.JA_ABERTO
	var r := RegrasTravessia.aplicar(dados, efeito, usos_alternativa)
	usos_alternativa = int(r["usos"])
	var resultado: StringName = r["resultado"]
	if resultado == RegrasTravessia.ABRIU:
		abrir(true, atraso)
	elif resultado == RegrasTravessia.PARCIAL:
		_depois(atraso, _tremer)
	efeito_recebido.emit(self, efeito, resultado)
	return resultado


## Abre: tira a colisão, liga o atalho da malha e mostra o efeito (animar = false na restauração da gravação).
## `atraso` adia a parte física e visual (o estado e o sinal são na hora).
func abrir(animar: bool, atraso := 0.0) -> void:
	if aberto:
		return
	aberto = true
	tempo_aberto = dados.duracao_aberto if dados != null and not dados.permanente else 0.0
	if is_node_ready():
		_depois(atraso, _aplicar_aberto.bind(animar))
	abriu.emit(self)


## Chama `f` agora (atraso <= 0) ou depois de `atraso` s, se o bloqueio ainda existir.
func _depois(atraso: float, f: Callable) -> void:
	if atraso <= 0.0 or not is_inside_tree():
		f.call()
		return
	get_tree().create_timer(atraso, false).timeout.connect(func() -> void:
		if is_instance_valid(self) and is_inside_tree():
			f.call())


func _aplicar_aberto(animar: bool) -> void:
	forma.set_deferred(&"disabled", true)
	corpo.collision_layer = 0
	link.enabled = true
	marca.visible = false
	if plataforma != null:
		_laje_no_alto = true
		_agua.visible = true
	if rampa != null:
		_tombar_pilastra(animar)
		if animar and dados != null and dados.id == &"tronco_corda":
			_chamas()
			_animar_abertura()
		else:
			visual.visible = false
		return
	if animar:
		_animar_abertura()
	else:
		visual.visible = false


## Laje flutuante do poço: existe desde o começo, pousada no chão, e só sobe com o poço cheio (Molhar).
func _criar_plataforma() -> void:
	_agua = MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = tamanho.x * 0.45
	disco.bottom_radius = tamanho.x * 0.45
	disco.height = 0.1
	var ma := StandardMaterial3D.new()
	ma.albedo_color = Color(0.25, 0.55, 0.85, 0.8)
	ma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disco.material = ma
	_agua.mesh = disco
	_agua.position.y = 0.32
	_agua.visible = false
	add_child(_agua)
	# AnimatableBody3D: leva quem está em cima ao subir e ao descer.
	plataforma = AnimatableBody3D.new()
	plataforma.name = "Plataforma"
	plataforma.collision_layer = Camadas.TERRENO
	plataforma.collision_mask = 0
	var forma_p := BoxShape3D.new()
	forma_p.size = LAJE_TAMANHO
	var cs := CollisionShape3D.new()
	cs.shape = forma_p
	plataforma.add_child(cs)
	var malha := BoxMesh.new()
	malha.size = forma_p.size
	# Material próprio: os de _material() somem na animação de abertura.
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color(0.42, 0.62, 0.72)
	mp.emission_enabled = true
	mp.emission = Color(0.3, 0.6, 0.8)
	mp.emission_energy_multiplier = 0.25
	malha.material = mp
	var m := MeshInstance3D.new()
	m.mesh = malha
	plataforma.add_child(m)
	_topo_laje = LAJE_POUSADA
	plataforma.position = _posicao_laje()
	add_child(plataforma)


func _posicao_laje() -> Vector3:
	return alvo_plataforma + Vector3(0.0, _topo_laje - LAJE_TAMANHO.y * 0.5, 0.0)


## Um passo da laje: sobe com o poço cheio e desce com ele seco. Descendo, espera quem estiver embaixo sair, para não
## prensar ninguém no chão.
func _mover_laje(delta: float) -> void:
	var destino := altura_plataforma if _laje_no_alto else LAJE_POUSADA
	if is_equal_approx(_topo_laje, destino):
		return
	if not _laje_no_alto and _alguem_na_laje(LAJE_POUSADA + 0.05, _topo_laje - LAJE_TAMANHO.y):
		return
	var velocidade := altura_plataforma / LAJE_SUBIDA if _laje_no_alto else LAJE_DESCIDA
	_topo_laje = move_toward(_topo_laje, destino, velocidade * delta)
	plataforma.position = _posicao_laje()


## true se há um ator ou criatura na área da laje entre as alturas `de` e `ate` (locais).
func _alguem_na_laje(de: float, ate: float) -> bool:
	if ate - de < 0.05 or not is_inside_tree():
		return false
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(LAJE_TAMANHO.x, ate - de, LAJE_TAMANHO.z)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = caixa
	q.transform = global_transform * Transform3D(Basis.IDENTITY, alvo_plataforma + Vector3(0.0, (de + ate) * 0.5, 0.0))
	q.collision_mask = Camadas.ATORES | Camadas.CRIATURAS
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Fecha de novo (temporário no fim do tempo).
func fechar() -> void:
	if not aberto:
		return
	aberto = false
	usos_alternativa = 0
	tempo_aberto = 0.0
	forma.set_deferred(&"disabled", not solido)
	corpo.collision_layer = Camadas.OBSTACULOS if solido else 0
	link.enabled = false
	marca.visible = true
	visual.visible = true
	if plataforma != null:
		_laje_no_alto = false
		_agua.visible = false
	for m: StandardMaterial3D in _materiais:
		m.albedo_color = m.get_meta(&"cor", m.albedo_color)
		m.emission_enabled = m.get_meta(&"emite", m.emission_enabled)
	for p: MeshInstance3D in _partes:
		p.transform = p.get_meta(&"original", p.transform)
		p.visible = true
	fechou.emit(self)


## Encosta as pontas do atalho na malha de navegação (quando o mapa já sincronizou).
func _ajustar_link() -> void:
	if link_a.is_equal_approx(link_b) or not is_inside_tree():
		return
	var mapa := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(mapa) == 0:
		return
	var a := NavigationServer3D.map_get_closest_point(mapa, to_global(link_a))
	var b := NavigationServer3D.map_get_closest_point(mapa, to_global(link_b))
	if a.distance_to(to_global(link_a)) > 2.0 or b.distance_to(to_global(link_b)) > 2.0:
		return
	link.set_global_start_position(a)
	link.set_global_end_position(b)
	_link_ajustado = true


## Um passo do tempo de um temporário (o _physics_process chama; os testes podem chamar direto). Com alguém em cima da
## laje do poço, o tempo recomeça: ela só desce depois que a pessoa sai.
func passo(delta: float) -> void:
	if aberto and tempo_aberto > 0.0:
		if plataforma != null and _alguem_na_laje(_topo_laje - 0.05, _topo_laje + 0.6):
			tempo_aberto = dados.duracao_aberto
			return
		tempo_aberto -= delta
		if tempo_aberto <= 0.0:
			fechar()


func _physics_process(delta: float) -> void:
	passo(delta)
	if plataforma != null:
		_mover_laje(delta)


func _process(delta: float) -> void:
	if link.enabled and not _link_ajustado:
		_ajustar_link()
	_giro += delta
	if marca.visible:
		marca.rotation.y = _giro * 1.6
		marca.position.y = altura_marca + sin(_giro * 2.2) * 0.12


# --- Visual ----------------------------------------------------------------------------------------------------

func _montar_visual() -> void:
	_montar_marca()
	var tipo: StringName = dados.id if dados != null else &""
	var g := RandomNumberGenerator.new()
	g.seed = hash(String(id_bloqueio)) + 101
	match tipo:
		&"espinheiro_seco":
			_montar_espinheiro(g)
		&"rocha_rachada":
			_montar_rocha(g)
		&"entulho_minerio":
			_montar_entulho(g)
		&"nevoa_densa", &"corrente_vento":
			_montar_cortina(Color(0.85, 0.9, 0.95, 0.55) if tipo == &"nevoa_densa" else Color(0.6, 0.85, 1.0, 0.35))
		&"poco_seco":
			_montar_poco()
		&"pilastra_rachada", &"tronco_corda":
			_montar_pilastra(g, tipo == &"tronco_corda")
		_:
			pass


## Marca dourada de acionável (regra 6): um losango que gira sobre o bloqueio.
func _montar_marca() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COR_OURO
	mat.emission_enabled = true
	mat.emission = COR_OURO
	mat.emission_energy_multiplier = 1.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k: int in 2:
		var p := PrismMesh.new()
		p.size = Vector3(0.42, 0.4, 0.12)
		p.material = mat
		var m := MeshInstance3D.new()
		m.mesh = p
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position.y = 0.2 if k == 0 else -0.2
		m.rotation.z = 0.0 if k == 0 else PI
		marca.add_child(m)


func _material(cor: Color, emissao := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.9
	if emissao > 0.0:
		mat.emission_enabled = true
		mat.emission = cor
		mat.emission_energy_multiplier = emissao
	if cor.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.set_meta(&"cor", cor)
	mat.set_meta(&"emite", emissao > 0.0)
	_materiais.append(mat)
	return mat


func _parte(malha: Mesh, pos: Vector3, rot: Vector3, escala := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = malha
	m.position = pos
	m.rotation = rot
	m.scale = escala
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_meta(&"original", m.transform)
	visual.add_child(m)
	_partes.append(m)
	return m


## Espinheiro seco: emaranhado de galhos marrons com espinhos, mais largo que a passagem.
func _montar_espinheiro(g: RandomNumberGenerator) -> void:
	var galho := _material(Color(0.43, 0.3, 0.18))
	var seco := _material(Color(0.62, 0.48, 0.28))
	var n := int(tamanho.x * tamanho.y * 7.0)
	for i: int in n:
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = g.randf_range(0.05, 0.11)
		c.height = g.randf_range(0.9, 1.8)
		c.radial_segments = 5
		c.rings = 1
		c.material = galho if i % 3 != 0 else seco
		var pos := Vector3(g.randf_range(-0.5, 0.5) * tamanho.x, g.randf_range(0.1, 0.95) * tamanho.y,
				g.randf_range(-0.5, 0.5) * tamanho.z)
		_parte(c, pos, Vector3(g.randf_range(-1.4, 1.4), g.randf() * TAU, g.randf_range(-1.4, 1.4)))
	for i: int in int(tamanho.x * 2.0):
		var bola := SphereMesh.new()
		bola.radius = g.randf_range(0.45, 0.7)
		bola.height = bola.radius * 1.6
		bola.radial_segments = 6
		bola.rings = 3
		bola.material = _material(Color(0.5, 0.38, 0.22, 0.85))
		_parte(bola, Vector3(g.randf_range(-0.45, 0.45) * tamanho.x, g.randf_range(0.3, 0.8) * tamanho.y,
				g.randf_range(-0.3, 0.3) * tamanho.z), Vector3.ZERO)


## Rocha rachada: um matacão cinza com rachaduras acesas (legível de longe, regra Visual/Audio).
func _montar_rocha(g: RandomNumberGenerator) -> void:
	var pedra := _material(Color(0.5, 0.5, 0.47))
	var esfera := SphereMesh.new()
	esfera.radius = 0.5
	esfera.height = 1.0
	esfera.radial_segments = 10
	esfera.rings = 6
	esfera.material = pedra
	_parte(esfera, Vector3(0, tamanho.y * 0.5, 0), Vector3(0, g.randf() * TAU, 0),
			Vector3(tamanho.x * 1.05, tamanho.y * 1.1, tamanho.z * 1.3))
	var racha := _material(Color(1.0, 0.72, 0.3), 2.2)
	for i: int in 7:
		var b := BoxMesh.new()
		b.size = Vector3(0.08, g.randf_range(0.5, 1.1), 0.06)
		b.material = racha
		var ang := g.randf_range(-1.0, 1.0)
		var lado := -1.0 if i % 2 == 0 else 1.0
		_parte(b, Vector3(sin(ang) * tamanho.x * 0.42, g.randf_range(0.35, 0.75) * tamanho.y,
				lado * tamanho.z * 0.62), Vector3(0, 0, g.randf_range(-0.8, 0.8)))


## Entulho com minério: pedras empilhadas que enchem o vão, com veios que brilham.
func _montar_entulho(g: RandomNumberGenerator) -> void:
	var tons: Array[StandardMaterial3D] = [_material(Color(0.42, 0.41, 0.38)), _material(Color(0.33, 0.33, 0.31))]
	var minerio := _material(Color(1.0, 0.66, 0.24), 1.6)
	var fiadas := 4
	for f: int in fiadas:
		var y := (f + 0.5) / fiadas * tamanho.y
		var quantas := 4 if f < 3 else 3
		for i: int in quantas:
			var e := SphereMesh.new()
			e.radius = 0.5
			e.height = 1.0
			e.radial_segments = 7
			e.rings = 4
			e.material = tons[(i + f) % 2]
			var x := ((i + 0.5) / quantas - 0.5) * tamanho.x + (0.12 if f % 2 == 0 else -0.12)
			var lado := Vector3(tamanho.x / quantas * 1.35, tamanho.y / fiadas * 1.45, tamanho.z * g.randf_range(0.85, 1.2) * (1.15 - 0.12 * f))
			_parte(e, Vector3(x, y, g.randf_range(-0.12, 0.12)), Vector3(g.randf_range(-0.2, 0.2), g.randf() * TAU * 0.1, g.randf_range(-0.25, 0.25)), lado)
			if (i + f) % 2 == 0:
				var c := PrismMesh.new()
				c.size = Vector3(0.09, g.randf_range(0.3, 0.45), 0.07)
				c.material = minerio
				_parte(c, Vector3(x + g.randf_range(-0.1, 0.1), y, tamanho.z * 0.5 + 0.02), Vector3(0.25, 0, g.randf_range(-1.0, 1.0)))


func _montar_cortina(cor: Color) -> void:
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	caixa.material = _material(cor)
	_parte(caixa, Vector3(0, tamanho.y * 0.5, 0), Vector3.ZERO)


func _montar_poco() -> void:
	var aro := CylinderMesh.new()
	aro.top_radius = tamanho.x * 0.5
	aro.bottom_radius = tamanho.x * 0.5
	aro.height = 0.4
	aro.material = _material(Color(0.45, 0.42, 0.38))
	_parte(aro, Vector3(0, 0.2, 0), Vector3.ZERO)


## Pilastra rachada: coluna de pedra em pé com base na origem, altura = comprimento da rampa, com rachaduras acesas
## na base (o que Quebrar acerta). Tronco preso por corda (madeira = true): tronco em pé amarrado por uma corda seca
## a uma estaca (o que Queimar acerta). É um StaticBody próprio (pivô na base), para tombar inteiro.
func _montar_pilastra(g: RandomNumberGenerator, madeira := false) -> void:
	var comprimento := rampa_ate.length()
	if comprimento <= 0.1:
		return
	rampa = StaticBody3D.new()
	rampa.name = "Pilastra"
	rampa.collision_layer = Camadas.OBSTACULOS
	rampa.collision_mask = 0
	add_child(rampa)
	var largura := 1.5
	var espessura := 0.7
	var forma_r := BoxShape3D.new()
	forma_r.size = Vector3(largura, comprimento, espessura)
	var cs := CollisionShape3D.new()
	cs.shape = forma_r
	# A coluna fica meia espessura para o lado do tombo: tombada, a face de cima passa pelo pivô (o chão na base), sem
	# degrau na entrada da rampa.
	var lado := Vector3(rampa_ate.x, 0.0, rampa_ate.z).normalized() * espessura * 0.5
	cs.position = Vector3(0.0, comprimento * 0.5, 0.0) + lado
	rampa.add_child(cs)
	var pedra := StandardMaterial3D.new()
	pedra.albedo_color = Color(0.45, 0.31, 0.19) if madeira else Color(0.62, 0.6, 0.55)
	pedra.roughness = 0.95
	var corpo_m := BoxMesh.new()
	corpo_m.size = forma_r.size
	corpo_m.material = pedra
	var m := MeshInstance3D.new()
	m.mesh = corpo_m
	m.position = cs.position
	# Gira a coluna para a espessura ficar no rumo do tombo (a face larga vira o piso da rampa).
	var yaw := atan2(lado.x, lado.z)
	cs.rotation.y = yaw
	m.rotation.y = yaw
	rampa.add_child(m)
	# Capitel e base mais largos: lê como coluna de ruína, não como tábua.
	for y: float in [0.25, comprimento - 0.25]:
		var anel := BoxMesh.new()
		anel.size = Vector3(largura + 0.35, 0.5, espessura + 0.3)
		anel.material = pedra
		var mi := MeshInstance3D.new()
		mi.mesh = anel
		mi.position = Vector3(0.0, y, 0.0) + lado
		mi.rotation.y = yaw
		rampa.add_child(mi)
	if madeira:
		_montar_corda(comprimento, largura)
		return
	var racha := _material(Color(1.0, 0.72, 0.3), 2.2)
	for i: int in 6:
		var b := BoxMesh.new()
		b.size = Vector3(0.07, g.randf_range(0.4, 0.9), 0.05)
		b.material = racha
		var mi := MeshInstance3D.new()
		mi.mesh = b
		var face := -1.0 if i % 2 == 0 else 1.0
		mi.position = lado + Basis(Vector3.UP, yaw) * Vector3(g.randf_range(-0.5, 0.5), g.randf_range(0.6, 1.6),
				face * (espessura * 0.5 + 0.02))
		mi.rotation = Vector3(0.0, yaw, g.randf_range(-0.7, 0.7))
		rampa.add_child(mi)


## Corda seca do tronco: um laço perto do topo e a corda esticada até uma estaca do lado oposto ao tombo (é ela que
## segura o tronco em pé). Fica no `visual` do bloqueio, que some (queimando) ao abrir.
func _montar_corda(comprimento: float, largura: float) -> void:
	var corda := _material(Color(0.78, 0.66, 0.42))
	var tras := -Vector3(rampa_ate.x, 0.0, rampa_ate.z).normalized()
	var laco := TorusMesh.new()
	laco.inner_radius = largura * 0.55
	laco.outer_radius = largura * 0.55 + 0.12
	laco.material = corda
	_parte(laco, Vector3(0.0, comprimento * 0.8, 0.0), Vector3.ZERO)
	var estaca_pos := tras * 3.0
	var estaca := CylinderMesh.new()
	estaca.top_radius = 0.12
	estaca.bottom_radius = 0.16
	estaca.height = 1.0
	estaca.material = _material(Color(0.35, 0.24, 0.15))
	_parte(estaca, estaca_pos + Vector3(0.0, 0.5, 0.0), Vector3.ZERO)
	var de := Vector3(0.0, comprimento * 0.8, 0.0) + tras * (largura * 0.6)
	var ate := estaca_pos + Vector3(0.0, 0.9, 0.0)
	var fio := CylinderMesh.new()
	fio.top_radius = 0.05
	fio.bottom_radius = 0.05
	fio.height = de.distance_to(ate)
	fio.material = corda
	var meio := (de + ate) * 0.5
	var m := _parte(fio, meio, Vector3.ZERO)
	m.quaternion = Quaternion(Vector3.UP, (ate - de).normalized())
	m.set_meta(&"original", m.transform)


## Pilastra quebrada: tomba girando na base até o topo encostar em rampa_ate (0,9 s ao abrir; direto na restauração)
## e vira chão (camada de terreno) para subir andando.
func _tombar_pilastra(animar: bool) -> void:
	var final := Quaternion(Vector3.UP, rampa_ate.normalized())
	rampa.collision_layer = Camadas.TERRENO
	for f: Node in rampa.get_children():
		if f is MeshInstance3D and (f as MeshInstance3D).mesh is BoxMesh:
			var bm := (f as MeshInstance3D).mesh as BoxMesh
			if bm.size.x < 0.1:
				f.visible = false
	if not animar:
		rampa.quaternion = final
		return
	var inicio := rampa.quaternion
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(rampa):
			rampa.quaternion = inicio.slerp(final, t), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Abrir: o espinheiro arde e some; a rocha estoura em pedaços; os outros somem num fade curto (< 0,5 s de reação,
## Game Feel).
func _animar_abertura() -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	var tipo: StringName = dados.id if dados != null else &""
	if tipo == &"espinheiro_seco":
		for m: StandardMaterial3D in _materiais:
			m.emission_enabled = true
			m.emission = Color(1.0, 0.45, 0.1)
			m.emission_energy_multiplier = 2.5
			tw.tween_property(m, "albedo_color", Color(0.12, 0.08, 0.06, 1.0), 0.8)
		for p: MeshInstance3D in _partes:
			tw.tween_property(p, "scale", p.scale * 0.15, 1.1).set_delay(0.35)
		_chamas()
	elif tipo == &"rocha_rachada":
		var g := RandomNumberGenerator.new()
		g.seed = 7
		for p: MeshInstance3D in _partes:
			var fora := Vector3(g.randf_range(-1, 1), g.randf_range(0.4, 1.2), g.randf_range(-1, 1)) * 2.5
			tw.tween_property(p, "position", p.position + fora, 0.5)
			tw.tween_property(p, "scale", p.scale * 0.2, 0.6)
	else:
		for m: StandardMaterial3D in _materiais:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tw.tween_property(m, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(func() -> void: visual.visible = false)


func _chamas() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.55, 0.15, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var g := RandomNumberGenerator.new()
	g.seed = 3
	for i: int in 10:
		var s := SphereMesh.new()
		s.radius = 0.35
		s.height = 0.9
		s.material = mat
		var m := MeshInstance3D.new()
		m.mesh = s
		m.position = Vector3(g.randf_range(-0.5, 0.5) * tamanho.x, 0.3, g.randf_range(-0.4, 0.4) * tamanho.z)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var tw := m.create_tween()
		tw.set_parallel(true)
		tw.tween_property(m, "position:y", tamanho.y * g.randf_range(0.7, 1.3), 1.0).set_delay(g.randf() * 0.3)
		tw.tween_property(m, "scale", Vector3(1.6, 2.2, 1.6), 0.6)
		tw.chain().tween_property(m, "scale", Vector3.ZERO, 0.5)
		tw.chain().tween_callback(m.queue_free)


## Treme sem abrir (uma pancada que ainda não bastou).
func tremer() -> void:
	_tremer()


func _tremer() -> void:
	var tw := create_tween()
	var base := visual.position
	for k: int in 4:
		tw.tween_property(visual, "position", base + Vector3(0.12 if k % 2 == 0 else -0.12, 0, 0), 0.05)
	tw.tween_property(visual, "position", base, 0.05)
