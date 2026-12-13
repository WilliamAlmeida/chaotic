extends GdUnitTestSuite
## Atalhos fechados na Costa das Marés (cena própria desde o plano de regiões, E4; antes em atalhos_teralume_test):
## o avanço não alcança a ilhota (só a ponte, e dela se sobe pulando) e a anciã só se deixa marcar de perto (a
## Abissarca não se marca do píer).

const CENA := "res://cenas/mundo/mares.tscn"
const PASSO := 1.0 / 60.0
## Eco de encharcar + salto alto: o encharcar não abre nenhum dos bloqueios testados aqui.
const ECO_SALTO: StringName = &"ancora_viva"
## Eco de encharcar + avanço.
const ECO_AVANCO: StringName = &"corte_de_corrente"
## Eco de encharcar + ponte.
const ECO_PONTE: StringName = &"mare_baixa"

var _mundo: MundoTeralume
var _t: TravessiaTeralume
var _contexto_antes: Entrada.Contexto


func before() -> void:
	_contexto_antes = Entrada.contexto
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Jogo.novo_jogo(42)
	_mundo = (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	_t = _mundo.travessia as TravessiaTeralume
	# Só geometria e movimento: as criaturas ficam paradas (um poder delas empurraria o explorador da ponte).
	_mundo.agendador.process_mode = Node.PROCESS_MODE_DISABLED
	for c: Criatura in _mundo.lista_criaturas():
		c.definir_ativa(false)
	await _quadros(30)


func after() -> void:
	_mundo.free()
	Entrada.definir_contexto(_contexto_antes)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func before_test() -> void:
	Jogo.estado.bloqueios_abertos.clear()
	for b: Bloqueio in _t.bloqueios():
		b.fechar()
	_mundo.ecos.recarga = 0.0
	_mundo.explorador.zerar_comando()
	_mundo.explorador.correr = false


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _equipar(id: StringName) -> void:
	if not Jogo.estado.colecao.poderes_registrados.has(id):
		Jogo.estado.colecao.poderes_registrados.append(id)
	Jogo.definir_ecos([id] as Array[StringName])
	_mundo.ecos.ativo = 0
	_mundo.ecos.recarga = 0.0


func _no_chao(p: Vector2) -> Vector3:
	return Vector3(p.x, _mundo.altura_chao(p.x, p.y) + 0.05, p.y)


## Põe o explorador em `de` (posição 3D) olhando para `para` (x, z), com a câmera atrás dele.
func _posicionar(de: Vector3, para: Vector2) -> void:
	var d := (para - Vector2(de.x, de.z)).normalized()
	var yaw := atan2(-d.x, -d.y)
	_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), de))
	_mundo.camera.iniciar_exploracao(_mundo.explorador, yaw)
	_mundo.explorador.yaw_camera = yaw


## Usa o salto alto de fora do bloqueio, colado na face dele, mirando bem além (no lado de dentro), e devolve onde o
## explorador parou (2,5 s depois).
func _saltar_contra(b: Bloqueio, fora: Vector2, dentro: Vector2) -> Vector3:
	_equipar(ECO_SALTO)
	var c := Vector2(b.global_position.x, b.global_position.z)
	var rumo := (dentro - fora).normalized()
	# Centro do explorador a 0,6 m da face de fora (a caixa tem tamanho.z de fundo, no rumo da passagem).
	var de2 := c - rumo * (b.tamanho.z * 0.5 + 0.6)
	_posicionar(_no_chao(de2), dentro)
	await _quadros(6)
	var alvo := Vector3(dentro.x, _mundo.altura_chao(dentro.x, dentro.y), dentro.y)
	_mundo.ecos.usar_no_ponto(alvo, null)
	await _quadros(150)
	return _mundo.explorador.global_position


## true se `p` ficou do lado de fora do bloqueio (o lado de `fora`).
func _ficou_fora(b: Bloqueio, p: Vector3, fora: Vector2, dentro: Vector2) -> bool:
	var rumo := (dentro - fora).normalized()
	var c := Vector2(b.global_position.x, b.global_position.z)
	return (Vector2(p.x, p.z) - c).dot(rumo) < 0.0


func _em_cima_da_ilhota(p: Vector3, ilhota: Vector3) -> bool:
	return p.y > ilhota.y - 0.5 and Vector2(p.x, p.z).distance_to(Vector2(ilhota.x, ilhota.z)) < SegredosTeralume.ILHOTA_RAIO + 0.3


func test_avanco_do_pier_nao_alcanca_a_ilhota() -> void:
	# Arrange: na beira do píer, olhando para a ilhota.
	_equipar(ECO_AVANCO)
	var pier: Vector3 = _t.pontos_segredos["pier"]
	var ilhota: Vector3 = _t.pontos_segredos["ilhota"]
	var beira := Vector3(pier.x, pier.y + 0.05, pier.z - SegredosTeralume.PIER_RAIO + 0.4)
	_posicionar(beira, Vector2(ilhota.x, ilhota.z))
	await _quadros(6)
	# Act: avanço reto para o centro da ilhota.
	_mundo.ecos.usar_no_ponto(ilhota, null)
	await _quadros(120)
	# Assert: não está em cima da ilhota (caiu na lagoa ou ficou no píer).
	var p := _mundo.explorador.global_position
	assert_bool(_em_cima_da_ilhota(p, ilhota)).override_failure_message("chegou na ilhota: %s" % p).is_false()


