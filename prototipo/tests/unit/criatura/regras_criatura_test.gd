extends GdUnitTestSuite
## RegrasCriatura e RegrasPoder (story exploracao-e-scan/002; ia-de-criatura.md Formulas; ADR-0009 §6, ADR-0010).

const SEMENTE := 2026
const AMOSTRAS := 500

var _aj: AjustesCriatura
var _ap: AjustesPoderes


func before_test() -> void:
	_aj = AjustesCriatura.new()
	_ap = AjustesPoderes.new()


func _rng(semente: int) -> RandomNumberGenerator:
	return Sorteio.gerador(semente, &"teste_criatura")


func test_intervalo_espontaneo_fica_em_20_a_35() -> void:
	var rng := _rng(SEMENTE)
	for i in AMOSTRAS:
		assert_float(RegrasCriatura.intervalo_espontaneo(null, false, false, _aj, rng)).is_between(20.0, 35.0)


func test_intervalo_espontaneo_auge_e_furia_aplicam_f_ritmo() -> void:
	var rng := _rng(SEMENTE)
	for i in AMOSTRAS:
		assert_float(RegrasCriatura.intervalo_espontaneo(null, false, true, _aj, rng)).is_between(14.0, 24.5)
		assert_float(RegrasCriatura.intervalo_espontaneo(null, true, true, _aj, rng)).is_between(10.0, 17.5)
	assert_float(RegrasCriatura.f_ritmo(true, true, _aj)).is_equal(0.5)


func test_primeiro_intervalo_fica_em_12_a_20() -> void:
	var rng := _rng(SEMENTE)
	for i in AMOSTRAS:
		assert_float(RegrasCriatura.primeiro_intervalo(_aj, rng)).is_between(12.0, 20.0)


func test_mesma_semente_mesmos_intervalos() -> void:
	var a := _rng(77)
	var b := _rng(77)
	for i in 20:
		assert_float(RegrasCriatura.intervalo_espontaneo(null, false, false, _aj, a)).is_equal(
				RegrasCriatura.intervalo_espontaneo(null, false, false, _aj, b))


func test_estado_mundo() -> void:
	assert_str(String(RegrasCriatura.estado_mundo(true, 2))).is_equal("ferida")
	assert_str(String(RegrasCriatura.estado_mundo(false, 2))).is_equal("auge")
	assert_str(String(RegrasCriatura.estado_mundo(false, 1))).is_equal("normal")
	assert_str(String(RegrasCriatura.estado_mundo(false, 0))).is_equal("normal")


func test_fase_inicial_defasa_por_indice() -> void:
	assert_float(RegrasCriatura.fase_inicial(0, 4, 0.1)).is_equal(0.0)
	assert_float(RegrasCriatura.fase_inicial(1, 4, 0.1)).is_equal_approx(0.025, 0.000001)
	assert_float(RegrasCriatura.fase_inicial(3, 4, 0.1)).is_equal_approx(0.075, 0.000001)
	assert_float(RegrasCriatura.fase_inicial(0, 0, 0.1)).is_equal(0.0)


## ADR-0009, Validation Criteria: Mente 63, base 9 s → 6,7 s; 2ª → 10,1 s; Mente 0 → 9,0 s; auge ×0,8.
func test_recarga_poder_formula() -> void:
	var p := PoderDados.new()
	p.recarga_base = 9.0
	assert_float(RegrasPoder.recarga(p, 0, 63.0, false, _ap)).is_equal_approx(6.732, 0.001)
	assert_float(RegrasPoder.recarga(p, 1, 63.0, false, _ap)).is_equal_approx(10.098, 0.001)
	assert_float(RegrasPoder.recarga(p, 0, 0.0, false, _ap)).is_equal_approx(9.0, 0.001)
	assert_float(RegrasPoder.recarga(p, 0, 0.0, true, _ap)).is_equal_approx(7.2, 0.001)
	assert_float(RegrasPoder.recarga(p, 0, 200.0, false, _ap)).is_equal_approx(3.6, 0.001)


func test_recarga_base_zero_usa_padrao() -> void:
	var p := PoderDados.new()
	assert_float(RegrasPoder.recarga(p, 0, 0.0, false, _ap)).is_equal_approx(_ap.recarga_base_padrao, 0.001)


func test_sem_rng_global_no_codigo_novo() -> void:
	var re := RegEx.new()
	re.compile("(?<![\\w.])(randf|randi|randf_range|randi_range|randomize)\\(")
	for pasta: String in ["res://scripts/mundo/", "res://scripts/nucleo/poderes/"]:
		for arq: String in DirAccess.get_files_at(pasta):
			if not arq.ends_with(".gd"):
				continue
			var texto := FileAccess.get_file_as_string(pasta + arq)
			assert_object(re.search(texto)).override_failure_message("RNG global em " + arq).is_null()
