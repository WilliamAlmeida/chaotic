extends GdUnitTestSuite
## ExecutorPoder, perfil CRIATURA (ADR-0009 §2; poderes-assinatura.md A3; story exploracao-e-scan/002).


class CanalFalso extends RefCounted:
	var emitidos := 0

	func emitir(_e: Variant) -> void:
		emitidos += 1


var _ex: ExecutorPoder
var _canal: CanalFalso
var _p1: PoderDados
var _p2: PoderDados
var _anuncios: Array = []
var _execucoes: Array = []
var _acertos: Array = []


func before_test() -> void:
	_anuncios = []
	_execucoes = []
	_acertos = []
	_canal = CanalFalso.new()
	_p1 = PoderDados.new()
	_p1.recarga_base = 9.0
	_p2 = PoderDados.new()
	_p2.recarga_base = 9.0
	_ex = auto_free(ExecutorPoder.new())
	_ex.perfil = ExecutorPoder.Perfil.CRIATURA
	_ex.configurar(null, AjustesPoderes.new(), Sorteio.gerador(1, &"teste"), _canal, null)
	var lista: Array[PoderDados] = [_p1, _p2]
	_ex.definir_assinaturas(lista, 63.0)
	_ex.poder_anunciado.connect(func(p: PoderDados, _a: Node3D) -> void: _anuncios.append(p))
	_ex.poder_executado.connect(func(p: PoderDados, _a: Node3D, _pt: Vector3) -> void: _execucoes.append(p))
	_ex.acertou.connect(func(alvo: Node3D, _p: PoderDados) -> void: _acertos.append(alvo))


func test_anuncio_sai_no_inicio_e_execucao_depois_de_06s() -> void:
	_ex.usar(_p1, Vector3.ZERO)
	assert_array(_anuncios).is_equal([_p1])
	assert_array(_execucoes).is_empty()
	assert_bool(_ex.ocupado()).is_true()
	for i in 5:
		_ex.avancar(0.1)
	assert_array(_execucoes).is_empty()
	_ex.avancar(0.11)
	assert_array(_execucoes).is_equal([_p1])
	assert_float(_ex.recarga_restante(_p1)).is_equal_approx(6.732, 0.001)
	assert_bool(_ex.pode_usar(_p1)).is_false()


func test_segunda_assinatura_recarga_x15() -> void:
	_ex.usar(_p2, Vector3.ZERO)
	_ex.avancar(0.7)
	assert_float(_ex.recarga_restante(_p2)).is_equal_approx(10.098, 0.001)


func test_interrompido_mantem_o_anuncio_e_recarga_cheia() -> void:
	_ex.usar(_p1, Vector3.ZERO)
	_ex.avancar(0.3)
	_ex.interromper()
	_ex.avancar(1.0)
	assert_array(_anuncios).is_equal([_p1])
	assert_array(_execucoes).is_empty()
	assert_float(_ex.recarga_restante(_p1)).is_equal_approx(6.732 - 1.0, 0.001)


func test_nao_usa_durante_anuncio_nem_em_recarga_e_volta_pronto() -> void:
	_ex.usar(_p1, Vector3.ZERO)
	_ex.usar(_p2, Vector3.ZERO)
	assert_array(_anuncios).is_equal([_p1])
	_ex.avancar(0.7)
	_ex.avancar(7.0)
	assert_bool(_ex.pode_usar(_p1)).is_true()
	assert_bool(_ex.pode_usar(PoderDados.new())).is_false()


func test_perfil_criatura_sem_estimulo_e_sem_dano() -> void:
	for i in 3:
		_ex.reiniciar_round()
		_ex.usar(_p1, Vector3.ZERO)
		_ex.avancar(1.0)
	assert_int(_canal.emitidos).is_equal(0)
	assert_array(_acertos).is_empty()
	assert_int(_execucoes.size()).is_equal(3)
