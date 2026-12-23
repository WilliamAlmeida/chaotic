class_name FigurasDeLuz
extends Control
## Desenho de uma lembrança (design/conteudo/historia-completa.md, seção 6): figuras de luz sem rosto, desenhadas em
## código sobre fundo preto (a TelaDeLuz soma a imagem ao que está atrás). Cada lembrança herda daqui e desenha os
## quadros dela em `_quadro`. Aqui ficam as peças que todas usam: gente, bicho, fogo, mesa.

const TAMANHO := Vector2(1216, 640)
const CLARO := Color(1.0, 0.86, 0.6)
const MEDIO := Color(0.86, 0.6, 0.34)
const FUNDO := Color(0.4, 0.26, 0.15)
const AZUL := Color(0.55, 0.85, 1.0)
const CHAO := 560.0

## Quadro desenhado agora e há quanto tempo (s).
var quadro: StringName = &""
var t := 0.0


func _init() -> void:
	size = TAMANHO
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func mudar(novo: StringName) -> void:
	quadro = novo
	t = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if quadro != &"":
		t += delta
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, TAMANHO), Color.BLACK)
	if quadro != &"":
		_quadro(quadro)


## Cada lembrança desenha aqui o quadro `_id` no instante `t`.
func _quadro(_id: StringName) -> void:
	pass


# --- Peças ---------------------------------------------------------------------------------------------------------

## De 0 a 1 entre os instantes `a` e `b`, saindo e chegando devagar.
func passo(a: float, b: float) -> float:
	return smoothstep(a, b, t)


## Vaivém de -1 a 1.
func onda(rapidez: float, fase := 0.0) -> float:
	return sin(t * rapidez + fase)


func traco(pontos: Array, largura: float, cor := CLARO) -> void:
	var p := PackedVector2Array(pontos)
	draw_polyline(p, cor, largura, true)
	for q in p:
		draw_circle(q, largura * 0.5, cor)


func forma(pontos: Array, cor := CLARO) -> void:
	draw_colored_polygon(PackedVector2Array(pontos), cor)


func elipse(meio: Vector2, raio: Vector2, cor := CLARO, giro := 0.0) -> void:
	var p := PackedVector2Array()
	for i in 28:
		p.append(meio + Vector2(cos(TAU * i / 28.0) * raio.x, sin(TAU * i / 28.0) * raio.y).rotated(giro))
	draw_colored_polygon(p, cor)


## Pessoa de manto e capuz, sem rosto. `pe` = meio da barra do manto; `lado` 1 = virada para a direita; `inclina` =
## quanto (px) o ombro vai para a frente; `mao` = onde a mão chega (null = braço solto). Devolve o centro da cabeça.
func pessoa(pe: Vector2, alto: float, lado := 1.0, inclina := 0.0, mao: Variant = null, cor := CLARO) -> Vector2:
	var u := alto / 10.0
	var ombro := pe + Vector2(inclina * lado, -alto * 0.74)
	var cabeca := ombro + Vector2((0.35 * u + inclina * 0.22) * lado, -1.25 * u)
	forma([pe + Vector2(-2.0 * u, 0), pe + Vector2(-1.55 * u, -alto * 0.36) + Vector2(inclina * lado * 0.4, 0),
		ombro + Vector2(-1.25 * u, 0.5 * u), ombro + Vector2(-0.55 * u, -0.35 * u), ombro + Vector2(0.55 * u, -0.35 * u),
		ombro + Vector2(1.2 * u, 0.5 * u), pe + Vector2(1.45 * u, -alto * 0.36) + Vector2(inclina * lado * 0.4, 0),
		pe + Vector2(2.0 * u, 0)], cor)
	# Capuz com a ponta para trás; onde seria o rosto, só um claro.
	elipse(cabeca, Vector2(1.12, 1.25) * u, cor)
	forma([cabeca + Vector2(-0.2 * u * lado, -1.2 * u), cabeca + Vector2(-1.85 * u * lado, -0.35 * u),
		cabeca + Vector2(-0.9 * u * lado, 0.75 * u)], cor)
	elipse(cabeca + Vector2(0.36 * u * lado, 0.12 * u), Vector2(0.62, 0.82) * u, cor.lerp(Color.WHITE, 0.55))
	if mao is Vector2:
		var m: Vector2 = mao
		var o := ombro + Vector2(0.5 * u * lado, 0.55 * u)
		var meio := (o + m) * 0.5 + Vector2(0, 0.7 * u)
		traco([o, meio, m], 0.72 * u, cor.lerp(Color.WHITE, 0.25))
		draw_circle(m, 0.42 * u, Color.WHITE.lerp(cor, 0.3))
	return cabeca


