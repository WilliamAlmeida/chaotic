extends GdUnitTestSuite
## Scan da segunda criatura (Craguil) na Região cinza: concluir o scan registra a carta E os poderes-assinatura em
## Jogo.estado.colecao.poderes_registrados, a Pasta os sugere para o Fumarel, e o feedback aparece no mundo
## (scan-por-observacao.md regra 10; playtest do Marco A, 2026-11-21).

const CENA := "res://cenas/regiao_cinza.tscn"
const PASSO := 1.0 / 60.0
const PODERES: Array[StringName] = [&"lasca_veloz", &"abalo_de_placas"]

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
	_no_visor(12.0)


func after_test() -> void:
	_regiao.free()
	Entrada.definir_contexto(_contexto_antes)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


## Põe o ponto mirado da criatura no raio do visor, a `dist` m da câmera.
func _no_visor(dist: float) -> void:
	var r := _regiao.camera.raio_visor()
	var p: Vector3 = (r["origem"] as Vector3) + (r["direcao"] as Vector3) * dist
	_c.global_position = p - Vector3.UP * (Dados.ajustes(&"scan") as AjustesScan).altura_mira


func _marcar() -> void:
	for i in 90:
		_regiao.scan.passo(PASSO, true, true)
	assert_object(_regiao.scan.marcada).is_same(_c)


func test_concluir_o_scan_registra_os_poderes_e_a_pasta_os_sugere_para_o_fumarel() -> void:
	for id in PODERES:
		assert_bool(Jogo.estado.colecao.poderes_registrados.has(id)).is_false()
	_marcar()
	for p in _c.especie.poderes_assinatura:
		_c.poder_anunciado.emit(p, _c)
	_regiao.scan.concluir_pendente()
	assert_int(Jogo.estado.colecao.scans.size()).is_equal(1)
	assert_str(String(Jogo.estado.colecao.scans[0].especie_id)).is_equal("craguil")
	assert_array(Jogo.estado.colecao.poderes_registrados).contains(PODERES)
	var ids: Array = []
	for p in Pasta.sugerir(Jogo.estado.colecao, &"fumarel", Dados.monstro(&"fumarel").elementos, Dados.para_pasta()):
		ids.append(StringName(p.id))
	assert_array(ids).contains(PODERES)
	# O aviso sai um quadro depois (espera o registro para saber se a carta era repetida).
	await get_tree().process_frame
	assert_array(_regiao.hud_exploracao.textos_visiveis()).contains(["CARTA NOVA: Craguil"])
	# O mesmo scan de novo dá uma carta igual: não entra e o aviso diz que já a tem.
	_marcar()
	for p in _c.especie.poderes_assinatura:
		_c.poder_anunciado.emit(p, _c)
	_regiao.scan.concluir_pendente()
	await get_tree().process_frame
	assert_int(Jogo.estado.colecao.scans.size()).is_equal(1)
	assert_array(_regiao.hud_exploracao.textos_visiveis()).contains(["VOCÊ JÁ TEM ESTA CARTA: Craguil"])


func test_visor_fica_verde_so_com_a_criatura_enquadrada() -> void:
	_regiao.scan.passo(PASSO, false, false)
	assert_object(_regiao.scan.enquadrada).is_same(_c)
	assert_bool(_regiao.reticulo.enquadrada()).is_true()
	_c.global_position += _regiao.camera.global_transform.basis.x * 12.0
	_regiao.scan.passo(PASSO, false, false)
	assert_object(_regiao.scan.enquadrada).is_null()
	assert_bool(_regiao.reticulo.enquadrada()).is_false()


func test_textos_flutuantes_de_marcada_registrado_e_fora_da_tela() -> void:
	var hud := _regiao.hud_exploracao
	_marcar()
	assert_array(hud.textos_visiveis()).contains(["MARCADA!"])
	assert_object(hud.criatura_marcada()).is_same(_c)
	# Atrás da câmera: o anúncio não conta e o jogo diz por quê.
	var na_frente := _c.global_position
	_c.global_position = _regiao.explorador.global_position + _regiao.camera.global_transform.basis.z * 18.0
	_c.poder_anunciado.emit(_c.especie.poderes_assinatura[0], _c)
	assert_int(_regiao.scan.n_registrados()).is_equal(0)
	assert_array(hud.textos_visiveis()).contains(["Lasca Veloz fora da tela: não contou"])
	# De volta à tela: conta.
	_c.global_position = na_frente
	_c.poder_anunciado.emit(_c.especie.poderes_assinatura[0], _c)
	assert_int(_regiao.scan.n_registrados()).is_equal(1)
	# O registro é fala do Lume (pedido de 2026-12-20): nada de texto flutuante "REGISTRADO".
	assert_array(hud.textos_visiveis()).not_contains(["REGISTRADO: Lasca Veloz"])
