extends GdUnitTestSuite
## CerebroCriatura consumindo estímulos da Provocação (provocacao-e-estimulos.md regras 3, 4, 16; AC 2, 3, 9):
## reagir com poder em ~1 s, habituação da 3ª pedra, descarte em "Reagindo" e faixas por distância.

const TICK := 0.1

var _aj: AjustesCriatura
var _ex: ExecutorPoder
var _cer: CerebroCriatura
var _p1: PoderDados
var _p2: PoderDados
var _anuncios: Array = []
var _percebidas: Array = []


func before_test() -> void:
	_anuncios = []
	_percebidas = []
	_aj = AjustesCriatura.new()
	_p1 = PoderDados.new()
	_p1.recarga_base = 9.0
	_p2 = PoderDados.new()
	_p2.recarga_base = 9.0
	_ex = auto_free(ExecutorPoder.new())
	_ex.perfil = ExecutorPoder.Perfil.CRIATURA
	_ex.configurar(null, AjustesPoderes.new(), Sorteio.gerador(1, &"teste_estimulo"), null, null)
	var lista: Array[PoderDados] = [_p1, _p2]
	_ex.definir_assinaturas(lista, 44.0)
	_ex.poder_anunciado.connect(func(p: PoderDados, _a: Node3D) -> void: _anuncios.append(p))
	_cer = auto_free(CerebroCriatura.new())
	_cer.configurar(null, _ex, _aj, Sorteio.gerador(2, &"teste_estimulo"), PackedVector3Array())
	_cer.estimulo_avaliado.connect(func(_t: StringName, i: float, _f: StringName) -> void: _percebidas.append(i))


func _impacto() -> Estimulo:
	return Estimulo.criar(Estimulo.IMPACTO_DIRETO, Vector3.ZERO, 1.0, 0.0, true, Vector3(0, 0, 8))


func _som(distancia: float) -> Estimulo:
	return Estimulo.criar(Estimulo.SOM, Vector3(distancia, 0, 0), 0.8, 10.0)


func _ticks(n: int) -> void:
	for i in n:
		_cer.tick(TICK)
		_ex.avancar(TICK)


func test_impacto_faz_reagir_e_o_poder_e_anunciado_em_meio_segundo() -> void:
	var avisos: Array = []
	_cer.preparando_poder.connect(func(s: float) -> void: avisos.append(s))
	var faixa := _cer.receber_estimulo(_impacto())
	assert_str(String(faixa)).is_equal("reagir")
	assert_str(String(_cer.comportamento_atual())).is_equal("reagindo")
	assert_array(avisos).has_size(1)
	assert_array(_anuncios).is_empty()
	_ticks(5)
	assert_array(_anuncios).has_size(1)
	assert_bool(_ex.ocupado()).is_true()
	# Anúncio de 0,6 s: em ~1 s desde a pedra o poder já saiu.
	_ticks(6)
	assert_bool(_ex.ocupado()).is_false()


func test_segunda_pedra_usa_o_outro_poder_e_a_terceira_so_investiga() -> void:
	_cer.receber_estimulo(_impacto())
	_ticks(13)
	assert_str(String(_cer.receber_estimulo(_impacto()))).is_equal("reagir")
	_ticks(13)
	assert_array(_anuncios).has_size(2)
	assert_object(_anuncios[1]).is_not_same(_anuncios[0])
	var terceira := _cer.receber_estimulo(_impacto())
	assert_str(String(terceira)).is_equal("investigar")
	assert_float(_percebidas[2]).is_equal_approx(0.49, 0.01)
	_ticks(13)
	assert_array(_anuncios).has_size(2)


func test_estimulo_durante_a_reacao_e_descartado_mas_conta_para_a_habituacao() -> void:
	_cer.receber_estimulo(_impacto())
	assert_str(String(_cer.receber_estimulo(_impacto()))).is_equal("descartado")
	_ticks(13)
	# O descartado contou: o próximo já é o terceiro da janela (0,49).
	_cer.receber_estimulo(_impacto())
	assert_float(_percebidas[2]).is_equal_approx(0.49, 0.01)


func test_habituacao_some_depois_da_janela_de_20s() -> void:
	_cer.receber_estimulo(_impacto())
	_ticks(215)
	_cer.receber_estimulo(_impacto())
	assert_float(_percebidas[1]).is_equal_approx(1.0, 0.001)


func test_som_perto_reage_medio_investiga_e_longe_so_nota() -> void:
	assert_str(String(_cer.receber_estimulo(_som(2.0)))).is_equal("reagir")
	_cer.configurar(null, _ex, _aj, Sorteio.gerador(3, &"teste_estimulo"), PackedVector3Array())
	_ex.reiniciar_round()
	assert_str(String(_cer.receber_estimulo(_som(5.0)))).is_equal("investigar")
	assert_str(String(_cer.comportamento_atual())).is_equal("investigando")
	_cer.configurar(null, _ex, _aj, Sorteio.gerador(4, &"teste_estimulo"), PackedVector3Array())
	assert_str(String(_cer.receber_estimulo(_som(8.0)))).is_equal("notar")


func test_som_fora_do_raio_nao_e_recebido_e_nao_conta() -> void:
	assert_str(String(_cer.receber_estimulo(_som(12.0)))).is_equal("nenhuma")
	assert_array(_percebidas).is_empty()
	_cer.receber_estimulo(_som(1.0))
	assert_float(_percebidas[0]).is_equal_approx(0.72, 0.001)


func test_sem_poder_pronto_a_criatura_investiga_em_vez_de_reagir() -> void:
	_ex.usar(_p1, Vector3.ZERO)
	_ex.avancar(0.7)
	_ex.usar(_p2, Vector3.ZERO)
	_ex.avancar(0.7)
	assert_str(String(_cer.receber_estimulo(_impacto()))).is_equal("investigar")


func test_poder_espontaneo_avisa_antes_de_sair() -> void:
	var avisos: Array = []
	_cer.preparando_poder.connect(func(s: float) -> void: avisos.append(s))
	var guarda := 0
	while _anuncios.is_empty() and guarda < 400:
		_ticks(1)
		guarda += 1
	assert_array(_anuncios).has_size(1)
	assert_array(avisos).has_size(1)
	assert_float(avisos[0]).is_between(0.0, _aj.aviso_previo_poder)
