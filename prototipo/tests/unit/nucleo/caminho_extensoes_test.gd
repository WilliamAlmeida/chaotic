extends GdUnitTestSuite
## Caminho a pé no Salão expandido (CaminhoExtensoes): entre o átrio e as extensões passa-se pelo portão e pela ponte.

const NORTE := [Vector3(0, 0, -10), Vector3(0, 0, -25)]
const LESTE := [Vector3(10, 0, 0), Vector3(25, 0, 0)]


func _extensoes() -> Array[PackedVector3Array]:
	return [PackedVector3Array(NORTE), PackedVector3Array(LESTE)]


func test_do_atrio_a_extensao_passa_pelos_pontos_dela() -> void:
	var r := CaminhoExtensoes.montar(Vector3(0, 0, 8), Vector3(33, 0, 1), _extensoes())
	assert_array(r).is_equal(PackedVector3Array([Vector3(0, 0, 8), LESTE[0], LESTE[1], Vector3(33, 0, 1)]))


func test_de_uma_extensao_a_outra_volta_pelo_atrio() -> void:
	var r := CaminhoExtensoes.montar(Vector3(0, 0, -33), Vector3(33, 0, 0), _extensoes())
	assert_array(r).is_equal(PackedVector3Array([Vector3(0, 0, -33), NORTE[1], NORTE[0], LESTE[0], LESTE[1],
		Vector3(33, 0, 0)]))


func test_no_meio_da_ponte_nao_volta_ao_portao() -> void:
	var r := CaminhoExtensoes.montar(Vector3(18, 0, 0), Vector3(33, 0, 0), _extensoes())
	assert_array(r).is_equal(PackedVector3Array([Vector3(18, 0, 0), LESTE[1], Vector3(33, 0, 0)]))


func test_dentro_do_atrio_e_reto() -> void:
	var r := CaminhoExtensoes.montar(Vector3(0, 0, 8), Vector3(5, 0, -5), _extensoes())
	assert_int(r.size()).is_equal(2)
