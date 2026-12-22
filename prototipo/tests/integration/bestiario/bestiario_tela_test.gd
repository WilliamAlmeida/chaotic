extends GdUnitTestSuite
## Bestiário (plano de finalização v1, F3): a tela aberta com coleção de fábrica nos três estados (jogo novo, parcial e
## completa), operada só com o controle (D-pad, B), com o detalhe acompanhando o foco e o layout estável. Também confere
## que a tela é só leitura (não mexe no jogo) e que o habitat ao fundo acompanha a espécie em foco.

const CENA := "res://cenas/ui/bestiario/bestiario.tscn"
const ANCIAS_TODAS: Array[StringName] = [&"Cinzas_Braseonte_Ancio", &"Mares_Abissarca_Ancia"]

var _telas: Array[Node] = []


func before_test() -> void:
	Jogo.novo_jogo(5)


func after_test() -> void:
	for t in _telas:
		if is_instance_valid(t):
			t.free()
	_telas.clear()
	Jogo.novo_jogo(0)


func _abrir(colecao: Colecao = null, ancias: Array[StringName] = [], foco: StringName = &"") -> TelaBestiario:
	var tela := (load(CENA) as PackedScene).instantiate() as TelaBestiario
	tela.usar_mouse = false
	add_child(tela)
	_telas.append(tela)
	tela.abrir(colecao, ancias, foco)
	return tela


func _colecao(especies: Array[StringName], registrar_poderes := true) -> Colecao:
	var c := Colecao.new()
	for id: StringName in especies:
		var m := Dados.monstro(id)
		var s := ConfigLutador.scan_da_especie(m)
		s.tracos = [&"dia", &"limpo", RegrasBestiario.REGIAO_DA_FACCAO.get(StringName(m.faccao.id), &"bosque")] as Array[StringName]
		c.scans.append(s)
		if registrar_poderes:
			for p: PoderDados in m.poderes_assinatura:
				c.poderes_registrados.append(StringName(p.id))
	return c


func _todas() -> Colecao:
	var ids: Array[StringName] = []
	for id: String in Dados.monstros:
		ids.append(StringName(id))
	return _colecao(ids)


## O estado do jogo como texto, sem o relógio de tempo de jogo (ele corre sozinho, não é a tela que mexe nele).
func _foto_do_estado() -> String:
	var re := RegEx.create_from_string("\"tempo_jogo\":[^,]*,")
	return re.sub(var_to_str(Jogo.estado), "")


func _acao(nome: StringName) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = nome
	ev.pressed = true
	return ev


func _foco() -> Control:
	return get_viewport().gui_get_focus_owner()


func _layout() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


# --- Os três estados de coleção -------------------------------------------------------------------------------

func test_jogo_novo_mostra_as_15_especies_como_desconhecidas() -> void:
	var tela := _abrir()
	await _layout()
	assert_int(tela.cartoes().size()).is_equal(15)
	assert_str(tela.texto_contador()).is_equal("0 de 15 espécies")
	assert_str(tela.texto_ancias()).is_equal("Anciãs 0 de 2")
	for c: CartaoEspecie in tela.cartoes():
		assert_str(c.nome_mostrado()).is_equal("???")
	var info := tela.painel().linhas_info()
	assert_str(info[0]).starts_with("Pista:")
	assert_str(info[1]).is_equal("???")
	for l: Dictionary in tela.painel().linhas_habilidades():
		assert_bool(l["registrada"]).is_false()
		assert_str(l["nome"]).is_equal("???")


func test_colecao_parcial_mostra_nome_so_das_escaneadas() -> void:
	var tela := _abrir(_colecao([&"fumarel", &"velamar", &"sirocal"] as Array[StringName]), [&"Mares_Abissarca_Ancia"] as Array[StringName])
	await _layout()
	assert_str(tela.texto_contador()).is_equal("3 de 15 espécies")
	assert_str(tela.texto_ancias()).is_equal("Anciãs 1 de 2")
	assert_str(tela.cartao(&"fumarel").nome_mostrado()).is_equal("Fumarel")
	assert_str(tela.cartao(&"velamar").nome_mostrado()).is_equal("Velamar")
	assert_str(tela.cartao(&"craguil").nome_mostrado()).is_equal("???")
	# Pirocanto não foi escaneada: nem o nome nem os elementos vazam pelo detalhe.
	tela.cartao(&"pirocanto").grab_focus()
	assert_str(tela.especie_mostrada()).is_equal("pirocanto")
	assert_str((tela.painel().get_node("%Nome") as Label).text).is_equal("???")
	assert_str((tela.painel().get_node("%Estado") as Label).text).is_equal("NÃO ESCANEADA")


