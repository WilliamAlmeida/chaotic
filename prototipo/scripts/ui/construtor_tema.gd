class_name ConstrutorTema
extends RefCounted
## Gera o tema global do jogo (res://ui/tema.tres) a partir do guia de interface (design/ux/guia-de-interface.md):
## contorno escuro em tudo, cantos chanfrados, foco do controle em ciano com brilho, ouro nos destaques. Parte do
## tema que já existe (mantém as variações dele: Banner, BotaoLutar, PainelResultado, Seta) e define o estilo de
## todos os tipos básicos de Control, para nenhuma tela ficar com a cara padrão do Godot. Os ícones (puxador do
## deslizante, caixa de seleção, chave, seta) são desenhados aqui, sem arquivo de imagem. Botões, painéis, abas,
## dica e separador usam o kit dourado pintado (res://ui/kit_dourado/, gerado no Gemini a partir das molduras do HUD
## da luta), fatiado em 9 partes: os cantos ficam fixos e as bordas esticam. Os estados do botão (sobre, apertado,
## desligado) são a mesma moldura com outra cor de modulação.
## Rodar: godot --headless --path prototipo res://ferramentas/gerar_tema.tscn

const CAMINHO := "res://ui/tema.tres"
const KIT := "res://ui/kit_dourado/%s.png"

## Fatias de cada peça do kit: (esquerda, cima, direita, baixo) em pixels da textura. Nos botões, cima + baixo
## cobrem quase toda a altura, para o losango das pontas não esticar.
const FATIAS := {
	"botao": Vector4(26, 22, 26, 22),
	"botao_secundario": Vector4(24, 22, 24, 22),
	"botao_perigo": Vector4(26, 22, 26, 22),
	"botao_ouro": Vector4(28, 23, 28, 23),
	"botao_lutar": Vector4(36, 34, 36, 34),
	"painel": Vector4(16, 16, 16, 16),
	"painel_ouro": Vector4(32, 32, 32, 32),
	"painel_verde": Vector4(32, 32, 32, 32),
	"painel_hud": Vector4(16, 16, 16, 16),
	"dica": Vector4(16, 16, 16, 16),
	"aba": Vector4(10, 8, 10, 8),
	"aba_sobre": Vector4(10, 8, 10, 8),
	"aba_ativa": Vector4(10, 8, 10, 10),
	"aba_desligada": Vector4(10, 8, 10, 8),
	"aba_trapezio": Vector4(18, 8, 18, 8),
	"aba_trapezio_ativa": Vector4(20, 13, 20, 8),
	"separador": Vector4(20, 0, 20, 0),
}
## Modulação dos estados do botão sobre a moldura.
## Folga (px) do anel de foco em volta da moldura (a mesma do gerar_foco.py).
const FOLGA_FOCO := 8.0
const COR_SOBRE := Color(1.2, 1.15, 1.05)
const COR_APERTADO := Color(0.78, 0.76, 0.72)
const COR_DESLIGADO := Color(0.55, 0.55, 0.6, 0.55)

const CARVAO := Color("#0f1620")
const AZUL_NOITE := Color("#181a26")
const ELEVADO := Color("#212a3a")
const ELEVADO_CLARO := Color("#2c3850")
const CONTORNO := Color("#10121d")
const BORDA := Color("#3e4c63")
const OURO := Color("#e8b75a")
const OURO_CLARO := Color("#ffe3a0")
const OURO_ESCURO := Color("#7a5a22")
const CIANO := Color("#00d2ff")
const TEXTO := Color("#f4efe6")
const TEXTO_SUAVE := Color("#a9b4c4")
const VIDA := Color("#1ee891")
const ALERTA := Color("#ff455e")

## Cantos (chanfro) por tipo de peça.
const CANTO_BOTAO := 7
const CANTO_PAINEL := 12
const CANTO_CHIP := 4


