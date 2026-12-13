extends GdUnitTestSuite
## Luz do scanner no mundo (playtest de 2026-12-13: "quando você vai pegar um scan, não tem um efeito de uma luz
## saindo do aparelho"). Direção escolhida "2 + 4": feixe + anel que sobe; partículas ao registrar. O disparo do eco
## está em tests/integration/travessia/atalhos_teralume_test.gd (a Região cinza não tem ecos).

const CENA := "res://cenas/regiao_cinza.tscn"
const PASSO := 1.0 / 60.0

var _regiao: Regiao
var _c: Criatura
var _contexto_antes: Entrada.Contexto


func before_test() -> void:
	_contexto_antes = Entrada.contexto
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Jogo.novo_jogo(42)
	_regiao = (load(CENA) as PackedScene).instantiate() as Regiao
	add_child(_regiao)
	_regiao.agendador.set_process(false)
	_regiao.scan.usar_entrada = false
	_c = _regiao.get_node(^"Criaturas/Craguil") as Criatura
	_c.parar()
	_c.set_physics_process(false)
	_regiao.camera.pitch = -0.08
	_regiao.camera.rotation = Vector3(_regiao.camera.pitch, _regiao.camera.yaw, 0.0)
	await get_tree().process_frame
	var r := _regiao.camera.raio_visor()
	var p: Vector3 = (r["origem"] as Vector3) + (r["direcao"] as Vector3) * 12.0
	_c.global_position = p - Vector3.UP * (Dados.ajustes(&"scan") as AjustesScan).altura_mira


func after_test() -> void:
	_regiao.free()
	Entrada.definir_contexto(_contexto_antes)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func test_feixe_aparece_enquanto_marca_o_anel_sobe_e_apaga_ao_zerar() -> void:
	# Arrange
	var efeito := _regiao.efeito_scanner
	assert_object(efeito).is_not_null()
	# Act: meio segundo mirando e segurando Escanear.
	for i in 30:
		_regiao.scan.passo(PASSO, true, true)
		await get_tree().process_frame
	# Assert: o feixe sai do aparelho e o anel já subiu um pouco.
	assert_bool(efeito.feixe_visivel()).is_true()
	assert_float(efeito.altura_anel()).is_greater(0.2)
	# Zerar: apaga.
	_regiao.scan.zerar()
	for i in 20:
		await get_tree().process_frame
	assert_bool(efeito.feixe_visivel()).is_false()


func test_registrar_uma_habilidade_manda_particulas_para_o_aparelho() -> void:
	for i in 90:
		_regiao.scan.passo(PASSO, true, true)
	assert_object(_regiao.scan.marcada).is_same(_c)
	var antes := _regiao.efeito_scanner.get_child_count()
	_c.poder_anunciado.emit(_c.especie.poderes_assinatura[0], _c)
	assert_int(_regiao.efeito_scanner.get_child_count()).is_greater(antes)
