class_name SegredosTeralume
extends RefCounted
## Segredos de Teralume (design/conteudo/mundo-de-teralume.md, "Segredos"; travessia-e-bloqueios.md, regras 7–10):
## um por região, cada um aberto de um jeito diferente, com o prêmio visível antes de alcançar. Monta as estruturas
## dentro da TravessiaTeralume (grupo navegacao_fonte: entram na navegação assada) e os bloqueios nela.
## - Costa, Ilhota: píer a 4,6 m do fundo da lagoa e ilhota 0,8 m mais alta, 7 m de água entre eles. Na beira do
##   píer, um tronco em pé preso por corda: Queimar a corda e ele tomba sobre a água e vira ponte até a ilhota
##   (2026-12-20; antes era a ponte do eco). Abissarca anciã na ilhota. Sai pulando na lagoa rasa.
## - Encostas, Fenda da Fumaça: corredor entre paredões de basalto fechado por névoa (soprar abre por 30 s) até uma
##   câmara com colunas para se esconder e o Braseonte ancião. Uma pedra entalada entre os paredões fecha a boca por
##   cima da névoa.
## - Dunas, Ruína: dois cômodos de 9 m com paredes de 6 m (acima do salto alto); a corrente de vento na porta (soprar
##   para de vez), com uma verga de pedra por cima; a mureta entre os cômodos se sobe (1,2 m); o marco do Pátio do
##   Primeiro Eco no segundo.
## - Colmeia, Fissura do andaime: rampa até um patamar a 4,6 m e vão de 5,2 m (o pulo correndo não cruza) até a
##   plataforma; na beira do patamar, uma pilastra rachada: Quebrar a derruba sobre o vão (ponte). Na plataforma, um
##   poço seco: Molhar enche e ergue a plataforma flutuante a 0,9 m do mirante de 5 m com o marco do Jardim dos
##   Condutores (o Molhar vem do Velamar do Bosque: revisita). Vazia por 6 s, ela desce; Molhar de novo a ergue.
## Alturas e vãos mínimos (travessia-e-bloqueios.md): bloqueio de passagem fechado até um arco, verga ou pedra que vai
## até o topo dos paredões; paredões acima do salto alto; vãos acima do pulo correndo.
## As alturas usam a grade do terreno (TravessiaTeralume.altura).

const CENA_BLOQUEIO := preload("res://cenas/mundo/bloqueio.tscn")
const TRONCO := preload("res://dados/bloqueios/tronco_corda.tres")
const NEVOA := preload("res://dados/bloqueios/nevoa_densa.tres")
const VENTO := preload("res://dados/bloqueios/corrente_vento.tres")
const PILASTRA := preload("res://dados/bloqueios/pilastra_rachada.tres")
const POCO := preload("res://dados/bloqueios/poco_seco.tres")

## A ilhota foi com a Costa das Marés para a cena própria delas (plano de regiões, E4): o id mudou com ela.
const ID_ILHOTA: StringName = &"mares:ilhota_mares"
## Id antigo da ilhota (saves de antes de 2026-12-13; Jogo._sanear troca pelo novo).
const ID_ILHOTA_ANTIGO: StringName = &"teralume:ilhota_mares"
## A fenda saiu de Teralume para a cena própria das Encostas de Cinza (plano de regiões, E2): o id mudou com ela.
const ID_FENDA: StringName = &"cinzas:fenda_fumaca"
## Id antigo da fenda (saves de antes de 2026-12-13; Jogo._sanear troca pelo novo).
const ID_FENDA_ANTIGO: StringName = &"teralume:fenda_fumaca"
## A ruína foi com o Mar de Dunas para a cena própria dele (plano de regiões, E4): o id mudou com ela.
const ID_RUINA: StringName = &"dunas:ruina_dunas"
## Id antigo da ruína (saves de antes de 2026-12-13; Jogo._sanear troca pelo novo).
const ID_RUINA_ANTIGO: StringName = &"teralume:ruina_dunas"
const ID_VAO: StringName = &"teralume:vao_andaime"
const ID_POCO: StringName = &"teralume:poco_andaime"

