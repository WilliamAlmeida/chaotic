extends GdUnitTestSuite
## Aviso do Acervo e da Preparação (frente H5): toda dica cabe na caixa reservada, a caixa não muda de tamanho de uma
## dica para outra e a letra não passa de 18 px para baixo. Percorre as situações de texto (dica, fora do deck,
## pronto, cada motivo e as combinações) e, à parte, todas as combinações possíveis de motivos.

const SituacoesAviso := preload("res://ferramentas/situacoes_aviso.gd")
const FONTE_MINIMA := 18

var _telas: Array[Node] = []


func after_test() -> void:
	for t in _telas:
		if is_instance_valid(t):
			t.free()
	_telas.clear()


func _abrir(caminho: String) -> TelaPasta:
	var tela := (load(caminho) as PackedScene).instantiate() as TelaPasta
	add_child(tela)
	_telas.append(tela)
	return tela


func _layout() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


## Problemas de encaixe do aviso atual (vazio = cabe).
func _problemas(tela: TelaPasta) -> PackedStringArray:
	var problemas := PackedStringArray()
	var aviso := tela.aviso()
	var texto := aviso.get_node("%Texto") as Label
	var titulo := aviso.get_node("%Titulo") as Label
	var caixa := aviso.get_global_rect()
	if texto.get_line_count() > texto.get_visible_line_count():
		problemas.append("texto cortado: %d linhas, %d visíveis" % [texto.get_line_count(), texto.get_visible_line_count()])
	var altura_linhas := texto.get_line_count() * texto.get_line_height()
	if altura_linhas > texto.size.y + 0.5:
		problemas.append("linhas (%d px) passam do espaço do texto (%d px)" % [altura_linhas, texto.size.y])
	if not caixa.encloses(texto.get_global_rect()):
		problemas.append("texto fora da caixa: %s em %s" % [texto.get_global_rect(), caixa])
	if titulo.get_line_count() > 1:
		problemas.append("título em %d linhas" % titulo.get_line_count())
	if not caixa.encloses(titulo.get_global_rect()):
		problemas.append("título fora da caixa")
	if texto.get_theme_font_size(&"font_size") < FONTE_MINIMA or titulo.get_theme_font_size(&"font_size") < FONTE_MINIMA:
		problemas.append("letra menor que %d px" % FONTE_MINIMA)
	var palco := tela.get_viewport().get_visible_rect()
	if not palco.encloses(caixa):
		problemas.append("caixa fora da tela: %s" % caixa)
	# A coluna do hub tem largura reservada: os botões (Voltar e LUTAR) não podem alargá-la, senão a caixa invade o
	# cartão do Deck (a Preparação passava de 616 para 721 px).
	var coluna := tela.get_node("Palco/Hub/ColunaHub") as Control
	var reservada := coluna.offset_right - coluna.offset_left
	if aviso.size.x > reservada + 0.5:
		problemas.append("caixa com %d px de largura; a coluna reserva %d px" % [aviso.size.x, reservada])
	var acoes := tela.get_node("%Voltar") as Control
	if caixa.end.y > acoes.get_global_rect().position.y + 0.5:
		problemas.append("caixa invade os botões do hub")
	return problemas


func test_toda_dica_do_acervo_e_da_preparacao_cabe_na_caixa() -> void:
	# Arrange: uma tela do Acervo e uma da Preparação, reaproveitadas para todas as situações.
	var telas := {
		false: _abrir("res://cenas/ui/tela_pasta.tscn"),
		true: _abrir("res://cenas/ui/pre_luta.tscn"),
	}
	var alturas: Dictionary = {false: [], true: []}
	var falhas := PackedStringArray()
	for nome: String in SituacoesAviso.nomes():
		var pre := SituacoesAviso.e_preparacao(nome)
		var tela: TelaPasta = telas[pre]
		# Act
		tela.abrir(SituacoesAviso.montar(nome))
		await _layout()
		# Assert (juntando as falhas para ver todas de uma vez)
		for p in _problemas(tela):
			falhas.append("%s: %s" % [nome, p])
		alturas[pre].append([nome, tela.aviso().size.y])
	for pre: bool in alturas:
		var primeira: float = alturas[pre][0][1]
		for par: Array in alturas[pre]:
			if not is_equal_approx(par[1], primeira):
				falhas.append("%s: caixa com %s px (a primeira tem %s)" % [par[0], par[1], primeira])
	assert_array(falhas).override_failure_message("\n".join(falhas)).is_empty()


func test_toda_combinacao_de_motivos_cabe_na_caixa_sem_pular() -> void:
	# Arrange: 8 motivos possíveis, 255 combinações; números grandes (os mais largos) nas frases.
	var tela := _abrir("res://cenas/ui/pre_luta.tscn")
	var estado := SituacoesAviso.montar("preparacao-combo-maximo")
	tela.abrir(estado)
	await _layout()
	var altura_base := tela.aviso().size.y
	var falhas := PackedStringArray()
	var total := ResultadoValidacao.Motivo.size()
	for mascara in range(1, 1 << total):
		var motivos: Array[ResultadoValidacao.Motivo] = []
		for i in total:
			if mascara & (1 << i):
				motivos.append(i as ResultadoValidacao.Motivo)
		# Act
		var frases := estado.frases_de(motivos)
		tela.aviso().mostrar(AvisoMontagem.Tipo.ERRO, "FALTA PARA LUTAR", "\n".join(frases))
		await _layout()
		# Assert
		for p in _problemas(tela):
			falhas.append("motivos %s: %s" % [motivos, p])
		if not is_equal_approx(tela.aviso().size.y, altura_base):
			falhas.append("motivos %s: caixa com %s px (base %s)" % [motivos, tela.aviso().size.y, altura_base])
	assert_array(falhas).override_failure_message("\n".join(falhas.slice(0, 12))).is_empty()
