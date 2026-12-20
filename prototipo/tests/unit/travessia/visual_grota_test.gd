extends GdUnitTestSuite
## Visual de caverna da Grota Velha (frente H4): a rocha nova é só desenho e não pode atrapalhar o percurso. Numa
## planta sintética (chão plano, anel de raio 10 com duas bocas): a passagem das bocas fica livre até a altura de
## cabeça; a face de dentro não avança além da folga; o topo da rocha não fica abaixo das colisões; estalactites não
## descem abaixo da folga de onde pendem; nada sem colisão no corredor das bocas nem na subida do mirante.

const APARENCIA := preload("res://dados/enfeites/grota.tres")
const TOPO_COLISAO := 5.5


func _planta() -> PlantaGrota:
	var p := PlantaGrota.new(func(_x: float, _z: float) -> float: return 0.0)
	p.centro = Vector2.ZERO
	p.raio = 10.0
	p.meia_boca = 0.18
	p.altura_boca = 3.2
	p.bocas = [deg_to_rad(-47.1), deg_to_rad(132.9)]
	p.chao_bocas = [0.0, 0.0]
	p.centro_mesa = Vector2(cos(deg_to_rad(43.0)), sin(deg_to_rad(43.0))) * 4.3
	p.raio_mesa = 2.4
	p.topo_mesa = 3.0
	p.pe_borda = p.centro_mesa - p.centro_mesa.normalized() * 2.4
	for k: int in 30:
		var a := TAU * k / 30.0
		p.acrescentar_caixa(Vector2(cos(a), sin(a)) * 10.0, 2.4, TOPO_COLISAO)
	p.calcular_arcos()
	return p


func _rocha(p: PlantaGrota) -> Array:
	var c := ConstrutorMalha.new()
	var r := RochaGrota.new(p, APARENCIA, c)
	r.montar()
	var e := EspeleotemasGrota.new(p, APARENCIA)
	e.sortear(r.beirais)
	e.montar(c)
	return [r, e, c.malha().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]]


func test_passagem_das_bocas_fica_livre_ate_a_altura_de_cabeca() -> void:
	# Arrange
	var p := _planta()
	# Act
	var v: PackedVector3Array = _rocha(p)[2]
	# Assert: nenhum vértice da rocha (paredão, verga, ombreiras, estalactites) no vão da boca abaixo de 2,5 m.
	var no_vao := 0
	for q: Vector3 in v:
		var a := atan2(q.z, q.x)
		var r := Vector2(q.x, q.z).length()
		if r > 8.6 and r < 11.4 and p.boca_em(a, -0.03) >= 0 and q.y > 0.05 and q.y < 2.5:
			no_vao += 1
	assert_int(no_vao).is_equal(0)


func test_face_de_dentro_nao_avanca_alem_da_folga_e_topo_cobre_a_colisao() -> void:
	var p := _planta()
	# Só a rocha (sem entulho e estalagmites, que ficam de propósito no pé, sem colisão).
	var c := ConstrutorMalha.new()
	RochaGrota.new(p, APARENCIA, c).montar()
	var v: PackedVector3Array = c.malha().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var mais_dentro := INF
	var topo := -INF
	for q: Vector3 in v:
		var r := Vector2(q.x, q.z).length()
		var a := atan2(q.z, q.x)
		# Só o pé dos paredões fora das bocas (o beiral, no alto, pode avançar: não tem colisão nem fica na altura
		# do explorador).
		if q.y > 0.0 and q.y < 2.2 and r > 7.0 and p.boca_em(a, 0.25) < 0 \
				and Vector2(q.x, q.z).distance_to(p.centro_mesa) > p.raio_mesa + 0.5:
			mais_dentro = minf(mais_dentro, r)
		if r > 9.0 and r < 11.0:
			topo = maxf(topo, q.y)
	assert_float(mais_dentro).is_greater_equal(PlantaGrota.RAIO_DENTRO - 0.47)
	assert_float(topo).is_greater_equal(TOPO_COLISAO)


func test_estalactites_nao_descem_abaixo_da_folga_e_pecas_do_chao_ficam_fora_do_caminho() -> void:
	var p := _planta()
	var res := _rocha(p)
	var e: EspeleotemasGrota = res[1]
	var estalactites := 0
	for pc: Dictionary in e.pecas:
		var pos: Vector3 = pc["pos"]
		if pc["tipo"] == &"estalactite":
			estalactites += 1
			assert_float(pos.y - float(pc["comprimento"])).is_greater_equal(RochaGrota.LIVRE_VERGA - 0.01)
		elif pc["tipo"] == &"estalagmite":
			assert_bool(p.livre(pos.x, pos.z)).is_true()
		else:
			var a := atan2(pos.z, pos.x)
			assert_int(p.boca_em(a, PlantaGrota.FOLGA_BOCA)).is_equal(-1)
	assert_int(estalactites).is_greater(40)


func test_cristais_e_fungos_ficam_fora_das_bocas_e_da_subida_do_mirante() -> void:
	var p := _planta()
	var c := ConstrutorMalha.new()
	var r := RochaGrota.new(p, APARENCIA, c)
	r.montar()
	var b := BrilhosGrota.new(p, APARENCIA)
	var lista := b.sortear(r.face)
	assert_int(lista.size()).is_greater(5)
	for ag: Dictionary in lista:
		var pos: Vector3 = ag["pos"]
		assert_bool(p.livre(pos.x, pos.z)).is_true()
	assert_int(b.luzes().size()).is_less_equal(APARENCIA.n_luzes)


func test_livre_recusa_corredor_da_boca_e_pe_da_borda_e_aceita_o_pe_do_paredao() -> void:
	var p := _planta()
	var boca := p.ponto(p.bocas[0], 8.5)
	assert_bool(p.livre(boca.x, boca.y)).is_false()
	assert_bool(p.livre(p.pe_borda.x, p.pe_borda.y)).is_false()
	var parede := p.ponto(p.bocas[0] + 1.2, 8.6)
	assert_bool(p.livre(parede.x, parede.y)).is_true()
