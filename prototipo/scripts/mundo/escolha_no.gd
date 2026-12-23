class_name EscolhaNo
extends Control
## Escolha do Nó da Rede no mundo de Teralume (tempo-e-clima.md, regra 4 e UI Requirements; fluxo-de-cenas.md):
## "Voltar ao Salão", "Descansar até o próximo período" (com a previsão dos climas da região, já com a não
## repetição) e "Cancelar". Camada de interface aberta pelo MundoTeralume (via Fluxo quando há moldura), navegável
## por teclado e controle com as ações padrão de UI (ui_up/ui_down/ui_accept/ui_cancel): nenhuma ação nova.
## Tela cheia sobre o mundo (docs/gui-conceito/telas-novas/portal.webp, 2026-12-22): o explorador e o Portal ficam
## nítidos à direita (DeslocaLente); à esquerda, o nome do Nó na faixa, o momento de agora (período, clima e região), as
## opções em lista (ItemMenu) e, embaixo, a previsão dos climas com o mais provável aceso. Sem tag de Esc: quem já está
## jogando sabe que o Esc fecha.

## O jogador escolheu: &"salao", &"descansar" ou &"cancelar".
signal escolhido(acao: StringName)

const SALAO: StringName = &"salao"
const DESCANSAR: StringName = &"descansar"
const CANCELAR: StringName = &"cancelar"
## Entrada das opções: cada uma desliza da esquerda um pouco depois da de cima.
const DESLIZE := 90.0
const DURACAO_ENTRADA := 0.35
const ATRASO_ITEM := 0.04

var _texto_previsao := ""
var _fechada := false


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	var acoes: Array[StringName] = [SALAO, DESCANSAR, CANCELAR]
	var botoes := _botoes()
	for i in botoes.size():
		var b := botoes[i]
		b.pressed.connect(escolher.bind(acoes[i]))
		b.focus_neighbor_top = b.get_path_to(botoes[posmod(i - 1, botoes.size())])
		b.focus_neighbor_bottom = b.get_path_to(botoes[(i + 1) % botoes.size()])
		b.focus_neighbor_left = ^"."
		b.focus_neighbor_right = ^"."
	_entrar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		escolher(CANCELAR)


## Preenche a tela: nome do Nó, momento agora (período, clima e região) e previsão do próximo período
## ({clima: chance}). `id_regiao` escolhe o ícone e a cor da região (vazio = marcador genérico).
func mostrar(nome_no: String, regiao: String, periodo: StringName, clima: StringName, proximo: StringName,
		previsao: Dictionary, id_regiao: StringName = &"") -> void:
	%Titulo.texto = nome_no.to_upper()
	var dados_regiao := Dados.regiao(id_regiao) if id_regiao != &"" else null
	var id_icone := StringName("regiao_%s" % id_regiao)
	var icone := Icone.criar(id_icone if DesenhosIcone.existe(id_icone) else &"regiao", 30)
	icone.tinta = dados_regiao.cor_destaque if dados_regiao != null else Color(0, 0, 0, 0)
	icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	_limpar(%Agora)
	_par(%Agora, IconeTempo.periodo(periodo, 30), RegrasTempo.NOMES_PERIODO.get(periodo, String(periodo)))
	_par(%Agora, IconeTempo.clima(clima, 30), String(RegrasTempo.NOMES_CLIMA.get(clima, String(clima))).capitalize())
	_par(%Agora, icone, regiao)

	var nome_proximo := String(RegrasTempo.NOMES_PERIODO.get(proximo, String(proximo)))
	%ProximoNome.text = nome_proximo
	_limpar(%Climas)
	var partes := PackedStringArray()
	var mais_provavel := 0.0
	for c: StringName in previsao:
		mais_provavel = maxf(mais_provavel, float(previsao[c]))
	for c: StringName in RegrasTempo.CLIMAS:
		if not previsao.has(c):
			continue
		var chance := int(roundf(float(previsao[c]) * 100.0))
		var nome_clima := String(RegrasTempo.NOMES_CLIMA.get(c, String(c)))
		partes.append("%s %d%%" % [nome_clima, chance])
		if %Climas.get_child_count() > 0:
			%Climas.add_child(_divisoria())
		%Climas.add_child(_clima(c, nome_clima, chance, is_equal_approx(float(previsao[c]), mais_provavel)))
	%Previsao.visible = not partes.is_empty()
	_texto_previsao = "Próximo período: %s  —  %s" % [nome_proximo, "  ·  ".join(partes)]
	%Descansar.text = "Descansar até %s" % nome_proximo.to_lower() if proximo != &"" else "Descansar"
	foco_inicial()


