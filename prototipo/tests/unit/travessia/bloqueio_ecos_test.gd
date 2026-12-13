extends GdUnitTestSuite
## Bloqueio, Travessia e Ecos sem o mundo (design/gdd/travessia-e-bloqueios.md AC 1–3, 5, 11; poderes-assinatura.md
## regras 14–18, AC 8): o bloqueio abre com o efeito certo e só no 2º uso da alternativa, o eco que não serve gasta a
## recarga e não abre, a recarga é de 3 s, um uso = um estímulo `elemento` no ponto do eco, temporários fecham sozinhos
## e o aberto permanente é gravado no EstadoJogo.

const CENA_BLOQUEIO := preload("res://cenas/mundo/bloqueio.tscn")
const ESPINHEIRO := preload("res://dados/bloqueios/espinheiro_seco.tres")
const ROCHA := preload("res://dados/bloqueios/rocha_rachada.tres")
const NEVOA := preload("res://dados/bloqueios/nevoa_densa.tres")
const PASSO := 1.0 / 60.0

var _raiz: Node3D
var _travessia: Travessia
var _ecos: Ecos
var _aj: AjustesTravessia


func before_test() -> void:
	Jogo.novo_jogo(7)
	_aj = AjustesTravessia.new()
	_raiz = auto_free(Node3D.new())
	add_child(_raiz)
	_travessia = Travessia.new()
	_raiz.add_child(_travessia)
	_ecos = Ecos.new()
	_ecos.usar_entrada = false
	_raiz.add_child(_ecos)


func after_test() -> void:
	Jogo.novo_jogo(0)


func _bloqueio(dados: BloqueioDados, id: StringName, pos: Vector3) -> Bloqueio:
	var b := CENA_BLOQUEIO.instantiate() as Bloqueio
	b.dados = dados
	b.id_bloqueio = id
	b.position = pos
	_travessia.add_child(b)
	_travessia.reunir()
	return b


func _equipar(ids: Array[StringName]) -> void:
	for id: StringName in ids:
		if not Jogo.estado.colecao.poderes_registrados.has(id):
			Jogo.estado.colecao.poderes_registrados.append(id)
	Jogo.definir_ecos(ids)
	var sem: Array[Criatura] = []
	_ecos.configurar(null, null, _travessia, sem, _aj, _raiz)


func test_espinheiro_queima_com_eco_de_incendiar_e_grava_o_aberto() -> void:
	# Arrange
	var b := _bloqueio(ESPINHEIRO, &"teste:espinheiro", Vector3.ZERO)
	_equipar([&"garra_cinzenta"] as Array[StringName])
	# Act
	var r := _ecos.usar_no_ponto(b.centro(), b)
	# Assert (AC 1 e 4)
	assert_str(String(r)).is_equal(String(RegrasTravessia.ABRIU))
	assert_bool(b.aberto).is_true()
	assert_bool(b.link.enabled).is_true()
	assert_int(b.corpo.collision_layer).is_equal(0)
	assert_array(Jogo.estado.bloqueios_abertos).contains([&"teste:espinheiro"])


func test_espinheiro_com_quebrar_abre_so_no_segundo_uso_depois_da_recarga() -> void:
	var b := _bloqueio(ESPINHEIRO, &"teste:espinheiro2", Vector3.ZERO)
	_equipar([&"abalo_de_placas"] as Array[StringName])
	assert_str(String(_ecos.usar_no_ponto(b.centro(), b))).is_equal(String(RegrasTravessia.PARCIAL))
	assert_bool(b.aberto).is_false()
	# Recarga de 3 s: o 2º uso logo depois é recusado.
	assert_str(String(_ecos.usar_no_ponto(b.centro(), b))).is_equal(String(Ecos.RECARREGANDO))
	_ecos.recarga = 0.0
	assert_str(String(_ecos.usar_no_ponto(b.centro(), b))).is_equal(String(RegrasTravessia.ABRIU))
	assert_bool(b.aberto).is_true()


func test_eco_que_nao_serve_gasta_a_recarga_e_nao_abre() -> void:
	# AC 3: incendiar numa rocha rachada → nada abre, a recarga começa e o efeito certo aparece.
	var b := _bloqueio(ROCHA, &"teste:rocha", Vector3.ZERO)
	_equipar([&"garra_cinzenta"] as Array[StringName])
	var certo: Array = []
	_ecos.efeito_certo.connect(func(x: Bloqueio) -> void: certo.append(x))
	var r := _ecos.usar_no_ponto(b.centro(), b)
	assert_str(String(r)).is_equal(String(RegrasTravessia.NAO_SERVE))
	assert_bool(b.aberto).is_false()
	assert_float(_ecos.recarga).is_equal_approx(3.0, 0.001)
	assert_array(certo).contains_exactly([b])
	assert_array(Jogo.estado.bloqueios_abertos).is_empty()


func test_recarga_do_eco_e_3s() -> void:
	# poderes-assinatura.md AC 8: só funciona de novo após 3 s.
	_equipar([&"garra_cinzenta"] as Array[StringName])
	assert_str(String(_ecos.usar_no_ponto(Vector3(0, 0, -5)))).is_equal(String(Ecos.USADO))
	for i: int in int(2.9 / PASSO):
		_ecos._physics_process(PASSO)
	assert_str(String(_ecos.usar_no_ponto(Vector3(0, 0, -5)))).is_equal(String(Ecos.RECARREGANDO))
	for i: int in int(0.2 / PASSO):
		_ecos._physics_process(PASSO)
	assert_str(String(_ecos.usar_no_ponto(Vector3(0, 0, -5)))).is_equal(String(Ecos.USADO))