## Bicho pequeno, sem rosto, com a orelha direita quebrada (o mesmo do boneco do quarto). Devolve o topo da cabeça.
func bicho(pe: Vector2, alto: float, lado := -1.0, cabeca_em := Vector2.ZERO) -> Vector2:
	var u := alto / 10.0
	var c := pe + Vector2(1.0 * u * lado, -5.6 * u) + cabeca_em
	# Rabo, corpo, patas.
	traco([pe + Vector2(-2.3 * u * lado, -1.2 * u), pe + Vector2(-4.2 * u * lado, -2.2 * u + onda(2.0) * 0.5 * u),
		pe + Vector2(-4.6 * u * lado, -4.0 * u + onda(2.0) * 0.8 * u)], 0.8 * u, AZUL)
	elipse(pe + Vector2(-0.4 * u * lado, -2.4 * u), Vector2(2.7, 2.4) * u, AZUL)
	for x: float in [-1.6, 1.3]:
		elipse(pe + Vector2(x * u, -0.35 * u), Vector2(0.8, 0.45) * u, AZUL)
	elipse(c, Vector2(2.2, 1.95) * u, AZUL.lerp(Color.WHITE, 0.2))
	# Orelha inteira e a quebrada, só um toco.
	forma([c + Vector2(-1.7 * u, -1.0 * u), c + Vector2(-1.75 * u, -4.6 * u), c + Vector2(-0.3 * u, -1.7 * u)], AZUL)
	forma([c + Vector2(0.4 * u, -1.7 * u), c + Vector2(0.75 * u, -2.75 * u), c + Vector2(1.35 * u, -2.3 * u),
		c + Vector2(1.75 * u, -2.6 * u), c + Vector2(1.75 * u, -1.0 * u)], AZUL)
	return c + Vector2(0, -1.9 * u)


## Braseiro aceso.
func braseiro(pe: Vector2, tamanho := 1.0) -> void:
	for x: float in [-26.0, 26.0]:
		traco([pe + Vector2(x, 0) * tamanho, pe + Vector2(x * 0.4, -92) * tamanho], 7.0 * tamanho, MEDIO)
	forma([pe + Vector2(-52, -110) * tamanho, pe + Vector2(52, -110) * tamanho, pe + Vector2(28, -76) * tamanho,
		pe + Vector2(-28, -76) * tamanho], MEDIO)
	chama(pe + Vector2(0, -108) * tamanho, 88.0 * tamanho)


func chama(pe: Vector2, alto: float) -> void:
	for k: Array in [[1.0, MEDIO, 0.0], [0.66, CLARO, 1.3], [0.36, Color.WHITE, 2.1]]:
		var a: float = alto * k[0] * (1.0 + 0.08 * onda(9.0, k[2]))
		var l: float = alto * 0.34 * k[0]
		var v := onda(6.0, k[2]) * l * 0.35
		forma([pe + Vector2(-l * 0.7, 0), pe + Vector2(-l, -a * 0.34), pe + Vector2(-l * 0.45 + v * 0.5, -a * 0.66),
			pe + Vector2(v, -a), pe + Vector2(l * 0.5 + v * 0.5, -a * 0.6), pe + Vector2(l, -a * 0.3),
			pe + Vector2(l * 0.7, 0)], k[1])


## Tampo com dois pés, de `a` até `b` (x), na altura `y`.
func mesa(a: float, b: float, y: float) -> void:
	draw_rect(Rect2(a, y, b - a, 14), MEDIO)
	for x: float in [a + 18, b - 30]:
		draw_rect(Rect2(x, y + 14, 12, CHAO - y - 14), FUNDO)


func chao(cor := FUNDO) -> void:
	traco([Vector2(60, CHAO), Vector2(TAMANHO.x - 60, CHAO)], 5.0, cor)


## Lente de leitura: aro com vidro claro.
func lente(meio: Vector2, raio: float, brilho := 1.0) -> void:
	draw_circle(meio, raio, Color(AZUL * brilho, 1.0))
	draw_circle(meio, raio * 0.6, Color(Color.WHITE * brilho, 1.0))
	draw_arc(meio, raio, 0, TAU, 40, CLARO, raio * 0.2, true)