func test_detalhe_da_escaneada_mostra_onde_quando_e_habilidades() -> void:
	var tela := _abrir(_colecao([&"fumarel"] as Array[StringName]), [] as Array[StringName], &"fumarel")
	await _layout()
	assert_str(tela.especie_mostrada()).is_equal("fumarel")
	assert_str((tela.painel().get_node("%Nome") as Label).text).is_equal("Fumarel")
	var info := tela.painel().linhas_info()
	assert_str(info[0]).contains("Cinza")
	assert_str(info[1]).is_equal("Noite")
	assert_str(info[2]).is_equal("Limpo e névoa")
	var habilidades := tela.painel().linhas_habilidades()
	assert_int(habilidades.size()).is_equal(2)
	assert_str(habilidades[0]["nome"]).is_equal("Garra Cinzenta")
	assert_bool(habilidades[1]["registrada"]).is_true()


func test_habilidade_nao_registrada_fica_escondida() -> void:
	var colecao := _colecao([&"fumarel"] as Array[StringName], false)
	colecao.poderes_registrados.append(StringName(Dados.monstro(&"fumarel").poderes_assinatura[0].id))
	var tela := _abrir(colecao, [] as Array[StringName], &"fumarel")
	await _layout()
	var h := tela.painel().linhas_habilidades()
	assert_bool(h[0]["registrada"]).is_true()
	assert_str(h[1]["nome"]).is_equal("???")
	assert_str(h[1]["detalhe"]).is_equal("Ainda não registrada")


func test_colecao_completa_mostra_as_15_e_as_duas_ancias() -> void:
	var tela := _abrir(_todas(), ANCIAS_TODAS)
	await _layout()
	assert_str(tela.texto_contador()).starts_with("Coleção completa")
	assert_str(tela.texto_ancias()).is_equal("Anciãs 2 de 2")
	for c: CartaoEspecie in tela.cartoes():
		assert_str(c.nome_mostrado()).is_not_equal("???")
	var regioes := tela.regioes().textos()
	assert_int(regioes.size()).is_equal(5)
	assert_str(regioes[1]).ends_with("5 de 5")


func test_abrir_antes_de_entrar_na_arvore_funciona() -> void:
	var tela := (load(CENA) as PackedScene).instantiate() as TelaBestiario
	tela.usar_mouse = false
	_telas.append(tela)
	tela.abrir(_colecao([&"craguil"] as Array[StringName]))
	add_child(tela)
	await _layout()
	assert_int(tela.cartoes().size()).is_equal(15)
	assert_str(tela.cartao(&"craguil").nome_mostrado()).is_equal("Craguil")


