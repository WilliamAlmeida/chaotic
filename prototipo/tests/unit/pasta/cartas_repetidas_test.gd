extends GdUnitTestSuite
## Cartas repetidas (pasta.md; playtest 2026-12-13): os atributos saem só de espécie e estado, então um scan igual a
## uma carta da coleção não entra, e um save antigo perde as cópias ao ser carregado.

const JOGO: GDScript = preload("res://scripts/jogo.gd")

var _jogo: Node


func before_test() -> void:
	_jogo = auto_free(JOGO.new())
	_jogo.novo_jogo(42)


func _carta(especie: StringName, estado: StringName, valor: int, tracos: Array[StringName] = []) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = especie
	s.estado = estado
	s.agilidade = valor
	s.forca = valor
	s.mente = valor
	s.animo = valor
	s.energia = valor * 4
	s.tracos = tracos
	return s


func test_carta_igual_ignora_momento_e_tracos() -> void:
	var a := _carta(&"fumarel", &"auge", 80, [&"noite"] as Array[StringName])
	var b := _carta(&"fumarel", &"auge", 80, [&"dia"] as Array[StringName])
	b.data_scan = 99
	assert_bool(Pasta.carta_igual(a, b)).is_true()
	assert_bool(Pasta.carta_igual(a, _carta(&"fumarel", &"normal", 80))).is_false()
	assert_bool(Pasta.carta_igual(a, _carta(&"craguil", &"auge", 80))).is_false()


func test_scan_repetido_nao_entra_e_avisa() -> void:
	var avisos: Array[ScanDados] = []
	_jogo.scan_repetido.connect(func(s: ScanDados) -> void: avisos.append(s))
	var antes: int = _jogo.estado.colecao.scans.size()
	assert_bool(_jogo.registrar_scan(_carta(&"fumarel", &"auge", 80))).is_true()
	var repetida := _carta(&"fumarel", &"auge", 80)
	assert_bool(_jogo.registrar_scan(repetida)).is_false()
	assert_int(_jogo.estado.colecao.scans.size()).is_equal(antes + 1)
	assert_array(avisos).has_size(1)
	assert_object(_jogo.ultimo_repetido).is_same(repetida)
	# Outro estado da mesma espécie é uma carta diferente.
	assert_bool(_jogo.registrar_scan(_carta(&"fumarel", &"normal", 70))).is_true()


func test_remover_repetidas_deixa_a_primeira() -> void:
	var col := Colecao.new()
	var primeira := _carta(&"fumarel", &"auge", 80)
	col.scans = [primeira, _carta(&"craguil", &"normal", 60), _carta(&"fumarel", &"auge", 80),
		_carta(&"craguil", &"normal", 60)] as Array[ScanDados]
	assert_int(Pasta.remover_repetidas(col)).is_equal(2)
	assert_int(col.scans.size()).is_equal(2)
	assert_object(col.scans[0]).is_same(primeira)
