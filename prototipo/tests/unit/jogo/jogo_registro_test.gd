extends GdUnitTestSuite
## Jogo: novo jogo, registro de scan e vitória, estado de região (story 001 do epic jogo-e-fluxo).

const JOGO: GDScript = preload("res://scripts/jogo.gd")
var _jogo: Node


func before_test() -> void:
	_jogo = auto_free(JOGO.new())
	_jogo.novo_jogo(42)


func _scan() -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = &"cindravil"
	s.tracos = [&"noite"] as Array[StringName]
	s.nova = false
	return s


func _npc(id: String, com_local: bool) -> NpcDados:
	var n := NpcDados.new()
	n.take_over_path("res://teste_tmp/%s.tres" % id)
	if com_local:
		var l := LocalDados.new()
		l.take_over_path("res://teste_tmp/arena_%s.tres" % id)
		n.local = l
	return n


func test_novo_jogo_registra_semente_e_no_inicial() -> void:
	assert_int(_jogo.estado.semente_mundo).is_equal(42)
	assert_str(String(_jogo.estado.ultimo_no)).is_equal(String(_jogo.NO_INICIAL))
	assert_int(_jogo.estado.colecao.scans.size()).is_equal(0)
	assert_int(_jogo.estado.cartas_novas_pendentes.size()).is_equal(0)


func test_registrar_scan_copia_marca_nova_e_emite() -> void:
	var recebidos: Array = []
	_jogo.scan_registrado.connect(func(s: ScanDados) -> void: recebidos.append(s))
	var original := _scan()
	_jogo.registrar_scan(original)
	original.forca = 99
	original.tracos.append(&"chuva")
	var copia: ScanDados = _jogo.estado.colecao.scans[0]
	assert_bool(copia == original).is_false()
	assert_bool(copia.nova).is_true()
	assert_int(copia.forca).is_equal(0)
	assert_int(copia.tracos.size()).is_equal(1)
	assert_bool(_jogo.estado.cartas_novas_pendentes.has(copia)).is_true()
	assert_int(recebidos.size()).is_equal(1)


func test_registrar_vitoria_primeira_e_segunda() -> void:
	var npc := _npc("npc_a", true)
	var avisos: Array = []
	_jogo.vitoria_registrada.connect(func(_n: NpcDados, p: bool) -> void: avisos.append(p))
	var base: int = _jogo.estado.colecao.locais.size()  # o kit inicial já traz a Central da Rede
	assert_bool(_jogo.registrar_vitoria(npc)).is_true()
	assert_array(_jogo.estado.colecao.locais).contains([&"arena_npc_a"])
	assert_bool(_jogo.registrar_vitoria(npc)).is_false()
	assert_int(_jogo.estado.colecao.locais.size()).is_equal(base + 1)
	assert_int(_jogo.estado.npcs_vencidos.size()).is_equal(1)
	assert_array(avisos).is_equal([true, false])


func test_vitoria_sobre_npc_sem_local_nao_mexe_na_colecao() -> void:
	var base: int = _jogo.estado.colecao.locais.size()  # o kit inicial já traz a Central da Rede
	assert_bool(_jogo.registrar_vitoria(_npc("npc_b", false))).is_true()
	assert_int(_jogo.estado.colecao.locais.size()).is_equal(base)


func test_estado_regiao_cria_vazio_e_salva() -> void:
	var e: EstadoRegiao = _jogo.estado_regiao(&"floresta")
	assert_object(e).is_not_null()
	assert_bool(_jogo.estado_regiao(&"floresta") == e).is_true()
	var novo := EstadoRegiao.new()
	novo.destruidos = [&"pedra_1"] as Array[StringName]
	_jogo.salvar_estado_regiao(&"floresta", novo)
	assert_bool(_jogo.estado_regiao(&"floresta") == novo).is_true()


func test_registrar_no_atualiza_ultimo_no() -> void:
	_jogo.registrar_no(&"no_norte")
	assert_str(String(_jogo.estado.ultimo_no)).is_equal("no_norte")
