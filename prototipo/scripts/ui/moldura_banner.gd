class_name MolduraBanner
extends Control
## Letreiro da luta (nó FundoBanner do hud.tscn; plano v1, H7): a faixa de vidro com moldura dourada atrás do
## Banner acompanha o texto. Largura = texto + margens, entre LARGURA_MIN e LARGURA_MAX, centralizada. Texto que
## não cabe numa linha no tamanho cheio diminui até TAMANHO_MIN_1_LINHA; se ainda não couber, quebra em 2 linhas
## (TAMANHO_MAX_2_LINHAS para baixo). A faixa muda de largura deslizando (sem pulo) e some com o alfa do Banner.
## A arte (ArteHud "faixa_banner") é cortada em 5 fatias: as pontas e o losango do meio não esticam.
##
## Ligação no Hud: `%FundoBanner.rotulo = _banner` no _ready e `%FundoBanner.mostrar(texto)` em `banner()`.

## Tamanho cheio do texto (o do tema, variação Banner) e os limites da redução.
const TAMANHO_CHEIO := 64
const TAMANHO_MIN_1_LINHA := 40
const TAMANHO_MAX_2_LINHAS := 34
## Menor tamanho aceito (acima dos 18 px do guia de interface, regra 9).
const TAMANHO_MIN := 26
const PASSO_TAMANHO := 2
## Contorno do texto no tamanho cheio (o do tema); diminui junto com a fonte.
const CONTORNO_CHEIO := 14
## Largura da faixa na tela (px na base 1920x1080).
const LARGURA_MIN := 600.0
const LARGURA_MAX := 1760.0
## Espaço de cada lado entre a borda da faixa e o texto (passa das pontas douradas).
const MARGEM := 150.0
## Altura da faixa na tela e a altura que o texto pode ocupar dentro dela.
const ALTURA := 148.0
const ALTURA_TEXTO := 104.0
## Fatias da textura (px da textura): ponta esquerda [0, PONTA], losango do meio [MEIO_X, MEIO_X + MEIO_L],
## ponta direita [largura - PONTA, largura]. O resto estica.
const PONTA := 200.0
const MEIO_X := 690.0
const MEIO_L := 72.0
## Velocidade com que a largura chega na nova (1/s; ~0,15 s).
const SUAVIZACAO := 20.0

## O Banner (Label) que esta faixa acompanha.
var rotulo: Label
## Largura desenhada agora e a que ela persegue.
var largura := LARGURA_MIN
var largura_alvo := LARGURA_MIN
var _desenhado := Vector2(-1.0, -1.0)


## Arruma `texto` para a faixa: {texto (com "\n" se quebrou), tamanho, contorno, linhas, largura_texto,
## largura_moldura}. `largura_texto` é a da linha mais larga, já com o contorno.
static func medir(texto: String, fonte: Font) -> Dictionary:
	var limite := LARGURA_MAX - 2.0 * MARGEM
	var tam := TAMANHO_CHEIO
	while tam >= TAMANHO_MIN_1_LINHA:
		var w := _largura(texto, fonte, tam)
		if w <= limite:
			return _resultado([texto], tam, w)
		tam -= PASSO_TAMANHO
	var linhas := _duas_linhas(texto, fonte, TAMANHO_MAX_2_LINHAS)
	tam = TAMANHO_MAX_2_LINHAS
	while tam > TAMANHO_MIN and _maior_linha(linhas, fonte, tam) > limite:
		tam -= PASSO_TAMANHO
		linhas = _duas_linhas(texto, fonte, tam)
	return _resultado(linhas, tam, _maior_linha(linhas, fonte, tam))


## Contorno proporcional ao tamanho da fonte.
static func contorno(tamanho: int) -> int:
	return maxi(6, roundi(CONTORNO_CHEIO * float(tamanho) / TAMANHO_CHEIO))


