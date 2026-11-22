extends GdUnitTestSuite
## Jogo.registrar_poderes (scan-por-observacao.md, regra 10: os poderes registrados entram na coleção) e o aviso
## da Pasta para poderes escaneados fora do deck (playtest do Marco A: a recompensa do scan aparece na mão).

const JOGO: GDScript = preload("res://scripts/jogo.gd")
const PODERES_CRAGUIL: Array[StringName] = [&"lasca_veloz", &"abalo_de_placas"]

var _jogo: Node


func before_test() -> void:
	_jogo = auto_free(JOGO.new())
	_jogo.novo_jogo(42)


func _carta(especie: StringName) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = especie
	s.estado = &"normal"
	s.agilidade = 60
	s.forca = 60
	s.mente = 60
	s.animo = 60
	s.energia = 250
	s.data_scan = 1
	return s


func test_registrar_poderes_acrescenta_sem_repetir_e_devolve_os_novos() -> void:
	var antes: int = _jogo.estado.colecao.poderes_registrados.size()
	var novos: Array[StringName] = _jogo.registrar_poderes(PODERES_CRAGUIL)
	assert_array(novos).has_size(2)
	assert_int(_jogo.estado.colecao.poderes_registrados.size()).is_equal(antes + 2)
	var de_novo: Array[StringName] = _jogo.registrar_poderes(PODERES_CRAGUIL)
	assert_array(de_novo).is_empty()
	assert_int(_jogo.estado.colecao.poderes_registrados.size()).is_equal(antes + 2)


func test_poderes_do_craguil_existem_com_arquetipos_diferentes() -> void:
	var m := Dados.monstro(&"craguil")
	assert_int(m.poderes_assinatura.size()).is_equal(2)
	assert_str(m.poderes_assinatura[0].arquetipo).is_not_equal(m.poderes_assinatura[1].arquetipo)
	for p in m.poderes_assinatura:
		assert_str(String(p.origem)).is_equal("craguil")
		assert_object(Dados.poder(StringName(p.id))).is_same(p)


func test_pasta_sugere_os_poderes_do_craguil_para_o_fumarel_e_nao_para_o_craguil() -> void:
	_jogo.registrar_poderes(PODERES_CRAGUIL)
	var col: Colecao = _jogo.estado.colecao
	var cat := Dados.para_pasta()
	var ids_fumarel: Array = []
	for p in Pasta.sugerir(col, &"fumarel", Dados.monstro(&"fumarel").elementos, cat):
		ids_fumarel.append(StringName(p.id))
	assert_array(ids_fumarel).contains(PODERES_CRAGUIL)
	var ids_craguil: Array = []
	for p in Pasta.sugerir(col, &"craguil", Dados.monstro(&"craguil").elementos, cat):
		ids_craguil.append(StringName(p.id))
	assert_array(ids_craguil).not_contains(PODERES_CRAGUIL)


func test_tela_da_pasta_avisa_poder_escaneado_fora_do_deck_e_sugerir_resolve() -> void:
	var col: Colecao = _jogo.estado.colecao
	col.scans.append(_carta(&"fumarel"))
	var cat := Dados.para_pasta()
	var primeira := EstadoTelaPasta.new(col, cat)
	assert_array(primeira.poderes_fora_do_deck()).is_empty()
	assert_str(primeira.dica()).is_equal(EstadoTelaPasta.DICA_VALIDA)
	# O jogador salvou esse deck; depois escaneou o Craguil.
	_jogo.registrar_poderes(PODERES_CRAGUIL)
	var depois := EstadoTelaPasta.new(col, cat, primeira.montagem)
	assert_array(depois.poderes_fora_do_deck()).has_size(2)
	assert_str(depois.dica()).contains("Lasca Veloz")
	assert_str(depois.dica()).contains("Abalo de Placas")
	depois.sugerir()
	assert_array(depois.poderes_fora_do_deck()).is_empty()
	assert_array(depois.montagem.poderes).contains(PODERES_CRAGUIL)
	assert_bool(depois.validacao().ok()).is_true()
