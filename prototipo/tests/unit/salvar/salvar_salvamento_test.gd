extends GdUnitTestSuite
## Salvamento e SalvamentoCodec (salvar-e-carregar.md, AC 1–7): ida e volta do estado completo, campo faltando,
## campo a mais, tipo errado, versão antiga, versão desconhecida e arquivo corrompido. Cada teste usa o próprio
## arquivo em user:// e apaga tudo o que criou; o save real (Salvamento.CAMINHO_PADRAO) nunca é tocado.

const Fabrica := preload("res://tests/unit/salvar/fabrica_estado.gd")
const EstadoComCampoNovo := preload("res://tests/unit/salvar/estado_com_campo_novo.gd")
const PASTA := "user://testes_salvar"

var _caminho := ""
var _guardados: Array[String] = []


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PASTA))
	_caminho = PASTA + "/slot_teste.json"
	_guardados.clear()


func after_test() -> void:
	Salvamento.new(_caminho).apagar()
	for c in _guardados:
		if c != "" and FileAccess.file_exists(c):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(c))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PASTA))


func _escrever(texto: String) -> void:
	var f := FileAccess.open(_caminho, FileAccess.WRITE)
	f.store_string(texto)
	f.close()


func _arquivo(estado: Dictionary, versao: int = Salvamento.VERSAO) -> String:
	return JSON.stringify({"formato": Salvamento.FORMATO, "versao": versao, "estado": estado}, "\t", false, true)


## JSON do estado completo, já decodificado, para os testes que mexem num campo.
func _dados_completos() -> Dictionary:
	return SalvamentoCodec.new().codificar(Fabrica.completo())


func test_caminho_padrao_fica_em_user() -> void:
	assert_str(Salvamento.CAMINHO_PADRAO).starts_with("user://")
	assert_str(_caminho).is_not_equal(Salvamento.CAMINHO_PADRAO)


func test_ida_e_volta_do_estado_completo_preserva_todos_os_campos() -> void:
	var original := Fabrica.completo()
	var s := Salvamento.new(_caminho)
	assert_int(s.salvar(original)).is_equal(OK)
	assert_bool(s.existe()).is_true()
	assert_bool(FileAccess.file_exists(_caminho + ".tmp")).is_false()
	var lido := s.carregar()
	assert_int(s.status).is_equal(Salvamento.Status.OK)
	assert_object(lido).is_not_null()
	assert_array(Fabrica.diferencas(original, lido)).is_empty()
	assert_array(s.avisos).is_empty()
	# Valores que o JSON perderia sem cuidado: inteiro acima de 2^53 e float com todas as casas.
	assert_int(lido.semente_mundo).is_equal(Fabrica.SEMENTE_GRANDE)
	assert_float(lido.tempo_no_periodo).is_equal(Fabrica.TEMPO_NO_PERIODO)
	assert_str(type_string(typeof(lido.ultimo_no))).is_equal("StringName")


func test_ida_e_volta_mantem_o_mesmo_objeto_na_colecao_e_nas_cartas_pendentes() -> void:
	var s := Salvamento.new(_caminho)
	s.salvar(Fabrica.completo())
	var lido := s.carregar()
	assert_object(lido.cartas_novas_pendentes[0]).is_same(lido.colecao.scans[1])
	assert_object(lido.montagens[0].scan).is_not_same(lido.colecao.scans[0])


func test_campo_novo_no_estado_e_salvo_sem_mudar_o_codec() -> void:
	var e: EstadoJogo = EstadoComCampoNovo.new()
	e.set(&"degrau_escada", 3)
	e.set(&"derrotas_por_npc", {&"novato": 2} as Dictionary[StringName, int])
	e.set(&"notas", ["a", "b"] as Array[String])
	e.set(&"cor_favorita", Color(0.25, 0.5, 0.75, 1.0))
	e.set(&"posicao", Vector3(1.5, -2.0, 3.25))
	e.ultimo_no = &"dunas"
	var codec := SalvamentoCodec.new()
	var json := JSON.parse_string(JSON.stringify(codec.codificar(e), "", false, true)) as Dictionary
	var lido: EstadoJogo = EstadoComCampoNovo.new()
	codec.preencher(lido, json)
	assert_array(Fabrica.diferencas(e, lido)).is_empty()
	assert_array(codec.avisos).is_empty()


