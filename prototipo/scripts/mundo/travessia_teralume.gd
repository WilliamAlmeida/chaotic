class_name TravessiaTeralume
extends Travessia
## Bloqueios do mundo de Teralume (design/gdd/travessia-e-bloqueios.md, regras 7–11; MVP: 1 obrigatório e 2
## opcionais no Bosque). Monta no _ready, a partir das constantes abaixo, a **Grota Velha**: um anel de paredões de
## pedra no Bosque, a sudoeste da Clareira, com duas bocas e um rochedo alto dentro:
## - **Espinheiro da Grota** (obrigatório): espinheiro seco na boca que olha para a Clareira. Abre com incendiar (o
##   Fumarel do Bosque, Garra Cinzenta) ou com 2 usos de quebrar (o Craguil do Bosque). As duas criaturas vivem entre
##   a Clareira e a Grota e são escaneáveis antes dela (regra 7).
## - **Rocha do Atalho** (opcional): rocha rachada na boca do fundo; quebrar abre o atalho para o sudoeste (Craguil).
## - **Mirante da Grota** (opcional): borda alta de 3 m do rochedo; saltar_alto (Fumarel, Bote na Fumaça) ou erguer
##   (Talhuno, Colmeia: revisita) levam ao topo, com a vista dos cinco marcos.
## Cada boca tem um arco de pedra por cima do bloqueio, até o topo dos paredões: o salto alto não passa por cima
## (regra 10a, playtest de 2026-12-13).
## Sem beco sem saída (regra 8): quem entra pela boca aberta sai por ela; do mirante se desce pulando (3 m, sem dano).
## Os paredões e os bloqueios fechados entram na malha de navegação assada (grupo navegacao_fonte da cena); cada
## bloqueio liga os dois lados por um NavigationLink3D quando abre.

const CENA_BLOQUEIO := preload("res://cenas/mundo/bloqueio.tscn")
const ESPINHEIRO := preload("res://dados/bloqueios/espinheiro_seco.tres")
const ROCHA := preload("res://dados/bloqueios/rocha_rachada.tres")
const BORDA := preload("res://dados/bloqueios/borda_alta.tres")

const ID_ESPINHEIRO: StringName = &"teralume:espinheiro_grota"
const ID_ROCHA: StringName = &"teralume:rocha_atalho"
const ID_MIRANTE: StringName = &"teralume:mirante_grota"

## Qual cena monta: &"teralume" (Grota do Bosque e o andaime da Rocha), &"cinzas" (só a fenda da fumaça), &"mares"
## (só a ilhota) ou &"dunas" (só a ruína), nas cenas próprias dessas regiões.
@export var modo: StringName = &"teralume"

## Centro (x, z) e raio (m) do anel de paredões da Grota Velha.
const GROTA := Vector2(-26.0, 28.0)
const GROTA_RAIO := 10.0
## Altura dos paredões acima do chão mais alto sob cada um (m) e a espessura deles.
const MURO_ALTURA := 5.5
const MURO_ESPESSURA := 1.8
## Largura de cada boca (m, no arco) e a direção dela vista do centro (graus de atan2(z, x)): a da entrada olha para a
## Clareira da Rede; a do fundo, para o lado oposto.
const BOCA_LARGURA := 3.6
## Altura livre de cada boca (m): o bloqueio fechado a enche até aqui e um arco de pedra a fecha por cima, até o topo
## dos paredões (o salto alto não passa por cima; travessia-e-bloqueios.md, "Alturas e vãos mínimos").
const BOCA_ALTURA := 3.2
const ANG_ENTRADA := -47.1
const ANG_FUNDO := 132.9
## Rochedo do mirante: direção e distância do centro, raio e altura da borda acima do chão do lado da subida (m).
const ANG_MESA := 43.0
const DIST_MESA := 4.3
const MESA_RAIO := 2.4
const MESA_ALTURA := 3.0
## Cores (pedra do Bosque).
const COR_PEDRA := Color(0.36, 0.35, 0.31)
const COR_PEDRA_ESCURA := Color(0.29, 0.29, 0.26)
const COR_MUSGO := Color(0.25, 0.42, 0.2)

