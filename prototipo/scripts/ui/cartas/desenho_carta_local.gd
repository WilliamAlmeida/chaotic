class_name DesenhoCartaLocal
extends RefCounted
## Carta de Local (280x420, moldura dourada): nome, atributo da iniciativa no selo, a arena desenhada por
## ArteLocal (paisagem, obstáculos e perigos), a iniciativa e os bônus de elemento, a descrição com os perigos
## e o rodapé. Sem Local, o verso "Local sorteado". Também a miniatura (só moldura e arte).

const NOMES_PERIGO := {"lava": "lava", "agua": "água", "mato": "capim alto (esconde)", "nevoa": "névoa (esconde)"}


static func desenhar(c: CartaVisual) -> void:
	var escura: Color = Tema.MOLDURA_LOCAL[0]
	var cor: Color = Tema.MOLDURA_LOCAL[1]
	var clara: Color = Tema.MOLDURA_LOCAL[2]
	var loc := c.recurso as LocalDados
	if loc == null:
		verso(c)
		return
	PartesCarta.moldura(c, escura, cor, clara)
	PartesCarta.faixa_nome(c, loc.nome, cor, 196)
	PartesCarta.selo(c, "", escura)
	Icones.atributo(c, loc.iniciativa, Vector2(246, 33), 15, false)

	var arte := Rect2(14, 58, 252, 176)
	c.draw_style_box(Tema.caixa(escura, Color(0, 0, 0, 0.9), 2, 8), arte)
	if not PartesCarta.arte_arquivo(c, arte):
		ArteLocal.desenhar(c, arte.grow(-2), loc)

	var faixa := Rect2(14, 238, 252, 46)
	PartesCarta.faixa(c, faixa, cor)
	Icones.atributo(c, loc.iniciativa, Vector2(faixa.position.x + 20, faixa.get_center().y), 13)
	Tema.texto(c, Tema.fonte("texto_negrito"), Vector2(faixa.position.x + 38, faixa.get_center().y + 6), "Iniciativa", 16, Tema.TEXTO,
		-1, HORIZONTAL_ALIGNMENT_LEFT, 3)
	var x := faixa.position.x + 132
	for el in loc.modificadores:
		Icones.elemento(c, el, Vector2(x, faixa.get_center().y), 13, true)
		Tema.texto(c, Tema.fonte("numero"), Vector2(x + 15, faixa.get_center().y + 9), "+%d" % loc.modificadores[el], 24, Tema.TEXTO, -1,
			HORIZONTAL_ALIGNMENT_LEFT, 3)
		x += 58
	if loc.modificadores.is_empty():
		Tema.texto(c, Tema.fonte("texto"), Vector2(x, faixa.get_center().y + 6), "Neutro", 16, Tema.TEXTO_SUAVE, -1,
			HORIZONTAL_ALIGNMENT_LEFT, 3)
	PartesCarta.caixa_texto(c, Rect2(14, 288, 252, 102), "", loc.descricao + texto_perigos(loc), 5)
	PartesCarta.rodape(c, "Cenário", "castelo", cor)
	if c.selecionada:
		PartesCarta.fita(c, "Selecionada", cor)


## " Perigos: lava, vento." (vazio quando a arena não tem perigo nem vento).
static func texto_perigos(loc: LocalDados) -> String:
	var perigos := PackedStringArray()
	for p in loc.resumo_arena().get("perigos", []):
		var nome_p: String = NOMES_PERIGO.get(str(p["tipo"]), str(p["tipo"]))
		if not perigos.has(nome_p):
			perigos.append(nome_p)
	if loc.vento:
		perigos.append("vento")
	return "" if perigos.is_empty() else " Perigos: %s." % ", ".join(perigos)


## Miniatura: moldura dourada e a arena ocupando a carta inteira.
static func miniatura(c: CartaVisual) -> void:
	var loc := c.recurso as LocalDados
	var arte := Rect2(Vector2(10, 10), c.base - Vector2(20, 20))
	var escura: Color = Tema.MOLDURA_LOCAL[0]
	PartesCarta.moldura(c, escura, Tema.MOLDURA_LOCAL[1], Tema.MOLDURA_LOCAL[2])
	c.draw_style_box(Tema.caixa(escura, Color(0, 0, 0, 0.9), 2, 8), arte)
	if not PartesCarta.arte_arquivo(c, arte):
		ArteLocal.desenhar(c, arte.grow(-2), loc)


## Verso "Local sorteado": octógonos dourados e uma interrogação.
static func verso(c: CartaVisual) -> void:
	var cor := Tema.OURO
	PartesCarta.moldura(c, Color("#101826"), cor, Tema.OURO_CLARO)
	var r := Rect2(Vector2.ZERO, c.base).grow(-14)
	Tema.gradiente(c, r, Color("#1c2a44"), Color("#0b111c"))
	for i in 4:
		c.draw_polyline(Icones.fechar(Icones.octogono(r.get_center(), 40.0 + i * 28.0)), Color(cor, 0.18 - i * 0.03), 2.0, true)
	Icones.simbolo_cantico(c, r.get_center() + Vector2(0, -20), 70, cor, "interrogacao", 0.7)
	Tema.texto(c, Tema.fonte("titulo"), Vector2(14, 330), "Cenário Sorteado", 22, Tema.OURO_CLARO, c.base.x - 28, HORIZONTAL_ALIGNMENT_CENTER, 4)
	c.draw_multiline_string(Tema.fonte("texto"), Vector2(30, 360), "O Cenário é sorteado entre as cartas de Cenário no início da luta.",
		HORIZONTAL_ALIGNMENT_CENTER, c.base.x - 60, 15, 3, Tema.TEXTO_SUAVE)
