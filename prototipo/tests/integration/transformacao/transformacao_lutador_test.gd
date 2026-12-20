extends GdUnitTestSuite
## Um lado da transformação (H6) com um modelo qualquer (malha com material próprio, sem nome especial): a criatura
## fica escondida até o clarão, passa por grade trocada e grade por cima, e no fim volta com os mesmos materiais e
## visível; a pessoa some. Também: na luta headless a transformação não é criada (testes de luta não mudam).

const M := RegrasTransformacao.Modo

var _raiz: Node3D
var _ancora: Node3D
var _modelo: Node3D
var _malha: MeshInstance3D
var _material: StandardMaterial3D


func before_test() -> void:
	_raiz = Node3D.new()
	add_child(_raiz)
	_ancora = Node3D.new()
	_raiz.add_child(_ancora)
	_ancora.position = Vector3(1, 0.2, -3)
	_modelo = Node3D.new()
	_modelo.name = "Modelo"
	_ancora.add_child(_modelo)
	_malha = MeshInstance3D.new()
	_malha.mesh = BoxMesh.new()
	_malha.position.y = 0.5
	_material = StandardMaterial3D.new()
	_malha.material_override = _material
	_modelo.add_child(_malha)


func after_test() -> void:
	_raiz.free()


func _lado(pessoa: Node3D = null) -> TransformacaoLutador:
	var t := TransformacaoLutador.criar(_ancora, _modelo, pessoa, Color(0.3, 0.9, 1.0), AjustesTransformacao.new())
	_raiz.add_child(t)
	return t


func _estado(u: float) -> Dictionary:
	return RegrasTransformacao.estado(u, M.COMPLETA, AjustesTransformacao.new())


func test_criatura_escondida_ate_o_clarao() -> void:
	var t := _lado()
	t.aplicar(_estado(0.3))
	assert_bool(_modelo.visible).is_false()
	assert_int(t.estado_criatura()).is_equal(TransformacaoLutador.Corpo.OCULTO)


func test_montagem_troca_material_e_revelacao_sobrepoe() -> void:
	var t := _lado()
	var aj := AjustesTransformacao.new()
	t.aplicar(_estado((aj.pico_clarao + aj.fim_montagem) * 0.5))
	assert_bool(_modelo.visible).is_true()
	assert_object(_malha.material_override).is_not_same(_material)
	assert_object((_malha.material_override as ShaderMaterial).shader).is_same(TransformacaoLutador.SHADER_CORPO)
	t.aplicar(_estado((aj.fim_montagem + aj.fim_revelacao) * 0.5))
	assert_object(_malha.material_override).is_same(_material)
	assert_object(_malha.material_overlay).is_not_null()


func test_fim_devolve_material_e_visibilidade() -> void:
	var t := _lado()
	for u: float in [0.1, 0.65, 0.8, 0.3, 0.75]:
		t.aplicar(_estado(u))
	t.finalizar()
	assert_bool(_modelo.visible).is_true()
	assert_object(_malha.material_override).is_same(_material)
	assert_object(_malha.material_overlay).is_null()
	assert_bool(t.visible).is_false()


func test_sair_da_arvore_no_meio_devolve_o_material() -> void:
	var t := _lado()
	t.aplicar(_estado(0.66))
	_raiz.remove_child(t)
	assert_object(_malha.material_override).is_same(_material)
	assert_bool(_modelo.visible).is_true()
	t.free()


func test_pessoa_vira_grade_e_some_no_fim() -> void:
	var pessoa := Node3D.new()
	var corpo := MeshInstance3D.new()
	corpo.mesh = BoxMesh.new()
	pessoa.add_child(corpo)
	var t := _lado(pessoa)
	var aj := AjustesTransformacao.new()
	t.aplicar(_estado(0.0))
	assert_int(t.estado_pessoa()).is_equal(TransformacaoLutador.Corpo.ORIGINAL)
	t.aplicar(_estado((aj.fim_pose + aj.fim_varredura_pessoa) * 0.5))
	assert_int(t.estado_pessoa()).is_equal(TransformacaoLutador.Corpo.SOBREPOSTO)
	assert_object(corpo.material_overlay).is_not_null()
	t.aplicar(_estado((aj.fim_varredura_pessoa + aj.fim_pixels_pessoa) * 0.5))
	assert_int(t.estado_pessoa()).is_equal(TransformacaoLutador.Corpo.TROCADO)
	t.finalizar()
	await get_tree().process_frame
	assert_bool(is_instance_valid(pessoa)).is_false()


func test_luta_headless_nao_cria_transformacao() -> void:
	var cfg := ConfigPartida.new()
	cfg.simulacao = false
	var b := Batalha.new()
	b.config = cfg
	b.ajustes = AjustesCombate.new()
	assert_object(TransformacaoEntrada.criar(b)).is_null()
	b.free()