## Costa: centro da ilhota e do píer (x, z), raios e altura do topo acima do fundo da lagoa sob a ilhota.
const ILHOTA := Vector2(-78.0, 112.5)
const ILHOTA_RAIO := 4.6
const PIER := Vector2(-78.0, 126.6)
const PIER_RAIO := 2.5
const ILHOTA_ALTURA := 4.6
## Quanto a ilhota fica acima do píer (m): o avanço, reto, bate no degrau; da ponte se sobe pulando.
const ILHOTA_DEGRAU := 0.8
## Encostas: entrada da fenda (x, z), comprimento do corredor (para o Norte), largura e altura dos paredões.
const FENDA := Vector2(0.0, -117.0)
const FENDA_COMPRIMENTO := 14.0
const FENDA_LARGURA := 3.4
const FENDA_ALTURA := 6.5
## Altura da névoa na boca da fenda (m); a pedra entalada fecha daí para cima.
const NEVOA_ALTURA := 3.4
const CAMARA_LADO := 12.0
## Dunas: canto sudoeste da ruína (a posição antiga, em Teralume; a cena das Dunas passa a dela) e tamanho de cada
## cômodo.
const RUINA := Vector2(68.0, 8.0)
const COMODO := 9.0
## Altura das paredes da ruína acima do chão mais alto em volta delas (m) e a altura da porta (sob a verga).
const RUINA_ALTURA := 6.0
const PORTA_ALTURA := 3.6
## Colmeia: pé da rampa, patamar, plataforma e mirante (x, z); alturas acima do chão do patamar.
const ANDAIME := Vector2(-114.0, -71.0)
const ANDAIME_ALTURA := 4.6
const VAO_LARGURA := 5.2
const MIRANTE_ALTURA := 5.0

const COR_ROCHA_COSTA := Color(0.43, 0.4, 0.36)
const COR_BASALTO := Color(0.17, 0.15, 0.15)
const COR_ARENITO := Color(0.78, 0.66, 0.45)
const COR_PEDRA_CLARA := Color(0.62, 0.58, 0.52)
const COR_METAL := Color(0.45, 0.5, 0.56)

var _t: TravessiaTeralume
var _g := RandomNumberGenerator.new()
## Entrada da fenda nesta cena (a constante FENDA é a posição antiga, em Teralume; a cena das Cinzas passa a dela).
var _fenda_em := FENDA
## Ilhota e píer nesta cena (as constantes são as posições antigas, em Teralume; a cena das Marés passa as dela).
var _ilhota_em := ILHOTA
var _pier_em := PIER
## Canto sudoeste da ruína nesta cena.
var _ruina_em := RUINA


func _init(t: TravessiaTeralume) -> void:
	_t = t
	_g.seed = 9090


## Áreas (x, z, raio) onde o CenarioTeralume não planta enfeites.
static func areas() -> Array[Vector3]:
	var r: Array[Vector3] = [Vector3(ANDAIME.x, ANDAIME.y - 8.0, 17.0)]
	r.append_array(PostoLeitores.areas())
	r.append_array(LugarHistoria.AREAS[&"rocha"])
	return r


static func ocupa(x: float, z: float, raio: float) -> bool:
	for a: Vector3 in areas():
		if Vector2(x - a.x, z - a.y).length() < a.z + raio:
			return true
	return false


## Topo de estrutura em Teralume onde criaturas ficam em cima: nenhuma desde que a ilhota foi para as Marés (E4;
## GeografiaMares.topo_estrutura). `altura` é a função do chão (x, z) -> y.
static func topo_estrutura(_x: float, _z: float, _altura: Callable) -> float:
	return NAN


## Monta os segredos de Teralume. Devolve os pontos-chave por nome (para testes e capturas). A fenda, a ilhota e a
## ruína foram para as cenas das regiões delas (montar_fenda, montar_ilhota, montar_ruina).
func montar() -> Dictionary:
	return _andaime()


# --- Peças ------------------------------------------------------------------------------------------------------