func test_campo_faltando_no_arquivo_fica_com_o_padrao() -> void:
	var dados := _dados_completos()
	dados.erase("periodo")
	dados.erase("viradas")
	(dados["colecao"] as Dictionary).erase("chaves")
	_escrever(_arquivo(dados))
	var s := Salvamento.new(_caminho)
	var lido := s.carregar()
	assert_int(s.status).is_equal(Salvamento.Status.OK)
	var padrao := EstadoJogo.new()
	assert_str(String(lido.periodo)).is_equal(String(padrao.periodo))
	assert_int(lido.viradas).is_equal(padrao.viradas)
	assert_array(lido.colecao.chaves).is_empty()
	# O resto veio do arquivo.
	assert_int(lido.colecao.scans.size()).is_equal(2)
	assert_str(String(lido.ultimo_no)).is_equal("rocha")


func test_campo_a_mais_no_arquivo_e_ignorado() -> void:
	var dados := _dados_completos()
	dados["campo_do_futuro"] = 5
	(dados["colecao"] as Dictionary)["bolsa"] = ["x"]
	_escrever(_arquivo(dados))
	var s := Salvamento.new(_caminho)
	var lido := s.carregar()
	assert_int(s.status).is_equal(Salvamento.Status.OK)
	assert_array(Fabrica.diferencas(Fabrica.completo(), lido)).is_empty()
	assert_int(s.avisos.size()).is_equal(2)


func test_valor_de_tipo_errado_fica_com_o_padrao_e_o_resto_carrega() -> void:
	var dados := _dados_completos()
	dados["viradas"] = "muitas"
	dados["npcs_vencidos"] = [1, "novato"]
	_escrever(_arquivo(dados))
	var s := Salvamento.new(_caminho)
	var lido := s.carregar()
	assert_int(s.status).is_equal(Salvamento.Status.OK)
	assert_int(lido.viradas).is_equal(0)
	assert_array(lido.npcs_vencidos).contains_exactly([&"novato"])
	assert_int(lido.colecao.scans.size()).is_equal(2)
	assert_array(s.avisos).is_not_empty()


func test_arquivo_nao_cria_objeto_fora_da_declaracao_nem_carrega_script() -> void:
	var dados := _dados_completos()
	dados["script"] = "res://scripts/jogo.gd"
	dados["historico_climas"] = [
		["dunas", {"$tipo": "Object", "$classe": "Node", "v": {"$id": 99}}],
		["bosque", {"$tipo": "Object", "$classe": "GDScript", "v": {"$id": 98}}],
	]
	_escrever(_arquivo(dados))
	var s := Salvamento.new(_caminho)
	var lido := s.carregar()
	assert_int(s.status).is_equal(Salvamento.Status.OK)
	assert_object(lido.get_script()).is_same(EstadoJogo)
	assert_dict(lido.historico_climas).is_empty()


func test_versao_antiga_passa_pelas_migracoes_em_ordem() -> void:
	var dados := _dados_completos()
	dados.erase("ultimo_no")
	dados["no_final"] = "dunas"
	_escrever(_arquivo(dados, 1))
	var s := Salvamento.new(_caminho)
	s.versao_atual = 3
	var ordem: Array[int] = []
	# v1 -> v2: o campo "no_final" foi renomeado para "ultimo_no".
	s.migracoes[1] = func(d: Dictionary) -> Dictionary:
		ordem.append(1)
		d["estado"]["ultimo_no"] = d["estado"]["no_final"]
		(d["estado"] as Dictionary).erase("no_final")
		return d
	s.migracoes[2] = func(d: Dictionary) -> Dictionary:
		ordem.append(2)
		return d
	var lido := s.carregar()
	assert_int(s.status).is_equal(Salvamento.Status.OK)
	assert_array(ordem).contains_exactly([1, 2])
	assert_str(String(lido.ultimo_no)).is_equal("dunas")
	assert_array(s.avisos).is_empty()


func test_versao_antiga_sem_migracao_carrega_pela_tolerancia() -> void:
	_escrever(_arquivo(_dados_completos(), 1))
	var s := Salvamento.new(_caminho)
	s.versao_atual = 2
	var lido := s.carregar()
	assert_int(s.status).is_equal(Salvamento.Status.OK)
	assert_array(Fabrica.diferencas(Fabrica.completo(), lido)).is_empty()


func test_versao_desconhecida_avisa_e_guarda_o_arquivo_com_outro_nome() -> void:
	var texto := _arquivo(_dados_completos(), Salvamento.VERSAO + 1)
	_escrever(texto)
	var s := Salvamento.new(_caminho)
	var lido := s.carregar()
	_guardados.append(s.arquivo_guardado)
	assert_object(lido).is_null()
	assert_int(s.status).is_equal(Salvamento.Status.VERSAO_DESCONHECIDA)
	assert_bool(s.existe()).is_false()
	assert_str(s.arquivo_guardado).contains("versao-desconhecida")
	assert_str(FileAccess.get_file_as_string(s.arquivo_guardado)).is_equal(texto)
	assert_str(s.mensagem_jogador()).contains(s.arquivo_guardado.get_file())


