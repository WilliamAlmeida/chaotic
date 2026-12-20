extends GdUnitTestSuite
## A ilhota da Costa das Marés (cena própria desde o plano de regiões, E4; travessia-e-bloqueios.md, regra 9; revisão
## de 2026-12-20): Queimar a corda do tronco na beira do píer o derruba sobre a água e o explorador anda até a ilhota;
## a anciã só se deixa marcar de perto (a Abissarca não se marca do píer).

const CENA := "res://cenas/mundo/mares.tscn"
const PASSO := 1.0 / 60.0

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


func _equipar(elemento: StringName) -> void:
	Jogo.definir_chaves([elemento] as Array[StringName])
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


func _em_cima_da_ilhota(p: Vector3, ilhota: Vector3) -> bool:
	return p.y > ilhota.y - 0.5 and Vector2(p.x, p.z).distance_to(Vector2(ilhota.x, ilhota.z)) < SegredosTeralume.ILHOTA_RAIO + 0.3


func test_sem_queimar_o_tronco_nao_ha_caminho_ate_a_ilhota() -> void:
	# Arrange: na beira do píer, olhando para a ilhota, sem chave nenhuma.
	var vazio: Array[StringName] = []
	Jogo.definir_chaves(vazio)
	var pier: Vector3 = _t.pontos_segredos["pier"]
	var ilhota: Vector3 = _t.pontos_segredos["ilhota"]
	_posicionar(Vector3(pier.x, pier.y + 0.05, pier.z), Vector2(ilhota.x, ilhota.z))
	await _quadros(6)
	# Act: corre e pula na beira do píer.
	_mundo.explorador.correr = true
	_mundo.explorador.direcao = Vector2(0, -1)
	for i in 160:
		var z := _mundo.explorador.global_position.z
		if z <= pier.z - SegredosTeralume.PIER_RAIO + 0.4 and _mundo.explorador.is_on_floor():
			_mundo.explorador.pulo_pedido = true
		await get_tree().physics_frame
	_mundo.explorador.direcao = Vector2.ZERO
	_mundo.explorador.correr = false
	await _quadros(40)
	# Assert: não chegou na ilhota.
	var p := _mundo.explorador.global_position
	assert_bool(_em_cima_da_ilhota(p, ilhota)).override_failure_message("chegou na ilhota: %s" % p).is_false()


func test_queimar_o_tronco_vira_ponte_e_o_explorador_anda_ate_a_ilhota() -> void:
	# Arrange
	_equipar(&"brasa")
	var b := _t.bloqueio(SegredosTeralume.ID_ILHOTA)
	var pier: Vector3 = _t.pontos_segredos["pier"]
	var ilhota: Vector3 = _t.pontos_segredos["ilhota"]
	_posicionar(Vector3(pier.x, pier.y + 0.05, pier.z + 0.6), Vector2(ilhota.x, ilhota.z))
	await _quadros(6)
	# Act: queima a corda, espera o tronco cair e anda reto para a ilhota.
	var r := _mundo.ecos.usar_no_ponto(b.centro(), b)
	await get_tree().create_timer(1.6).timeout
	_mundo.explorador.direcao = Vector2(0, -1)
	await _quadros(260)
	_mundo.explorador.direcao = Vector2.ZERO
	await _quadros(30)
	# Assert: abriu e o explorador está em cima da ilhota.
	assert_str(String(r)).is_equal(String(RegrasTravessia.ABRIU))
	var p := _mundo.explorador.global_position
	assert_bool(_em_cima_da_ilhota(p, ilhota)).override_failure_message("não chegou: %s" % p).is_true()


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
