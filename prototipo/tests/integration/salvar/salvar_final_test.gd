extends GdUnitTestSuite
## Save do final do jogo (plano de finalização v1, F1; salvar-e-carregar.md, regra 11): o estado guarda `final_visto` e
## `tempo_jogo` (versão 2 do arquivo); um save v1, de antes deles, carrega pelo Jogo com o progresso intacto, o final
## ainda por ver e o tempo em 0, e volta a ser gravado como v2. Caminho de teste em user:// (nunca o save real).

const CAMINHO := "user://teste_salvar_final.json"


func before_test() -> void:
	Jogo.novo_jogo(42)
	Jogo.ativar_salvamento(CAMINHO).apagar()


func after_test() -> void:
	if Jogo.salvamento != null:
		Jogo.salvamento.apagar()
	Jogo.salvamento = null
	Jogo.novo_jogo(0)


func _escrever(dados: Dictionary) -> void:
	var f := FileAccess.open(CAMINHO, FileAccess.WRITE)
	f.store_string(JSON.stringify(dados, "\t", false, true))
	f.close()


func _ler() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(CAMINHO)) as Dictionary


## Save v1 como o jogo gravava antes da v1.0: escada de 3 degraus vencida, sem final_visto nem tempo_jogo.
func _save_v1() -> Dictionary:
	var e := EstadoJogo.new()
	e.semente_mundo = 77
	e.ultimo_no = &"central"
	var s := ConfigLutador.scan_da_especie(Dados.monstro(&"fumarel"))
	s.nova = false
	e.colecao.scans.append(s)
	e.colecao.locais.assign([&"central_da_rede", &"caldeira_rubra", &"pedreira_viva", &"terraco_mares"])
	e.npcs_vencidos.assign([&"novato", &"duelista", &"mestre"])
	var estado := SalvamentoCodec.new().codificar(e)
	estado.erase("final_visto")
	estado.erase("tempo_jogo")
	return {"formato": Salvamento.FORMATO, "versao": 1, "salvo_em": "2026-12-12T10:00:00", "estado": estado}


func test_save_v1_carrega_com_o_progresso_e_o_final_por_ver() -> void:
	var v1 := _save_v1()
	assert_bool((v1["estado"] as Dictionary).has("final_visto")).is_false()
	_escrever(v1)
	assert_bool(Jogo.carregar_jogo()).is_true()
	assert_int(Jogo.salvamento.status).is_equal(Salvamento.Status.OK)
	assert_array(Jogo.salvamento.avisos).is_empty()
	assert_array(Jogo.estado.npcs_vencidos).contains_exactly([&"novato", &"duelista", &"mestre"])
	assert_int(Jogo.estado.colecao.scans.size()).is_equal(1)
	assert_bool(Jogo.estado.final_visto).is_false()
	assert_float(Jogo.estado.tempo_jogo).is_equal(0.0)
	# A escada nova não pula degraus: o próximo é a Andarilha, e o final não aparece.
	var ordem := Dados.npcs_em_ordem()
	assert_object(EscadaNpcs.proximo(ordem, Jogo.estado.npcs_vencidos)).is_same(Dados.npc(&"andarilha"))
	assert_bool(RegrasFinal.deve_mostrar_estado(Jogo.estado, ordem)).is_false()


func test_save_v1_regravado_vira_a_versao_atual_com_os_campos_novos() -> void:
	_escrever(_save_v1())
	Jogo.carregar_jogo()
	Jogo.contar_tempo(12.5)
	assert_int(Jogo.salvar_jogo()).is_equal(OK)
	var gravado := _ler()
	assert_int(int(gravado["versao"])).is_equal(Salvamento.VERSAO)
	# v3 desde a H1 (rivais conhecidos): o save v1 passa pelas duas migrações.
	assert_int(Salvamento.VERSAO).is_equal(4)
	assert_bool((gravado["estado"] as Dictionary).get("final_visto")).is_false()
	assert_array((gravado["estado"] as Dictionary).get("npcs_conhecidos")).contains_exactly(
		["novato", "duelista", "mestre"])
	assert_float(float((gravado["estado"] as Dictionary).get("tempo_jogo"))).is_equal(12.5)


func test_migracao_1_para_2_preenche_so_o_que_falta() -> void:
	var dados := {"estado": {"final_visto": true}}
	var migrado := Salvamento.migrar_1_para_2(dados)
	assert_bool(migrado["estado"]["final_visto"]).is_true()
	assert_float(migrado["estado"]["tempo_jogo"]).is_equal(0.0)
	# Sem "estado" a migração não quebra (o carregamento recusa depois, como corrompido).
	assert_dict(Salvamento.migrar_1_para_2({})).is_empty()


func test_ida_e_volta_preserva_final_visto_e_tempo() -> void:
	for npc in Dados.npcs_em_ordem():
		Jogo.registrar_vitoria(npc)
	Jogo.marcar_final_visto()
	Jogo.contar_tempo(3725.25)
	var tempo := Jogo.estado.tempo_jogo
	assert_int(Jogo.salvar_jogo()).is_equal(OK)
	Jogo.novo_jogo(1)
	assert_bool(Jogo.carregar_jogo()).is_true()
	assert_bool(Jogo.estado.final_visto).is_true()
	assert_float(Jogo.estado.tempo_jogo).is_equal(tempo)
	assert_bool(RegrasFinal.deve_mostrar_estado(Jogo.estado, Dados.npcs_em_ordem())).is_false()


func test_save_v2_num_jogo_antigo_e_versao_desconhecida() -> void:
	assert_int(Jogo.salvar_jogo()).is_equal(OK)
	var antigo := Salvamento.new(CAMINHO)
	antigo.versao_atual = 1
	assert_object(antigo.carregar()).is_null()
	assert_int(antigo.status).is_equal(Salvamento.Status.VERSAO_DESCONHECIDA)
	if antigo.arquivo_guardado != "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(antigo.arquivo_guardado))