func _material(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.95
	return m


## Bloco sólido (TERRENO) com a base em `base` e o topo em `topo`, centro (x, z), tamanho (x, z) e giro yaw.
func _bloco(nome: String, c: Vector2, base: float, topo: float, tam: Vector2, yaw: float, cor: Color) -> StaticBody3D:
	var alto := topo - base
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.collision_layer = Camadas.TERRENO
	corpo.collision_mask = 0
	corpo.position = Vector3(c.x, base + alto * 0.5, c.y)
	corpo.rotation.y = yaw
	var forma := BoxShape3D.new()
	forma.size = Vector3(tam.x, alto, tam.y)
	var cs := CollisionShape3D.new()
	cs.shape = forma
	corpo.add_child(cs)
	_camadas_caixa(corpo, forma.size, cor)
	_t.add_child(corpo)
	return corpo


## Visual de pedra assentada: a caixa em fiadas de ~1,1 m, cada uma um pouco torta e de tom alternado, e uma tampa
## mais escura (lê como alvenaria/rocha, não como caixa).
func _camadas_caixa(corpo: Node3D, tam: Vector3, cor: Color) -> void:
	var n := maxi(1, roundi(tam.y / 1.1))
	var alto := tam.y / n
	var claro := _material(cor)
	var escuro := _material(cor.darkened(0.14))
	for k: int in n:
		var malha := BoxMesh.new()
		malha.size = Vector3(tam.x * _g.randf_range(0.96, 1.05), alto * 0.98, tam.z * _g.randf_range(0.96, 1.05))
		malha.material = claro if k % 2 == 0 else escuro
		var m := MeshInstance3D.new()
		m.mesh = malha
		m.position = Vector3(_g.randf_range(-0.06, 0.06), -tam.y * 0.5 + alto * (k + 0.5), _g.randf_range(-0.06, 0.06))
		m.rotation = Vector3(_g.randf_range(-0.03, 0.03), _g.randf_range(-0.05, 0.05), _g.randf_range(-0.03, 0.03))
		corpo.add_child(m)
	var tampa := BoxMesh.new()
	tampa.size = Vector3(tam.x * 1.04, 0.18, tam.z * 1.04)
	tampa.material = _material(cor.darkened(0.3))
	var t := MeshInstance3D.new()
	t.mesh = tampa
	t.position.y = tam.y * 0.5 + 0.02
	corpo.add_child(t)


func _cilindro(nome: String, c: Vector2, base: float, topo: float, raio: float, cor: Color, lados := 10) -> StaticBody3D:
	var alto := topo - base
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.collision_layer = Camadas.TERRENO
	corpo.collision_mask = 0
	corpo.position = Vector3(c.x, base + alto * 0.5, c.y)
	var forma := CylinderShape3D.new()
	forma.radius = raio
	forma.height = alto
	var cs := CollisionShape3D.new()
	cs.shape = forma
	corpo.add_child(cs)
	# Fiadas de raios diferentes (rocha empilhada) e pedras soltas na base.
	var n := maxi(1, roundi(alto / 1.3))
	var fiada := alto / n
	for k: int in n:
		var malha := CylinderMesh.new()
		var r := raio * _g.randf_range(0.94, 1.06) * (1.0 + 0.04 * (n - k) / n)
		malha.top_radius = r * 0.97
		malha.bottom_radius = r * 1.03
		malha.height = fiada * 0.99
		malha.radial_segments = lados
		malha.material = _material(cor if k % 2 == 0 else cor.darkened(0.12))
		var m := MeshInstance3D.new()
		m.mesh = malha
		m.position.y = -alto * 0.5 + fiada * (k + 0.5)
		m.rotation.y = _g.randf() * TAU
		corpo.add_child(m)
	var tampa := CylinderMesh.new()
	tampa.top_radius = raio * 0.9
	tampa.bottom_radius = raio * 0.98
	tampa.height = 0.16
	tampa.radial_segments = lados
	tampa.material = _material(cor.darkened(0.28))
	var mt := MeshInstance3D.new()
	mt.mesh = tampa
	mt.position.y = alto * 0.5 + 0.02
	corpo.add_child(mt)
	if raio > 1.5:
		for k: int in roundi(raio * 1.6):
			var a := _g.randf() * TAU
			var pedra := BoxMesh.new()
			var lado := _g.randf_range(0.6, 1.3)
			pedra.size = Vector3(lado, lado * 0.7, lado * 0.9)
			pedra.material = _material(cor.darkened(0.2))
			var mp := MeshInstance3D.new()
			mp.mesh = pedra
			mp.position = Vector3(cos(a) * raio * 1.05, -alto * 0.5 + 1.5 + _g.randf() * 0.6, sin(a) * raio * 1.05)
			mp.rotation = Vector3(_g.randf(), _g.randf() * TAU, _g.randf())
			corpo.add_child(mp)
	_t.add_child(corpo)
	return corpo


## Rampa de `de` (no chão) até `ate` (x, z) subindo até `topo`, largura `largura`.
func _rampa(nome: String, de: Vector2, ate: Vector2, topo: float, largura: float, cor: Color) -> void:
	var h0 := _t.altura(de.x, de.y)
	var dir := ate - de
	var comprimento := dir.length()
	var subida := topo - h0
	var inclinado := sqrt(comprimento * comprimento + subida * subida)
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.collision_layer = Camadas.TERRENO
	corpo.collision_mask = 0
	var meio := (de + ate) * 0.5
	corpo.position = Vector3(meio.x, h0 + subida * 0.5 - 0.25, meio.y)
	var yaw := atan2(-dir.x, -dir.y)
	corpo.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, atan2(subida, comprimento))
	var forma := BoxShape3D.new()
	forma.size = Vector3(largura, 0.5, inclinado)
	var cs := CollisionShape3D.new()
	cs.shape = forma
	corpo.add_child(cs)
	var malha := BoxMesh.new()
	malha.size = forma.size
	malha.material = _material(cor)
	var m := MeshInstance3D.new()
	m.mesh = malha
	corpo.add_child(m)
	_t.add_child(corpo)


