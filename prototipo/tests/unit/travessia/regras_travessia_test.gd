extends GdUnitTestSuite
## RegrasTravessia (design/gdd/travessia-e-bloqueios.md, regras 1–6, Formulas e Edge Cases; AC 1–3, 6–8): qual
## efeito abre cada bloqueio, a alternativa cara, o que só atravessa, a validação de alcance, o ponto do eco e a cor
## do ícone.

const ESPINHEIRO := preload("res://dados/bloqueios/espinheiro_seco.tres")
const ROCHA := preload("res://dados/bloqueios/rocha_rachada.tres")
const BORDA := preload("res://dados/bloqueios/borda_alta.tres")
const VAO := preload("res://dados/bloqueios/vao.tres")
const AGUA := preload("res://dados/bloqueios/agua_funda.tres")
const NEVOA := preload("res://dados/bloqueios/nevoa_densa.tres")

var _aj: AjustesTravessia


func before_test() -> void:
	_aj = AjustesTravessia.new()


func test_espinheiro_com_incendiar_abre_no_primeiro_uso() -> void:
	# AC 1
	var r := RegrasTravessia.aplicar(ESPINHEIRO, &"incendiar", 0)
	assert_str(String(r["resultado"])).is_equal(String(RegrasTravessia.ABRIU))


func test_espinheiro_com_quebrar_so_abre_no_segundo_uso() -> void:
	# AC 2 e custo_alternativa (n_alt = 2).
	var primeiro := RegrasTravessia.aplicar(ESPINHEIRO, &"quebrar", 0)
	assert_str(String(primeiro["resultado"])).is_equal(String(RegrasTravessia.PARCIAL))
	assert_int(int(primeiro["usos"])).is_equal(1)
	var segundo := RegrasTravessia.aplicar(ESPINHEIRO, &"quebrar", int(primeiro["usos"]))
	assert_str(String(segundo["resultado"])).is_equal(String(RegrasTravessia.ABRIU))


func test_quebrar_e_depois_incendiar_abre_pelo_principal() -> void:
	# Edge Case: 1 quebrar + 1 incendiar → o incendiar abre, independente do quebrar anterior.
	var r := RegrasTravessia.aplicar(ESPINHEIRO, &"incendiar", 1)
	assert_str(String(r["resultado"])).is_equal(String(RegrasTravessia.ABRIU))


func test_rocha_com_incendiar_nao_serve() -> void:
	# AC 3
	var r := RegrasTravessia.aplicar(ROCHA, &"incendiar", 0)
	assert_str(String(r["resultado"])).is_equal(String(RegrasTravessia.NAO_SERVE))
	assert_int(int(r["usos"])).is_equal(0)
	assert_array(ROCHA.efeitos()).contains_exactly([&"quebrar"])


func test_borda_alta_com_saltar_alto_atravessa_sem_abrir() -> void:
	# Regra 4: efeitos de movimento só atravessam; o bloqueio continua lá.
	var r := RegrasTravessia.aplicar(BORDA, &"saltar_alto", 0)
	assert_str(String(r["resultado"])).is_equal(String(RegrasTravessia.ATRAVESSA))
	var alt := RegrasTravessia.aplicar(BORDA, &"erguer", 0)
	assert_str(String(alt["resultado"])).is_equal(String(RegrasTravessia.ATRAVESSA))


func test_efeito_vazio_nao_serve() -> void:
	var r := RegrasTravessia.aplicar(ESPINHEIRO, &"nenhum", 0)
	assert_str(String(r["resultado"])).is_equal(String(RegrasTravessia.NAO_SERVE))


func test_borda_de_3_5m_serve_saltar_alto_e_erguer_com_escalada_de_1_8() -> void:
	# Exemplo do GDD (alcance_travessia): saltar_alto (4) serve; erguer (2 + 1,8 = 3,8) serve; sem eco, não.
	_aj.escalada_sem_eco = 1.8
	assert_bool(RegrasTravessia.alcanca(BORDA, &"saltar_alto", 3.5, _aj)).is_true()
	assert_bool(RegrasTravessia.alcanca(BORDA, &"erguer", 3.5, _aj)).is_true()
	assert_bool(RegrasTravessia.alcanca(BORDA, &"nenhum", 3.5, _aj)).is_false()
	assert_bool(RegrasTravessia.bloqueio_valido(BORDA, 3.5, _aj)).is_true()
	assert_bool(RegrasTravessia.bloqueio_valido(BORDA, 4.5, _aj)).is_false()


