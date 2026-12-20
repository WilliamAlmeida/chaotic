class_name FichaDeck
extends PanelContainer
## Ficha de um poder na grade do deck ou da coleção (cena ficha_deck.tscn), numa faixa só: ícone do tipo, nome,
## dano com o bônus de elemento, recarga e custo. O efeito não aparece na ficha (playtest de 2026-12-19): fica por
## extenso no painel de detalhe. A do deck ganha borda e fundo verdes. A habilidade inata da criatura escolhida fica
## cinza (`bloqueada`): não entra no deck, e a Tela explica por quê quando o jogador tenta.
## Clique ou A/Enter emite `ativada` (a Tela da pasta move o poder entre o deck e a coleção); foco ou mouse
## emite `focada` (a Tela mostra o texto completo no painel de detalhe).

## Pediu para mover o poder entre o deck e a coleção.
signal ativada(ficha: FichaDeck)
## Ganhou o foco ou o mouse.
signal focada(ficha: FichaDeck)

const TAMANHO_NOME := 24
const TAMANHO_NOME_MINIMO := 19
## Folga entre os trechos da linha de números e o espaço do relógio da recarga.
const FOLGA_NUMEROS := 10.0
const LARGURA_RELOGIO := 26.0
## Aviso do poder cujo elemento o time não tem (a regra é Pasta.sem_bonus_de_elemento) e a versão curta, para
## quando a linha não comporta o texto inteiro. Mínimo de 18 px (guia de interface, regra 9).
const TEXTO_SEM_BONUS := "sem bônus de elemento"
const TEXTO_SEM_BONUS_CURTO := "sem bônus"
const TAMANHO_AVISO := 18
const COR_SEM_BONUS := Color("#ffb454")

var poder: PoderDados
## O poder está no deck.
var no_deck := false
## Elementos do time (monstro e equipamento): acendem o bônus elemental.
var elementos_dono: Array = []
## Habilidade inata da criatura escolhida: aparece em cinza e não entra no deck.
var bloqueada := false:
	set(v):
		bloqueada = v
		_estilo()
		if is_node_ready():
			%Icone.queue_redraw()
			%Custo.queue_redraw()
			%Numeros.queue_redraw()

var _recarga := 0.0
var _hover := false


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func() -> void:
		_hover = true
		_estilo()
		focada.emit(self))
	mouse_exited.connect(func() -> void:
		_hover = false
		_estilo())
	focus_entered.connect(func() -> void:
		_estilo()
		focada.emit(self))
	focus_exited.connect(_estilo)
	%Icone.draw.connect(_desenhar_icone)
	%Custo.draw.connect(_desenhar_custo)
	%Numeros.draw.connect(_desenhar_numeros)
	%Nome.resized.connect(_ajustar_nome)
	_estilo()


## Preenche a ficha. `recarga` em segundos (antes do bônus de Mente); `cantico` liga o texto das condições dele.
func definir(p: PoderDados, p_no_deck: bool, elementos: Array, recarga: float, cantico: bool) -> void:
	poder = p
	no_deck = p_no_deck
	elementos_dono = elementos
	_recarga = recarga
	%Nome.text = p.nome
	_ajustar_nome()
	_estilo()
	%Icone.queue_redraw()
	%Custo.queue_redraw()
	%Numeros.queue_redraw()


## "sem bônus de elemento" quando o poder tem elemento e o time não tem nenhum deles (só causa o dano base); senão "".
static func aviso_sem_bonus(p: PoderDados, elementos: Array) -> String:
	return TEXTO_SEM_BONUS if Pasta.sem_bonus_de_elemento(p, elementos) else ""


## Esta ficha mostra o aviso de "sem bônus de elemento" (a habilidade inata, bloqueada, não leva).
func sem_bonus() -> bool:
	return poder != null and not bloqueada and Pasta.sem_bonus_de_elemento(poder, elementos_dono)


## Dano do poder com o bônus de elemento aceso pelos elementos do time.
static func dano_total(p: PoderDados, elementos: Array) -> int:
	var total := int(p.dano_base)
	for el: String in p.bonus_elemento:
		if elementos.has(el):
			total += p.bonus_elemento[el]
	return total


