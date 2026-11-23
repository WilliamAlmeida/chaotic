class_name DesenhoPoder
extends RefCounted
## Peças de desenho das cartas de poder na luta, comuns à carta da mão (CartaMao) e ao chip de assinatura
## (ChipAssinatura): tecla, ícone do arquétipo na cor do elemento, dano, chips de efeito/condição e o relógio
## radial da recarga. Tudo em _draw do CanvasItem recebido (sem nós), em pixels da base 1920x1080.

const COR_ACESO := Color("#2f8f4e")
const COR_ACESO_BORDA := Color("#8dffb0")
const COR_APAGADO := Color(0.1, 0.12, 0.16, 0.92)
const COR_APAGADO_BORDA := Color(0.3, 0.34, 0.4)
const COR_APAGADO_TEXTO := Color("#8a94a3")
const COR_RECARGA := Color("#7fd3ff")
const COR_BLOQUEIO := Color("#ff8a5a")
const FUNDO := Color("#111925")


## [escura, cor, clara] do elemento principal do poder (neutra sem elemento).
static func cores(p: PoderDados) -> Array[Color]:
	var el := p.elemento_principal() if p != null else ""
	if el != "" and Regras.ELEMENTOS.has(el):
		var d: Dictionary = Regras.ELEMENTOS[el]
		return [d["escura"], d["cor"], d["clara"]]
	return [Tema.MOLDURA_NEUTRA[0], Tema.MOLDURA_NEUTRA[1], Tema.MOLDURA_NEUTRA[2]]


## Fundo do cartão: caixa escura com a borda na cor do estado e um degradê da cor do elemento no topo.
static func fundo(ci: CanvasItem, r: Rect2, cor: Color, borda: Color, largura: int, brilho := Color(0, 0, 0, 0), tamanho_brilho := 0) -> void:
	ci.draw_style_box(Tema.caixa(FUNDO, borda, largura, 12, brilho, tamanho_brilho), r)
	var interno := r.grow(-largura)
	Tema.gradiente(ci, Rect2(interno.position, Vector2(interno.size.x, interno.size.y * 0.55)), Color(cor, 0.26), Color(cor, 0.0))


## Tecla do espaço (1/2/3, E/F ou o botão do controle) numa caixa com borda dourada.
static func tecla(ci: CanvasItem, r: Rect2, texto: String, fundo_tecla: Color, borda: Color, tamanho: int, cor_texto := Tema.OURO_CLARO) -> void:
	ci.draw_style_box(Tema.caixa(fundo_tecla, borda, 2, 8), r)
	var f := Tema.fonte("numero")
	var t := ajustar(texto, f, r.size.x - 6, tamanho, 14)
	Tema.texto(ci, f, Vector2(r.position.x, r.get_center().y + t * 0.36), texto, t, cor_texto, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 3)


## Ícone do arquétipo num chip octogonal na cor do elemento. `p` null desenha "?" (carta ainda desconhecida).
static func arquetipo(ci: CanvasItem, c: Vector2, r: float, p: PoderDados, apagado := false) -> void:
	var cs := cores(p)
	var cor: Color = cs[1]
	var clara: Color = cs[2]
	if apagado:
		cor = cor.lerp(Color(0.4, 0.42, 0.46), 0.55)
		clara = clara.lerp(Color(0.6, 0.62, 0.66), 0.55)
	Icones.chip(ci, c, r, cor, cs[0].darkened(0.2))
	if not apagado:
		Tema.brilho_radial(ci, c, r * 0.9, Color(cor, 0.35), 6)
	if p == null:
		Icones.marca(ci, "interrogacao", c, r * 0.6, clara)
	else:
		Icones.arquetipo(ci, p.arquetipo, c, r * 0.55, clara)


## Dano em número grande a partir de `pos` (linha de base); devolve a largura desenhada.
static func dano(ci: CanvasItem, pos: Vector2, valor: int, tamanho: int, cor: Color) -> float:
	var f := Tema.fonte("numero")
	var texto := str(valor)
	Tema.texto(ci, f, pos, texto, tamanho, cor, -1, HORIZONTAL_ALIGNMENT_LEFT, maxi(3, tamanho / 10))
	return f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x


## Marca do bônus elemental ao lado do dano: ícone do elemento aceso e "+N" (só quando o bônus vale).
static func bonus(ci: CanvasItem, pos: Vector2, p: PoderDados, acesos: Array[String], valor: int, tamanho: int) -> void:
	if p == null or acesos.is_empty() or valor <= 0:
		return
	var el := acesos[0]
	var r := tamanho * 0.5
	Icones.elemento(ci, el, pos + Vector2(r, -r * 0.75), r, true)
	var cor: Color = Regras.ELEMENTOS[el]["clara"]
	Tema.texto(ci, Tema.fonte("numero"), pos + Vector2(r * 2.0 + 4, 0), "+%d" % valor, tamanho, cor, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)


## Chips de efeito e condição dentro de `r` (altura = r.size.y), da esquerda para a direita. Se não couberem,
## os chips de efeito do fim viram só ícone; se ainda não couber, os últimos saem.
static func chips(ci: CanvasItem, lista: Array[Dictionary], r: Rect2, tamanho: int, cor_elemento: Color) -> void:
	var f := Tema.fonte("texto_negrito")
	var h := r.size.y
	var espaco := 5.0
	var larguras: Array[float] = []
	var so_icone: Array[bool] = []
	for chip in lista:
		larguras.append(_largura_chip(chip, f, tamanho, h, false))
		so_icone.append(false)
	var total := _soma(larguras, espaco)
	var i := lista.size() - 1
	while total > r.size.x and i >= 0:
		if lista[i]["tipo"] == LeituraCarta.CHIP_EFEITO and not so_icone[i]:
			so_icone[i] = true
			larguras[i] = _largura_chip(lista[i], f, tamanho, h, true)
			total = _soma(larguras, espaco)
		i -= 1
	var n := lista.size()
	while total > r.size.x and n > 1:
		n -= 1
		larguras.resize(n)
		total = _soma(larguras, espaco)
	var x := r.position.x
	for k in n:
		_chip(ci, lista[k], Rect2(x, r.position.y, larguras[k], h), f, tamanho, so_icone[k], cor_elemento)
		x += larguras[k] + espaco


