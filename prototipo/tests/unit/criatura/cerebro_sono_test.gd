extends GdUnitTestSuite
## Sono das criaturas (ia-de-criatura.md, regra 4; AC 10 e 15): dorme no período oposto ao favorito estando
## tranquila, não usa habilidade dormindo, acorda com estímulo forte ou pedra e leva tempo_levantar para levantar.

const TICK := 0.1

var _aj: AjustesCriatura
var _ex: ExecutorPoder
var _cer: CerebroCriatura
var _anuncios: Array = []


func before_test() -> void:
	_anuncios = []
	_aj = AjustesCriatura.new()
	var p := PoderDados.new()
	p.recarga_base = 9.0
	_ex = auto_free(ExecutorPoder.new())
	_ex.perfil = ExecutorPoder.Perfil.CRIATURA
	_ex.configurar(null, AjustesPoderes.new(), Sorteio.gerador(1, &"teste_sono"), null, null)
	var lista: Array[PoderDados] = [p]
	_ex.definir_assinaturas(lista, 44.0)
	_ex.poder_anunciado.connect(func(pd: PoderDados, _a: Node3D) -> void: _anuncios.append(pd))
	_cer = auto_free(CerebroCriatura.new())
	_cer.configurar(null, _ex, _aj, Sorteio.gerador(2, &"teste_sono"), PackedVector3Array())


func _especie(favoritos: Array[StringName]) -> MonstroDados:
	var m := MonstroDados.new()
	m.periodos_favoritos = favoritos
	return m


func _ticks(n: int) -> void:
	for i in n:
		_cer.tick(TICK)
		_ex.avancar(TICK)


func test_periodo_de_sono_e_o_oposto_do_favorito_e_nunca_um_favorito() -> void:
	var noturna := _especie([&"noite"] as Array[StringName])
	assert_bool(RegrasCriatura.periodo_de_sono(noturna, &"dia")).is_true()
	assert_bool(RegrasCriatura.periodo_de_sono(noturna, &"noite")).is_false()
	assert_bool(RegrasCriatura.periodo_de_sono(noturna, &"amanhecer")).is_false()
	var aurora := _especie([&"amanhecer"] as Array[StringName])
	assert_bool(RegrasCriatura.periodo_de_sono(aurora, &"entardecer")).is_true()
	# Prismolito: amanhecer e entardecer são favoritos e opostos entre si; nunca dorme neles.
	var prisma := _especie([&"amanhecer", &"entardecer"] as Array[StringName])
	for per: StringName in [&"amanhecer", &"dia", &"entardecer", &"noite"]:
		assert_bool(RegrasCriatura.periodo_de_sono(prisma, per)).is_false()


func test_dorme_no_periodo_de_sono_e_nao_usa_habilidade() -> void:
	# Arrange
	_cer.periodo_de_sono = true
	# Act: tempo de sobra para o poder espontâneo, se estivesse acordada.
	_ticks(600)
	# Assert
	assert_str(String(_cer.comportamento_atual())).is_equal("dormindo")
	assert_array(_anuncios).is_empty()


func test_fora_do_periodo_de_sono_nao_dorme() -> void:
	_cer.periodo_de_sono = false
	_ticks(5)
	assert_str(String(_cer.comportamento_atual())).is_not_equal("dormindo")


func test_estimulo_fraco_nao_acorda_e_forte_acorda_e_levanta_em_2s() -> void:
	# Arrange
	_cer.periodo_de_sono = true
	_ticks(2)
	# Act + Assert: som fraco e longe não acorda.
	_cer.receber_estimulo(Estimulo.criar(Estimulo.SOM, Vector3(9, 0, 0), 0.3, 10.0))
	_ticks(1)
	assert_bool(_cer.dormindo()).is_true()
	# A pedra que acerta acorda e não dispara habilidade na hora.
	var faixa := _cer.receber_estimulo(Estimulo.criar(Estimulo.IMPACTO_DIRETO, Vector3.ZERO, 1.0, 0.0, true,
			Vector3(0, 0, 8)))
	assert_str(String(faixa)).is_equal(String(RegrasProvocacao.NOTAR))
	assert_bool(_cer.dormindo()).is_false()
	assert_float(_cer.levantando).is_equal_approx(_aj.tempo_levantar, 0.01)
	_ticks(19)
	assert_float(_cer.levantando).is_greater(0.0)
	_ticks(2)
	assert_float(_cer.levantando).is_equal(0.0)
	assert_array(_anuncios).is_empty()


func test_depois_de_acordar_fica_acordada_e_volta_a_dormir_no_periodo() -> void:
	_cer.periodo_de_sono = true
	_ticks(2)
	_cer.acordar(Vector3.ZERO)
	_ticks(int(_aj.vigilia_apos_acordar / TICK) - 5)
	assert_bool(_cer.dormindo()).is_false()
	_ticks(20)
	assert_bool(_cer.dormindo()).is_true()


func test_periodo_vira_e_ela_acorda_sozinha() -> void:
	_cer.periodo_de_sono = true
	_ticks(2)
	_cer.periodo_de_sono = false
	_ticks(1)
	assert_bool(_cer.dormindo()).is_false()
