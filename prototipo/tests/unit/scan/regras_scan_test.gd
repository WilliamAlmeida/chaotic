extends GdUnitTestSuite
## RegrasScan: funções puras do Scan por observação (scan-por-observacao.md, Formulas; AC 1–3, 7, 8, 13, 18;
## story exploracao-e-scan/003).

const PASSO := 1.0 / 60.0

var _aj: AjustesScan
var _ajc: AjustesCombate


func before_test() -> void:
	_aj = AjustesScan.new()
	_ajc = AjustesCombate.new()


func _segurar(p: float, segundos: float, enchendo: bool) -> float:
	var n := int(round(segundos / PASSO))
	for i in n:
		p = RegrasScan.progresso_marcacao(p, PASSO, enchendo, _aj)
	return p


func test_progresso_exemplo_do_gdd() -> void:
	# Segurar 0,8 s (0,67), perder a mira 0,4 s (0,47), voltar 0,64 s: cheia.
	var p := _segurar(0.0, 0.8, true)
	assert_float(p).is_equal_approx(0.667, 0.01)
	p = _segurar(p, 0.4, false)
	assert_float(p).is_equal_approx(0.47, 0.02)
	p = _segurar(p, 0.64, true)
	assert_float(p).is_equal_approx(1.0, 0.02)
	p = _segurar(p, 0.2, true)
	assert_float(p).is_equal(1.0)


func test_progresso_nunca_fica_negativo() -> void:
	assert_float(_segurar(0.1, 2.0, false)).is_equal(0.0)


func test_pode_marcar_a_20m_no_visor() -> void:
	assert_bool(RegrasScan.pode_marcar(true, true, 20.0, 5.0, true, _aj)).is_true()


func test_nao_marca_a_35m() -> void:
	assert_bool(RegrasScan.pode_marcar(true, true, 35.0, 0.0, true, _aj)).is_false()


func test_ancia_so_marca_ate_alcance_marcar_ancia() -> void:
	# Playtest de 2026-12-13: a Abissarca anciã era marcada do píer, a 14 m.
	assert_bool(RegrasScan.pode_marcar(true, true, 14.0, 0.0, true, _aj, true)).is_false()
	assert_bool(RegrasScan.pode_marcar(true, true, _aj.alcance_marcar_ancia, 0.0, true, _aj, true)).is_true()
	assert_bool(RegrasScan.pode_marcar(true, true, 14.0, 0.0, true, _aj, false)).is_true()
	assert_float(RegrasScan.alcance_marcar(true, _aj)).is_equal(_aj.alcance_marcar_ancia)
	assert_float(RegrasScan.alcance_marcar(false, _aj)).is_equal(_aj.alcance_marcar)


func test_nao_marca_sem_mirar_ou_sem_escanear() -> void:
	assert_bool(RegrasScan.pode_marcar(false, true, 20.0, 0.0, true, _aj)).is_false()
	assert_bool(RegrasScan.pode_marcar(true, false, 20.0, 0.0, true, _aj)).is_false()


func test_nao_marca_fora_do_visor_ou_sem_linha_de_visao() -> void:
	assert_bool(RegrasScan.pode_marcar(true, true, 20.0, _aj.angulo_visor + 1.0, true, _aj)).is_false()
	assert_bool(RegrasScan.pode_marcar(true, true, 20.0, 0.0, false, _aj)).is_false()


func test_avaliar_poder() -> void:
	assert_str(RegrasScan.avaliar_poder(true, true, 20.0, true, false, _aj)).is_equal(RegrasScan.REGISTRADO)
	assert_str(RegrasScan.avaliar_poder(false, true, 20.0, true, false, _aj)).is_equal(RegrasScan.NAO_MARCADA)
	assert_str(RegrasScan.avaliar_poder(true, false, 20.0, true, false, _aj)).is_equal(RegrasScan.FORA_DA_TELA)
	assert_str(RegrasScan.avaliar_poder(true, true, 36.0, true, false, _aj)).is_equal(RegrasScan.FORA_DA_TELA)
	assert_str(RegrasScan.avaliar_poder(true, true, 20.0, false, false, _aj)).is_equal(RegrasScan.FORA_DA_TELA)
	assert_str(RegrasScan.avaliar_poder(true, true, 20.0, true, true, _aj)).is_equal(RegrasScan.JA_REGISTRADO)


func test_perda_da_marca_a_40m_em_5s() -> void:
	var t := 0.0
	for i in 299:
		t = RegrasScan.tempo_longe(t, 40.0, PASSO, _aj)
	assert_bool(RegrasScan.perdeu_marca(t, _aj)).is_false()
	t = RegrasScan.tempo_longe(t, 40.0, PASSO * 2.0, _aj)
	assert_bool(RegrasScan.perdeu_marca(t, _aj)).is_true()