func test_vao_de_6m_so_com_ponte() -> void:
	# poderes-assinatura.md, alcance_movimento: investir cruza vãos até 5,5 m (playtest de 2026-12-13: o vão do
	# andaime passou a 5,2 m, acima do pulo correndo); ponte até 8 m.
	assert_bool(RegrasTravessia.alcanca(VAO, &"investir", 5.5, _aj)).is_true()
	assert_bool(RegrasTravessia.alcanca(VAO, &"investir", 6.0, _aj)).is_false()
	assert_bool(RegrasTravessia.alcanca(VAO, &"ponte", 6.0, _aj)).is_true()
	assert_bool(RegrasTravessia.alcanca(AGUA, &"ponte", 8.0, _aj)).is_true()
	assert_bool(RegrasTravessia.alcanca(AGUA, &"ponte", 9.0, _aj)).is_false()


func test_nevoa_abre_por_30s_e_nao_e_permanente() -> void:
	assert_bool(NEVOA.permanente).is_false()
	assert_float(NEVOA.duracao_aberto).is_equal(30.0)
	var r := RegrasTravessia.aplicar(NEVOA, &"soprar", 0)
	assert_str(String(r["resultado"])).is_equal(String(RegrasTravessia.ABRIU))


func test_ponto_do_eco_fica_no_limite_de_12m() -> void:
	# Edge Case: além de 12 m, o efeito acontece no limite do alcance.
	var p := RegrasTravessia.ponto_do_eco(Vector3.ZERO, Vector3(20, 1, 0), 12.0)
	assert_float(Vector2(p.x, p.z).length()).is_equal_approx(12.0, 0.001)
	var perto := RegrasTravessia.ponto_do_eco(Vector3.ZERO, Vector3(5, 0, 3), 12.0)
	assert_vector(perto).is_equal(Vector3(5, 0, 3))


func test_icone_verde_com_eco_que_serve_e_branco_sem() -> void:
	# AC 7: verde se um dos ecos equipados serve; branco se nenhum serve.
	var servem: Array[StringName] = [&"soprar", &"incendiar"]
	var nao_servem: Array[StringName] = [&"soprar", &"encharcar"]
	assert_bool(RegrasTravessia.algum_serve(ESPINHEIRO, servem)).is_true()
	assert_bool(RegrasTravessia.algum_serve(ESPINHEIRO, nao_servem)).is_false()
	var vazio: Array[StringName] = []
	assert_bool(RegrasTravessia.algum_serve(ESPINHEIRO, vazio)).is_false()


func test_efeitos_do_poder_juntam_terreno_e_movimento() -> void:
	var p := PoderDados.new()
	p.uso_terreno = &"incendiar"
	p.efeito_movimento = &"investir"
	assert_array(RegrasTravessia.efeitos_do_poder(p)).contains_exactly([&"incendiar", &"investir"])
	var basico := PoderDados.new()
	assert_array(RegrasTravessia.efeitos_do_poder(basico)).is_empty()
	assert_array(RegrasTravessia.efeitos_do_poder(null)).is_empty()


func test_mira_acerta_o_bloqueio_na_frente_e_ignora_o_de_tras() -> void:
	var o := Vector3.ZERO
	var d := Vector3.FORWARD
	assert_float(RegrasTravessia.distancia_mira(o, d, Vector3(0.5, 0, -8), 1.5)).is_equal_approx(8.0, 0.2)
	assert_float(RegrasTravessia.distancia_mira(o, d, Vector3(0, 0, 8), 1.5)).is_less(0.0)
	assert_float(RegrasTravessia.distancia_mira(o, d, Vector3(4, 0, -8), 1.5)).is_less(0.0)


func test_salto_alto_e_investir_pedem_chao_e_planar_e_ponte_nao() -> void:
	# Playtest de 2026-12-13: usados no ar, somavam com o pulo e passavam por cima dos bloqueios.
	assert_bool(RegrasTravessia.movimento_pede_chao(&"saltar_alto")).is_true()
	assert_bool(RegrasTravessia.movimento_pede_chao(&"investir")).is_true()
	assert_bool(RegrasTravessia.movimento_pede_chao(&"planar")).is_false()
	assert_bool(RegrasTravessia.movimento_pede_chao(&"ponte")).is_false()
	assert_bool(RegrasTravessia.movimento_pede_chao(RegrasTravessia.NENHUM)).is_false()
