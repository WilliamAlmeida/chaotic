class_name DesenhoCartaMonstro
extends RefCounted
## Carta de monstro (280x420): nome, emblema da facção (ou as cargas de Cântico, com ele ligado), retrato 3D,
## Energia e elementos sobre a arte, os 4 atributos em número grande, a passiva e o rodapé. Com um scan
## (CartaVisual.scan), os números são os da carta escaneada e um selo mostra o estado (normal, auge, ferida).

const ESTADOS := {&"auge": ["NO AUGE", Color("#ffe3a0"), Color("#5a4410")], &"ferida": ["FERIDA", Color("#ffb0a0"), Color("#5a1a14")],
	&"normal": ["NORMAL", Color("#d3dbe6"), Color("#1e2936")]}


static func desenhar(c: CartaVisual) -> void:
	var m := c.recurso as MonstroDados
	if m == null:
		return
	var f := m.faccao
	var cor := f.cor
	var escura := f.cor_escura
	var clara := f.cor_clara
	PartesCarta.moldura(c, escura, cor, clara)
	PartesCarta.faixa_nome(c, m.nome, cor, 196)
	if CartaVisual.cantico_habilitado():
		PartesCarta.selo(c, str(m.cargas_cantico), escura)
	else:
		Icones.emblema(c, f, Vector2(246, 33), 22)

	var arte := Rect2(14, 58, 252, 192)
	PartesCarta.fundo_arte(c, arte, clara, cor.darkened(0.35), escura)
	if not PartesCarta.arte_arquivo(c, arte):
		var retrato := c.retrato()
		if retrato:
			var lado := arte.size.y
			c.draw_texture_rect(retrato.get_texture(), Rect2(arte.get_center() - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), false)
	var y_chip := arte.position.y + 6
	if c.scan != null:
		var e: Array = ESTADOS.get(c.scan.estado, ESTADOS[&"normal"])
		PartesCarta.chip_texto(c, Vector2(arte.position.x + 6, y_chip), str(e[0]), e[1], Color(e[2], 0.92), e[1])
		y_chip += 32
	if m.voa:
		PartesCarta.chip_texto(c, Vector2(arte.position.x + 6, y_chip), "VOA", clara)
	var energia := c.scan.energia if c.scan != null and c.scan.energia > 0 else m.energia
	PartesCarta.chip_valor(c, Vector2(arte.position.x + 6, arte.end.y - 36), "coracao", str(energia), Color("#ff6b6b"))
	var els := m.elementos
	for i in els.size():
		Icones.elemento(c, str(els[i]), Vector2(arte.end.x - 21 - i * 36, arte.end.y - 21), 16, true)

	var faixa := Rect2(14, 254, 252, 50)
	PartesCarta.faixa(c, faixa, cor)
	var coluna := 0
	for chave in ["agilidade", "forca", "mente", "animo"]:
		var x := faixa.position.x + 5 + coluna * 62
		Icones.atributo(c, chave, Vector2(x + 14, faixa.get_center().y), 13)
		var valor := int(c.scan.atributo(chave)) if c.scan != null else int(m.atributo(chave))
		Tema.texto(c, Tema.fonte("numero"), Vector2(x + 29, faixa.get_center().y + 10), str(valor), 27, Tema.TEXTO, -1,
			HORIZONTAL_ALIGNMENT_LEFT, 3)
		coluna += 1

	var titulo := m.passiva_nome if m.passiva_nome != "" else m.passiva.capitalize()
	PartesCarta.caixa_texto(c, Rect2(14, 308, 252, 82), titulo, m.passiva_descricao)
	PartesCarta.rodape(c, "Criatura", f.marca, cor)
	if c.selecionada:
		PartesCarta.fita(c, "Selecionada", cor)
