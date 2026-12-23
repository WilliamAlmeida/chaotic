extends GdUnitTestSuite
## Exposição de armas do Anexo de Treino (ExposicaoEquipamentos): a arma cuja carta o jogador não tem é holograma; a
## que ele tem aparece com os materiais de verdade e a placa dourada.

const CENA := "res://cenas/salao/anexo_treino.tscn"

var _anexo: Node3D
var _exposicao: ExposicaoEquipamentos


func before_test() -> void:
	Jogo.novo_jogo(42)
	_abrir()


func after_test() -> void:
	_anexo.free()
	Jogo.novo_jogo(0)


func _abrir() -> void:
	_anexo = (load(CENA) as PackedScene).instantiate() as Node3D
	add_child(_anexo)
	_exposicao = _anexo.get_node(^"Exposicao") as ExposicaoEquipamentos


## Materiais das peças de uma arma, na ordem da cena.
func _materiais(raiz: Node) -> Array[Material]:
	var r: Array[Material] = []
	for no in raiz.find_children("*", "GeometryInstance3D", true, false):
		r.append((no as GeometryInstance3D).material_override)
	return r


func test_toda_arma_tem_modelo_e_placa_e_as_cartas_usam_o_nome_do_catalogo() -> void:
	var ids := _exposicao.ids()
	assert_int(ids.size()).is_equal(16)
	for id: StringName in ids:
		assert_bool(_materiais(_exposicao.get_node("Armas/" + String(id))).is_empty()).is_false()
	for e: EquipamentoDados in Dados.catalogo.equipamentos:
		assert_array(ids).contains([StringName(e.id)])
		assert_str(_exposicao.placa(StringName(e.id)).text).starts_with(e.nome + "\n")


func test_so_as_armas_do_jogador_saem_do_holograma() -> void:
	var tem := Jogo.estado.colecao.equipamentos
	assert_array(tem).is_not_empty()
	for id: StringName in _exposicao.ids():
		assert_bool(_exposicao.em_holograma(id)).is_equal(not tem.has(id))
		assert_bool(_exposicao.placa(id).modulate == ExposicaoEquipamentos.COR_DO_JOGADOR).is_equal(tem.has(id))


func test_ganhar_a_carta_devolve_os_materiais_do_modelo() -> void:
	# Arrange: uma arma que começa em holograma e a cena original dela.
	var id := &"lamina_fluxo"
	assert_bool(_exposicao.em_holograma(id)).is_true()
	var original := auto_free((load("res://cenas/equipamentos/%s.tscn" % id) as PackedScene).instantiate()) as Node
	# Act
	_exposicao.mostrar([id] as Array[StringName])
	# Assert
	assert_bool(_exposicao.em_holograma(id)).is_false()
	assert_array(_materiais(_exposicao.get_node("Armas/" + String(id)))).is_equal(_materiais(original))
	# E volta ao holograma quando deixa de estar na coleção (outro save).
	_exposicao.mostrar([] as Array[StringName])
	assert_bool(_exposicao.em_holograma(id)).is_true()


func test_carta_ganha_aparece_ao_entrar_de_novo_no_salao() -> void:
	Jogo.estado.colecao.equipamentos.append(&"lamina_fluxo")
	_anexo.free()
	_abrir()
	assert_bool(_exposicao.em_holograma(&"lamina_fluxo")).is_false()
