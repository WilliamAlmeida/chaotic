extends GdUnitTestSuite
## Scan num mundo mínimo (câmera de exploração + explorador + 1 criatura, sem cenário): marcar, barra, acompanhar,
## perder a marca, concluir e zerar (scan-por-observacao.md AC 1–5, 7, 13; A2, A3; story exploracao-e-scan/003).
## A entrada vem de Scan.passo() (usar_entrada = false) para o teste não depender do Input.

const PASSO := 1.0 / 60.0

var _mundo: Node3D
var _cam: CameraOrbita
var _expl: Node3D
var _c: Criatura
var _scan: Scan
var _aj: AjustesScan
var _cartas: Array = []
var _ignorados: Array = []


func before_test() -> void:
	_cartas = []
	_ignorados = []
	_aj = Dados.ajustes(&"scan") as AjustesScan
	_mundo = Node3D.new()
	add_child(_mundo)
	_expl = Node3D.new()
	_mundo.add_child(_expl)
	_cam = (load("res://cenas/camera_orbita.tscn") as PackedScene).instantiate() as CameraOrbita
	_mundo.add_child(_cam)
	_cam.iniciar_exploracao(_expl, 0.0)
	_cam.pitch = 0.0
	_c = (load("res://cenas/mundo/criatura.tscn") as PackedScene).instantiate() as Criatura
	_mundo.add_child(_c)
	_c.configurar(Dados.monstro(&"fumarel"), Vector3(0, 0, -20), PackedVector3Array(), null, null,
			Sorteio.gerador(3, &"teste_scan"), Dados.ajustes(&"criatura") as AjustesCriatura, null)
	_c.set_physics_process(false)
	_scan = Scan.new()
	_scan.usar_entrada = false
	_mundo.add_child(_scan)
	var lista: Array[Criatura] = [_c]
	_scan.configurar(_cam, _expl, lista, _aj, Dados.ajustes(&"combate") as AjustesCombate)
	_scan.carta_concluida.connect(func(s: ScanDados) -> void: _cartas.append(s))
	_scan.poder_ignorado.connect(func(_p: PoderDados, m: StringName) -> void: _ignorados.append(m))
	_cam._process(0.0)


func after_test() -> void:
	if is_instance_valid(_mundo):
		_mundo.free()


## Põe o centro mirado da criatura no raio do visor, a `dist` m do explorador (desvio lateral opcional).
func _posicionar(dist: float, lateral := 0.0) -> void:
	var r := _cam.raio_visor()
	var o: Vector3 = r["origem"]
	var d: Vector3 = r["direcao"]
	var oe := o - _expl.global_position
	var b := d.dot(oe)
	var t := -b + sqrt(b * b - (oe.length_squared() - dist * dist))
	var p := o + d * t + _cam.global_transform.basis.x * lateral
	_c.global_position = p - Vector3.UP * _aj.altura_mira


func _passos(n: int, mirando: bool, escaneando: bool) -> void:
	for i in n:
		_scan.passo(PASSO, mirando, escaneando)


func _marcar() -> void:
	_posicionar(20.0)
	_passos(80, true, true)
	assert_object(_scan.marcada).is_same(_c)


func _p(i: int) -> PoderDados:
	return _c.especie.poderes_assinatura[i]


func test_roda_na_prioridade_do_scan() -> void:
	assert_int(_scan.process_priority).is_equal(Prioridades.SCAN)
	assert_int(_scan.process_physics_priority).is_equal(Prioridades.SCAN)


func test_marca_a_20m_em_1_2s() -> void:
	_posicionar(20.0)
	_passos(70, true, true)
	assert_object(_scan.marcada).is_null()
	assert_str(_scan.estado_marcacao()).is_equal(Scan.MARCANDO)
	_passos(4, true, true)
	assert_object(_scan.marcada).is_same(_c)
	assert_str(_scan.estado_marcacao()).is_equal(Scan.MARCADA)


func test_a_35m_a_barra_nao_enche() -> void:
	_posicionar(35.0)
	_passos(120, true, true)
	assert_float(_scan.progresso).is_equal(0.0)
	assert_object(_scan.marcada).is_null()


func test_escanear_sem_mirar_nao_enche() -> void:
	_posicionar(20.0)
	_passos(120, false, true)
	assert_float(_scan.progresso).is_equal(0.0)


func test_barra_cai_fora_do_visor_e_volta_a_encher() -> void:
	_posicionar(20.0)
	_passos(48, true, true)
	assert_float(_scan.progresso).is_equal_approx(0.667, 0.01)
	_posicionar(20.0, 16.0)  # fora do visor (12°) e da assistência (20°)
	_passos(24, true, true)
	assert_float(_scan.progresso).is_equal_approx(0.47, 0.02)
	_posicionar(20.0)
	_passos(40, true, true)
	assert_object(_scan.marcada).is_same(_c)


func test_soltar_a_mira_esvazia_devagar() -> void:
	_posicionar(20.0)
	_passos(48, true, true)
	_passos(24, false, true)
	assert_float(_scan.progresso).is_equal_approx(0.47, 0.02)