static func _resultado(linhas: Array[String], tam: int, w: float) -> Dictionary:
	return {"texto": "\n".join(linhas), "tamanho": tam, "contorno": contorno(tam), "linhas": linhas.size(),
		"largura_texto": w, "largura_moldura": clampf(w + 2.0 * MARGEM, LARGURA_MIN, LARGURA_MAX)}


static func _largura(texto: String, fonte: Font, tam: int) -> float:
	return fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + contorno(tam)


static func _maior_linha(linhas: Array[String], fonte: Font, tam: int) -> float:
	var w := 0.0
	for l in linhas:
		w = maxf(w, _largura(l, fonte, tam))
	return w


## Quebra entre palavras no ponto que deixa a linha mais larga menor (uma palavra só: fica numa linha).
static func _duas_linhas(texto: String, fonte: Font, tam: int) -> Array[String]:
	var palavras := texto.split(" ", false)
	var melhor: Array[String] = [texto]
	var pior := INF
	for k in range(1, palavras.size()):
		var par: Array[String] = [" ".join(palavras.slice(0, k)), " ".join(palavras.slice(k))]
		var w := _maior_linha(par, fonte, tam)
		if w < pior:
			pior = w
			melhor = par
	return melhor


## Mostra `texto` no Banner com o tamanho que cabe e põe a faixa para acompanhar. Com o Banner apagado a faixa
## já nasce no tamanho certo; com ele aceso, desliza até ele.
func mostrar(texto: String) -> void:
	if rotulo == null:
		return
	var visivel := rotulo.modulate.a > 0.05
	var m := medir(texto, rotulo.get_theme_font(&"font"))
	rotulo.text = m["texto"]
	rotulo.add_theme_font_size_override(&"font_size", m["tamanho"])
	rotulo.add_theme_constant_override(&"outline_size", m["contorno"])
	largura_alvo = m["largura_moldura"]
	if not visivel:
		largura = largura_alvo
	queue_redraw()


func _process(delta: float) -> void:
	if not is_equal_approx(largura, largura_alvo):
		largura = lerpf(largura, largura_alvo, 1.0 - exp(-SUAVIZACAO * delta))
		if absf(largura - largura_alvo) < 0.5:
			largura = largura_alvo
	var a: float = snappedf(rotulo.modulate.a, 0.05) if rotulo != null else 0.0
	var chave := Vector2(roundf(largura), a)
	if chave != _desenhado:
		_desenhado = chave
		queue_redraw()


func _draw() -> void:
	var a: float = rotulo.modulate.a if rotulo != null else 0.0
	if a <= 0.01:
		return
	var r := Rect2(size.x * 0.5 - largura * 0.5, size.y * 0.5 - ALTURA * 0.5, largura, ALTURA)
	var faixa := ArteHud.kit("faixa_banner")
	if faixa == null:
		draw_rect(r, Color(ConstrutorTema.AZUL_NOITE, 0.82 * a))
		return
	var cor := Color(1, 1, 1, a)
	var tw := float(faixa.get_width())
	var th := float(faixa.get_height())
	var s := ALTURA / th
	var ponta := PONTA * s
	var meio := MEIO_L * s
	var estica := maxf(0.0, (largura - 2.0 * ponta - meio) * 0.5)
	# [x na tela, largura na tela, x na textura, largura na textura]
	var fatias := [
		[0.0, ponta, 0.0, PONTA],
		[ponta, estica, PONTA, MEIO_X - PONTA],
		[ponta + estica, meio, MEIO_X, MEIO_L],
		[ponta + estica + meio, estica, MEIO_X + MEIO_L, tw - PONTA - MEIO_X - MEIO_L],
		[largura - ponta, ponta, tw - PONTA, PONTA],
	]
	for f: Array in fatias:
		if float(f[1]) <= 0.0:
			continue
		draw_texture_rect_region(faixa, Rect2(r.position.x + float(f[0]), r.position.y, float(f[1]), ALTURA),
				Rect2(float(f[2]), 0.0, float(f[3]), th), cor)
