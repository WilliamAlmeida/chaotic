extends GdUnitTestSuite
## EstadoJogo só guarda dados: nenhuma propriedade Node, Callable, Signal ou PackedScene (ADR-0002).

const PROIBIDOS: Array[int] = [TYPE_CALLABLE, TYPE_SIGNAL]


func _varrer(r: Resource, visitados: Array, caminho: String) -> Array[String]:
	var erros: Array[String] = []
	if r == null or visitados.has(r):
		return erros
	visitados.append(r)
	for p in r.get_property_list():
		if not (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		erros.append_array(_checar(r.get(p["name"]), visitados, "%s.%s" % [caminho, p["name"]]))
	return erros


func _checar(v: Variant, visitados: Array, caminho: String) -> Array[String]:
	var erros: Array[String] = []
	if typeof(v) in PROIBIDOS or v is Node or v is PackedScene:
		erros.append(caminho)
	elif v is Resource:
		erros.append_array(_varrer(v, visitados, caminho))
	elif v is Array:
		for i in (v as Array).size():
			erros.append_array(_checar(v[i], visitados, "%s[%d]" % [caminho, i]))
	elif v is Dictionary:
		for k in (v as Dictionary):
			erros.append_array(_checar(v[k], visitados, "%s[%s]" % [caminho, k]))
	return erros


func test_estado_jogo_nao_tem_node_callable_signal_nem_packedscene() -> void:
	var jogo: Node = auto_free(preload("res://scripts/jogo.gd").new())
	jogo.novo_jogo(1)
	var s := ScanDados.new()
	jogo.registrar_scan(s)
	jogo.estado_regiao(&"r1")
	var m := Montagem.new()
	m.scan = s.duplicate_deep()
	jogo.estado.montagens.append(m)
	assert_array(_varrer(jogo.estado, [], "estado")).is_empty()


func test_varredura_detecta_propriedade_proibida() -> void:
	assert_array(_checar(Callable(), [], "x")).is_not_empty()
	var n: Node = auto_free(Node.new())
	assert_array(_checar(n, [], "x")).is_not_empty()