var _grade: GradeAltura
## Pontos-chave dos segredos (SegredosTeralume.montar), para testes e capturas.
var pontos_segredos: Dictionary = {}


## true se um enfeite em (x, z) com raio de colisão `raio` atrapalharia a Grota (o CenarioTeralume não planta ali):
## nada no anel dos paredões e nas bocas; dentro, só enfeites sem colisão.
static func ocupa(x: float, z: float, raio: float) -> bool:
	if SegredosTeralume.ocupa(x, z, raio):
		return true
	var rel := Vector2(x, z) - GROTA
	var d := rel.length()
	# Corredor livre na frente da boca da entrada (a aproximação e a vista do espinheiro desde a Clareira).
	var eixo := Vector2(cos(deg_to_rad(ANG_ENTRADA)), sin(deg_to_rad(ANG_ENTRADA)))
	var ao_longo := rel.dot(eixo)
	if ao_longo > GROTA_RAIO - 1.0 and ao_longo < GROTA_RAIO + 16.0 and absf(rel.cross(eixo)) < 4.5 + raio:
		return true
	if d > GROTA_RAIO + 4.0 + raio:
		return false
	return raio > 0.0 or d > GROTA_RAIO - 3.0


## Centro da Grota no plano (x, z) e um ponto de fora/dentro de cada boca (para testes e ferramentas).
static func ponto_boca(angulo_graus: float, distancia: float) -> Vector2:
	var a := deg_to_rad(angulo_graus)
	return GROTA + Vector2(cos(a), sin(a)) * distancia


func _ready() -> void:
	var terreno := get_node_or_null(^"../Cenario/Terreno") as TerrenoTeralume
	_grade = terreno.grade if terreno != null and terreno.grade != null else TerrenoTeralume.carregar_grade()
	_montar()
	super._ready()
	# Frente G5: as pedras viram uma malha por trecho e os bloqueios fechados, uma malha única (só o desenho muda).
	FusaoTravessia.new(self).fundir()


func _montar() -> void:
	if modo == &"cinzas":
		# Cena própria das Encostas de Cinza (plano de regiões, E2): só a fenda da fumaça, sem a Grota do Bosque.
		pontos_segredos = SegredosTeralume.new(self).montar_fenda(GeografiaCinzas.FENDA)
		return
	if modo == &"mares":
		# Cena própria da Costa das Marés (E4): só a ilhota da anciã com o píer.
		pontos_segredos = SegredosTeralume.new(self).montar_ilhota(GeografiaMares.ILHOTA, GeografiaMares.PIER)
		return
	if modo == &"dunas":
		# Cena própria do Mar de Dunas (E4): só a ruína do vento com o marco do Pátio.
		pontos_segredos = SegredosTeralume.new(self).montar_ruina(GeografiaDunas.RUINA)
		return
	_montar_muros()
	_montar_mesa()
	_bloqueio_na_boca(ID_ESPINHEIRO, ESPINHEIRO, ANG_ENTRADA, 2.7)
	_bloqueio_na_boca(ID_ROCHA, ROCHA, ANG_FUNDO, 2.5)
	_arco_na_boca("ArcoEntrada", ANG_ENTRADA)
	_arco_na_boca("ArcoFundo", ANG_FUNDO)
	_borda_da_mesa()
	_marco_mirante()
	pontos_segredos = SegredosTeralume.new(self).montar()


func altura(x: float, z: float) -> float:
	return _grade.altura_em(x, z) if _grade != null else MapaTeralume.altura(x, z)


