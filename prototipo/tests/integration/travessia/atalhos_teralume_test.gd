extends GdUnitTestSuite
## Atalhos em Teralume (design/gdd/travessia-e-bloqueios.md, regras 9 e 16; revisão de 2026-12-20, sem efeitos de
## movimento): o vão do andaime não se cruza com um pulo correndo; Quebrar a pilastra da beira a derruba sobre o vão e
## o explorador cruza andando; a chave sai do aparelho como um projétil e acende o selo no ponto. A ilhota e a ruína
## foram com as Marés e as Dunas para as cenas próprias delas (atalhos_mares_test, dunas_cena_test).

const CENA := "res://cenas/mundo/teralume.tscn"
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


func test_pulo_correndo_nao_cruza_o_vao_do_andaime() -> void:
	# Arrange: no patamar, ao lado da pilastra em pé (ela fica no meio da beira), olhando para a plataforma.
	var patamar: Vector3 = _t.pontos_segredos["patamar"]
	var plataforma: Vector3 = _t.pontos_segredos["plataforma"]
	_posicionar(Vector3(patamar.x + 1.7, patamar.y + 0.05, patamar.z), Vector2(plataforma.x + 1.7, plataforma.z))
	await _quadros(6)
	# Act: corre e pula na beira.
	var beira_z := patamar.z - 2.5
	_mundo.explorador.correr = true
	_mundo.explorador.direcao = Vector2(0, -1)
	for i in 120:
		if _mundo.explorador.global_position.z <= beira_z + 0.35 and _mundo.explorador.is_on_floor():
			_mundo.explorador.pulo_pedido = true
		await get_tree().physics_frame
	_mundo.explorador.direcao = Vector2.ZERO
	_mundo.explorador.correr = false
	await _quadros(60)
	# Assert: caiu no vão.
	var p := _mundo.explorador.global_position
	assert_float(p.y).override_failure_message("cruzou: %s" % p).is_less(plataforma.y - 1.0)


func test_pilastra_quebrada_vira_ponte_e_o_explorador_cruza_o_vao_andando() -> void:
	# Arrange: na beira do patamar, com Quebrar.
	_equipar(&"pedra")
	var b := _t.bloqueio(SegredosTeralume.ID_VAO)
	var patamar: Vector3 = _t.pontos_segredos["patamar"]
	var plataforma: Vector3 = _t.pontos_segredos["plataforma"]
	_posicionar(Vector3(patamar.x, patamar.y + 0.05, patamar.z + 1.0), Vector2(plataforma.x, plataforma.z))
	await _quadros(6)
	# Act: quebra a pilastra e anda reto para a plataforma.
	var r := _mundo.ecos.usar_no_ponto(b.centro(), b)
	await get_tree().create_timer(1.6).timeout
	_mundo.explorador.direcao = Vector2(0, -1)
	await _quadros(220)
	_mundo.explorador.direcao = Vector2.ZERO
	await _quadros(20)
	# Assert: abriu e o explorador está em cima da plataforma.
	var p := _mundo.explorador.global_position
	assert_str(String(r)).is_equal(String(RegrasTravessia.ABRIU))
	assert_float(p.y).override_failure_message("não cruzou: %s" % p).is_greater(plataforma.y - 0.3)
	assert_float(p.z).override_failure_message("não cruzou: %s" % p).is_less(patamar.z - 2.5 - SegredosTeralume.VAO_LARGURA)


func test_eco_dispara_projetil_do_aparelho_e_acende_o_selo_no_ponto() -> void:
	# Arrange: Molhar pronto, em chão plano (playtest de 2026-12-13: direção "1 + 3", projétil fantasma + selo de
	# runas no chão).
	_equipar(&"mare")
	var de := _no_chao(Vector2(6.0, -6.0))
	_posicionar(de, Vector2(6.0, -16.0))
	await _quadros(6)
	var orbes := _contar(&"OrbeEco")
	var ponto := Vector3(6.0, _mundo.altura_chao(6.0, -14.0), -14.0)
	# Act
	_mundo.ecos.usar_no_ponto(ponto, null)
	await _quadros(2)
	# Assert: o projétil saiu do aparelho; depois do voo, o selo está no chão do ponto.
	assert_int(_contar(&"OrbeEco")).is_greater(orbes)
	await get_tree().create_timer(0.6).timeout
	var selos := _achar(&"SeloEco")
	assert_bool(selos.is_empty()).is_false()
	assert_float((selos[0] as Node3D).global_position.y).is_equal_approx(ponto.y + 0.08, 0.2)


func _achar(prefixo: StringName) -> Array[Node]:
	var r: Array[Node] = []
	for n: Node in _mundo.find_children("*", "Node3D", true, false):
		if String(n.name).begins_with(String(prefixo)) or String(n.name).contains("@" + String(prefixo)):
			r.append(n)
	return r


func _contar(prefixo: StringName) -> int:
	return _achar(prefixo).size()
