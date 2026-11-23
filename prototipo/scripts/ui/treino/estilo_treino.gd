class_name EstiloTreino
extends RefCounted
## Cores, molduras, textos e ícones compartilhados pelos componentes da Sala de Treino (cenas/ui/treino).
## Os desenhos são feitos em código, como em Icones; nada aqui depende de arquivo de imagem.

const COR_VOCE := Color("#5fb8ff")
const COR_OPONENTE := Color("#ff7a5c")
const COR_DECK := Color("#4fd27a")
const COR_ENERGIA := Color("#ff6b6b")
const FUNDO_FICHA := Color("#151c27")
const FUNDO_FICHA_DECK := Color("#16291f")
const FUNDO_ESCURO := Color("#0a0f17")
const TEXTO_SECUNDARIO := Color("#d3dbe6")

static var _molduras: Dictionary = {}


## Caixa arredondada com margens internas, para o estilo "panel" de um PanelContainer. Fica em cache e é
## compartilhada: não a altere.
static func moldura(fundo: Color, borda: Color, largura: int, raio: int, margem_h: int, margem_v: int,
		brilho := Color(0, 0, 0, 0), tamanho_brilho := 0) -> StyleBoxFlat:
	var chave := [fundo, borda, largura, raio, margem_h, margem_v, brilho, tamanho_brilho]
	if _molduras.has(chave):
		return _molduras[chave]
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fundo
	estilo.border_color = borda
	estilo.set_border_width_all(largura)
	estilo.set_corner_radius_all(raio)
	estilo.anti_aliasing = true
	estilo.content_margin_left = margem_h
	estilo.content_margin_right = margem_h
	estilo.content_margin_top = margem_v
	estilo.content_margin_bottom = margem_v
	if tamanho_brilho > 0:
		estilo.shadow_color = brilho
		estilo.shadow_size = tamanho_brilho
	_molduras[chave] = estilo
	return estilo


## Recarga base do poder em segundos (a própria do poder ou a padrão do deck pelo custo).
static func recarga(p: PoderDados) -> float:
	if p.recarga_base > 0.0:
		return p.recarga_base
	var aj := Dados.ajustes(&"combate") as AjustesCombate
	return Atributos.recarga_carta_base(p.custo, aj) if aj != null else 0.0


## Número com 1 casa e vírgula ("2,8"); inteiro sem casas ("3").
static func numero(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return str(int(roundf(v)))
	return ("%.1f" % v).replace(".", ",")


## "Projétil", "Área", "Investida", "Salto" ou "Golpe".
static func nome_tipo(p: PoderDados) -> String:
	return str(PoderDados.ARQUETIPOS.get(p.arquetipo, "Golpe"))


## Nome do elemento principal do poder ("" se não tiver).
static func nome_elemento(p: PoderDados) -> String:
	var el := p.elemento_principal()
	return str(Regras.ELEMENTOS[el]["nome"]) if Regras.ELEMENTOS.has(el) else ""


## Cor do elemento principal do poder (neutra se não tiver).
static func cor_poder(p: PoderDados) -> Color:
	var el := p.elemento_principal()
	return Regras.ELEMENTOS[el]["cor"] if Regras.ELEMENTOS.has(el) else Tema.MOLDURA_NEUTRA[1]


## "Projétil · Dano 11 · Recarga 2,8 s".
static func texto_numeros(p: PoderDados) -> String:
	return "%s  ·  Dano %d  ·  Recarga %s s" % [nome_tipo(p), int(p.dano_base), numero(recarga(p))]


## "+6 de dano se o monstro for de Brasa." ("" se o poder não tem bônus de elemento).
static func texto_bonus(p: PoderDados) -> String:
	var partes := PackedStringArray()
	for el: String in p.bonus_elemento:
		if Regras.ELEMENTOS.has(el):
			partes.append("+%d de dano se a criatura for de %s." % [p.bonus_elemento[el], str(Regras.ELEMENTOS[el]["nome"])])
	return " ".join(partes)


## Efeito completo do poder em texto para o jogador (condição, atordoamento, empurrão, teleguiado).
static func texto_efeito(p: PoderDados) -> String:
	var partes := PackedStringArray()
	if p.condicao != null:
		var condicao := p.condicao.descrever_para_jogador(CartaVisual.cantico_habilitado())
		if condicao != "":
			partes.append(condicao)
	if p.atordoamento > 0.0:
		partes.append("Atordoa o alvo por %s s." % numero(p.atordoamento))
	if p.empurrao > 0.0:
		partes.append("Empurra o alvo.")
	if p.teleguiado > 0.0:
		partes.append("Persegue o alvo.")
	var bonus := texto_bonus(p)
	if bonus != "":
		partes.append(bonus)
	return " ".join(partes) if not partes.is_empty() else "Sem efeito extra."


## Ícone do poder: chip octogonal na cor do elemento com o glifo do tipo dentro.
static func icone_poder(ci: CanvasItem, p: PoderDados, c: Vector2, r: float) -> void:
	var el := p.elemento_principal()
	var clara: Color = Regras.ELEMENTOS[el]["clara"] if Regras.ELEMENTOS.has(el) else Tema.MOLDURA_NEUTRA[2]
	Icones.chip(ci, c, r, cor_poder(p))
	Icones.arquetipo(ci, p.arquetipo, c, r * 0.52, clara)


## Coração (Energia).
static func coracao(ci: CanvasItem, c: Vector2, r: float, cor := COR_ENERGIA) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var t := TAU * float(i) / 32.0
		var x := 16.0 * pow(sin(t), 3.0)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(c + Vector2(x, y + 2.0) / 17.0 * r)
	ci.draw_colored_polygon(pts, cor)
	ci.draw_polyline(Icones.fechar(pts), Icones.CONTORNO, maxf(1.0, r * 0.12), true)


## Relógio (recarga).
static func relogio(ci: CanvasItem, c: Vector2, r: float, cor: Color) -> void:
	ci.draw_arc(c, r * 0.85, 0.0, TAU, 28, cor, maxf(1.5, r * 0.2), true)
	ci.draw_line(c, c + Vector2(0, -0.52) * r, cor, maxf(1.5, r * 0.2), true)
	ci.draw_line(c, c + Vector2(0.4, 0.16) * r, cor, maxf(1.5, r * 0.2), true)


## Estrela de impacto (dano).
static func impacto(ci: CanvasItem, c: Vector2, r: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := -PI / 2.0 + TAU * float(i) / 16.0
		pts.append(c + Vector2(cos(a), sin(a)) * r * (1.0 if i % 2 == 0 else 0.46))
	ci.draw_colored_polygon(pts, cor)


## Tecla desenhada como uma teclinha (E, F, 1, 2...).
static func tecla(ci: CanvasItem, r: Rect2, letra: String, tamanho: int) -> void:
	ci.draw_style_box(Tema.caixa(Color("#2a3445"), Tema.OURO, 2, 6), r)
	var f := Tema.fonte("texto_negrito")
	var base := r.position.y + r.size.y / 2.0 + tamanho * 0.36
	ci.draw_string(f, Vector2(r.position.x, base), letra, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, tamanho, Tema.OURO_CLARO)