func _bloqueio(nome: String, id: StringName, dados: BloqueioDados, pos: Vector3, yaw: float, tam: Vector3,
		solido: bool, medida := 0.0, altura_plataforma := 0.0, alvo_plataforma := Vector3.ZERO) -> Bloqueio:
	var b := CENA_BLOQUEIO.instantiate() as Bloqueio
	b.name = nome
	b.dados = dados
	b.id_bloqueio = id
	b.tamanho = tam
	b.solido = solido
	b.medida = medida
	b.raio_mira = maxf(2.0, tam.x * 0.6)
	b.altura_marca = tam.y + 0.9
	b.altura_plataforma = altura_plataforma
	b.alvo_plataforma = alvo_plataforma
	b.position = pos
	b.rotation.y = yaw
	_t.add_child(b)
	return b


## Peça que tomba e vira rampa ou ponte (pilastra rachada, tronco preso por corda; travessia-e-bloqueios.md, regra 9):
## em pé com a base em `base`, o topo encosta em `encosta` ao tombar.
func _peca_tombar(nome: String, id: StringName, dados: BloqueioDados, base: Vector3, encosta: Vector3,
		medida: float) -> Bloqueio:
	var b := CENA_BLOQUEIO.instantiate() as Bloqueio
	b.name = nome
	b.dados = dados
	b.id_bloqueio = id
	b.solido = false
	b.rampa_ate = encosta - base
	b.medida = medida
	b.tamanho = Vector3(1.6, b.rampa_ate.length(), 1.0)
	b.raio_mira = 2.2
	b.altura_marca = 2.4
	var tras := -Vector3(b.rampa_ate.x, 0.0, b.rampa_ate.z).normalized()
	b.desvio_marca = tras * 1.2
	b.position = base - Vector3(0.0, 0.05, 0.0)
	_t.add_child(b)
	return b


func _marco(nome: String, local_id: StringName, pos: Vector3, desnivel_max := 0.0) -> MarcoCenario:
	var m := MarcoCenario.new()
	m.name = nome
	m.local = Dados.local(local_id)
	m.desnivel_max = desnivel_max
	m.position = pos
	_t.add_child(m)
	return m