func test_so_le_o_jogo_e_nao_grava_nada() -> void:
	Jogo.registrar_scan(ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel")))
	var antes := _foto_do_estado()
	var tela := _abrir()
	await _layout()
	assert_str(tela.texto_contador()).is_equal("1 de 15 espécies")
	assert_str(tela.cartao(&"fumarel").nome_mostrado()).is_equal("Fumarel")
	tela.cartao(&"craguil").grab_focus()
	tela.fechar()
	assert_str(_foto_do_estado()).is_equal(antes)


# --- Só no controle -------------------------------------------------------------------------------------------

func test_abre_com_o_foco_no_primeiro_cartao() -> void:
	var tela := _abrir()
	await _layout()
	assert_object(_foco()).is_same(tela.cartoes()[0])


func test_abre_com_o_foco_na_especie_pedida() -> void:
	var tela := _abrir(_todas(), ANCIAS_TODAS, &"velamar")
	await _layout()
	assert_object(_foco()).is_same(tela.cartao(&"velamar"))
	assert_str(tela.especie_mostrada()).is_equal("velamar")


func test_dpad_anda_pela_grade_e_o_detalhe_acompanha_o_foco() -> void:
	var tela := _abrir(_todas(), ANCIAS_TODAS)
	await _layout()
	var primeiro := tela.cartoes()[0]
	assert_object(_foco()).is_same(primeiro)
	get_viewport().push_input(_acao(&"ui_right"))
	assert_object(_foco()).is_same(tela.cartoes()[1])
	assert_str(tela.especie_mostrada()).is_equal(String(tela.entradas()[1].id))
	get_viewport().push_input(_acao(&"ui_down"))
	assert_object(_foco()).is_same(tela.cartoes()[6])
	assert_str(tela.especie_mostrada()).is_equal(String(tela.entradas()[6].id))
	get_viewport().push_input(_acao(&"ui_left"))
	assert_object(_foco()).is_same(tela.cartoes()[5])
	get_viewport().push_input(_acao(&"ui_up"))
	assert_object(_foco()).is_same(primeiro)


func test_as_pontas_da_grade_dao_a_volta() -> void:
	var tela := _abrir()
	await _layout()
	var c := tela.cartoes()
	get_viewport().push_input(_acao(&"ui_left"))
	assert_object(_foco()).is_same(c[4])
	get_viewport().push_input(_acao(&"ui_right"))
	assert_object(_foco()).is_same(c[0])
	get_viewport().push_input(_acao(&"ui_up"))
	assert_object(_foco()).is_same(c[10])


func test_descendo_da_ultima_linha_chega_no_voltar_e_sobe_de_volta() -> void:
	var tela := _abrir()
	await _layout()
	tela.cartoes()[12].grab_focus()
	get_viewport().push_input(_acao(&"ui_down"))
	assert_object(_foco()).is_same(tela.botao_voltar())
	get_viewport().push_input(_acao(&"ui_up"))
	assert_object(_foco()).is_same(tela.cartoes()[12])


func test_b_e_o_botao_voltar_fecham() -> void:
	var tela := _abrir()
	await _layout()
	var pedidos: Array[int] = []
	tela.fechado.connect(func() -> void: pedidos.append(1))
	tela._unhandled_input(_acao(&"ui_cancel"))
	assert_array(pedidos).has_size(1)
	tela.botao_voltar().pressed.emit()
	assert_array(pedidos).has_size(2)


func test_voltar_sem_tag_fixa_do_b_e_os_cartoes_nao_tem_tag_de_a() -> void:
	var tela := _abrir()
	await _layout()
	# Sem a tag fixa do B/Esc (pedido de 2026-12-22); o B continua fechando (teste acima).
	assert_object(tela.botao_voltar().get_node_or_null("Glifo")).is_null()
	# Nenhum cartão tem filho de glifo; e o A num cartão não faz nada (nem fecha nem troca o detalhe).
	for c: CartaoEspecie in tela.cartoes():
		assert_int(c.get_child_count()).is_equal(0)
	var fechou: Array[int] = []
	tela.fechado.connect(func() -> void: fechou.append(1))
	var mostrada := tela.especie_mostrada()
	get_viewport().push_input(_acao(&"ui_accept"))
	assert_array(fechou).is_empty()
	assert_str(tela.especie_mostrada()).is_equal(mostrada)


func test_foco_perdido_volta_pelo_foco_inicial() -> void:
	var tela := _abrir(_todas(), ANCIAS_TODAS, &"nacarim")
	await _layout()
	_foco().release_focus()
	assert_object(_foco()).is_null()
	assert_bool(tela.is_in_group(Fluxo.GRUPO_FOCO)).is_true()
	tela.foco_inicial()
	assert_object(_foco()).is_same(tela.cartao(&"nacarim"))


# --- Layout estável e legibilidade ----------------------------------------------------------------------------

func test_painel_nao_muda_de_tamanho_nem_de_lugar_entre_especies() -> void:
	var tela := _abrir(_colecao([&"fumarel", &"velamar"] as Array[StringName]), [] as Array[StringName], &"fumarel")
	await _layout()
	var painel := tela.painel()
	var nos := ["%Nome", "%Info", "%Habilidades", "%Textos", "%Agilidade", "%Vida"]
	var referencia := {}
	for n: String in nos:
		var c := painel.get_node(n) as Control
		referencia[n] = Rect2(c.global_position, c.size)
	referencia["painel"] = Rect2(painel.global_position, painel.size)
	# Escaneada diferente, e uma não escaneada.
	for id: StringName in [&"velamar", &"craguil", &"abissarca"]:
		tela.cartao(id).grab_focus()
		await _layout()
		assert_that(Rect2(painel.global_position, painel.size)).is_equal(referencia["painel"])
		for n: String in nos:
			var c := painel.get_node(n) as Control
			assert_that(Rect2(c.global_position, c.size)).is_equal(referencia[n])


func test_grade_nao_muda_de_lugar_ao_trocar_o_foco() -> void:
	var tela := _abrir(_colecao([&"fumarel"] as Array[StringName]))
	await _layout()
	var antes: Array[Rect2] = []
	for c: CartaoEspecie in tela.cartoes():
		antes.append(Rect2(c.global_position, c.size))
	tela.cartao(&"sirocal").grab_focus()
	await _layout()
	for i: int in tela.cartoes().size():
		var c := tela.cartoes()[i]
		assert_that(Rect2(c.global_position, c.size)).is_equal(antes[i])


func test_textos_de_apoio_tem_no_minimo_18_px() -> void:
	var tela := _abrir(_todas(), ANCIAS_TODAS)
	await _layout()
	var pequenos: Array[String] = []
	_procurar_fontes_pequenas(tela, pequenos)
	assert_array(pequenos).is_empty()


func _procurar_fontes_pequenas(no: Node, achados: Array[String]) -> void:
	var rotulo := no as Label
	if rotulo != null and rotulo.get_theme_font_size(&"font_size") < 18:
		achados.append("%s (%d px)" % [rotulo.name, rotulo.get_theme_font_size(&"font_size")])
	for filho: Node in no.get_children():
		_procurar_fontes_pequenas(filho, achados)


# --- Habitat ao fundo ------------------------------------------------------------------------------------------

func test_habitat_segue_o_foco_e_esconde_a_nao_escaneada() -> void:
	# A espécie em foco aparece na região dela; sem scan, só o vulto. Fechar desliga o 3D.
	var tela := _abrir(_colecao([&"fumarel"] as Array[StringName]), [] as Array[StringName], &"fumarel")
	await _layout()
	assert_dict(tela.habitat().pedido()).is_equal({"especie": &"fumarel", "silhueta": false, "local": "caldeira_rubra"})
	tela.cartao(&"velamar").grab_focus()
	assert_dict(tela.habitat().pedido()).is_equal({"especie": &"velamar", "silhueta": true, "local": "terraco_mares"})
	assert_bool(tela.habitat().ativo()).is_true()
	tela.fechar()
	assert_bool(tela.habitat().ativo()).is_false()


func test_toda_regiao_tem_um_cenario_para_o_habitat() -> void:
	for id: StringName in RegrasViagem.REGIOES:
		assert_bool(HabitatEspecie.LOCAL_DA_REGIAO.has(id)).override_failure_message(String(id)).is_true()
		assert_bool(ResourceLoader.exists("res://dados/locais/%s.tres" % HabitatEspecie.LOCAL_DA_REGIAO.get(id, ""))) \
				.is_true()


func test_painel_da_especie_nao_muda_de_tamanho_ao_trocar_de_especie() -> void:
	# Pedido de 2026-12-22: com só o Craguil escaneado, passar do vizinho não escaneado para ele mudava a altura do
	# painel (o texto da descrição e da passiva empurrava). O bloco de texto agora tem altura fixa e rola.
	var tela := _abrir(_todas())
	get_window().size = Vector2i(1280, 720)
	await _layout()
	var tamanho := Vector2.ZERO
	for c: CartaoEspecie in tela.cartoes():
		c.grab_focus()
		await _layout()
		if tamanho == Vector2.ZERO:
			tamanho = tela.painel().size
		assert_vector(tela.painel().size).override_failure_message("o painel mudou de tamanho em %s" % c.name) \
				.is_equal(tamanho)
	var so_craguil := _abrir(_colecao([&"craguil"]))
	await _layout()
	var antes := Vector2.ZERO
	for c: CartaoEspecie in so_craguil.cartoes():
		c.grab_focus()
		await _layout()
		if antes == Vector2.ZERO:
			antes = so_craguil.painel().size
		assert_vector(so_craguil.painel().size).is_equal(antes)