func test_acompanha_sem_mirar_interrompido_conta_e_so_uma_vez() -> void:
	_marcar()
	_passos(5, false, false)
	_c.executor.usar(_p(0), _c.global_position)
	_c.executor.interromper()
	assert_array(_scan.registrados()).is_equal([_p(0)])
	_c.poder_anunciado.emit(_p(0), _c)
	assert_array(_scan.registrados()).is_equal([_p(0)])
	assert_array(_ignorados).contains([RegrasScan.JA_REGISTRADO])


func test_fora_da_tela_nao_registra() -> void:
	_marcar()
	_c.global_position = _expl.global_position + _cam.global_transform.basis.z * 20.0
	_c.poder_anunciado.emit(_p(0), _c)
	assert_array(_scan.registrados()).is_empty()
	assert_array(_ignorados).is_equal([RegrasScan.FORA_DA_TELA])


func test_poder_antes_de_marcar_nao_conta() -> void:
	_posicionar(20.0)
	_passos(30, true, true)
	_c.poder_anunciado.emit(_p(0), _c)
	assert_array(_scan.registrados()).is_empty()
	assert_array(_ignorados).is_equal([RegrasScan.NAO_MARCADA])


func test_perde_a_marca_a_40m_em_5s_e_mantem_os_poderes() -> void:
	_marcar()
	_c.poder_anunciado.emit(_p(0), _c)
	_posicionar(40.0)
	_passos(290, false, false)
	assert_object(_scan.marcada).is_same(_c)
	_passos(15, false, false)
	assert_object(_scan.marcada).is_null()
	assert_array(_scan.registrados()).is_equal([_p(0)])


func test_conclui_uma_unica_scan_dados_no_fim_do_quadro() -> void:
	_marcar()
	_c.poder_anunciado.emit(_p(0), _c)
	_c.poder_anunciado.emit(_p(1), _c)
	assert_array(_cartas).is_empty()
	await get_tree().process_frame
	assert_int(_cartas.size()).is_equal(1)
	var s := _cartas[0] as ScanDados
	assert_str(s.especie_id).is_equal("fumarel")
	assert_str(s.estado).is_equal("normal")
	assert_int(s.agilidade).is_equal(_c.especie.agilidade)
	assert_int(s.energia).is_equal(_c.especie.energia)
	assert_array(s.tracos).is_empty()
	# O mesmo scan não gera 2 cartas: a marca acabou e um novo anúncio não conta.
	_c.poder_anunciado.emit(_p(1), _c)
	_scan.concluir_pendente()
	await get_tree().process_frame
	assert_int(_cartas.size()).is_equal(1)
	assert_object(_scan.marcada).is_null()


func test_sair_de_cena_zera_o_progresso() -> void:
	_marcar()
	_c.poder_anunciado.emit(_p(0), _c)
	_c.saiu_de_cena.emit(_c)
	assert_object(_scan.marcada).is_null()
	assert_array(_scan.registrados()).is_empty()
	assert_float(_scan.progresso).is_equal(0.0)


func test_regiao_liga_carta_concluida_ao_jogo() -> void:
	var regiao := (load("res://cenas/regiao_cinza.tscn") as PackedScene).instantiate() as Regiao
	add_child(regiao)
	var antes := Jogo.estado.colecao.scans.size()
	var pend := Jogo.estado.cartas_novas_pendentes.size()
	var s := ScanDados.new()
	s.especie_id = &"fumarel"
	regiao.scan.carta_concluida.emit(s)
	assert_int(Jogo.estado.colecao.scans.size()).is_equal(antes + 1)
	var guardada := Jogo.estado.colecao.scans[antes] as ScanDados
	assert_bool(guardada.nova).is_true()
	assert_int(regiao.scan.process_priority).is_equal(Prioridades.SCAN)
	assert_object(regiao.scan.camera).is_same(regiao.camera)
	Jogo.estado.colecao.scans.resize(antes)
	Jogo.estado.cartas_novas_pendentes.resize(pend)
	regiao.free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _angulo_mira() -> float:
	var r := _cam.raio_visor()
	var alvo := _c.global_position + Vector3.UP * _aj.altura_mira - (r["origem"] as Vector3)
	return rad_to_deg((r["direcao"] as Vector3).angle_to(alvo))


## AC 11: mirando e segurando Escanear, a câmera puxa a mira para a criatura (até 20°) e a barra enche.
func test_assistencia_puxa_a_mira_e_a_barra_enche() -> void:
	_posicionar(20.0, 20.0 * tan(deg_to_rad(20.0)))
	var antes := _angulo_mira()
	assert_float(antes).is_greater(_aj.angulo_visor)
	assert_float(antes).is_less(_aj.angulo_assist)
	_passos(30, true, true)
	assert_float(_angulo_mira()).is_less(antes)
	_passos(150, true, true)
	assert_object(_scan.marcada).is_same(_c)


func test_assistencia_nao_puxa_fora_do_angulo_nem_sem_escanear() -> void:
	_posicionar(20.0, 20.0 * tan(deg_to_rad(40.0)))
	var yaw := _cam.yaw
	var pitch := _cam.pitch
	_passos(30, true, true)
	assert_float(_cam.yaw).is_equal(yaw)
	assert_float(_cam.pitch).is_equal(pitch)
	_posicionar(20.0, 20.0 * tan(deg_to_rad(15.0)))
	_passos(30, true, false)
	assert_float(_cam.yaw).is_equal(yaw)