## Maior altura do chão num disco (para paredões que precisam ficar altos dos dois lados).
func _alto_local(c: Vector2, raio: float) -> float:
	var mx := -INF
	for k: int in 12:
		for rr: float in [0.0, raio * 0.5, raio]:
			var p := c + Vector2(cos(TAU * k / 12.0), sin(TAU * k / 12.0)) * rr
			mx = maxf(mx, _t.altura(p.x, p.y))
	return mx


# --- Costa: Ilhota -----------------------------------------------------------------------------------------------

## Monta só a ilhota com o píer, nas posições dadas (cena da Costa das Marés).
func montar_ilhota(ilhota: Vector2, pier: Vector2) -> Dictionary:
	_ilhota_em = ilhota
	_pier_em = pier
	return _ilhota()


func _ilhota() -> Dictionary:
	var ilhota := _ilhota_em
	var pier := _pier_em
	var fundo := _t.altura(ilhota.x, ilhota.y)
	var topo := fundo + ILHOTA_ALTURA
	var topo_ilhota := topo + ILHOTA_DEGRAU
	_cilindro("Ilhota", ilhota, fundo - 1.5, topo_ilhota, ILHOTA_RAIO, COR_ROCHA_COSTA, 12)
	var chao_pier := _t.altura(pier.x, pier.y)
	_cilindro("Pier", pier, minf(chao_pier, fundo) - 1.5, topo, PIER_RAIO, COR_ROCHA_COSTA, 9)
	# Rampa do lado de terra (Sul), subindo até o topo do píer.
	_rampa("RampaPier", pier + Vector2(0.0, 13.0), pier + Vector2(0.0, PIER_RAIO - 0.3), topo, 2.2, COR_ROCHA_COSTA)
	# Tronco preso por corda na beira do píer voltada para a ilhota: Queimar a corda e ele tomba e vira a ponte.
	var gap := (pier.y - PIER_RAIO) - (ilhota.y + ILHOTA_RAIO)
	var base := pier + Vector2(0.0, -PIER_RAIO + 0.9)
	var encosta := Vector3(ilhota.x, topo_ilhota + 0.1, ilhota.y + ILHOTA_RAIO - 0.6)
	_peca_tombar("TroncoIlhota", ID_ILHOTA, TRONCO, Vector3(base.x, topo, base.y), encosta, gap)
	return {"ilhota": Vector3(ilhota.x, topo_ilhota, ilhota.y), "pier": Vector3(pier.x, topo, pier.y),
		"gap_ilhota": gap}


# --- Encostas: Fenda da Fumaça -----------------------------------------------------------------------------------

## Monta só a fenda da fumaça, com a entrada em `em` (cena das Encostas de Cinza).
func montar_fenda(em: Vector2) -> Dictionary:
	_fenda_em = em
	return _fenda()


