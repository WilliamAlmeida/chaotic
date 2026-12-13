class_name Tema
extends RefCounted
## Identidade visual do jogo (ver docs/gui-conceito.md): paleta, fontes e estilos usados
## nos desenhos em _draw. O tema dos Controls fica em res://ui/tema.tres.
## Fontes: Cinzel (títulos), Rajdhani (números), Exo 2 (texto). Licença OFL em res://fontes.

const CARVAO := Color("#0f1620")
const PAINEL := Color("#1e2936")
const MEDIO := Color("#3a4657")
const PERGAMINHO := Color("#f2e7d6")
const PERGAMINHO_ESCURO := Color("#d8c6a6")
const OURO := Color("#e8b75a")
const OURO_CLARO := Color("#ffe3a0")
const OURO_ESCURO := Color("#7a5a22")
const TEXTO := Color("#f4efe6")
const TEXTO_SUAVE := Color("#a9b4c4")
const TEXTO_ESCURO := Color("#2a2018")
const VERDE_ATIVO := Color("#2f9e4a")
const VERMELHO := Color("#d9452b")

## Molduras por tipo de carta (cor escura, cor da borda, cor clara).
const MOLDURA_EQUIPAMENTO := [Color("#16263a"), Color("#6fa8dc"), Color("#cfe6ff")]
const MOLDURA_LOCAL := [Color("#3a2a10"), Color("#e8b75a"), Color("#fff0c0")]
const MOLDURA_NEUTRA := [Color("#1e2936"), Color("#8a97ab"), Color("#dfe6f0")]

const ARQUIVOS_FONTE := {
	"titulo": "res://fontes/Cinzel-Bold.woff2",
	"numero": "res://fontes/Rajdhani-Bold.woff2",
	"texto": "res://fontes/Exo2-Medium.woff2",
	"texto_negrito": "res://fontes/Exo2-Bold.woff2",
}

## Limite do cache de caixas (brilhos pulsantes geram muitas cores diferentes).
const MAX_CAIXAS := 512

static var _fontes: Dictionary = {}
static var _caixas: Dictionary = {}


static func fonte(nome: String) -> Font:
	if _fontes.has(nome):
		return _fontes[nome]
	var caminho: String = ARQUIVOS_FONTE.get(nome, "")
	var f: Font = ThemeDB.fallback_font
	if caminho != "" and ResourceLoader.exists(caminho):
		f = load(caminho)
	_fontes[nome] = f
	return f


## Caixa arredondada para draw_style_box. Fica em cache e é compartilhada: não a altere
## (use os parâmetros, como centro = false para só a borda).
static func caixa(fundo: Color, borda: Color, largura := 2, raio := 10, brilho := Color(0, 0, 0, 0), tamanho_brilho := 0, centro := true) -> StyleBoxFlat:
	var chave := [fundo, borda, largura, raio, brilho, tamanho_brilho, centro]
	if _caixas.has(chave):
		return _caixas[chave]
	if _caixas.size() >= MAX_CAIXAS:
		_caixas.clear()
	var estilo := StyleBoxFlat.new()
	estilo.draw_center = centro
	estilo.bg_color = fundo
	estilo.border_color = borda
	estilo.set_border_width_all(largura)
	estilo.set_corner_radius_all(raio)
	estilo.anti_aliasing = true
	if tamanho_brilho > 0:
		estilo.shadow_color = brilho
		estilo.shadow_size = tamanho_brilho
	_caixas[chave] = estilo
	return estilo


## Desenha texto com contorno (para ficar legível sobre arte).
static func texto(ci: CanvasItem, f: Font, pos: Vector2, s: String, tamanho: int, cor: Color,
		largura := -1.0, alinhamento := HORIZONTAL_ALIGNMENT_LEFT, contorno := 0, cor_contorno := Color(0, 0, 0, 0.85)) -> void:
	# Com largura, o que não cabe termina em "…" (layout estável: nada de texto cortado no meio da palavra).
	if largura > 0.0 and f != null:
		s = reticencias(f, s, tamanho, largura)
	if contorno > 0:
		ci.draw_string_outline(f, pos, s, alinhamento, largura, tamanho, contorno, cor_contorno)
	ci.draw_string(f, pos, s, alinhamento, largura, tamanho, cor)


## `s` cortado com "…" para caber em `largura` px no `tamanho` (inteiro se já cabe).
static func reticencias(f: Font, s: String, tamanho: int, largura: float) -> String:
	if f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x <= largura:
		return s
	var corte := s
	while corte.length() > 1 and f.get_string_size(corte + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > largura:
		corte = corte.substr(0, corte.length() - 1)
	return corte.strip_edges() + "…"


## Gradiente vertical num retângulo.
static func gradiente(ci: CanvasItem, r: Rect2, topo: Color, base: Color) -> void:
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	ci.draw_polygon(pts, PackedColorArray([topo, topo, base, base]))


## Gradiente radial aproximado (anéis concêntricos), usado nas artes procedurais.
static func brilho_radial(ci: CanvasItem, c: Vector2, raio: float, cor: Color, passos := 10) -> void:
	for i in passos:
		var k := 1.0 - float(i) / passos
		ci.draw_circle(c, raio * k, Color(cor, cor.a * (1.0 / passos) * 1.6))


## Interruptor (chave liga/desliga) desenhado em código, sem arquivo de imagem: trilho em pílula e botão
## redondo. `t` vai de 0 (desligado) a 1 (ligado), para animar a troca; `foco` acende o contorno.
static func interruptor(ci: CanvasItem, r: Rect2, t: float, foco := false) -> void:
	var raio := r.size.y / 2.0
	var trilho := StyleBoxFlat.new()
	trilho.bg_color = Color("#0a0f17").lerp(VERDE_ATIVO, t)
	trilho.border_color = OURO_CLARO if foco else MEDIO.lightened(0.15).lerp(Color("#8ff0ae"), t)
	trilho.set_border_width_all(3 if foco else 2)
	trilho.set_corner_radius_all(int(raio))
	trilho.anti_aliasing = true
	ci.draw_style_box(trilho, r)
	var c := Vector2(lerpf(r.position.x + raio, r.end.x - raio, t), r.position.y + raio)
	ci.draw_circle(c + Vector2(0, 1.5), raio - 5.0, Color(0, 0, 0, 0.45), true, -1.0, true)
	ci.draw_circle(c, raio - 6.0, TEXTO_SUAVE.lerp(Color.WHITE, t), true, -1.0, true)


## Marca de "ligado" ou "escolhido": disco com um visto, desenhado em código.
static func visto(ci: CanvasItem, c: Vector2, r: float, cor := VERDE_ATIVO) -> void:
	ci.draw_circle(c, r, Color(0.05, 0.03, 0.08, 0.9), true, -1.0, true)
	ci.draw_circle(c, r - 2.0, cor, true, -1.0, true)
	ci.draw_polyline(PackedVector2Array([c + Vector2(-0.46, 0.02) * r, c + Vector2(-0.1, 0.38) * r,
		c + Vector2(0.5, -0.34) * r]), Color.WHITE, maxf(2.0, r * 0.24), true)
