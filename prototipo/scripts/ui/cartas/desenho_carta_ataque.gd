class_name DesenhoCartaAtaque
extends RefCounted
## Carta de ataque grande (240x300, loadout): moldura na cor do elemento, nome, custo no selo, o arquétipo em
## destaque na arte com o dano (bônus de elemento somado), recarga, chips de efeito/condição e o texto
## completo da condição. Na luta a mão usa CartaMao, mais compacta.


static func desenhar(c: CartaVisual) -> void:
	var atk := c.recurso as PoderDados
	if atk == null:
		vazia(c)
		return
	var cs := DesenhoPoder.cores(atk)
	var escura: Color = cs[0]
	var cor: Color = cs[1]
	var clara: Color = cs[2]
	PartesCarta.moldura(c, escura, cor, clara)
	PartesCarta.faixa_nome(c, atk.nome, cor, 160, Rect2(10, 10, 220, 38))
	PartesCarta.selo(c, str(atk.custo), escura, Vector2(208, 29), 18)

	var arte := Rect2(12, 52, 216, 112)
	PartesCarta.fundo_arte(c, arte, clara, cor.darkened(0.45), escura)
	if not PartesCarta.arte_arquivo(c, arte):
		var centro := arte.get_center() + Vector2(0, -8)
		Tema.brilho_radial(c, centro, 64, Color(1, 1, 1, 0.7))
		Icones.arquetipo(c, atk.arquetipo, centro, 32, Color(1, 1, 1, 0.95))
	var els := _elementos(c)
	var local: LocalDados = c.dono.local if c.dono != null else null
	var dano := LeituraCarta.dano_total(atk, els, local)
	PartesCarta.chip_valor(c, Vector2(arte.position.x + 5, arte.end.y - 35), "espada", str(dano), Color("#e6e6e6"))
	var bx := arte.end.x - 20
	for el: String in atk.bonus_elemento:
		var aceso := els.has(el)
		Icones.elemento(c, el, Vector2(bx, arte.end.y - 18), 13, aceso)
		Tema.texto(c, Tema.fonte("numero"), Vector2(bx - 50, arte.end.y - 10), "+%d" % int(atk.bonus_elemento[el]), 21,
			Tema.TEXTO if aceso else Tema.TEXTO_SUAVE, 32, HORIZONTAL_ALIGNMENT_RIGHT, 3)
		bx -= 64

	# Arquétipo e recarga, depois os chips.
	var linha := "%s  ·  " % PoderDados.ARQUETIPOS.get(atk.arquetipo, "")
	var f := Tema.fonte("texto_negrito")
	Tema.texto(c, f, Vector2(14, 186), linha, 15, Tema.TEXTO_SUAVE)
	var x := 14 + f.get_string_size(linha, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	Icones.relogio(c, Vector2(x + 7, 181), 6, Tema.TEXTO_SUAVE)
	Tema.texto(c, f, Vector2(x + 17, 186), LeituraCarta.segundos(LeituraCarta.recarga(atk, c.dono)) + " s", 15, Tema.TEXTO_SUAVE)
	var cantico := CartaVisual.cantico_habilitado()
	DesenhoPoder.chips(c, LeituraCarta.chips(atk, c.dono, c.alvo, cantico), Rect2(12, 194, 216, 26), 15, cor)
	var texto_cond := "" if atk.condicao == null else atk.condicao.descrever_para_jogador(cantico)
	if texto_cond != "":
		c.draw_multiline_string(Tema.fonte("texto"), Vector2(14, 240), texto_cond, HORIZONTAL_ALIGNMENT_LEFT, 212, 14, 2, Tema.TEXTO)
	PartesCarta.rodape(c, "Ataque", "", cor)
	if c.selecionada:
		PartesCarta.fita(c, "Selecionada", cor)


static func _elementos(c: CartaVisual) -> Array:
	if c.dono != null:
		return c.dono.elementos
	if not c.elementos_dono.is_empty():
		return c.elementos_dono
	# Sem contexto: todos acesos (mostra o máximo que a carta dá).
	return Regras.ELEMENTOS.keys()


## Espaço vazio da mão.
static func vazia(c: CartaVisual) -> void:
	c.draw_style_box(Tema.caixa(Color(Tema.CARVAO, 0.6), Color(Tema.MEDIO, 0.7), 3, 16), Rect2(Vector2.ZERO, c.base))
	if c.progresso >= 1.0:
		Tema.texto(c, Tema.fonte("titulo"), Vector2(0, c.base.y / 2.0), "—", 30, Tema.TEXTO_SUAVE, c.base.x, HORIZONTAL_ALIGNMENT_CENTER)