func _fenda() -> Dictionary:
	var fenda := _fenda_em
	var meia := FENDA_LARGURA * 0.5
	var chao := _t.altura(fenda.x, fenda.y)
	var fim_z := fenda.y - FENDA_COMPRIMENTO
	var g := RandomNumberGenerator.new()
	g.seed = 7171
	# Paredões do corredor (Oeste e Leste), em blocos irregulares de basalto.
	for lado: float in [-1.0, 1.0]:
		var k := 0
		var z := fenda.y
		while z > fim_z:
			var c := Vector2(fenda.x + lado * (meia + 1.0), z - 1.25)
			var base := _t.altura(c.x, c.y) - 1.0
			_bloco("FendaMuro%d_%d" % [int(lado), k], c, base, _alto_local(c, 2.0) + FENDA_ALTURA + g.randf_range(-0.3, 1.2),
					Vector2(2.0, 2.6), g.randf_range(-0.08, 0.08), COR_BASALTO)
			z -= 2.5
			k += 1
	# Câmara: quadrada, com a boca no corredor (Sul) e colunas por dentro.
	var cz := fim_z - CAMARA_LADO * 0.5
	var lado_c := CAMARA_LADO
	var paredes := [
		[Vector2(fenda.x, cz - lado_c * 0.5 - 1.0), Vector2(lado_c + 4.0, 2.0)],
		[Vector2(fenda.x - lado_c * 0.5 - 1.0, cz), Vector2(2.0, lado_c + 2.0)],
		[Vector2(fenda.x + lado_c * 0.5 + 1.0, cz), Vector2(2.0, lado_c + 2.0)],
		[Vector2(fenda.x - (lado_c * 0.5 + meia) * 0.5 - 0.5, fim_z + 1.0), Vector2(lado_c * 0.5 - meia + 1.0, 2.0)],
		[Vector2(fenda.x + (lado_c * 0.5 + meia) * 0.5 + 0.5, fim_z + 1.0), Vector2(lado_c * 0.5 - meia + 1.0, 2.0)],
	]
	var i := 0
	for p: Array in paredes:
		var c: Vector2 = p[0]
		var meia_p: Vector2 = p[1] * 0.5
		_bloco("Camara%d" % i, c, _t.altura(c.x, c.y) - 1.0, _alto_local(c, maxf(meia_p.x, meia_p.y) + 1.5) + FENDA_ALTURA,
				p[1], 0.0, COR_BASALTO)
		i += 1
	for k: int in 3:
		var col := Vector2(fenda.x + [-3.0, 3.2, -0.4][k], cz + [1.5, -1.2, -3.8][k])
		_cilindro("Coluna%d" % k, col, _t.altura(col.x, col.y) - 0.5, chao + 3.2 + k * 0.4, 0.7, COR_BASALTO, 6)
	# Névoa na entrada do corredor (sólida até soprar; volta em 30 s).
	var b := _bloqueio("NevoaFenda", ID_FENDA, NEVOA, Vector3(fenda.x, chao - 0.05, fenda.y + 0.5), 0.0,
			Vector3(FENDA_LARGURA + 0.4, NEVOA_ALTURA, 1.2), true)
	b.link_a = Vector3(0, 0.1, 2.5)
	b.link_b = Vector3(0, 0.1, -2.5)
	# A boca da fenda é o Sul (+Z): a marca fica na frente da névoa, sob a pedra entalada.
	b.altura_marca = NEVOA_ALTURA - 1.0
	b.desvio_marca = Vector3(0.0, 0.0, 0.6 + 0.45)
	_pedra_entalada(Vector2(fenda.x, fenda.y + 0.5), chao - 0.05 + NEVOA_ALTURA)
	return {"fenda": Vector3(fenda.x, chao, fenda.y), "camara": Vector3(fenda.x, _t.altura(fenda.x, cz), cz)}


## Pedra entalada entre os paredões da fenda, de `base` para cima (2,4 m): fecha a boca por cima da névoa, para o salto
## alto não passar. Colisão em caixa; o visual são três matacões de basalto apertados.
func _pedra_entalada(c: Vector2, base: float) -> void:
	var alto := 2.4
	var corpo := StaticBody3D.new()
	corpo.name = "PedraEntalada"
	corpo.collision_layer = Camadas.TERRENO
	corpo.collision_mask = 0
	corpo.position = Vector3(c.x, base + alto * 0.5, c.y)
	var forma := BoxShape3D.new()
	forma.size = Vector3(FENDA_LARGURA + 2.4, alto, 2.2)
	var cs := CollisionShape3D.new()
	cs.shape = forma
	corpo.add_child(cs)
	var pecas := [[Vector3(-0.9, -0.1, 0.0), Vector3(2.2, 2.3, 2.3)], [Vector3(1.0, 0.15, 0.1), Vector3(2.4, 2.5, 2.2)],
		[Vector3(0.1, 0.7, -0.2), Vector3(2.0, 1.4, 1.9)]]
	for p: Array in pecas:
		var esfera := SphereMesh.new()
		esfera.radius = 0.5
		esfera.height = 1.0
		esfera.radial_segments = 9
		esfera.rings = 5
		esfera.material = _material(COR_BASALTO.lightened(_g.randf_range(0.02, 0.12)))
		var m := MeshInstance3D.new()
		m.mesh = esfera
		m.position = p[0]
		m.scale = p[1]
		m.rotation = Vector3(_g.randf_range(-0.3, 0.3), _g.randf() * TAU, _g.randf_range(-0.3, 0.3))
		corpo.add_child(m)
	_t.add_child(corpo)