## Efeito completo para o jogador (sem as condições que dependem do Cântico desligado).
static func texto_efeito(p: PoderDados, cantico: bool) -> String:
	var partes := PackedStringArray()
	if p.condicao != null:
		var condicao := p.condicao.descrever_para_jogador(cantico)
		if condicao != "":
			partes.append(condicao)
	if p.atordoamento > 0.0:
		partes.append("Atordoa o alvo por %s s." % EstiloPasta.decimal(p.atordoamento))
	if p.empurrao > 0.0:
		partes.append("Empurra o alvo.")
	if p.teleguiado > 0.0:
		partes.append("Persegue o alvo.")
	return " ".join(partes) if not partes.is_empty() else "Sem efeito extra."


## Efeito em uma linha curta: "Agi do alvo < 55: +3 dano", "Empurra · Persegue". Com `limite` > 0, os
## efeitos secundários do fim saem até a linha caber em `limite` letras (o texto inteiro fica no detalhe).
static func texto_efeito_curto(p: PoderDados, cantico: bool, limite: int = 0) -> String:
	var partes := PackedStringArray()
	var c := p.condicao
	if c != null and (cantico or not c.depende_de_cantico()):
		var attr: String = EstiloPasta.ABREVIACOES.get(c.atributo, c.atributo)
		var quando := ""
		match c.tipo:
			"desafio":
				quando = "%s acima do alvo" % attr
				if c.margem > 1:
					quando = "%s %d acima do alvo" % [attr, c.margem]
			"teste":
				quando = "%s %d ou mais" % [attr, c.valor]
			"falha":
				quando = "%s do alvo < %d" % [attr, c.valor]
		partes.append("%s: %s" % [quando, _efeito_curto(c)])
	if p.atordoamento > 0.0:
		partes.append("Atordoa %s s" % EstiloPasta.decimal(p.atordoamento))
	if p.empurrao > 0.0:
		partes.append("Empurra")
	if p.teleguiado > 0.0:
		partes.append("Persegue")
	if partes.is_empty():
		return "Sem efeito extra"
	while limite > 0 and partes.size() > 1 and " · ".join(partes).length() > limite:
		partes.remove_at(partes.size() - 1)
	return " · ".join(partes)


static func _efeito_curto(c: CondicaoDados) -> String:
	match c.efeito:
		"dano_extra":
			return "+%d dano" % int(c.efeito_valor)
		"atordoar":
			return "atordoa %s s" % EstiloPasta.decimal(c.efeito_valor)
		"empurrar":
			return "arremessa"
		"cura":
			return "cura %d" % int(c.efeito_valor)
	return c.descrever_efeito()


func _gui_input(event: InputEvent) -> void:
	var botao := event as InputEventMouseButton
	if botao != null and botao.pressed and botao.button_index == MOUSE_BUTTON_LEFT:
		ativada.emit(self)
		accept_event()
	elif has_focus() and event.is_action_pressed(&"ui_accept"):
		ativada.emit(self)
		accept_event()