## Textos dos botões, na ordem (testes).
func opcoes() -> PackedStringArray:
	var r := PackedStringArray()
	for b in _botoes():
		r.append(b.text)
	return r


## Texto da previsão (testes e capturas).
func texto_previsao() -> String:
	return _texto_previsao


## Escolhe uma opção (os botões chamam; testes também). Só a primeira escolha vale.
func escolher(acao: StringName) -> void:
	if _fechada:
		return
	_fechada = true
	escolhido.emit(acao)


func _botoes() -> Array[Button]:
	return [%VoltarSalao, %Descansar, %Cancelar]


## As opções deslizam da esquerda, em sequência, e a previsão aparece depois.
func _entrar() -> void:
	%Previsao.modulate.a = 0.0
	%Agora.modulate.a = 0.0
	%Opcoes.modulate.a = 0.0
	await get_tree().process_frame
	if not is_inside_tree():
		return
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(%Agora, ^"modulate:a", 1.0, DURACAO_ENTRADA).set_delay(0.1)
	tw.tween_property(%Opcoes, ^"modulate:a", 1.0, DURACAO_ENTRADA * 0.7)
	tw.tween_property(%Previsao, ^"modulate:a", 1.0, DURACAO_ENTRADA).set_delay(0.25)
	for b in _botoes():
		b.position.x = -DESLIZE
		tw.tween_property(b, ^"position:x", 0.0, DURACAO_ENTRADA).set_delay(b.get_index() * ATRASO_ITEM)


## Ícone e texto lado a lado na linha do momento de agora.
func _par(linha: Control, icone: Control, texto: String) -> void:
	var par := HBoxContainer.new()
	par.add_theme_constant_override(&"separation", 10)
	par.add_child(icone)
	par.add_child(_rotulo(texto, 26, Tema.TEXTO, "texto"))
	linha.add_child(par)


## Um clima da previsão: ícone, chance e nome. O mais provável fica dourado; os outros, apagados.
func _clima(clima: StringName, nome: String, chance: int, destaque: bool) -> Control:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override(&"separation", 14)
	linha.modulate.a = 1.0 if destaque else 0.75
	linha.add_child(IconeTempo.clima(clima, 48))
	var textos := VBoxContainer.new()
	textos.add_theme_constant_override(&"separation", -6)
	textos.add_child(_rotulo("%d%%" % chance, 38, Tema.OURO_CLARO if destaque else Tema.TEXTO, "texto_negrito"))
	textos.add_child(_rotulo(nome.capitalize(), 22, Tema.OURO if destaque else Tema.TEXTO_SUAVE, "texto"))
	linha.add_child(textos)
	return linha


func _divisoria() -> ColorRect:
	var d := ColorRect.new()
	d.color = Color(Tema.TEXTO_SUAVE, 0.35)
	d.custom_minimum_size = Vector2(2.0, 0.0)
	return d


static func _limpar(no: Node) -> void:
	for filho in no.get_children():
		no.remove_child(filho)
		filho.queue_free()


func _rotulo(texto: String, tamanho: int, cor: Color, fonte: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", Tema.fonte(fonte))
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", cor)
	return l


## Foco na primeira opção (Fluxo.GRUPO_FOCO).
func foco_inicial() -> void:
	if is_inside_tree():
		%VoltarSalao.grab_focus()