func test_um_uso_emite_um_estimulo_elemento_no_ponto_do_eco() -> void:
	# A3 / AC 11: abrir o bloqueio emite só o estímulo do eco, do tipo elemento, no ponto do eco.
	var b := _bloqueio(ESPINHEIRO, &"teste:espinheiro3", Vector3(4, 0, 0))
	_equipar([&"garra_cinzenta"] as Array[StringName])
	var emitidos: Array[Estimulo] = []
	_ecos.estimulo_emitido.connect(func(e: Estimulo) -> void: emitidos.append(e))
	var ponto := b.centro()
	_ecos.usar_no_ponto(ponto, b)
	assert_int(emitidos.size()).is_equal(1)
	assert_str(String(emitidos[0].tipo)).is_equal(String(Estimulo.ELEMENTO))
	assert_str(String(emitidos[0].elemento)).is_equal("brasa")
	assert_vector(emitidos[0].posicao).is_equal(ponto)
	assert_bool(emitidos[0].tem_origem).is_false()


func test_sem_eco_equipado_nada_acontece() -> void:
	var vazio: Array[StringName] = []
	_equipar(vazio)
	var avisos: Array = []
	_ecos.sem_eco.connect(func() -> void: avisos.append(true))
	assert_str(String(_ecos.usar_no_ponto(Vector3.ZERO))).is_equal(String(Ecos.SEM_ECO))
	assert_int(avisos.size()).is_equal(1)
	assert_float(_ecos.recarga).is_equal(0.0)


func test_equipar_ate_3_ecos_e_trocar_o_ativo() -> void:
	_equipar([&"garra_cinzenta", &"abalo_de_placas", &"rasante", &"pilar_erguido"] as Array[StringName])
	assert_int(_ecos.equipados().size()).is_equal(3)
	assert_str(_ecos.poder_ativo().id).is_equal("garra_cinzenta")
	_ecos.trocar_proximo()
	assert_str(_ecos.poder_ativo().id).is_equal("abalo_de_placas")
	_ecos.trocar_para(2)
	assert_str(_ecos.poder_ativo().id).is_equal("rasante")
	assert_array(_ecos.efeitos_equipados()).contains([&"incendiar", &"quebrar", &"soprar", &"planar"])


func test_eco_nao_equipa_habilidade_nao_registrada() -> void:
	Jogo.definir_ecos([&"garra_cinzenta"] as Array[StringName])
	assert_array(Jogo.estado.colecao.ecos).is_empty()


func test_aberto_gravado_e_restaurado_ao_reunir() -> void:
	# AC 4: espinheiro queimado continua queimado ao voltar (a Região é montada de novo).
	Jogo.abrir_bloqueio(&"teste:gravado")
	var b := _bloqueio(ESPINHEIRO, &"teste:gravado", Vector3.ZERO)
	assert_bool(b.aberto).is_true()
	assert_bool(b.visual.visible).is_false()


func test_nevoa_soprada_volta_a_fechar_em_30s_e_nao_e_gravada() -> void:
	var b := _bloqueio(NEVOA, &"teste:nevoa", Vector3.ZERO)
	assert_str(String(b.receber_efeito(&"soprar"))).is_equal(String(RegrasTravessia.ABRIU))
	b.passo(29.5)
	assert_bool(b.aberto).is_true()
	b.passo(0.6)
	assert_bool(b.aberto).is_false()
	assert_array(Jogo.estado.bloqueios_abertos).is_empty()


func test_ponte_some_em_8s() -> void:
	# AC 5
	var ponte := EstruturaEco.ponte(Vector3.ZERO, Vector3(0, 0, -6), 1.6, 8.0)
	_raiz.add_child(ponte)
	assert_bool(ponte.passo(7.9)).is_false()
	assert_bool(ponte.passo(0.2)).is_true()


func test_habilidade_de_criatura_de_brasa_queima_o_espinheiro_sem_estimulo() -> void:
	# AC 10 / regra 12: a habilidade da criatura aplica o uso de terreno; o caminho abre e fica gravado.
	var b := _bloqueio(ESPINHEIRO, &"teste:criatura", Vector3.ZERO)
	var emitidos: Array = []
	_ecos.estimulo_emitido.connect(func(e: Estimulo) -> void: emitidos.append(e))
	var r := _travessia.aplicar_habilidade_de_criatura(Dados.poder(&"rajada_de_fagulhas"), Vector3(0.5, 0, 0))
	assert_str(String(r.get(b, &""))).is_equal(String(RegrasTravessia.ABRIU))
	assert_array(Jogo.estado.bloqueios_abertos).contains([&"teste:criatura"])
	assert_array(emitidos).is_empty()


func test_efeito_longe_do_bloqueio_nao_abre() -> void:
	# Edge Case: eco além do alcance acontece no limite; o bloqueio longe do ponto não recebe.
	var b := _bloqueio(ESPINHEIRO, &"teste:longe", Vector3(0, 0, -20))
	_equipar([&"garra_cinzenta"] as Array[StringName])
	_ecos.usar_no_ponto(Vector3(0, 0, -12))
	assert_bool(b.aberto).is_false()


func test_com_atraso_o_estado_muda_na_hora_e_a_colisao_so_quando_o_eco_chega() -> void:
	# Melhorias P2: o bloqueio abre junto com o impacto do projétil, não no disparo.
	var b := _bloqueio(ESPINHEIRO, &"teste:espinheiro_atraso", Vector3.ZERO)
	var camada := b.corpo.collision_layer
	var r := b.receber_efeito(&"incendiar", 0.2)
	assert_str(String(r)).is_equal(String(RegrasTravessia.ABRIU))
	assert_bool(b.aberto).is_true()
	assert_int(b.corpo.collision_layer).is_equal(camada)
	await await_millis(300)
	assert_int(b.corpo.collision_layer).is_equal(0)
	assert_bool(b.link.enabled).is_true()
