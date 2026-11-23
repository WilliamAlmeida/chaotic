class_name DesenhoCartaCantico
extends RefCounted
## Carta de Cântico (280x420): nome, uma carga no selo, a pauta com o símbolo do Cântico, o tipo e o valor,
## a descrição e o rodapé. Só aparece com o Cântico ligado (Vertical Slice, A4).


static func desenhar(c: CartaVisual) -> void:
	var cantico := c.recurso as CanticoDados
	if cantico == null:
		return
	var f := cantico.faccao
	var cor := f.cor
	var escura := f.cor_escura
	var clara := f.cor_clara
	PartesCarta.moldura(c, escura, cor, clara)
	PartesCarta.faixa_nome(c, cantico.nome, cor, 196)
	PartesCarta.selo(c, "1", escura)

	var arte := Rect2(14, 58, 252, 192)
	PartesCarta.fundo_arte(c, arte, escura.lightened(0.15), Color("#07070f"), escura)
	if not PartesCarta.arte_arquivo(c, arte):
		var centro := arte.get_center()
		Tema.brilho_radial(c, centro, 110, Color(cor, 0.9))
		for linha in 5:
			var pts := PackedVector2Array()
			for k in 26:
				var x := arte.position.x + 4 + (arte.size.x - 8) * k / 25.0
				pts.append(Vector2(x, centro.y - 30 + linha * 15 + sin(k * 0.45 + c.pulso() * 0.3) * 8))
			c.draw_polyline(pts, Color(clara, 0.35), 1.5, true)
		Icones.simbolo_cantico(c, centro, 62, cor, "nota", 0.8)

	var faixa := Rect2(14, 254, 252, 50)
	PartesCarta.faixa(c, faixa, cor)
	var nomes := {"cura": "Cura", "dano": "Dano", "escudo": "Escudo"}
	var icone := {"cura": "animo", "dano": "forca", "escudo": "mente"}
	Icones.atributo(c, str(icone.get(cantico.tipo, "mente")), Vector2(faixa.position.x + 22, faixa.get_center().y), 13)
	Tema.texto(c, Tema.fonte("texto_negrito"), Vector2(faixa.position.x + 42, faixa.get_center().y + 7), str(nomes.get(cantico.tipo, cantico.tipo)),
		18, Tema.TEXTO, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)
	Tema.texto(c, Tema.fonte("numero"), Vector2(faixa.position.x + 112, faixa.get_center().y + 10), str(int(cantico.valor)), 28,
		Tema.OURO_CLARO, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)
	Icones.emblema(c, f, Vector2(faixa.end.x - 22, faixa.get_center().y), 16)

	PartesCarta.caixa_texto(c, Rect2(14, 308, 252, 82), "", "%s Criatura da mesma facção: +15%%." % cantico.descricao)
	PartesCarta.rodape(c, "Cântico", "nota", cor)
	if c.selecionada:
		PartesCarta.fita(c, "Selecionada", cor)