## Monta o tema: `base` é o tema atual (as variações dele ficam).
static func construir(base: Theme) -> Theme:
	var t: Theme = base.duplicate() if base != null else Theme.new()
	var texto := load("res://fontes/Exo2-Medium.woff2") as Font
	var negrito := load("res://fontes/Exo2-Bold.woff2") as Font
	var titulo := load("res://fontes/Cinzel-Bold.woff2") as Font
	var numero := load("res://fontes/Rajdhani-Bold.woff2") as Font
	t.default_font = texto
	t.default_font_size = 18
	_botoes(t, negrito)
	_paineis(t)
	_textos(t, titulo, numero, texto)
	_selecao(t, negrito)
	_barras(t)
	_listas(t, texto)
	return t


## Caixa chanfrada com contorno e, opcionalmente, brilho (sombra colorida) e sombra de profundidade.
static func caixa(fundo: Color, borda: Color, largura := 2, canto := CANTO_BOTAO, brilho := Color(0, 0, 0, 0),
		tamanho_brilho := 0, margem := Vector4(14, 8, 14, 8)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(canto)
	s.corner_detail = 1
	s.anti_aliasing = true
	s.content_margin_left = margem.x
	s.content_margin_top = margem.y
	s.content_margin_right = margem.z
	s.content_margin_bottom = margem.w
	if tamanho_brilho > 0:
		s.shadow_color = brilho
		s.shadow_size = tamanho_brilho
	return s


## Moldura do kit dourado fatiada em 9 (FATIAS); `conteudo` = respiro do texto (esquerda, cima, direita, baixo).
static func moldura(nome: String, conteudo: Vector4, cor := Color.WHITE) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(KIT % nome) as Texture2D
	var f: Vector4 = FATIAS[nome]
	s.texture_margin_left = f.x
	s.texture_margin_top = f.y
	s.texture_margin_right = f.z
	s.texture_margin_bottom = f.w
	s.content_margin_left = conteudo.x
	s.content_margin_top = conteudo.y
	s.content_margin_right = conteudo.z
	s.content_margin_bottom = conteudo.w
	s.modulate_color = cor
	return s


## Os 4 estados de um botão com a mesma moldura: o apertado desce o texto 2 px.
static func _botao_moldura(t: Theme, tipo: StringName, nome: String, conteudo: Vector4, p_foco: StyleBox) -> void:
	_estilos(t, tipo, moldura(nome, conteudo), moldura(nome, conteudo, COR_SOBRE),
			moldura(nome, conteudo + Vector4(0, 2, 0, -2), COR_APERTADO), moldura(nome, conteudo, COR_DESLIGADO),
			p_foco)


## Foco de uma moldura do kit: anel com brilho no contorno exato da peça (ui/kit_dourado/<nome>_foco.png, gerado
## por ferramentas/kit_dourado/gerar_foco.py), na cor da família do botão. Passa FOLGA_FOCO px para fora da peça.
static func foco_moldura(nome: String, cor := CIANO) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(KIT % (nome + "_foco")) as Texture2D
	var f: Vector4 = FATIAS[nome] + Vector4.ONE * FOLGA_FOCO
	s.texture_margin_left = f.x
	s.texture_margin_top = f.y
	s.texture_margin_right = f.z
	s.texture_margin_bottom = f.w
	s.expand_margin_left = FOLGA_FOCO
	s.expand_margin_top = FOLGA_FOCO
	s.expand_margin_right = FOLGA_FOCO
	s.expand_margin_bottom = FOLGA_FOCO
	s.modulate_color = cor
	return s


## Estilo de foco do controle: só a borda e o brilho (o Godot desenha por cima do estado atual). A cor segue a
## família do botão (ciano no padrão, vermelho claro no de perigo), para o contorno não brigar com o fundo.
static func foco(canto := CANTO_BOTAO, cor := CIANO) -> StyleBoxFlat:
	var s := caixa(Color(0, 0, 0, 0), cor, 3, canto, Color(cor, 0.45), 9)
	s.draw_center = false
	s.expand_margin_left = 2
	s.expand_margin_top = 2
	s.expand_margin_right = 2
	s.expand_margin_bottom = 2
	return s


static func _botoes(t: Theme, fonte: Font) -> void:
	var conteudo := Vector4(26, 11, 26, 11)
	_botao_moldura(t, &"Button", "botao", conteudo, foco_moldura("botao"))
	t.set_font(&"font", &"Button", fonte)
	t.set_font_size(&"font_size", &"Button", 18)
	t.set_color(&"font_color", &"Button", TEXTO)
	t.set_color(&"font_hover_color", &"Button", OURO_CLARO)
	t.set_color(&"font_focus_color", &"Button", TEXTO)
	t.set_color(&"font_pressed_color", &"Button", OURO)
	t.set_color(&"font_hover_pressed_color", &"Button", OURO_CLARO)
	t.set_color(&"font_disabled_color", &"Button", Color(TEXTO_SUAVE, 0.55))
	t.set_constant(&"h_separation", &"Button", 8)
	# Secundário (Voltar, Cancelar): azul-aço.
	_variacao(t, &"BotaoSecundario", &"Button")
	_botao_moldura(t, &"BotaoSecundario", "botao_secundario", Vector4(24, 11, 24, 11),
			foco_moldura("botao_secundario"))
	# Perigo (Sair, Novo jogo sobre um salvo). O sobre clareia a moldura e o texto fica dourado (playtest
	# 2026-12-19: o vermelho não reagia ao mouse).
	_variacao(t, &"BotaoPerigo", &"Button")
	_botao_moldura(t, &"BotaoPerigo", "botao_perigo", conteudo,
			foco_moldura("botao_perigo", ALERTA.lightened(0.25)))
	t.set_color(&"font_hover_color", &"BotaoPerigo", OURO_CLARO)
	# Principal dourado (Continuar na tela inicial): fundo de ouro, texto marrom-escuro; hover clareia e acende.
	_variacao(t, &"BotaoOuro", &"Button")
	_botao_moldura(t, &"BotaoOuro", "botao_ouro", Vector4(28, 12, 28, 12), foco_moldura("botao_ouro"))
	t.set_font(&"font", &"BotaoOuro", load("res://fontes/Cinzel-Bold.woff2") as Font)
	for cor: StringName in [&"font_color", &"font_focus_color", &"font_pressed_color"]:
		t.set_color(cor, &"BotaoOuro", Color("#2a1606"))
	t.set_color(&"font_hover_color", &"BotaoOuro", Color("#1a0d02"))
	t.set_color(&"font_hover_pressed_color", &"BotaoOuro", Color("#1a0d02"))
	# Aba (filtros feitos com botões): ativa = pressionada (toggle).
	_variacao(t, &"Aba", &"Button")
	var c_aba := Vector4(20, 6, 20, 6)
	_estilos(t, &"Aba", moldura("aba", c_aba), moldura("aba_sobre", c_aba), moldura("aba_ativa", c_aba),
			moldura("aba_desligada", c_aba, Color(1, 1, 1, 0.7)), foco_moldura("aba"))
	t.set_stylebox(&"hover_pressed", &"Aba", moldura("aba_ativa", c_aba, COR_SOBRE))
	# Segmento (escolha entre poucas opções lado a lado, ex.: o comportamento do oponente na Sala de Treino): o mesmo
	# visual da aba.
	_variacao(t, &"Segmento", &"Aba")
	# Aba em trapézio (a primeira versão do kit), guardada como variação própria para telas que pedirem esse formato.
	_variacao(t, &"AbaTrapezio", &"Button")
	_estilos(t, &"AbaTrapezio", moldura("aba_trapezio", c_aba), moldura("aba_trapezio", c_aba, COR_SOBRE),
			moldura("aba_trapezio_ativa", c_aba), moldura("aba_trapezio", c_aba, COR_DESLIGADO),
			foco_moldura("aba_trapezio"))
	t.set_stylebox(&"hover_pressed", &"AbaTrapezio", moldura("aba_trapezio_ativa", c_aba, COR_SOBRE))
	t.set_color(&"font_pressed_color", &"AbaTrapezio", OURO_CLARO)
	t.set_color(&"font_hover_pressed_color", &"AbaTrapezio", OURO_CLARO)
	t.set_font_size(&"font_size", &"AbaTrapezio", 18)
	t.set_color(&"font_pressed_color", &"Aba", OURO_CLARO)
	t.set_color(&"font_hover_pressed_color", &"Aba", OURO_CLARO)
	t.set_font_size(&"font_size", &"Aba", 18)
	# Botão Lutar (ação principal): a moldura grande com losangos nos cantos; foco dourado (ciano brigava com o
	# brilho; playtest 2026-12-12).
	_botao_moldura(t, &"BotaoLutar", "botao_lutar", Vector4(38, 23, 38, 23),
			foco_moldura("botao_lutar", OURO_CLARO))


static func _paineis(t: Theme) -> void:
	# Sem margem interna: as telas antigas que usam o painel padrão não mudam de tamanho (a margem fica nas
	# variações PainelOuro e PainelHUD).
	var painel := moldura("painel", Vector4(0, 0, 0, 0))
	t.set_stylebox(&"panel", &"PanelContainer", painel)
	t.set_stylebox(&"panel", &"Panel", painel)
	_variacao(t, &"PainelOuro", &"PanelContainer")
	t.set_stylebox(&"panel", &"PainelOuro", moldura("painel_ouro", Vector4(30, 26, 30, 26)))
	# O mesmo painel em verde: o que já foi vencido (tela Rivais).
	_variacao(t, &"PainelVerde", &"PanelContainer")
	t.set_stylebox(&"panel", &"PainelVerde", moldura("painel_verde", Vector4(30, 26, 30, 26)))
	_variacao(t, &"PainelHUD", &"PanelContainer")
	t.set_stylebox(&"panel", &"PainelHUD", moldura("painel_hud", Vector4(14, 10, 14, 10)))
	# Dica (tooltip).
	t.set_stylebox(&"panel", &"TooltipPanel", moldura("dica", Vector4(14, 9, 14, 9)))
	t.set_color(&"font_color", &"TooltipLabel", TEXTO)
	# Janela/diálogo e menu suspenso.
	t.set_stylebox(&"panel", &"PopupPanel", moldura("painel", Vector4(18, 14, 18, 14)))
	t.set_stylebox(&"panel", &"PopupMenu", moldura("painel_hud", Vector4(8, 8, 8, 8)))
	t.set_stylebox(&"hover", &"PopupMenu", caixa(ELEVADO_CLARO, CIANO, 1, CANTO_CHIP))
	t.set_color(&"font_color", &"PopupMenu", TEXTO)
	t.set_color(&"font_hover_color", &"PopupMenu", OURO_CLARO)
	t.set_stylebox(&"separator", &"HSeparator", moldura("separador", Vector4(0, 7, 0, 7)))
	t.set_constant(&"separation", &"HSeparator", 14)
	t.set_stylebox(&"separator", &"VSeparator", _linha(OURO_ESCURO, false))


static func _textos(t: Theme, titulo: Font, numero: Font, texto: Font) -> void:
	t.set_color(&"font_color", &"Label", TEXTO)
	t.set_color(&"font_outline_color", &"Label", CONTORNO)
	_variacao(t, &"TituloTela", &"Label")
	t.set_font(&"font", &"TituloTela", titulo)
	t.set_font_size(&"font_size", &"TituloTela", 44)
	t.set_color(&"font_color", &"TituloTela", OURO)
	t.set_constant(&"outline_size", &"TituloTela", 8)
	t.set_color(&"font_outline_color", &"TituloTela", CONTORNO)
	_variacao(t, &"TituloPainel", &"Label")
	t.set_font(&"font", &"TituloPainel", titulo)
	t.set_font_size(&"font_size", &"TituloPainel", 26)
	t.set_color(&"font_color", &"TituloPainel", OURO)
	_variacao(t, &"TextoSuave", &"Label")
	t.set_font(&"font", &"TextoSuave", texto)
	t.set_font_size(&"font_size", &"TextoSuave", 18)
	t.set_color(&"font_color", &"TextoSuave", TEXTO_SUAVE)
	_variacao(t, &"Numero", &"Label")
	t.set_font(&"font", &"Numero", numero)
	t.set_font_size(&"font_size", &"Numero", 24)
	t.set_color(&"font_color", &"Numero", OURO_CLARO)
	t.set_color(&"default_color", &"RichTextLabel", TEXTO)


static func _selecao(t: Theme, fonte: Font) -> void:
	# Chave liga/desliga e caixa de seleção: texto + ícone desenhado.
	for tipo: StringName in [&"CheckButton", &"CheckBox"]:
		var vazio := caixa(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, CANTO_CHIP, Color(0, 0, 0, 0), 0,
				Vector4(6, 4, 6, 4))
		var sobre := caixa(Color(ELEVADO, 0.6), Color(0, 0, 0, 0), 0, CANTO_CHIP, Color(0, 0, 0, 0), 0,
				Vector4(6, 4, 6, 4))
		_estilos(t, tipo, vazio, sobre, vazio, vazio, foco(CANTO_CHIP))
		t.set_font(&"font", tipo, fonte)
		t.set_color(&"font_color", tipo, TEXTO)
		t.set_color(&"font_hover_color", tipo, OURO_CLARO)
		t.set_color(&"font_pressed_color", tipo, TEXTO)
		t.set_color(&"font_hover_pressed_color", tipo, OURO_CLARO)
		t.set_color(&"font_focus_color", tipo, TEXTO)
	t.set_icon(&"checked", &"CheckButton", _chave(true))
	t.set_icon(&"unchecked", &"CheckButton", _chave(false))
	t.set_icon(&"checked_disabled", &"CheckButton", _chave(true, 0.4))
	t.set_icon(&"unchecked_disabled", &"CheckButton", _chave(false, 0.4))
	t.set_icon(&"checked", &"CheckBox", _caixinha(true))
	t.set_icon(&"unchecked", &"CheckBox", _caixinha(false))
	t.set_icon(&"radio_checked", &"CheckBox", _caixinha(true))
	t.set_icon(&"radio_unchecked", &"CheckBox", _caixinha(false))
	# Lista suspensa: o mesmo botão, com a seta ouro.
	var normal := t.get_stylebox(&"normal", &"Button")
	_estilos(t, &"OptionButton", normal, t.get_stylebox(&"hover", &"Button"), t.get_stylebox(&"pressed", &"Button"),
			t.get_stylebox(&"disabled", &"Button"), foco_moldura("botao"))
	t.set_icon(&"arrow", &"OptionButton", _seta())
	t.set_font(&"font", &"OptionButton", fonte)
	t.set_color(&"font_color", &"OptionButton", TEXTO)
	t.set_color(&"font_hover_color", &"OptionButton", OURO_CLARO)
	t.set_color(&"font_focus_color", &"OptionButton", TEXTO)
	# Campo de texto.
	t.set_stylebox(&"normal", &"LineEdit", caixa(CARVAO, BORDA, 2, CANTO_CHIP))
	t.set_stylebox(&"focus", &"LineEdit", foco(CANTO_CHIP))
	t.set_color(&"font_color", &"LineEdit", TEXTO)
	# Abas de TabBar/TabContainer.
	var c_aba := Vector4(20, 6, 20, 6)
	var aba := moldura("aba", c_aba)
	var aba_on := moldura("aba_ativa", c_aba)
	var aba_h := moldura("aba_sobre", c_aba)
	for tipo: StringName in [&"TabBar", &"TabContainer"]:
		t.set_stylebox(&"tab_unselected", tipo, aba)
		t.set_stylebox(&"tab_selected", tipo, aba_on)
		t.set_stylebox(&"tab_hovered", tipo, aba_h)
		t.set_stylebox(&"tab_focus", tipo, foco_moldura("aba"))
		t.set_color(&"font_selected_color", tipo, OURO_CLARO)
		t.set_color(&"font_unselected_color", tipo, TEXTO_SUAVE)
		t.set_color(&"font_hovered_color", tipo, TEXTO)
	t.set_stylebox(&"panel", &"TabContainer", t.get_stylebox(&"panel", &"PanelContainer"))


static func _barras(t: Theme) -> void:
	# Deslizante: trilho carvão com contorno, parte cheia em ouro, puxador losango.
	var trilho := caixa(CARVAO, CONTORNO, 2, CANTO_CHIP, Color(0, 0, 0, 0), 0, Vector4(0, 5, 0, 5))
	var cheio := caixa(OURO, CONTORNO, 2, CANTO_CHIP, Color(0, 0, 0, 0), 0, Vector4(0, 5, 0, 5))
	var cheio_foco := caixa(OURO_CLARO, CONTORNO, 2, CANTO_CHIP, Color(0, 0, 0, 0), 0, Vector4(0, 5, 0, 5))
	t.set_stylebox(&"slider", &"HSlider", trilho)
	t.set_stylebox(&"grabber_area", &"HSlider", cheio)
	t.set_stylebox(&"grabber_area_highlight", &"HSlider", cheio_foco)
	t.set_icon(&"grabber", &"HSlider", _losango(OURO))
	t.set_icon(&"grabber_highlight", &"HSlider", _losango(CIANO))
	t.set_icon(&"grabber_disabled", &"HSlider", _losango(TEXTO_SUAVE))
	t.set_stylebox(&"focus", &"HSlider", foco(CANTO_CHIP))
	# Barra de progresso: fundo carvão com contorno; preenchimento ouro (o uso troca a cor por override).
	t.set_stylebox(&"background", &"ProgressBar", caixa(CARVAO, CONTORNO, 2, CANTO_CHIP, Color(0, 0, 0, 0), 0,
			Vector4(0, 0, 0, 0)))
	t.set_stylebox(&"fill", &"ProgressBar", caixa(OURO, CONTORNO, 2, CANTO_CHIP, Color(0, 0, 0, 0), 0,
			Vector4(0, 0, 0, 0)))
	t.set_color(&"font_color", &"ProgressBar", TEXTO)
	t.set_color(&"font_outline_color", &"ProgressBar", CONTORNO)
	t.set_constant(&"outline_size", &"ProgressBar", 4)


static func _listas(t: Theme, fonte: Font) -> void:
	t.set_stylebox(&"panel", &"ItemList", caixa(CARVAO, BORDA, 2, CANTO_CHIP))
	t.set_stylebox(&"selected", &"ItemList", caixa(OURO_ESCURO, OURO, 1, CANTO_CHIP))
	t.set_stylebox(&"selected_focus", &"ItemList", caixa(OURO_ESCURO, CIANO, 2, CANTO_CHIP))
	t.set_stylebox(&"focus", &"ItemList", foco(CANTO_CHIP))
	t.set_font(&"font", &"ItemList", fonte)
	t.set_color(&"font_color", &"ItemList", TEXTO)
	t.set_color(&"font_selected_color", &"ItemList", OURO_CLARO)


static func _estilos(t: Theme, tipo: StringName, normal: StyleBox, hover: StyleBox, pressed: StyleBox,
		disabled: StyleBox, p_foco: StyleBox) -> void:
	t.set_stylebox(&"normal", tipo, normal)
	t.set_stylebox(&"hover", tipo, hover)
	t.set_stylebox(&"pressed", tipo, pressed)
	t.set_stylebox(&"hover_pressed", tipo, pressed)
	t.set_stylebox(&"disabled", tipo, disabled)
	t.set_stylebox(&"focus", tipo, p_foco)


static func _variacao(t: Theme, nome: StringName, base: StringName) -> void:
	t.set_type_variation(nome, base)


static func _linha(cor: Color, horizontal: bool) -> StyleBoxLine:
	var l := StyleBoxLine.new()
	l.color = cor
	l.thickness = 2
	l.vertical = not horizontal
	return l


# --- Ícones desenhados -------------------------------------------------------------------------------------------

## Imagem com a forma pintada por uma função (x, y) -> Color, com supersampling 3×3 (borda suave).
static func _desenhar(largura: int, altura: int, pintar: Callable) -> ImageTexture:
	var img := Image.create(largura, altura, false, Image.FORMAT_RGBA8)
	for y: int in altura:
		for x: int in largura:
			var soma := Color(0, 0, 0, 0)
			for sy: int in 3:
				for sx: int in 3:
					var c: Color = pintar.call(x + (sx + 0.5) / 3.0, y + (sy + 0.5) / 3.0)
					soma += Color(c.r * c.a, c.g * c.a, c.b * c.a, c.a)
			if soma.a > 0.0:
				img.set_pixel(x, y, Color(soma.r / soma.a, soma.g / soma.a, soma.b / soma.a, soma.a / 9.0))
	return ImageTexture.create_from_image(img)


## Puxador do deslizante: losango com contorno escuro.
static func _losango(cor: Color) -> ImageTexture:
	var n := 22.0
	return _desenhar(22, 22, func(x: float, y: float) -> Color:
		var d := absf(x - n * 0.5) + absf(y - n * 0.5)
		if d <= n * 0.5 - 3.0:
			return cor if d > 3.0 else cor.lightened(0.35)
		if d <= n * 0.5:
			return CONTORNO
		return Color(0, 0, 0, 0))


## Chave liga/desliga: trilho chanfrado e botão; ligada = verde, botão à direita.
static func _chave(ligada: bool, alfa := 1.0) -> ImageTexture:
	var w := 48.0
	var h := 26.0
	var trilho := (VIDA.darkened(0.25) if ligada else CARVAO)
	var botao := (TEXTO if ligada else TEXTO_SUAVE)
	var cx := w - h * 0.5 if ligada else h * 0.5
	return _desenhar(int(w), int(h), func(x: float, y: float) -> Color:
		var dentro := x >= 0 and x <= w and y >= 0 and y <= h and (x + y >= 5 and (w - x) + y >= 5 \
				and x + (h - y) >= 5 and (w - x) + (h - y) >= 5)
		if not dentro:
			return Color(0, 0, 0, 0)
		var borda := x < 2 or y < 2 or x > w - 2 or y > h - 2 or x + y < 7 or (w - x) + y < 7 \
				or x + (h - y) < 7 or (w - x) + (h - y) < 7
		var c := CONTORNO if borda else trilho
		var d := Vector2(x - cx, y - h * 0.5).length()
		if d <= h * 0.5 - 4.0:
			c = botao
		elif d <= h * 0.5 - 2.5:
			c = CONTORNO
		return Color(c, c.a * alfa))


## Caixa de seleção: quadrado chanfrado; marcada = ouro com visto escuro.
static func _caixinha(marcada: bool) -> ImageTexture:
	var n := 24.0
	return _desenhar(24, 24, func(x: float, y: float) -> Color:
		var canto := x + y >= 4 and (n - x) + y >= 4 and x + (n - y) >= 4 and (n - x) + (n - y) >= 4
		if not canto:
			return Color(0, 0, 0, 0)
		var borda := x < 2.5 or y < 2.5 or x > n - 2.5 or y > n - 2.5
		if borda:
			return CONTORNO if marcada else BORDA.lightened(0.2)
		if not marcada:
			return CARVAO
		# Visto: dois segmentos grossos.
		var p := Vector2(x, y)
		if _dist_segmento(p, Vector2(6, 12.5), Vector2(10.5, 17)) < 2.2 \
				or _dist_segmento(p, Vector2(10.5, 17), Vector2(18, 7.5)) < 2.2:
			return CONTORNO
		return OURO)


## Seta da lista suspensa: triângulo ouro apontando para baixo.
static func _seta() -> ImageTexture:
	return _desenhar(16, 12, func(x: float, y: float) -> Color:
		var meio := 8.0
		var largura := (12.0 - y) * 0.75
		if y >= 1.5 and y <= 11.0 and absf(x - meio) <= largura:
			return OURO if absf(x - meio) <= largura - 1.2 and y >= 2.5 else CONTORNO
		return Color(0, 0, 0, 0))


static func _dist_segmento(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var k := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * k)