func test_pular_e_avancar_no_ar_nao_alcanca_a_ilhota() -> void:
	_equipar(ECO_AVANCO)
	var pier: Vector3 = _t.pontos_segredos["pier"]
	var ilhota: Vector3 = _t.pontos_segredos["ilhota"]
	var beira := Vector3(pier.x, pier.y + 0.05, pier.z - SegredosTeralume.PIER_RAIO + 0.4)
	_posicionar(beira, Vector2(ilhota.x, ilhota.z))
	await _quadros(6)
	_mundo.explorador.pulo_pedido = true
	await _quadros(18)
	var r := _mundo.ecos.usar_no_ponto(ilhota, null)
	await _quadros(120)
	var p := _mundo.explorador.global_position
	assert_str(String(r)).is_equal(String(Ecos.PRECISA_CHAO))
	assert_bool(_em_cima_da_ilhota(p, ilhota)).override_failure_message("chegou na ilhota: %s" % p).is_false()


func test_a_ponte_leva_do_pier_a_ilhota_com_um_pulo_no_fim() -> void:
	# Arrange
	_equipar(ECO_PONTE)
	var pier: Vector3 = _t.pontos_segredos["pier"]
	var ilhota: Vector3 = _t.pontos_segredos["ilhota"]
	var beira := Vector3(pier.x, pier.y + 0.05, pier.z - SegredosTeralume.PIER_RAIO + 0.4)
	_posicionar(beira, Vector2(ilhota.x, ilhota.z))
	await _quadros(6)
	# Act: a ponte até a ilhota; anda pela ponte e, quando o degrau da ilhota para o explorador, pula.
	var r := _mundo.ecos.usar_no_ponto(ilhota, null)
	await _quadros(3)
	_mundo.explorador.direcao = Vector2(0, -1)
	var antes := _mundo.explorador.global_position
	for i in 300:
		await get_tree().physics_frame
		var agora := _mundo.explorador.global_position
		if i > 20 and _mundo.explorador.is_on_floor() and Vector2(agora.x - antes.x, agora.z - antes.z).length() < 0.01:
			_mundo.explorador.pulo_pedido = true
		antes = agora
	_mundo.explorador.direcao = Vector2.ZERO
	await _quadros(30)
	# Assert: a ponte saiu e o explorador está em cima da ilhota.
	assert_str(String(r)).is_equal(String(Ecos.USADO))
	var p := _mundo.explorador.global_position
	assert_float(p.y).override_failure_message("não subiu: %s" % p).is_greater(ilhota.y - 0.3)
	assert_float(Vector2(p.x, p.z).distance_to(Vector2(ilhota.x, ilhota.z))).is_less(SegredosTeralume.ILHOTA_RAIO)


func test_ancia_nao_se_marca_do_pier_e_se_marca_de_perto() -> void:
	# Arrange: a Abissarca anciã parada na ilhota; o explorador na beira do píer, olhando para ela.
	var c := _mundo.get_node(^"Criaturas/Mares_Abissarca_Ancia") as Criatura
	var scan := _mundo.scan
	scan.usar_entrada = false
	var pier: Vector3 = _t.pontos_segredos["pier"]
	var beira := Vector3(pier.x, pier.y + 0.05, pier.z - SegredosTeralume.PIER_RAIO + 0.4)
	_posicionar(beira, Vector2(c.global_position.x, c.global_position.z))
	await _quadros(6)
	# Act: mira e segura Escanear por 2 s.
	for i in 120:
		scan.passo(PASSO, true, true)
		await get_tree().physics_frame
	# Assert: não marcou, e o visor pede para chegar mais perto.
	assert_object(scan.marcada).is_null()
	assert_object(scan.ancia_longe).is_same(c)
	# De perto (em cima da ilhota, a 3 m), marca.
	var perto := Vector2(c.global_position.x, c.global_position.z) + Vector2(0.0, 3.0)
	_posicionar(Vector3(perto.x, c.global_position.y + 0.1, perto.y), Vector2(c.global_position.x, c.global_position.z))
	await _quadros(6)
	for i in 120:
		scan.passo(PASSO, true, true)
		await get_tree().physics_frame
	assert_object(scan.marcada).is_same(c)
	scan.zerar()
	scan.usar_entrada = true


func _achar(prefixo: StringName) -> Array[Node]:
	var r: Array[Node] = []
	for n: Node in _mundo.find_children("*", "Node3D", true, false):
		if String(n.name).begins_with(String(prefixo)) or String(n.name).contains("@" + String(prefixo)):
			r.append(n)
	return r


func _contar(prefixo: StringName) -> int:
	return _achar(prefixo).size()
