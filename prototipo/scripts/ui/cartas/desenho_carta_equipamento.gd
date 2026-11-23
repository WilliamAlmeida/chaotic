class_name DesenhoCartaEquipamento
extends RefCounted
## Carta de equipamento (280x420, moldura azul): nome, elemento no selo, arte do modelo, bônus de atributo
## e de elemento em número grande, a descrição e o rodapé. Também a miniatura (só moldura e arte).


static func desenhar(c: CartaVisual) -> void:
	var e := c.recurso as EquipamentoDados
	if e == null:
		return
	var escura: Color = Tema.MOLDURA_EQUIPAMENTO[0]
	var cor: Color = Tema.MOLDURA_EQUIPAMENTO[1]
	var clara: Color = Tema.MOLDURA_EQUIPAMENTO[2]
	PartesCarta.moldura(c, escura, cor, clara)
	PartesCarta.faixa_nome(c, e.nome, cor, 196)
	var el := e.elemento
	if el != "":
		Icones.elemento(c, el, Vector2(246, 33), 20, true)
	else:
		PartesCarta.selo(c, "", escura)
		Icones.marca(c, e.modelo, Vector2(246, 33), 12, clara)

	var arte := Rect2(14, 58, 252, 192)
	PartesCarta.fundo_arte(c, arte, e.cor.lightened(0.45), e.cor.darkened(0.55), escura)
	if not PartesCarta.arte_arquivo(c, arte):
		arte_procedural(c, arte, e)

	var faixa := Rect2(14, 254, 252, 50)
	PartesCarta.faixa(c, faixa, cor)
	var x := faixa.position.x + 10
	for chave in e.bonus_atributos:
		if Regras.ATRIBUTOS.has(chave):
			Icones.atributo(c, str(chave), Vector2(x + 14, faixa.get_center().y), 13)
			Tema.texto(c, Tema.fonte("numero"), Vector2(x + 31, faixa.get_center().y + 10), "+%d" % int(e.bonus_atributos[chave]), 27,
				Tema.TEXTO, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)
			x += 84
	if el != "":
		Icones.elemento(c, el, Vector2(x + 14, faixa.get_center().y), 13, true)
		Tema.texto(c, Tema.fonte("texto_negrito"), Vector2(x + 32, faixa.get_center().y + 6), str(Regras.ELEMENTOS[el]["nome"]), 17,
			Tema.TEXTO, faixa.end.x - x - 36, HORIZONTAL_ALIGNMENT_LEFT, 3)

	PartesCarta.caixa_texto(c, Rect2(14, 308, 252, 82), "", e.descricao + " Fica oculto até o início da luta.")
	PartesCarta.rodape(c, "Equipamento", "espada", cor)
	if c.selecionada:
		PartesCarta.fita(c, "Selecionada", cor)


## Miniatura: moldura azul e a arte ocupando a carta inteira, com o elemento no canto.
static func miniatura(c: CartaVisual) -> void:
	var e := c.recurso as EquipamentoDados
	var arte := Rect2(Vector2(10, 10), c.base - Vector2(20, 20))
	var escura: Color = Tema.MOLDURA_EQUIPAMENTO[0]
	PartesCarta.moldura(c, escura, Tema.MOLDURA_EQUIPAMENTO[1], Tema.MOLDURA_EQUIPAMENTO[2])
	PartesCarta.fundo_arte(c, arte, e.cor.lightened(0.45), e.cor.darkened(0.55), escura)
	if not PartesCarta.arte_arquivo(c, arte):
		arte_procedural(c, arte, e)
	if e.elemento != "":
		Icones.elemento(c, e.elemento, Vector2(arte.end.x - 24, arte.position.y + 24), 17, true)


## Arte procedural: brilho, o ícone do modelo e estrelas, proporcional à altura da arte.
static func arte_procedural(c: CanvasItem, arte: Rect2, e: EquipamentoDados) -> void:
	var k := arte.size.y / 192.0
	var centro := arte.get_center() + Vector2(0, 4) * k
	Tema.brilho_radial(c, centro, 95 * k, Color(e.cor.lightened(0.6), 0.9))
	Icones.marca(c, e.modelo, centro, 72 * k, e.cor.lightened(0.25))
	for p: Vector2 in [Vector2(-80, -55), Vector2(85, -40), Vector2(70, 60), Vector2(-90, 50)]:
		Icones.estrela(c, centro + p * k, 7 * k, Color(1, 1, 1, 0.85))