# --- Dunas: Ruína ------------------------------------------------------------------------------------------------

## Monta só a ruína, com o canto sudoeste em `canto` (cena do Mar de Dunas).
func montar_ruina(canto: Vector2) -> Dictionary:
	_ruina_em = canto
	return _ruina()


func _ruina() -> Dictionary:
	var x0 := _ruina_em.x
	var z0 := _ruina_em.y
	var chao := _t.altura(x0 + COMODO, z0 + COMODO * 0.5)
	var e := 1.0
	# Dois cômodos lado a lado (Oeste e Leste), de COMODO x COMODO; porta de 3 m na parede Oeste do primeiro.
	var largura := COMODO * 2.0 + e
	var cz := z0 + COMODO * 0.5
	var segs := [
		[Vector2(x0 + largura * 0.5, z0 - e * 0.5), Vector2(largura + e, e)],
		[Vector2(x0 + largura * 0.5, z0 + COMODO + e * 0.5), Vector2(largura + e, e)],
		[Vector2(x0 + largura + e * 0.5, cz), Vector2(e, COMODO)],
		[Vector2(x0 - e * 0.5, z0 + 1.5), Vector2(e, 3.0)],
		[Vector2(x0 - e * 0.5, z0 + COMODO - 1.5), Vector2(e, 3.0)],
	]
	# Cada parede acima do chão mais alto até 4 m dela (de onde o salto alto sairia), com um pouco de variação.
	var topos: Array[float] = []
	var i := 0
	for s: Array in segs:
		var c: Vector2 = s[0]
		var tam: Vector2 = s[1]
		var topo_s := _alto_local(c, maxf(tam.x, tam.y) * 0.5 + 4.0) + RUINA_ALTURA - (i % 2) * 0.4
		topos.append(topo_s)
		_bloco("Ruina%d" % i, c, _t.altura(c.x, c.y) - 1.2, topo_s, tam, 0.0, COR_ARENITO)
		i += 1
	# Verga de pedra sobre a porta (Oeste): da altura da porta até o topo das paredes dos lados.
	var base_verga := chao - 0.05 + PORTA_ALTURA
	_bloco("VergaRuina", Vector2(x0 - e * 0.5, cz), base_verga, minf(topos[3], topos[4]), Vector2(e + 0.3, 3.6), 0.0,
			COR_ARENITO.darkened(0.08))
	# Parede do meio com a mureta (1,2 m) no vão do meio.
	var xm := x0 + COMODO + e * 0.5
	var topo := chao + RUINA_ALTURA
	_bloco("RuinaMeioN", Vector2(xm, z0 + 1.5), chao - 1.2, topo, Vector2(e, 3.0), 0.0, COR_ARENITO)
	_bloco("RuinaMeioS", Vector2(xm, z0 + COMODO - 1.5), chao - 1.2, topo, Vector2(e, 3.0), 0.0, COR_ARENITO)
	_bloco("Mureta", Vector2(xm, cz), chao - 1.2, chao + 1.2, Vector2(e, COMODO - 6.0), 0.0, COR_ARENITO)
	# Colunas caídas e de pé.
	_cilindro("ColunaRuina0", Vector2(x0 + 2.0, z0 + 2.0), chao - 0.3, chao + 2.6, 0.45, COR_PEDRA_CLARA, 8)
	_cilindro("ColunaRuina1", Vector2(x0 + COMODO + 3.0, z0 + COMODO - 2.0), chao - 0.3, chao + 1.4, 0.45,
			COR_PEDRA_CLARA, 8)
	# Corrente de vento na porta (sólida até soprar; para de vez).
	var vento := _bloqueio("VentoRuina", ID_RUINA, VENTO, Vector3(x0 - e * 0.5, chao - 0.05, cz), PI * 0.5,
			Vector3(3.4, PORTA_ALTURA, 1.2), true)
	# A porta olha para o Oeste (-Z local): a marca fica na frente do vento, sob a verga.
	vento.altura_marca = PORTA_ALTURA - 1.0
	vento.desvio_marca = Vector3(0.0, 0.0, -(0.6 + 0.45))
	var marco := Vector3(x0 + COMODO + e + COMODO * 0.5, chao, cz)
	_marco("MarcoPatio", &"patio_primeiro_eco", marco)
	return {"ruina_porta": Vector3(x0 - 3.0, chao, cz), "marco_patio": marco}


