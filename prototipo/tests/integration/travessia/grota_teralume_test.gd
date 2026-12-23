extends GdUnitTestSuite
## Travessia no mundo de Teralume (design/gdd/travessia-e-bloqueios.md, regras 13–19 e AC 3, 5, 7–10; revisão de
## 2026-12-20): a Grota Velha tem o bloqueio obrigatório (espinheiro, Queimar) e os 2 opcionais (rocha do atalho e
## pilastra do mirante, Quebrar); fechada, a malha não chega dentro e o explorador é barrado; Queimar, pela mira, abre
## o espinheiro, a malha liberada leva para dentro e o explorador passa; o aberto persiste ao montar o mundo de novo;
## Quebrar abre o atalho; a pilastra quebrada vira rampa até o mirante, que o pulo comum não alcança.

const CENA := "res://cenas/mundo/teralume.tscn"
const PASSO := 1.0 / 60.0

var _mundo: MundoTeralume
var _travessia: TravessiaTeralume
var _contexto_antes: Entrada.Contexto


func before() -> void:
	_contexto_antes = Entrada.contexto
	Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Jogo.novo_jogo(42)
	_mundo = (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(_mundo)
	_travessia = _mundo.travessia as TravessiaTeralume
	for i in 300:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(_mapa()) != 0:
			break
	await _quadros(10)


func after() -> void:
	_mundo.free()
	Entrada.definir_contexto(_contexto_antes)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Jogo.novo_jogo(0)


func before_test() -> void:
	# Cada teste começa com a Grota fechada, sem ecos e com o eco pronto.
	Jogo.estado.bloqueios_abertos.clear()
	for b: Bloqueio in _travessia.bloqueios():
		b.fechar()
	_mundo.ecos.recarga = 0.0
	_mundo.explorador.zerar_comando()


func _mapa() -> RID:
	return _mundo.get_world_3d().navigation_map


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _no_chao(p: Vector2) -> Vector3:
	return Vector3(p.x, _mundo.altura_chao(p.x, p.y) + 0.05, p.y)


func _equipar(chaves: Array[StringName]) -> void:
	Jogo.definir_chaves(chaves)
	_mundo.ecos.ativo = 0


## Põe o explorador em `de` olhando para `para` (câmera atrás dele) e devolve o yaw.
func _posicionar(de: Vector2, para: Vector2) -> float:
	var d := (para - de).normalized()
	var yaw := atan2(-d.x, -d.y)
	_mundo.explorador.teleportar(Transform3D(Basis(Vector3.UP, yaw), _no_chao(de)))
	_mundo.camera.iniciar_exploracao(_mundo.explorador, yaw)
	_mundo.explorador.yaw_camera = yaw
	return yaw


## Anda para a frente por `segundos`.
func _andar(segundos: float) -> void:
	_mundo.explorador.direcao = Vector2(0, -1)
	await _quadros(int(segundos / PASSO))
	_mundo.explorador.direcao = Vector2.ZERO


## Espera (até 2 s) o mapa sincronizar o atalho aberto e diz se há caminho.
func _espera_caminho(de: Vector3, ate: Vector3) -> bool:
	for i in 120:
		if _chega(de, ate):
			return true
		await get_tree().physics_frame
	return false


func _chega(de: Vector3, ate: Vector3) -> bool:
	var caminho := NavigationServer3D.map_get_path(_mapa(), de, ate, true, 1)
	return caminho.size() > 1 and caminho[caminho.size() - 1].distance_to(ate) < 1.5


func test_mvp_tem_1_obrigatorio_e_2_opcionais_no_bosque_com_alcance_valido() -> void:
	var ids: Array[StringName] = []
	for b: Bloqueio in _travessia.bloqueios():
		# Os segredos das outras regiões (SegredosTeralume) ficam fora da conta do Bosque.
		# E o entulho e o braseiro do Posto são da história: não ficam no caminho, e as criaturas os abrem sozinhas.
		if not b.id_bloqueio in [RegrasPosto.PORTA, RegrasPosto.FOGO] \
				and String(MapaTeralume.regiao_em(b.global_position.x, b.global_position.z)["id"]) == "bosque":
			ids.append(b.id_bloqueio)
		# AC 9 / regra 16: nenhuma peça se vence sem a chave.
		assert_bool(RegrasTravessia.bloqueio_valido(b.dados, b.medida, AjustesTravessia.padrao())) \
				.override_failure_message("%s se vence sem a chave (%.2f m)" % [b.id_bloqueio, b.medida]).is_true()
	assert_array(ids).contains_exactly_in_any_order([TravessiaTeralume.ID_ESPINHEIRO, TravessiaTeralume.ID_ROCHA,
			TravessiaTeralume.ID_MIRANTE])
	# A borda do mirante não se sobe com o pulo comum.
	var mirante := _travessia.bloqueio(TravessiaTeralume.ID_MIRANTE)
	assert_float(mirante.medida).is_greater(AjustesTravessia.padrao().escalada_sem_eco + 0.5)


func test_quem_da_a_chave_do_obrigatorio_vive_no_bosque_antes_da_grota() -> void:
	# Regra 13 / AC 10: uma criatura de Brasa (o Fumarel, que ensina Queimar) mora no Bosque, perto da Clareira, antes
	# da Grota.
	var achou := false
	for c: Criatura in _mundo.lista_criaturas():
		if MapaTeralume.regiao_em(c.origem.x, c.origem.z)["id"] != MapaTeralume.BOSQUE:
			continue
		if RegrasChaves.elemento_da_especie(c.especie) == &"brasa":
			achou = true
			assert_float(Vector2(c.origem.x, c.origem.z).length()).is_less(TravessiaTeralume.GROTA.length())
	assert_bool(achou).is_true()


func test_grota_fechada_nao_tem_caminho_e_barra_o_explorador() -> void:
	var fora := _no_chao(TravessiaTeralume.ponto_boca(TravessiaTeralume.ANG_ENTRADA, TravessiaTeralume.GROTA_RAIO + 4.0))
	var dentro := _no_chao(TravessiaTeralume.GROTA)
	assert_bool(_chega(fora, dentro)).is_false()
	_posicionar(Vector2(fora.x, fora.z), TravessiaTeralume.GROTA)
	await _quadros(2)
	await _andar(3.0)
	var p := _mundo.explorador.global_position
	assert_float(Vector2(p.x, p.z).distance_to(TravessiaTeralume.GROTA)).is_greater(TravessiaTeralume.GROTA_RAIO - 0.5)


func test_eco_de_incendiar_pela_mira_abre_o_espinheiro_e_o_explorador_passa() -> void:
	# Arrange: o eco do Fumarel equipado, o explorador a ~6 m da boca, olhando para ela.
	_equipar([&"brasa"] as Array[StringName])
	var b := _travessia.bloqueio(TravessiaTeralume.ID_ESPINHEIRO)
	var de := TravessiaTeralume.ponto_boca(TravessiaTeralume.ANG_ENTRADA, TravessiaTeralume.GROTA_RAIO + 6.0)
	_posicionar(de, TravessiaTeralume.GROTA)
	await _quadros(20)
	# A mira pega o bloqueio e o ícone fica verde (AC 7).
	assert_object(_mundo.ecos.alvo).is_same(b)
	assert_that(_mundo.hud_exploracao.cor_icone_bloqueio()).is_equal(HudExploracao.VERDE)
	# Act: usa o eco pela mira (tocar Eco).
	var r := _mundo.ecos.usar()
	await _quadros(12)
	# Assert: abriu, gravou e a malha liberada leva para dentro.
	assert_str(String(r)).is_equal(String(RegrasTravessia.ABRIU))
	assert_bool(b.aberto).is_true()
	assert_array(Jogo.estado.bloqueios_abertos).contains([TravessiaTeralume.ID_ESPINHEIRO])
	var fora := _no_chao(TravessiaTeralume.ponto_boca(TravessiaTeralume.ANG_ENTRADA, TravessiaTeralume.GROTA_RAIO + 4.0))
	assert_bool(await _espera_caminho(fora, _no_chao(TravessiaTeralume.GROTA))).is_true()
	# E o explorador passa pela boca.
	await _andar(4.0)
	var p := _mundo.explorador.global_position
	assert_float(Vector2(p.x, p.z).distance_to(TravessiaTeralume.GROTA)).is_less(TravessiaTeralume.GROTA_RAIO - 1.5)


func test_sem_eco_que_sirva_o_icone_fica_branco() -> void:
	_equipar([&"tempestade"] as Array[StringName])
	var de := TravessiaTeralume.ponto_boca(TravessiaTeralume.ANG_ENTRADA, TravessiaTeralume.GROTA_RAIO + 6.0)
	_posicionar(de, TravessiaTeralume.GROTA)
	await _quadros(20)
	assert_object(_mundo.ecos.alvo).is_same(_travessia.bloqueio(TravessiaTeralume.ID_ESPINHEIRO))
	assert_that(_mundo.hud_exploracao.cor_icone_bloqueio()).is_equal(Color.WHITE)


func test_espinheiro_aberto_continua_aberto_ao_montar_o_mundo_de_novo() -> void:
	# AC 4: o estado vem do EstadoJogo (o Salão e a volta montam a cena de novo).
	Jogo.abrir_bloqueio(TravessiaTeralume.ID_ESPINHEIRO)
	var outro := (load(CENA) as PackedScene).instantiate() as MundoTeralume
	add_child(outro)
	var b := outro.travessia.bloqueio(TravessiaTeralume.ID_ESPINHEIRO)
	var aberto := b.aberto
	var rocha_fechada := not outro.travessia.bloqueio(TravessiaTeralume.ID_ROCHA).aberto
	outro.free()
	_mundo.relogio.retomar()
	assert_bool(aberto).is_true()
	assert_bool(rocha_fechada).is_true()


func test_quebrar_abre_a_rocha_do_atalho() -> void:
	_equipar([&"pedra"] as Array[StringName])
	var rocha := _travessia.bloqueio(TravessiaTeralume.ID_ROCHA)
	var dentro := _no_chao(TravessiaTeralume.GROTA)
	var atras := _no_chao(TravessiaTeralume.ponto_boca(TravessiaTeralume.ANG_FUNDO, TravessiaTeralume.GROTA_RAIO + 4.0))
	# O mapa sincroniza o fechamento do before_test no quadro seguinte.
	await _quadros(3)
	assert_bool(_chega(dentro, atras)).is_false()
	var r := _mundo.ecos.usar_no_ponto(rocha.centro(), rocha)
	await _quadros(12)
	assert_str(String(r)).is_equal(String(RegrasTravessia.ABRIU))
	assert_bool(await _espera_caminho(dentro, atras)).is_true()


func test_pilastra_quebrada_vira_rampa_ate_o_mirante_e_o_pulo_comum_nao_sobe() -> void:
	var pe := _travessia.pe_da_borda()
	var meio := _travessia.centro_mesa()
	var de := pe + (pe - meio).normalized() * 1.0
	var topo := _travessia.topo_mesa()
	# Sem chave: pula e anda para a frente, e não sobe.
	_posicionar(de, meio)
	await _quadros(3)
	_mundo.explorador.pulo_pedido = true
	await _andar(1.5)
	assert_float(_mundo.explorador.global_position.y).is_less(topo - 1.0)
	# Com Quebrar: a pilastra tomba e vira rampa; o explorador sobe andando por ela.
	_equipar([&"pedra"] as Array[StringName])
	var pilastra := _travessia.bloqueio(TravessiaTeralume.ID_MIRANTE)
	var fora := (TravessiaTeralume.GROTA - meio).normalized()
	var base := pe + fora * TravessiaTeralume.PILASTRA_RECUO
	_posicionar(base + fora * 1.2, meio)
	await _quadros(3)
	var r := _mundo.ecos.usar_no_ponto(pilastra.centro(), pilastra)
	await get_tree().create_timer(1.6).timeout
	await _andar(3.5)
	await _quadros(30)
	var p := _mundo.explorador.global_position
	assert_str(String(r)).is_equal(String(RegrasTravessia.ABRIU))
	assert_float(p.y).override_failure_message("não subiu: %s" % p).is_greater(topo - 0.3)
	assert_float(Vector2(p.x, p.z).distance_to(meio)).is_less(TravessiaTeralume.MESA_RAIO)
