class_name ResumoTime
extends RefCounted
## Resumo do time para o painel de detalhe da Tela da pasta, quando nenhuma carta está em foco: as sinergias de
## elemento entre o monstro, o equipamento, o Local e o deck. Só lê o EstadoTelaPasta; não muda regra.

const COR_ROTULO := "#ffe3a0"
const COR_BOM := "#7fe09d"
const COR_FRACO := "#ffb38a"


## Linhas em BBCode, na ordem de leitura: time, deck, bônus de elemento e Local.
static func linhas(estado: EstadoTelaPasta) -> PackedStringArray:
	var saida := PackedStringArray()
	var m := estado.monstro_dados()
	if m == null:
		saida.append("Escaneie uma criatura na Região para montar o seu time.")
		return saida
	var elementos := estado.elementos_time()
	saida.append("%s %s" % [_rotulo("Elementos do time"), _lista_elementos(elementos)])
	var eq := estado.equipamento_dados()
	if eq != null and eq.elemento != "" and not m.elementos.has(eq.elemento):
		saida.append("%s soma %s ao time." % [eq.nome, EstiloPasta.bb_elemento(eq.elemento)])
	saida.append_array(_linhas_deck(estado, elementos))
	saida.append_array(_linhas_local(estado, elementos))
	return saida


## Soma dos bônus de elemento acesos no deck, por elemento: {"brasa": {"poderes": 2, "dano": 4}}.
static func bonus_acesos(estado: EstadoTelaPasta) -> Dictionary:
	var elementos := estado.elementos_time()
	var soma: Dictionary = {}
	for p: PoderDados in estado.poderes_no_deck():
		for el: String in p.bonus_elemento:
			if not elementos.has(el):
				continue
			var item: Dictionary = soma.get(el, {"poderes": 0, "dano": 0})
			item["poderes"] = int(item["poderes"]) + 1
			item["dano"] = int(item["dano"]) + int(p.bonus_elemento[el])
			soma[el] = item
	return soma


## Poderes do deck com bônus de um elemento que o time não tem (o bônus fica apagado).
static func poderes_apagados(estado: EstadoTelaPasta) -> Array[PoderDados]:
	var elementos := estado.elementos_time()
	var lista: Array[PoderDados] = []
	for p: PoderDados in estado.poderes_no_deck():
		if p.bonus_elemento.is_empty():
			continue
		var aceso := false
		for el: String in p.bonus_elemento:
			if elementos.has(el):
				aceso = true
		if not aceso:
			lista.append(p)
	return lista


static func _linhas_deck(estado: EstadoTelaPasta, elementos: Array[String]) -> PackedStringArray:
	var saida := PackedStringArray()
	var deck := estado.poderes_no_deck()
	saida.append("%s %d de %d habilidades, custo %d de %d." % [_rotulo("Deck"), estado.montagem.poderes.size(),
		estado.deck_max(), estado.custo(), estado.orcamento()])
	if deck.is_empty():
		return saida
	var tipos: Dictionary = {}
	for p: PoderDados in deck:
		tipos[p.arquetipo] = int(tipos.get(p.arquetipo, 0)) + 1
	var partes := PackedStringArray()
	for arquetipo: String in PoderDados.ARQUETIPOS:
		if tipos.has(arquetipo):
			partes.append("%d %s" % [tipos[arquetipo], str(PoderDados.ARQUETIPOS[arquetipo])])
	saida.append("%s %s." % [_rotulo("Tipos"), " · ".join(partes)])
	var acesos := bonus_acesos(estado)
	if acesos.is_empty():
		saida.append("[color=%s]Nenhuma habilidade do deck ganha bônus de elemento com este time.[/color]" % COR_FRACO)
	for el: String in elementos:
		if not acesos.has(el):
			continue
		var item: Dictionary = acesos[el]
		var n := int(item["poderes"])
		saida.append("[color=%s]Bônus aceso:[/color] %s em %d %s (+%d de dano ao todo)." % [COR_BOM,
			EstiloPasta.bb_elemento(el), n, "habilidade" if n == 1 else "habilidades", int(item["dano"])])
	var apagados := poderes_apagados(estado)
	if not apagados.is_empty():
		var nomes := PackedStringArray()
		for p: PoderDados in apagados:
			nomes.append(p.nome)
		saida.append("[color=%s]Bônus apagado:[/color] %s (pede um elemento que o time não tem)." % [COR_FRACO,
			", ".join(nomes)])
	return saida


static func _linhas_local(estado: EstadoTelaPasta, elementos: Array[String]) -> PackedStringArray:
	var saida := PackedStringArray()
	var loc := estado.local_jogador()
	if loc == null:
		return saida
	var attr := str(Regras.ATRIBUTOS.get(loc.iniciativa, loc.iniciativa))
	var valor := 0
	if estado.montagem.scan != null:
		valor = int(Atributos.do_lutador(estado.montagem.scan, estado.equipamento_dados()).get(loc.iniciativa, 0.0))
	saida.append("%s %s. Iniciativa por %s (o seu: %d)." % [_rotulo("Seu Cenário"), loc.nome, attr, valor])
	if loc.modificadores.is_empty():
		saida.append("Este Cenário não dá bônus de elemento.")
	for el: String in loc.modificadores:
		var quantos := 0
		for p: PoderDados in estado.poderes_no_deck():
			if p.bonus_elemento.has(el):
				quantos += 1
		if elementos.has(el) and quantos > 0:
			saida.append("[color=%s]Sinergia:[/color] +%d de dano em %s para %d %s do deck." % [COR_BOM,
				loc.modificadores[el], EstiloPasta.bb_elemento(el), quantos, "habilidade" if quantos == 1 else "habilidades"])
		else:
			saida.append("[color=%s]Sem sinergia:[/color] o Cenário dá +%d em %s, mas o time não aproveita." % [COR_FRACO,
				loc.modificadores[el], EstiloPasta.bb_elemento(el)])
	if estado.modo == EstadoTelaPasta.Modo.PRE_LUTA:
		saida.append("O Cenário da luta é sorteado entre o seu e o do oponente.")
	return saida


static func _rotulo(texto: String) -> String:
	return "[color=%s][b]%s:[/b][/color]" % [COR_ROTULO, texto]


static func _lista_elementos(elementos: Array[String]) -> String:
	if elementos.is_empty():
		return "nenhum"
	var nomes := PackedStringArray()
	for el in elementos:
		nomes.append(EstiloPasta.bb_elemento(el))
	return ", ".join(nomes)