func test_voltar_para_perto_zera_a_contagem() -> void:
	var t := RegrasScan.tempo_longe(0.0, 40.0, 4.0, _aj)
	t = RegrasScan.tempo_longe(t, 30.0, PASSO, _aj)
	assert_float(t).is_equal(0.0)


func test_completo_exige_todas_as_assinaturas() -> void:
	var a := PoderDados.new()
	var b := PoderDados.new()
	var assin: Array[PoderDados] = [a, b]
	var reg: Array[PoderDados] = [a]
	assert_bool(RegrasScan.completo(reg, assin)).is_false()
	reg.append(b)
	assert_bool(RegrasScan.completo(reg, assin)).is_true()
	var vazio: Array[PoderDados] = []
	assert_bool(RegrasScan.completo(reg, vazio)).is_false()


func _especie(agilidade: int, forca: int, energia: int) -> MonstroDados:
	var m := MonstroDados.new()
	m.agilidade = agilidade
	m.forca = forca
	m.mente = 50
	m.animo = 40
	m.energia = energia
	return m


func test_atributos_capturados_nos_3_estados() -> void:
	var m := _especie(70, 95, 250)
	var auge := RegrasScan.atributos_capturados(m, &"auge", _aj, _ajc)
	assert_int(auge["agilidade"]).is_equal(77)
	assert_int(auge["forca"]).is_equal(100)  # teto 100
	assert_int(auge["energia"]).is_equal(275)  # Energia sem teto
	var normal := RegrasScan.atributos_capturados(m, &"normal", _aj, _ajc)
	assert_int(normal["agilidade"]).is_equal(70)
	assert_int(normal["energia"]).is_equal(250)
	var ferida := RegrasScan.atributos_capturados(m, &"ferida", _aj, _ajc)
	assert_int(ferida["agilidade"]).is_equal(49)
	assert_int(ferida["animo"]).is_equal(28)


func test_criar_scan_normal_e_ferida_calejada() -> void:
	var m := _especie(70, 60, 250)
	var tracos: Array[StringName] = []
	var s := RegrasScan.criar_scan(&"brasaurio", m, &"normal", tracos, _aj, _ajc)
	assert_str(s.especie_id).is_equal("brasaurio")
	assert_str(s.estado).is_equal("normal")
	assert_int(s.agilidade).is_equal(70)
	assert_int(s.energia).is_equal(250)
	assert_array(s.tracos).is_empty()
	var f := RegrasScan.criar_scan(&"brasaurio", m, &"ferida", tracos, _aj, _ajc)
	assert_int(f.agilidade).is_equal(49)
	assert_bool(f.tracos.has(RegrasScan.CALEJADA)).is_true()
	assert_array(tracos).is_empty()  # a lista recebida não é alterada


# Assistência de mira (scan-por-observacao.md regra 4, Formulas, AC 11).
func test_assistencia_puxa_dentro_de_20_graus() -> void:
	var aj := AjustesScan.new()
	var dir := Vector3.FORWARD
	var para := Basis(Vector3.UP, deg_to_rad(-15.0)) * Vector3.FORWARD
	var g := RegrasScan.assistencia_mira(dir, para, PASSO, aj)
	# k = 4 × 1/60: corrige 1/15 do erro de yaw, no sentido da criatura; pitch não muda.
	assert_float(g.x).is_equal_approx(deg_to_rad(-15.0) * aj.k_assist * PASSO, 1e-5)
	assert_float(g.y).is_equal_approx(0.0, 1e-6)


func test_assistencia_nao_puxa_fora_de_20_graus() -> void:
	var aj := AjustesScan.new()
	var para := Basis(Vector3.UP, deg_to_rad(21.0)) * Vector3.FORWARD
	assert_object(RegrasScan.assistencia_mira(Vector3.FORWARD, para, PASSO, aj)).is_equal(Vector2.ZERO)


func test_assistencia_corrige_pitch_e_limita_k_em_1() -> void:
	var aj := AjustesScan.new()
	var para := Basis(Vector3.RIGHT, deg_to_rad(10.0)) * Vector3.FORWARD
	var g := RegrasScan.assistencia_mira(Vector3.FORWARD, para, 1.0, aj)
	assert_float(g.y).is_equal_approx(deg_to_rad(10.0), 1e-4)
	assert_float(g.x).is_equal_approx(0.0, 1e-5)
