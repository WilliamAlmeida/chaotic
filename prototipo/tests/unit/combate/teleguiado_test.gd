extends GdUnitTestSuite
## Golpes teleguiados (Combate.guiar; PoderDados.teleguiado e raio_teleguiado). Playtest do Marco A:
## o teleguiado ajuda a acertar, mas não é infalível (fora do raio ou do cone o golpe segue reto).

const DELTA := 1.0 / 60.0
const CONE := 55.0
const FRENTE := Vector3(0, 0, -1)


func _graus(a: Vector3, b: Vector3) -> float:
	return rad_to_deg(a.angle_to(b))


func test_teleguiado_zero_segue_reto() -> void:
	var d := Combate.guiar(FRENTE, Vector3(3, 0, -5), 0.0, 20.0, CONE, DELTA)
	assert_vector(d).is_equal(FRENTE)


func test_gira_no_maximo_graus_por_segundo_vezes_delta() -> void:
	var para_alvo := Vector3(4, 0, -6)
	var antes := _graus(FRENTE, para_alvo)
	var d := Combate.guiar(FRENTE, para_alvo, 120.0, 20.0, CONE, DELTA)
	assert_float(_graus(FRENTE, d)).is_equal_approx(120.0 * DELTA, 0.01)
	assert_float(_graus(d, para_alvo)).is_equal_approx(antes - 120.0 * DELTA, 0.01)
	assert_float(d.length()).is_equal_approx(1.0, 0.0001)


func test_nao_passa_do_alvo_quando_o_angulo_e_pequeno() -> void:
	var para_alvo := Vector3(0.01, 0, -6)
	var d := Combate.guiar(FRENTE, para_alvo, 720.0, 20.0, CONE, DELTA)
	assert_float(_graus(d, para_alvo)).is_equal_approx(0.0, 0.01)


func test_alvo_fora_do_raio_nao_corrige() -> void:
	var d := Combate.guiar(FRENTE, Vector3(4, 0, -12), 120.0, 8.0, CONE, DELTA)
	assert_vector(d).is_equal(FRENTE)


func test_alvo_fora_do_cone_nao_corrige() -> void:
	# 80 graus de lado: maior que o meio-ângulo de 55.
	var lado := Vector3(sin(deg_to_rad(80.0)), 0, -cos(deg_to_rad(80.0))) * 5.0
	assert_vector(Combate.guiar(FRENTE, lado, 120.0, 20.0, CONE, DELTA)).is_equal(FRENTE)
	# Atrás do golpe (já passou pelo alvo): também não volta.
	assert_vector(Combate.guiar(FRENTE, Vector3(0.5, 0, 3), 120.0, 20.0, CONE, DELTA)).is_equal(FRENTE)


func test_mesma_entrada_mesma_saida() -> void:
	var a := Combate.guiar(FRENTE, Vector3(2, 1, -7), 90.0, 15.0, CONE, DELTA)
	var b := Combate.guiar(FRENTE, Vector3(2, 1, -7), 90.0, 15.0, CONE, DELTA)
	assert_vector(a).is_equal(b)


## Simula o voo: devolve a menor distância entre o projétil e um alvo que anda de lado.
func _menor_distancia(graus_por_s: float, raio: float, vel_alvo: Vector3, esquiva_em: float = -1.0) -> float:
	var pos := Vector3.ZERO
	var alvo := Vector3(0, 0, -12)
	var dir := (alvo - pos).normalized()
	var menor := INF
	var t := 0.0
	for i in 120:
		t += DELTA
		var v := vel_alvo
		# Esquiva: arrancada lateral de 18 m/s por 0,22 s.
		if esquiva_em >= 0.0 and t >= esquiva_em and t < esquiva_em + 0.22:
			v = Vector3(18, 0, 0)
		alvo += v * DELTA
		dir = Combate.guiar(dir, alvo - pos, graus_por_s, raio, CONE, DELTA)
		pos += dir * 30.0 * DELTA
		menor = minf(menor, pos.distance_to(alvo))
	return menor


func test_teleguiado_acerta_alvo_andando_de_lado_e_o_reto_erra() -> void:
	var andando := Vector3(7, 0, 0)
	assert_float(_menor_distancia(170.0, 14.0, andando)).is_less(1.2)
	assert_float(_menor_distancia(0.0, 14.0, andando)).is_greater(1.5)


func test_teleguiado_nao_e_infalivel_esquiva_no_fim_escapa() -> void:
	# Alvo parado esquiva de lado quando o projétil está chegando (0,3 s de voo): a correção de 170 graus/s
	# não fecha a curva a tempo, e depois o alvo sai do cone.
	assert_float(_menor_distancia(170.0, 14.0, Vector3.ZERO, 0.3)).is_greater(1.2)


func test_poderes_do_kit_tem_formas_diferentes() -> void:
	var agulha := Dados.poder(&"cinza_agulha")
	var gota := Dados.poder(&"gota_ressonante")
	var talho := Dados.poder(&"seixo_retorno")
	assert_str(agulha.arquetipo).is_equal("projetil")
	assert_float(agulha.teleguiado).is_greater(0.0)
	assert_float(agulha.raio_teleguiado).is_greater(0.0)
	assert_str(gota.arquetipo).is_equal("area")
	assert_float(gota.alcance).is_greater(0.0)
	assert_str(talho.arquetipo).is_equal("investida")
	assert_float(talho.empurrao).is_greater(0.0)
	for p: PoderDados in [agulha, gota, talho]:
		assert_str(String(p.origem)).is_equal("rede")
		assert_float(p.dano_base).is_greater(4.0)
