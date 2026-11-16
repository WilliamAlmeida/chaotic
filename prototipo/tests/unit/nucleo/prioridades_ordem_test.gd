extends GdUnitTestSuite
## Ordem do _process por process_priority entre ramos diferentes da arvore (ADR-0005, R11).


class Registrador extends Node:
	var nome: String = ""
	var registro: Array[String] = []

	func _process(_delta: float) -> void:
		if registro.size() < 3:
			registro.append(nome)


func test_valores_das_constantes() -> void:
	assert_int(Prioridades.RELOGIO).is_equal(-100)
	assert_int(Prioridades.IA).is_equal(0)
	assert_int(Prioridades.SCAN).is_equal(100)


func _novo(nome: String, prioridade: int, registro: Array[String]) -> Registrador:
	var n: Registrador = Registrador.new()
	n.nome = nome
	n.process_priority = prioridade
	n.registro = registro
	return n


func test_process_roda_na_ordem_relogio_ia_scan_entre_ramos() -> void:
	var registro: Array[String] = []
	var raiz: Node = get_tree().root
	# Ramo 1: filho de um no no topo (como um autoload).
	var topo: Node = auto_free(Node.new())
	raiz.add_child(topo)
	# Ramos 2 e 3: dentro de uma "cena" separada, em profundidades diferentes.
	var cena: Node = auto_free(Node.new())
	var sub: Node = Node.new()
	cena.add_child(sub)
	raiz.add_child(cena)
	# Adicionados em ordem adversa (SCAN antes de RELOGIO na arvore).
	var scan: Registrador = _novo("scan", Prioridades.SCAN, registro)
	var ia: Registrador = _novo("ia", Prioridades.IA, registro)
	var relogio: Registrador = _novo("relogio", Prioridades.RELOGIO, registro)
	sub.add_child(scan)
	cena.add_child(ia)
	topo.add_child(relogio)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_array(registro.slice(0, 3)).is_equal(["relogio", "ia", "scan"])