## Nomes longos encolhem um pouco antes de cortar com reticências.
func _ajustar_nome() -> void:
	var nome: Label = %Nome
	var f := Tema.fonte("texto_negrito")
	var tamanho := TAMANHO_NOME
	while tamanho > TAMANHO_NOME_MINIMO and nome.size.x > 0.0 \
			and f.get_string_size(nome.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > nome.size.x:
		tamanho -= 1
	if nome.get_theme_font_size(&"font_size") != tamanho:
		nome.add_theme_font_size_override(&"font_size", tamanho)


func _estilo() -> void:
	if not is_node_ready():
		return
	# Cinza sem shader: o conteúdo perde a cor e o brilho; a borda de foco continua dourada.
	$Conteudo.modulate = Color(1, 1, 1, 0.55) if bloqueada else Color.WHITE
	var borda := Color(EstiloPasta.COR_DECK, 0.85) if no_deck else Color(Tema.MEDIO, 0.95)
	var fundo := Color("#15241c") if no_deck else EstiloPasta.FUNDO_FICHA
	if bloqueada:
		borda = Color(Tema.TEXTO_SUAVE, 0.35)
		fundo = Color(0.08, 0.09, 0.11)
	var largura := 2
	if has_focus():
		borda = Tema.OURO_CLARO
		largura = 4
		fundo = fundo.lightened(0.05)
	elif _hover:
		borda = borda.lightened(0.35)
		fundo = fundo.lightened(0.06)
	add_theme_stylebox_override(&"panel", EstiloPasta.painel(fundo, borda, largura, 10, 12, 7))


## Cor do elemento principal do poder ("cor" ou "clara"); neutra sem elemento.
func _cor(tom: String) -> Color:
	var el := "" if bloqueada else poder.elemento_principal()
	if el != "" and Regras.ELEMENTOS.has(el):
		var cor: Color = Regras.ELEMENTOS[el][tom]
		return cor
	var neutra: Color = Tema.MOLDURA_NEUTRA[2 if tom == "clara" else 1]
	return neutra


func _desenhar_icone() -> void:
	var ci: Control = %Icone
	if poder == null:
		return
	var c := ci.size / 2.0
	Icones.chip(ci, c, 26, _cor("cor"))
	Icones.arquetipo(ci, poder.arquetipo, c, 14, _cor("clara"))


func _desenhar_custo() -> void:
	var ci: Control = %Custo
	if poder == null:
		return
	var c := ci.size / 2.0
	Icones.chip(ci, c, 21, Tema.MOLDURA_NEUTRA[1] if bloqueada else Tema.OURO)
	Tema.texto(ci, Tema.fonte("numero"), c + Vector2(-22, 10), str(poder.custo), 30,
		Tema.TEXTO_SUAVE if bloqueada else Tema.OURO_CLARO, 44,
		HORIZONTAL_ALIGNMENT_CENTER, 3)


## Bônus de elemento que a ficha mostra na linha de números, conforme o aperto (o detalhe mostra sempre todos):
## 0 = todos, um a um; 1 = só os que o time acende (nenhum aceso: só o primeiro, apagado);
## 2 = os acesos juntos, com os ícones lado a lado e a soma.
## Cada item: {"elementos": Array[String], "valor": int, "aceso": bool}.
static func bonus_na_ficha(p: PoderDados, elementos: Array, aperto: int) -> Array[Dictionary]:
	var itens: Array[Dictionary] = []
	var acesos: Array[String] = []
	for el: String in p.bonus_elemento:
		if elementos.has(el):
			acesos.append(el)
	if aperto <= 0:
		for el: String in p.bonus_elemento:
			var um: Array[String] = [el]
			itens.append({"elementos": um, "valor": int(p.bonus_elemento[el]), "aceso": elementos.has(el)})
	elif acesos.is_empty():
		for el: String in p.bonus_elemento:
			var primeiro: Array[String] = [el]
			itens.append({"elementos": primeiro, "valor": int(p.bonus_elemento[el]), "aceso": false})
			break
	elif aperto == 1:
		for el in acesos:
			var um: Array[String] = [el]
			itens.append({"elementos": um, "valor": int(p.bonus_elemento[el]), "aceso": true})
	else:
		var soma := 0
		for el in acesos:
			soma += int(p.bonus_elemento[el])
		itens.append({"elementos": acesos, "valor": soma, "aceso": true})
	return itens


## "Dano 5  [brasa] +2 ........ (relógio) 2,8 s". A recarga e o relógio aparecem sempre; sem espaço (poder com
## dois bônus), quem aperta são os bônus (ver bonus_na_ficha).
func _desenhar_numeros() -> void:
	var ci: Control = %Numeros
	if poder == null:
		return
	var negrito := Tema.fonte("texto_negrito")
	var meio := ci.size.y / 2.0
	var base := meio + 8.0
	var sem := sem_bonus()
	# Sem bônus, o dano mostrado é o real (LeituraCarta, a soma de Combate.elemental: só o dano base).
	var dano := "Dano %d" % (LeituraCarta.dano_total(poder, elementos_dono) if sem else int(poder.dano_base))
	var recarga := "%s s" % EstiloPasta.decimal(_recarga)
	var largura_recarga := negrito.get_string_size(recarga, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
	var aperto := 0
	while aperto < 2 and _largura_numeros(negrito, dano, largura_recarga, aperto) > ci.size.x:
		aperto += 1
	var x := 0.0
	Tema.texto(ci, negrito, Vector2(x, base), dano, 21, Tema.TEXTO)
	x += negrito.get_string_size(dano, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + FOLGA_NUMEROS + 2.0
	if sem:
		x = _desenhar_sem_bonus(ci, negrito, x, meio, base, largura_recarga)
	for item: Dictionary in ([] if sem else FichaDeck.bonus_na_ficha(poder, elementos_dono, aperto)):
		var aceso: bool = item["aceso"] and not bloqueada
		var cor := Color(Tema.TEXTO_SUAVE, 0.7)
		for el: String in item["elementos"]:
			Icones.elemento(ci, el, Vector2(x + 12, meio), 12, aceso)
			x += 26.0
			if aceso and Regras.ELEMENTOS.has(el):
				cor = Regras.ELEMENTOS[el]["clara"]
		x += 2.0
		var bonus := "+%d" % int(item["valor"])
		Tema.texto(ci, negrito, Vector2(x, base), bonus, 21, cor)
		x += negrito.get_string_size(bonus, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + FOLGA_NUMEROS
	var inicio := maxf(x + LARGURA_RELOGIO, ci.size.x - largura_recarga)
	var cor_recarga := Tema.TEXTO_SUAVE if bloqueada else EstiloPasta.COR_SECUNDARIA
	Tema.texto(ci, negrito, Vector2(inicio, base), recarga, 21, cor_recarga)
	# Relógio da recarga.
	var r := Vector2(inicio - 15, meio)
	ci.draw_arc(r, 8.5, 0, TAU, 20, cor_recarga, 2.0, true)
	ci.draw_line(r, r + Vector2(0, -5.5), cor_recarga, 2.0, true)
	ci.draw_line(r, r + Vector2(4, 2), cor_recarga, 2.0, true)


## Aviso de "sem bônus de elemento": os elementos do poder apagados e o texto curto em âmbar. Devolve o novo x.
func _desenhar_sem_bonus(ci: Control, negrito: Font, x: float, meio: float, base: float, largura_recarga: float) -> float:
	for el: String in poder.bonus_elemento:
		Icones.elemento(ci, el, Vector2(x + 12, meio), 12, false)
		x += 26.0
	x += 4.0
	var texto := _texto_sem_bonus(negrito, x, ci.size.x, largura_recarga)
	Tema.texto(ci, negrito, Vector2(x, base), texto, TAMANHO_AVISO, COR_SEM_BONUS)
	return x + negrito.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANHO_AVISO).x + FOLGA_NUMEROS


## O aviso inteiro, ou o curto se ele não cabe entre o `x` e o relógio da recarga.
func _texto_sem_bonus(f: Font, x: float, largura: float, largura_recarga: float) -> String:
	var inteiro := f.get_string_size(TEXTO_SEM_BONUS, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANHO_AVISO).x
	if x + inteiro + FOLGA_NUMEROS + LARGURA_RELOGIO + largura_recarga <= largura:
		return TEXTO_SEM_BONUS
	return TEXTO_SEM_BONUS_CURTO


## Largura da linha de números com o aviso de "sem bônus" (no texto curto, o pior caso).
func largura_numeros_sem_bonus() -> float:
	var f := Tema.fonte("texto_negrito")
	var dano := "Dano %d" % LeituraCarta.dano_total(poder, elementos_dono)
	var x := f.get_string_size(dano, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + FOLGA_NUMEROS + 2.0
	x += poder.bonus_elemento.size() * 26.0 + 4.0
	x += f.get_string_size(TEXTO_SEM_BONUS_CURTO, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANHO_AVISO).x + FOLGA_NUMEROS
	var recarga := "%s s" % EstiloPasta.decimal(_recarga)
	return x + LARGURA_RELOGIO + f.get_string_size(recarga, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x


## Largura da linha de números no degrau de aperto dado (ver _desenhar_numeros), com o relógio e a recarga.
func _largura_numeros(f: Font, dano: String, largura_recarga: float, aperto: int) -> float:
	var x := f.get_string_size(dano, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + FOLGA_NUMEROS + 2.0
	if sem_bonus():
		# Sem bônus não há "+N" para apertar: o aviso muda para a versão curta sozinho (_texto_sem_bonus).
		return 0.0
	for item: Dictionary in FichaDeck.bonus_na_ficha(poder, elementos_dono, aperto):
		var quantos: int = (item["elementos"] as Array).size()
		x += quantos * 26.0 + 2.0
		x += f.get_string_size("+%d" % int(item["valor"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + FOLGA_NUMEROS
	return x + LARGURA_RELOGIO + largura_recarga
