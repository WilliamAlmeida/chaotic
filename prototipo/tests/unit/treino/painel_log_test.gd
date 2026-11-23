extends GdUnitTestSuite
## Painel do log da Sala de Treino (PainelLog): cada linha do LogCombate vira BBCode com quem agiu colorido, os
## números em destaque e, nos acertos, o dano total grande com só as parcelas que contaram. A faixa de teclas
## substitui o botão Reiniciar.

const ACERTO := "[  10.3 s] Oponente (Cindravil) — acertou Salto Miragem em Você (Fumarel): base 9,0 + elemento 6,0 + crítico 0,0 + condição 5,0 − escudo 0,0 = 20,0"


func test_formatar_pinta_voce_e_oponente_de_cores_diferentes() -> void:
	var voce := PainelLog.formatar("[   1.0 s] Você (Fumarel) — usou a carta Brasa")
	var oponente := PainelLog.formatar("[   1.0 s] Oponente (Cindravil) — usou a carta Brasa")
	var treino := PainelLog.formatar("[   1.0 s] Treino — reiniciado (posições e Vida)")
	assert_str(voce).contains("[color=%s]Você[/color]" % PainelLog.COR_VOCE)
	assert_str(oponente).contains("[color=%s]Oponente[/color]" % PainelLog.COR_OPONENTE)
	assert_str(treino).contains("[color=%s]Treino[/color]" % PainelLog.COR_TREINO)
	# O nome do monstro sai (já está na barra de cima) e a hora vem com vírgula.
	assert_str(voce).not_contains("Fumarel")
	assert_str(voce).contains("1,0")
	assert_str(PainelLog.cor_de("Você (Fumarel)")).is_not_equal(PainelLog.cor_de("Oponente (Cindravil)"))


func test_formatar_acerto_destaca_o_total_e_esconde_parcelas_zeradas() -> void:
	var bb := PainelLog.formatar(ACERTO)
	assert_str(bb).contains("acertou Salto Miragem")
	assert_str(bb).contains("[color=%s]−20[/color]" % PainelLog.COR_DANO)
	assert_str(bb).contains("base 9 + elemento 6 + condição 5")
	assert_str(bb).not_contains("crítico")
	assert_str(bb).not_contains("escudo")
	# O alvo é o outro lutador: não precisa repetir.
	assert_str(bb).not_contains("em Você")


func test_formatar_acerto_critico_com_escudo_mantem_as_parcelas_que_contam() -> void:
	var bb := PainelLog.formatar("[   2.0 s] Você (Fumarel) — acertou Brasa em Oponente (Cindravil) CRÍTICO: base 10,0 + elemento 4,0 + crítico 8,5 + condição 3,0 − escudo 5,0 = 20,5")
	assert_str(bb).contains("CRÍTICO")
	assert_str(bb).contains("base 10 + elemento 4 + crítico 8,5 + condição 3 − escudo 5")
	assert_str(bb).contains("−20,5")


func test_formatar_golpe_simples_nao_repete_a_conta() -> void:
	var bb := PainelLog.formatar("[   2.0 s] Você (Fumarel) — acertou Golpe em Oponente (Cindravil): base 9,0 + elemento 0,0 + crítico 0,0 + condição 0,0 − escudo 0,0 = 9,0")
	assert_str(bb).contains("−9[/color]")
	assert_str(bb).not_contains("base 9")


func test_formatar_destaca_numeros_e_apaga_avisos_de_recarga() -> void:
	var empurrao := PainelLog.formatar("[   3.0 s] Você (Fumarel) — foi empurrado (1,9 m/s)")
	var recarga := PainelLog.formatar("[   3.0 s] Você (Fumarel) — recarga pronta: Brasa entrou na mão")
	assert_str(empurrao).contains("[color=%s]1,9 m/s[/color]" % PainelLog.COR_NUMERO)
	assert_str(recarga).contains("[color=%s]Brasa na mão[/color]" % PainelLog.COR_APAGADO)
	var assinatura := PainelLog.formatar("[   3.0 s] Você (Fumarel) — recarga pronta: habilidade inata Garra Cinzenta")
	assert_str(assinatura).contains("[color=%s]habilidade inata Garra Cinzenta pronta[/color]" % PainelLog.COR_APAGADO)
	assert_str(PainelLog.formatar("[   3.0 s] Você (Fumarel) — usou a carta Brasa")).contains("usou Brasa")


func test_painel_mostra_o_texto_e_guarda_so_as_ultimas_entradas() -> void:
	var painel: PainelLog = auto_free(PainelLog.new())
	painel.max_linhas = 3
	add_child(painel)
	painel.adicionar(ACERTO)
	assert_str(painel.texto()).contains("acertou Salto Miragem")
	assert_str(painel.texto()).contains("−20")
	for i in 5:
		painel.adicionar("[   %d.0 s] Você (Fumarel) — usou a carta Golpe%d" % [i, i])
	var texto := painel.texto()
	assert_str(texto).not_contains("Salto Miragem")
	assert_str(texto).not_contains("Golpe1")
	assert_str(texto).contains("Golpe2")
	assert_str(texto).contains("Golpe4")
	# L liga e desliga.
	assert_bool(painel.alternar()).is_false()
	assert_bool(painel.alternar()).is_true()


func test_painel_mostra_o_arquivo_do_log_sem_o_caminho_inteiro() -> void:
	var painel: PainelLog = auto_free(PainelLog.new())
	add_child(painel)
	painel.definir_caminho("C:/Users/alguem/AppData/Roaming/Godot/app_userdata/Jogo/treino_log.txt")
	var rotulo := painel.get_node("ConteudoLog/Caminho") as Label
	assert_str(rotulo.text).contains("Jogo/treino_log.txt")
	assert_str(rotulo.text).not_contains("AppData")
	painel.definir_caminho("")
	assert_str(rotulo.text).contains("não está sendo gravado")


func test_faixa_de_teclas_lista_reiniciar_log_e_pausa() -> void:
	var faixa: FaixaTeclasTreino = auto_free((load("res://cenas/ui/treino/faixa_teclas.tscn") as PackedScene).instantiate())
	add_child(faixa)
	faixa.definir([PackedStringArray(["R", "reiniciar"]), PackedStringArray(["L", "log"]), PackedStringArray(["Esc", "pausa"])])
	assert_str(faixa.texto()).is_equal("R reiniciar  ·  L log  ·  Esc pausa")