func test_arquivo_corrompido_avisa_e_guarda_o_arquivo_com_outro_nome() -> void:
	_escrever("{ \"formato\": \"ecos-de-aetheris/salv")
	var s := Salvamento.new(_caminho)
	assert_int(s.verificar()).is_equal(Salvamento.Status.CORROMPIDO)
	_guardados.append(s.arquivo_guardado)
	assert_bool(s.existe()).is_false()
	assert_str(s.arquivo_guardado).contains("corrompido")
	assert_bool(FileAccess.file_exists(s.arquivo_guardado)).is_true()
	assert_str(s.mensagem_jogador()).is_not_empty()
	# Depois de guardado, o slot está livre: não há save, e salvar de novo funciona.
	assert_object(s.carregar()).is_null()
	assert_int(s.status).is_equal(Salvamento.Status.SEM_SAVE)
	assert_int(s.salvar(Fabrica.completo())).is_equal(OK)


func test_json_valido_de_outro_formato_conta_como_corrompido() -> void:
	_escrever("[1, 2, 3]")
	var s := Salvamento.new(_caminho)
	assert_object(s.carregar()).is_null()
	_guardados.append(s.arquivo_guardado)
	assert_int(s.status).is_equal(Salvamento.Status.CORROMPIDO)


func test_sem_arquivo_nao_ha_save() -> void:
	var s := Salvamento.new(_caminho)
	assert_bool(s.existe()).is_false()
	assert_object(s.carregar()).is_null()
	assert_int(s.status).is_equal(Salvamento.Status.SEM_SAVE)
	assert_str(s.mensagem_jogador()).is_empty()


func test_salvar_de_novo_substitui_o_arquivo() -> void:
	var s := Salvamento.new(_caminho)
	var e := Fabrica.completo()
	s.salvar(e)
	e.ultimo_no = &"bosque"
	assert_int(s.salvar(e)).is_equal(OK)
	assert_str(String(s.carregar().ultimo_no)).is_equal("bosque")


# --- v2 -> v3 (plano de finalização v1, H1): rivais conhecidos ------------------------------------------------------

func test_save_v2_com_rival_vencido_carrega_com_ele_conhecido() -> void:
	var dados := _dados_completos()
	dados.erase("npcs_conhecidos")
	dados["npcs_vencidos"] = ["novato", "duelista"]
	_escrever(_arquivo(dados, 2))
	var s := Salvamento.new(_caminho)
	var lido := s.carregar()
	assert_int(s.status).is_equal(Salvamento.Status.OK)
	assert_array(lido.npcs_conhecidos).contains_exactly([&"novato", &"duelista"])
	# Quem não foi vencido continua por encontrar.
	assert_bool(lido.npcs_conhecidos.has(&"andarilha")).is_false()


func test_save_v1_passa_pelas_duas_migracoes_ate_os_conhecidos() -> void:
	var dados := _dados_completos()
	dados.erase("npcs_conhecidos")
	dados.erase("final_visto")
	dados["npcs_vencidos"] = ["novato", "duelista", "mestre"]
	_escrever(_arquivo(dados, 1))
	var s := Salvamento.new(_caminho)
	var lido := s.carregar()
	assert_int(s.status).is_equal(Salvamento.Status.OK)
	assert_bool(lido.final_visto).is_false()
	assert_array(lido.npcs_conhecidos).contains_exactly([&"novato", &"duelista", &"mestre"])


func test_migracao_2_para_3_completa_os_conhecidos_que_o_arquivo_ja_traz() -> void:
	var dados := {"estado": {"npcs_vencidos": ["novato"], "npcs_conhecidos": ["vigia"]}}
	var migrado := Salvamento.migrar_2_para_3(dados)
	assert_array(migrado["estado"]["npcs_conhecidos"]).contains_exactly(["vigia", "novato"])
	# Sem vencidos nem conhecidos, a lista fica vazia (jogo antigo sem vitória).
	var vazio := Salvamento.migrar_2_para_3({"estado": {}})
	assert_array(vazio["estado"]["npcs_conhecidos"]).is_empty()


func test_conhecidos_vao_e_voltam_no_save() -> void:
	var e := Fabrica.completo()
	e.npcs_conhecidos.assign([&"novato", &"vigia"])
	var s := Salvamento.new(_caminho)
	assert_int(s.salvar(e)).is_equal(OK)
	assert_array(s.carregar().npcs_conhecidos).contains_exactly([&"novato", &"vigia"])