static func _soma(larguras: Array[float], espaco: float) -> float:
	var total := 0.0
	for l in larguras:
		total += l
	return total + espaco * maxf(0.0, larguras.size() - 1)


static func _largura_chip(chip: Dictionary, f: Font, tamanho: int, h: float, so_icone: bool) -> float:
	var icone := h * 0.68
	var texto := str(chip["texto"])
	if chip["tipo"] == LeituraCarta.CHIP_TIPO:
		return f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x + 16.0
	if so_icone:
		return h * 0.9
	var extra := 0.0
	if chip["tipo"] == LeituraCarta.CHIP_CONDICAO and chip["aceso"]:
		extra = h * 0.5
	return 8.0 + icone + 5.0 + f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x + 10.0 + extra


static func _chip(ci: CanvasItem, chip: Dictionary, r: Rect2, f: Font, tamanho: int, so_icone: bool, cor_elemento: Color) -> void:
	var h := r.size.y
	var base_texto := r.position.y + h * 0.5 + tamanho * 0.36
	var texto := str(chip["texto"])
	if chip["tipo"] == LeituraCarta.CHIP_CONDICAO and chip.get("neutro", false):
		# Fora da luta (sem oponente): a condição aparece neutra, nem acesa nem apagada.
		ci.draw_style_box(Tema.caixa(Color(cor_elemento.darkened(0.72), 0.95), Color(cor_elemento, 0.8), 2, int(h * 0.5)), r)
		var c_attr := Vector2(r.position.x + 8 + h * 0.34, r.get_center().y)
		Icones.atributo(ci, str(chip["atributo"]), c_attr, h * 0.34, false)
		Tema.texto(ci, f, Vector2(c_attr.x + h * 0.34 + 5, base_texto), texto, tamanho, Tema.TEXTO, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)
		return
	match chip["tipo"]:
		LeituraCarta.CHIP_TIPO:
			Tema.texto(ci, f, Vector2(r.position.x + 8, base_texto), texto, tamanho, Tema.TEXTO_SUAVE, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)
		LeituraCarta.CHIP_CONDICAO:
			var aceso: bool = chip["aceso"]
			var fundo_chip := COR_ACESO if aceso else COR_APAGADO
			var borda := COR_ACESO_BORDA if aceso else COR_APAGADO_BORDA
			ci.draw_style_box(Tema.caixa(fundo_chip, borda, 2, int(h * 0.5), Color(COR_ACESO_BORDA, 0.55) if aceso else Color(0, 0, 0, 0),
				8 if aceso else 0), r)
			var ci_icone := Vector2(r.position.x + 8 + h * 0.34, r.get_center().y)
			Icones.atributo(ci, str(chip["atributo"]), ci_icone, h * 0.34, false)
			if not aceso:
				ci.draw_circle(ci_icone, h * 0.4, Color(COR_APAGADO, 0.6))
			Tema.texto(ci, f, Vector2(ci_icone.x + h * 0.34 + 5, base_texto), texto, tamanho, Tema.TEXTO if aceso else COR_APAGADO_TEXTO,
				-1, HORIZONTAL_ALIGNMENT_LEFT, 3 if aceso else 0)
			if aceso:
				var v := Vector2(r.end.x - h * 0.42, r.get_center().y)
				var q := h * 0.2
				ci.draw_polyline(PackedVector2Array([v + Vector2(-q, 0), v + Vector2(-q * 0.3, q * 0.75), v + Vector2(q, -q * 0.8)]),
					Color.WHITE, maxf(2.0, h * 0.09), true)
		_:
			ci.draw_style_box(Tema.caixa(Color(cor_elemento.darkened(0.72), 0.95), Color(cor_elemento, 0.8), 2, int(h * 0.5)), r)
			var c_icone := Vector2(r.position.x + (r.size.x * 0.5 if so_icone else 8 + h * 0.34), r.get_center().y)
			Icones.efeito(ci, str(chip["icone"]), c_icone, h * 0.3, cor_elemento.lightened(0.45))
			if not so_icone:
				Tema.texto(ci, f, Vector2(c_icone.x + h * 0.34 + 5, base_texto), texto, tamanho, Tema.TEXTO, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)


## Relógio radial da recarga em volta de `c`: trilho escuro e o arco do progresso (0..1) no sentido horário.
static func relogio_radial(ci: CanvasItem, c: Vector2, r: float, progresso: float, espessura: float) -> void:
	ci.draw_arc(c, r, 0, TAU, 48, Color(0, 0, 0, 0.65), espessura + 3, true)
	ci.draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.12), espessura, true)
	if progresso > 0.0:
		ci.draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * clampf(progresso, 0.0, 1.0), 48, COR_RECARGA, espessura, true)


## Maior tamanho de fonte (entre mínimo e máximo) em que o texto cabe na largura.
static func ajustar(texto: String, f: Font, largura: float, maximo: int, minimo: int) -> int:
	var t := maximo
	while t > minimo and f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x > largura:
		t -= 1
	return t