## Menor e maior altura do chão num disco (amostras).
func _faixa_chao(c: Vector2, raio: float) -> Vector2:
	var mn := INF
	var mx := -INF
	for k: int in 12:
		for rr: float in [0.0, raio * 0.5, raio]:
			var p := c + Vector2(cos(TAU * k / 12.0), sin(TAU * k / 12.0)) * rr
			var h := altura(p.x, p.y)
			mn = minf(mn, h)
			mx = maxf(mx, h)
	return Vector2(mn, mx)


func _material(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.95
	return m


# --- Paredões ---------------------------------------------------------------------------------------------------

func _montar_muros() -> void:
	var corpo := StaticBody3D.new()
	corpo.name = "Muros"
	corpo.collision_layer = Camadas.TERRENO
	corpo.collision_mask = 0
	add_child(corpo)
	var mats := [_material(COR_PEDRA), _material(COR_PEDRA_ESCURA)]
	var musgo_mat := _material(COR_MUSGO)
	var meia_boca := (BOCA_LARGURA * 0.5) / GROTA_RAIO
	var bocas := [deg_to_rad(ANG_ENTRADA), deg_to_rad(ANG_FUNDO)]
	bocas.sort()
	# Arcos entre as bocas: do fim de uma ao começo da outra (dando a volta).
	var arcos := [[bocas[0] + meia_boca, bocas[1] - meia_boca], [bocas[1] + meia_boca, bocas[0] + TAU - meia_boca]]
	var g := RandomNumberGenerator.new()
	g.seed = 4242
	var i := 0
	for arco: Array in arcos:
		var a0: float = arco[0]
		var a1: float = arco[1]
		var comprimento := (a1 - a0) * GROTA_RAIO
		var n := ceili(comprimento / 2.1)
		var passo := (a1 - a0) / n
		for k: int in n:
			var a := a0 + passo * (k + 0.5)
			var largura := passo * GROTA_RAIO + 0.6
			# As pontas de cada arco não entram na boca.
			if k == 0 or k == n - 1:
				largura = passo * GROTA_RAIO + 0.3
			var c := GROTA + Vector2(cos(a), sin(a)) * GROTA_RAIO
			var chao := _faixa_chao(c, MURO_ESPESSURA)
			var base := chao.x - 1.2
			var topo := chao.y + MURO_ALTURA + g.randf_range(-0.4, 0.9)
			var alto := topo - base
			var t := Transform3D(Basis(Vector3.UP, -a - PI * 0.5), Vector3(c.x, base + alto * 0.5, c.y))
			var tamanho := Vector3(largura, alto, MURO_ESPESSURA + g.randf_range(0.0, 0.5))
			var forma := BoxShape3D.new()
			forma.size = Vector3(largura, alto, MURO_ESPESSURA)
			var cs := CollisionShape3D.new()
			cs.shape = forma
			cs.transform = t
			corpo.add_child(cs)
			var malha := BoxMesh.new()
			malha.size = tamanho
			malha.material = mats[i % 2]
			var m := MeshInstance3D.new()
			m.name = "Pedra%d" % i
			m.mesh = malha
			m.transform = t * Transform3D(Basis.from_euler(Vector3(g.randf_range(-0.05, 0.05), 0, g.randf_range(-0.06, 0.06))),
					Vector3.ZERO)
			add_child(m)
			# Musgo no topo (lê como rocha do Bosque, não como parede).
			var musgo := BoxMesh.new()
			musgo.size = Vector3(tamanho.x * 0.96, 0.35, tamanho.z * 1.04)
			musgo.material = musgo_mat
			var mm := MeshInstance3D.new()
			mm.mesh = musgo
			mm.position = Vector3(0, alto * 0.5 - 0.1, 0)
			m.add_child(mm)
			i += 1


## Arco de pedra sobre a boca de ângulo `angulo` (graus): da altura livre da boca (BOCA_ALTURA) até o topo dos
## paredões vizinhos, um pouco mais largo que a boca (encaixa nos paredões). Fica depois de o bloqueio abrir.
func _arco_na_boca(nome: String, angulo: float) -> void:
	var a := deg_to_rad(angulo)
	var c := ponto_boca(angulo, GROTA_RAIO)
	var chao := _faixa_chao(c, 1.0).x - 0.05
	var base := chao + BOCA_ALTURA
	var topo := _faixa_chao(c, BOCA_LARGURA).y + MURO_ALTURA + 0.4
	var alto := topo - base
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.collision_layer = Camadas.TERRENO
	corpo.collision_mask = 0
	corpo.position = Vector3(c.x, base + alto * 0.5, c.y)
	corpo.rotation.y = -a - PI * 0.5
	var tamanho := Vector3(BOCA_LARGURA + 1.8, alto, MURO_ESPESSURA + 0.5)
	var forma := BoxShape3D.new()
	forma.size = tamanho
	var cs := CollisionShape3D.new()
	cs.shape = forma
	corpo.add_child(cs)
	# Visual: a laje do arco em duas fiadas, a de baixo mais escura e um pouco recuada (sombra da boca), e o musgo no
	# topo, como nos paredões.
	var baixo := minf(1.0, alto * 0.4)
	var pecas := [[Vector3(tamanho.x, baixo, tamanho.z * 0.92), -alto * 0.5 + baixo * 0.5, COR_PEDRA_ESCURA],
		[Vector3(tamanho.x + 0.3, alto - baixo, tamanho.z + 0.2), baixo * 0.5, COR_PEDRA]]
	for p: Array in pecas:
		var malha := BoxMesh.new()
		malha.size = p[0]
		malha.material = _material(p[2])
		var m := MeshInstance3D.new()
		m.mesh = malha
		m.position.y = p[1]
		corpo.add_child(m)
	var musgo := BoxMesh.new()
	musgo.size = Vector3(tamanho.x + 0.2, 0.35, tamanho.z + 0.3)
	musgo.material = _material(COR_MUSGO)
	var mm := MeshInstance3D.new()
	mm.mesh = musgo
	mm.position.y = alto * 0.5 - 0.1
	corpo.add_child(mm)
	add_child(corpo)


# --- Rochedo do mirante -------------------------------------------------------------------------------------------

func centro_mesa() -> Vector2:
	var a := deg_to_rad(ANG_MESA)
	return GROTA + Vector2(cos(a), sin(a)) * DIST_MESA


## Ponto (x, z) do lado da subida da borda: o lado do rochedo voltado para o centro da Grota.
func pe_da_borda() -> Vector2:
	var c := centro_mesa()
	return c + (GROTA - c).normalized() * MESA_RAIO


## Altura do topo do rochedo: MESA_ALTURA acima do chão no pé da borda.
func topo_mesa() -> float:
	var p := pe_da_borda()
	return altura(p.x, p.y) + MESA_ALTURA


func _montar_mesa() -> void:
	var c := centro_mesa()
	var chao := _faixa_chao(c, MESA_RAIO)
	var topo := topo_mesa()
	var base := chao.x - 1.0
	var alto := topo - base
	var corpo := StaticBody3D.new()
	corpo.name = "Mirante"
	corpo.collision_layer = Camadas.TERRENO
	corpo.collision_mask = 0
	corpo.position = Vector3(c.x, base + alto * 0.5, c.y)
	add_child(corpo)
	var forma := CylinderShape3D.new()
	forma.radius = MESA_RAIO
	forma.height = alto
	var cs := CollisionShape3D.new()
	cs.shape = forma
	corpo.add_child(cs)
	var malha := CylinderMesh.new()
	malha.top_radius = MESA_RAIO * 0.96
	malha.bottom_radius = MESA_RAIO * 1.06
	malha.height = alto
	malha.radial_segments = 10
	malha.material = _material(COR_PEDRA)
	var m := MeshInstance3D.new()
	m.mesh = malha
	corpo.add_child(m)
	# Topo: tampo de musgo e um marco de pedra (o mirante).
	var tampo := CylinderMesh.new()
	tampo.top_radius = MESA_RAIO * 0.9
	tampo.bottom_radius = MESA_RAIO * 0.98
	tampo.height = 0.12
	tampo.material = _material(Color(0.3, 0.5, 0.26))
	var mt := MeshInstance3D.new()
	mt.mesh = tampo
	mt.position.y = alto * 0.5 + 0.02
	corpo.add_child(mt)
	var marco := BoxMesh.new()
	marco.size = Vector3(0.35, 1.3, 0.35)
	marco.material = _material(Color(0.72, 0.7, 0.62))
	var mm := MeshInstance3D.new()
	mm.mesh = marco
	mm.position = Vector3(MESA_RAIO * 0.45, alto * 0.5 + 0.65, -MESA_RAIO * 0.3)
	mm.rotation.y = 0.5
	corpo.add_child(mm)


## Marco de cenário no topo do mirante (o primeiro segredo: carta Bosque Sussurrante).
func _marco_mirante() -> void:
	var m := MarcoCenario.new()
	m.name = "MarcoBosque"
	m.local = Dados.local(&"bosque_sussurrante")
	var c := centro_mesa()
	var fora := (c - GROTA).normalized() * 0.6
	m.position = Vector3(c.x + fora.x, topo_mesa(), c.y + fora.y)
	add_child(m)


func _borda_da_mesa() -> void:
	var pe := pe_da_borda()
	var b := CENA_BLOQUEIO.instantiate() as Bloqueio
	b.name = "MiranteGrota"
	b.dados = BORDA
	b.id_bloqueio = ID_MIRANTE
	b.solido = false
	var chao := altura(pe.x, pe.y)
	b.medida = topo_mesa() - chao
	b.tamanho = Vector3(2.6, b.medida, 0.8)
	b.raio_mira = 2.2
	b.altura_marca = b.medida + 0.7
	var fora := (GROTA - centro_mesa()).normalized()
	b.position = Vector3(pe.x, chao, pe.y)
	b.rotation.y = atan2(fora.x, fora.y)
	add_child(b)


# --- Bocas ------------------------------------------------------------------------------------------------------

## Bloqueio na boca de ângulo `angulo` (graus): de lado no arco (X na tangente), Z para dentro; o atalho de navegação
## liga um ponto `ponta` m fora a outro `ponta` m dentro.
func _bloqueio_na_boca(id: StringName, dados: BloqueioDados, angulo: float, ponta: float) -> Bloqueio:
	var a := deg_to_rad(angulo)
	var c := ponto_boca(angulo, GROTA_RAIO)
	var fora := ponto_boca(angulo, GROTA_RAIO + ponta)
	var dentro := ponto_boca(angulo, GROTA_RAIO - ponta)
	var chao := _faixa_chao(c, 1.0).x - 0.05
	var b := CENA_BLOQUEIO.instantiate() as Bloqueio
	b.name = String(id).get_slice(":", 1).to_pascal_case()
	b.dados = dados
	b.id_bloqueio = id
	b.tamanho = Vector3(BOCA_LARGURA + 0.9, BOCA_ALTURA, MURO_ESPESSURA + 0.5)
	b.raio_mira = 2.4
	b.altura_marca = BOCA_ALTURA - 1.0
	b.desvio_marca = Vector3(0.0, 0.0, -(b.tamanho.z * 0.5 + 0.45))
	b.position = Vector3(c.x, chao, c.y)
	b.rotation.y = -a - PI * 0.5
	var inv := Transform3D(Basis(Vector3.UP, b.rotation.y), b.position).affine_inverse()
	b.link_a = inv * Vector3(fora.x, altura(fora.x, fora.y) + 0.1, fora.y)
	b.link_b = inv * Vector3(dentro.x, altura(dentro.x, dentro.y) + 0.1, dentro.y)
	add_child(b)
	return b