# --- Colmeia: Fissura do andaime ---------------------------------------------------------------------------------

func _andaime() -> Dictionary:
	var chao := _t.altura(ANDAIME.x, ANDAIME.y)
	var topo := chao + ANDAIME_ALTURA
	# Patamar (Sul) e plataforma (Norte), com o vão entre eles.
	var patamar := ANDAIME + Vector2(0.0, 2.0)
	var plataforma := patamar + Vector2(0.0, -2.5 - VAO_LARGURA - 5.0)
	_bloco("Patamar", patamar, chao - 1.5, topo, Vector2(5.0, 5.0), 0.0, COR_PEDRA_CLARA)
	_bloco("Plataforma", plataforma, chao - 1.5, topo, Vector2(10.0, 10.0), 0.0, COR_PEDRA_CLARA)
	_rampa("RampaAndaime", patamar + Vector2(14.0, 0.0), patamar + Vector2(2.3, 0.0), topo, 2.2, COR_PEDRA_CLARA)
	# Mirante no fundo da plataforma, MIRANTE_ALTURA acima dela.
	var mirante := plataforma + Vector2(0.0, -3.5)
	_bloco("MiranteAndaime", mirante, topo - 0.5, topo + MIRANTE_ALTURA, Vector2(4.0, 3.0), 0.0, COR_PEDRA_CLARA)
	# Andaimes de metal (os condutores) em volta.
	for k: int in 4:
		var p := plataforma + Vector2([-4.4, 4.4, -4.4, 4.4][k], [4.4, 4.4, -4.4, -4.4][k])
		_cilindro("Condutor%d" % k, p, topo, topo + 6.5, 0.18, COR_METAL, 6)
	# Pilastra rachada na beira do patamar: Quebrar a derruba sobre o vão e ela vira a ponte até a plataforma.
	var base := patamar + Vector2(0.0, -2.5 + 0.8)
	var encosta := Vector3(plataforma.x, topo + 0.05, plataforma.y + 5.0 - 0.8)
	_peca_tombar("PilastraAndaime", ID_VAO, PILASTRA, Vector3(base.x, topo, base.y), encosta, VAO_LARGURA)
	# Poço seco na plataforma: encharcar enche e ergue a plataforma flutuante até 0,9 m abaixo do mirante (sobe-se
	# pulando, 1,2 m). Cada Molhar vale uma subida: quem cai do mirante molha de novo.
	var poco := plataforma + Vector2(0.0, 1.0)
	_bloqueio("PocoAndaime", ID_POCO, POCO, Vector3(poco.x, topo, poco.y), 0.0, Vector3(3.0, 0.4, 3.0),
			false, 0.0, MIRANTE_ALTURA - 0.9, Vector3(0.0, 0.0, -2.0))
	var marco := Vector3(mirante.x, topo + MIRANTE_ALTURA, mirante.y)
	# Só se escaneia do mirante ou da laje no alto (0,9 m abaixo), nunca do piso: senão o Molhar seria pulado.
	_marco("MarcoJardim", &"jardim_condutores", marco, 1.5)
	return {"andaime_rampa": Vector3(patamar.x + 14.0, chao, patamar.y), "patamar": Vector3(patamar.x, topo, patamar.y),
		"plataforma": Vector3(plataforma.x, topo, plataforma.y), "marco_jardim": marco}
