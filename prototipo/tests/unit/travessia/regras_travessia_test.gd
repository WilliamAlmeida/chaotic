extends GdUnitTestSuite
## RegrasTravessia (design/gdd/travessia-e-bloqueios.md, revisão de 2026-12-20: regras 7–9, 16, Formulas e Edge
## Cases; AC 3–4, 8–9): cada bloqueio abre com uma chave só (sem alternativa), a chave errada não serve, a validação
## "nada se vence sem a chave", o ponto da chave e a cor do verbo.

const ESPINHEIRO := preload("res://dados/bloqueios/espinheiro_seco.tres")
const ROCHA := preload("res://dados/bloqueios/rocha_rachada.tres")
const NEVOA := preload("res://dados/bloqueios/nevoa_densa.tres")
const PILASTRA := preload("res://dados/bloqueios/pilastra_rachada.tres")
const TRONCO := preload("res://dados/bloqueios/tronco_corda.tres")

var _aj: AjustesTravessia


func before_test() -> void:
	_aj = AjustesTravessia.new()


func test_espinheiro_com_queimar_abre_no_primeiro_uso() -> void:
	var r := RegrasTravessia.aplicar(ESPINHEIRO, &"incendiar", 0)
	assert_str(String(r["resultado"])).is_equal(String(RegrasTravessia.ABRIU))


func test_espinheiro_nao_tem_alternativa_quebrar_nao_serve() -> void:
	# Regra 8: uma chave por bloqueio (antes, quebrar ×2 também abria).
	var r := RegrasTravessia.aplicar(ESPINHEIRO, &"quebrar", 0)
	assert_str(String(r["resultado"])).is_equal(String(RegrasTravessia.NAO_SERVE))
	assert_array(ESPINHEIRO.efeitos()).contains_exactly([&"incendiar"])


func test_rocha_com_queimar_nao_serve() -> void:
	# AC 4
	var r := RegrasTravessia.aplicar(ROCHA, &"incendiar", 0)
	assert_str(String(r["resultado"])).is_equal(String(RegrasTravessia.NAO_SERVE))
	assert_array(ROCHA.efeitos()).contains_exactly([&"quebrar"])


func test_pilastra_abre_com_quebrar_e_tronco_com_queimar() -> void:
	# Regra 9: as peças que tombam.
	assert_str(String(RegrasTravessia.aplicar(PILASTRA, &"quebrar", 0)["resultado"])) \
			.is_equal(String(RegrasTravessia.ABRIU))
	assert_str(String(RegrasTravessia.aplicar(TRONCO, &"incendiar", 0)["resultado"])) \
			.is_equal(String(RegrasTravessia.ABRIU))
	assert_str(String(RegrasTravessia.aplicar(TRONCO, &"quebrar", 0)["resultado"])) \
			.is_equal(String(RegrasTravessia.NAO_SERVE))


func test_efeito_vazio_nao_serve() -> void:
	var r := RegrasTravessia.aplicar(ESPINHEIRO, &"nenhum", 0)
	assert_str(String(r["resultado"])).is_equal(String(RegrasTravessia.NAO_SERVE))


func test_peca_so_e_valida_se_a_medida_passa_do_que_se_vence_sem_chave() -> void:
	# Regra 16 / AC 9: borda de 3 m pede a pilastra (sobe-se 1,2 sem chave); borda de 1 m não. Vão de 5,2 m pede o
	# tronco (o pulo correndo cruza 4,5); vão de 4 m não.
	assert_bool(RegrasTravessia.bloqueio_valido(PILASTRA, 3.0, _aj)).is_true()
	assert_bool(RegrasTravessia.bloqueio_valido(PILASTRA, 1.0, _aj)).is_false()
	assert_bool(RegrasTravessia.bloqueio_valido(TRONCO, 5.2, _aj)).is_true()
	assert_bool(RegrasTravessia.bloqueio_valido(TRONCO, 4.0, _aj)).is_false()


func test_bloqueio_sem_medida_e_sempre_valido() -> void:
	assert_bool(RegrasTravessia.bloqueio_valido(ESPINHEIRO, 0.0, _aj)).is_true()
	assert_bool(RegrasTravessia.bloqueio_valido(null, 0.0, _aj)).is_false()


func test_nevoa_abre_por_30s_e_nao_e_permanente() -> void:
	assert_bool(NEVOA.permanente).is_false()
	assert_float(NEVOA.duracao_aberto).is_equal(30.0)
	var r := RegrasTravessia.aplicar(NEVOA, &"soprar", 0)
	assert_str(String(r["resultado"])).is_equal(String(RegrasTravessia.ABRIU))


func test_ponto_da_chave_fica_no_limite_de_12m() -> void:
	# Edge Case: além de 12 m, o efeito acontece no limite do alcance.
	var p := RegrasTravessia.ponto_do_eco(Vector3.ZERO, Vector3(20, 1, 0), 12.0)
	assert_float(Vector2(p.x, p.z).length()).is_equal_approx(12.0, 0.001)
	var perto := RegrasTravessia.ponto_do_eco(Vector3.ZERO, Vector3(5, 0, 3), 12.0)
	assert_vector(perto).is_equal(Vector3(5, 0, 3))


func test_verbo_verde_com_a_chave_aprendida_e_branco_sem() -> void:
	# AC 8: verde se a chave que abre já foi aprendida.
	var aprendidas: Array[StringName] = [&"soprar", &"incendiar"]
	var outras: Array[StringName] = [&"soprar", &"encharcar"]
	assert_bool(RegrasTravessia.algum_serve(ESPINHEIRO, aprendidas)).is_true()
	assert_bool(RegrasTravessia.algum_serve(ESPINHEIRO, outras)).is_false()
	var vazio: Array[StringName] = []
	assert_bool(RegrasTravessia.algum_serve(ESPINHEIRO, vazio)).is_false()


func test_criatura_aplica_a_chave_do_proprio_elemento() -> void:
	# Regra 20: o Fumarel (Brasa) queima; o Velamar (Maré) molha.
	assert_str(String(RegrasTravessia.efeito_da_especie(Dados.monstro(&"fumarel")))).is_equal("incendiar")
	assert_str(String(RegrasTravessia.efeito_da_especie(Dados.monstro(&"velamar")))).is_equal("encharcar")
	assert_str(String(RegrasTravessia.efeito_da_especie(null))).is_equal("")


func test_mira_acerta_o_bloqueio_na_frente_e_ignora_o_de_tras() -> void:
	var o := Vector3.ZERO
	var d := Vector3.FORWARD
	assert_float(RegrasTravessia.distancia_mira(o, d, Vector3(0.5, 0, -8), 1.5)).is_equal_approx(8.0, 0.2)
	assert_float(RegrasTravessia.distancia_mira(o, d, Vector3(0, 0, 8), 1.5)).is_less(0.0)
	assert_float(RegrasTravessia.distancia_mira(o, d, Vector3(4, 0, -8), 1.5)).is_less(0.0)
