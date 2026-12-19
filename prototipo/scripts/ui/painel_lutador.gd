class_name PainelLutador
extends Control
## Barra superior de um lutador (cena painel_lutador.tscn): retrato 3D num losango, nome, Vida (Energia) em barra
## fina e inclinada com "rastro" de dano, escudo e estados. As cargas de Cântico (Vertical Slice) não aparecem.

const TAMANHO := Vector2(860, 170)
## Meia diagonal do losango do retrato (px).
const RAIO_RETRATO := 58.0

## Desenha o painel do oponente (retrato à direita).
@export var espelhado := false

var lutador: Lutador

var _energia_rastro := 1.0
## Juice (AjustesJuice, Interface): segundos até o rastro começar a descer, o flash branco da parte perdida (1 → 0) e
## a Energia mostrada nos números (conta até a real).
var _rastro_espera := 0.0
var _flash_dano := 0.0
var _energia_mostrada := -1.0
var _energia_antes := -1.0
## Estado do último desenho: só redesenha quando algo visível muda.
var _desenhado: Array = []

@onready var _retrato: RetratoMonstro = $Retrato


func configurar(l: Lutador) -> void:
	lutador = l
	_retrato.definir(l.dados)


func _process(delta: float) -> void:
	if lutador == null:
		return
	var aj := AjustesJuice.padrao()
	var fracao := lutador.energia / lutador.energia_max
	if _energia_mostrada < 0.0:
		_energia_mostrada = lutador.energia
		_energia_antes = lutador.energia
	# Levou dano: o rastro espera um instante parado e a parte perdida pisca em branco (efeito de jogo de luta).
	if lutador.energia < _energia_antes - 0.001:
		_rastro_espera = aj.rastro_espera
		_flash_dano = 1.0
	_energia_antes = lutador.energia
	var r := avancar_rastro(_energia_rastro, fracao, _rastro_espera, delta, aj.rastro_velocidade)
	_energia_rastro = r.x
	_rastro_espera = r.y
	_flash_dano = maxf(0.0, _flash_dano - delta / maxf(aj.rastro_flash, 0.01))
	_energia_mostrada = contar(_energia_mostrada, lutador.energia, aj.numero_k, delta)
	var l := lutador
	var estado := [ceili(_energia_mostrada), _energia_rastro, snappedf(_flash_dano, 0.05), l.escudo,
		l.cantico.cargas, l.vivo(), l.atordoado(), l.cantando(), l.no_alto(), l.escondido, l.equipamento_revelado]
	# Energia baixa pisca: aí o painel anima a cada quadro.
	if estado != _desenhado or fracao < 0.3:
		_desenhado = estado
		queue_redraw()


## Rastro de dano: parado enquanto `espera` > 0; depois desce até `fracao` a `velocidade` por segundo. Nunca fica
## abaixo da Energia (cura sobe junto). Devolve (rastro, espera).
static func avancar_rastro(rastro: float, fracao: float, espera: float, delta: float, velocidade: float) -> Vector2:
	if rastro <= fracao:
		return Vector2(fracao, 0.0)
	if espera > 0.0:
		return Vector2(rastro, maxf(0.0, espera - delta))
	return Vector2(maxf(fracao, rastro - velocidade * delta), 0.0)


## Número que conta até `real` (velocidade `k`, 1/s) em vez de saltar; encosta quando falta menos de 0,5.
static func contar(mostrado: float, real: float, k: float, delta: float) -> float:
	var v := lerpf(mostrado, real, 1.0 - exp(-k * delta))
	return real if absf(v - real) < 0.5 else v


func _x(x: float) -> float:
	return TAMANHO.x - x if espelhado else x


## Painel no topo (direção A + C, design/ux/hud-luta-conceitos.md): retrato num losango dourado, nome em cima da
## Vida fina e inclinada com o rastro de dano e o valor, linha dourada que some; estados numa linha discreta embaixo.
## Vida baixa: a barra fica vermelha e pulsa, e a borda do losango brilha em vermelho.
func _draw() -> void:
	if lutador == null:
		return
	var alinhamento := HORIZONTAL_ALIGNMENT_RIGHT if espelhado else HORIZONTAL_ALIGNMENT_LEFT
	var fracao := lutador.energia / lutador.energia_max
	var perigo := fracao < 0.3 and lutador.vivo()
	var pulso := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 140.0)

	# Retrato no losango.
	var c := Vector2(_x(RAIO_RETRATO + 18.0), RAIO_RETRATO + 12.0)
	var r := RAIO_RETRATO
	var losango := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	var borda: Color = Tema.OURO
	if perigo:
		borda = Tema.OURO.lerp(ConstrutorTema.ALERTA, 0.6 + 0.4 * pulso)
		draw_colored_polygon(_crescer(losango, c, 9.0), Color(ConstrutorTema.ALERTA, 0.25 * pulso))
	draw_colored_polygon(_crescer(losango, c, 4.0), Color(ConstrutorTema.CONTORNO, 0.85))
	var pintado := ArteHud.retrato(lutador.dados.id if lutador.dados else "")
	if pintado != null:
		var uvs_p := PackedVector2Array([Vector2(0.5, 0.0), Vector2(1.0, 0.5), Vector2(0.5, 1.0), Vector2(0.0, 0.5)])
		draw_colored_polygon(losango, Color.WHITE, uvs_p, pintado)
	else:
		var uvs := PackedVector2Array([Vector2(0.5, 0.12), Vector2(0.88, 0.5), Vector2(0.5, 0.88), Vector2(0.12, 0.5)])
		draw_colored_polygon(losango, lutador.faccao.cor_clara.lerp(lutador.faccao.cor, 0.35))
		draw_colored_polygon(losango, Color.WHITE, uvs, _retrato.get_texture())
	var moldura := ArteHud.kit("losango_retrato")
	if moldura != null:
		draw_texture_rect(moldura, Rect2(c - Vector2(r, r) * 1.12, Vector2(r, r) * 2.24), false, borda.lerp(Color.WHITE, 0.0) if perigo else Color.WHITE)
	else:
		draw_polyline(Icones.fechar(losango), borda, 3.0, true)

	# Nome e valor.
	var inicio := 2.0 * RAIO_RETRATO + 30.0
	var fim := TAMANHO.x - 150.0
	var fn := Tema.fonte("texto")
	var pos_nome := Vector2(_x(fim) if espelhado else _x(inicio), 40.0)
	Tema.texto(self, fn, pos_nome, lutador.nome, 30, Tema.TEXTO, fim - inicio, alinhamento, 5)
	var numeros := "%d / %d" % [ceili(_energia_mostrada if _energia_mostrada >= 0.0 else lutador.energia),
			int(lutador.energia_max)]
	var fnum := Tema.fonte("numero")
	var pos_num := Vector2(_x(fim) - 160.0 if not espelhado else _x(fim), 68.0)
	Tema.texto(self, fnum, pos_num, numeros, 26, Tema.TEXTO, 160.0,
			HORIZONTAL_ALIGNMENT_RIGHT if not espelhado else HORIZONTAL_ALIGNMENT_LEFT, 4)

	# Vida fina e inclinada: primeiro a moldura pintada (o sulco escuro), depois o preenchimento por cima, por dentro.
	var y0 := 76.0
	var y1 := 98.0
	var quadro := ArteHud.kit("barra_vida")
	if quadro != null:
		var rq := Rect2(inicio - 8.0, y0 - 8.0, (fim - inicio) + 16.0, (y1 - y0) + 16.0)
		if espelhado:
			draw_set_transform(Vector2(TAMANHO.x, 0.0), 0.0, Vector2(-1.0, 1.0))
		draw_texture_rect(quadro, rq, false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		_barra(inicio, fim, y0, y1, 1.0, Color(ConstrutorTema.CONTORNO, 0.6))
	var i0 := y0 + 3.0
	var i1 := y1 - 3.0
	_barra(inicio + 4.0, fim - 4.0, i0, i1, _energia_rastro,
			Color(Tema.OURO_CLARO, 0.75).lerp(Color(1, 1, 1, 0.95), _flash_dano))
	var cor_barra: Color = ConstrutorTema.CIANO
	if perigo:
		cor_barra = ConstrutorTema.ALERTA.lerp(Color("#ff8a8a"), pulso * 0.5)
	_barra(inicio + 4.0, fim - 4.0, i0, i1, fracao, cor_barra)
	_barra(inicio + 4.0, fim - 4.0, i0, i0 + 4.0, fracao, Color(1, 1, 1, 0.35))
	if lutador.escudo > 0.0:
		_barra(inicio + 4.0, fim - 4.0, i1 - 4.0, i1, clampf(lutador.escudo / lutador.energia_max, 0.0, 1.0), Color("#c8f4ff"))
	# Linha dourada que some para o centro da tela.
	for k: int in 12:
		var a0 := float(k) / 12.0
		var x0: float = lerpf(inicio - 20.0, fim + 120.0, a0)
		var x1: float = lerpf(inicio - 20.0, fim + 120.0, a0 + 1.0 / 12.0)
		draw_line(Vector2(_x(x0), y1 + 10.0), Vector2(_x(x1), y1 + 10.0), Color(Tema.OURO, 0.6 * (1.0 - a0)), 1.5, true)

	# Estados (discretos) e o equipamento revelado.
	var estados := PackedStringArray()
	if not lutador.vivo():
		estados.append("DERROTADO")
	elif lutador.atordoado():
		estados.append("ATORDOADO")
	elif lutador.cantando():
		estados.append("CANTANDO")
	if lutador.escudo > 0.0:
		estados.append("ESCUDO %d" % roundi(lutador.escudo))
	if lutador.no_alto():
		estados.append("NO ALTO")
	if lutador.escondido:
		estados.append("ESCONDIDO")
	var linha := "  ·  ".join(estados)
	if lutador.equipamento_revelado and lutador.equipamento != null:
		linha = (lutador.equipamento.nome + ("   " + linha if linha != "" else ""))
	if linha != "":
		var pos_linha := Vector2(_x(fim) if espelhado else _x(inicio), 132.0)
		Tema.texto(self, Tema.fonte("texto_negrito"), pos_linha, linha, 16,
				Color("#ffd166") if not estados.is_empty() else Color(Tema.TEXTO_SUAVE, 0.8), fim - inicio, alinhamento, 3)


func _crescer(pts: PackedVector2Array, c: Vector2, d: float) -> PackedVector2Array:
	var r := PackedVector2Array()
	for p in pts:
		r.append(p + (p - c).normalized() * d)
	return r


func _barra(inicio: float, fim: float, y0: float, y1: float, fracao: float, cor: Color) -> void:
	if fracao <= 0.0:
		return
	var inclinacao := 10.0
	var comprimento := (fim - inicio) * clampf(fracao, 0.0, 1.0)
	var a := inicio
	var b := inicio + comprimento
	var pts := PackedVector2Array([Vector2(_x(a + inclinacao), y0), Vector2(_x(b), y0), Vector2(_x(b - inclinacao), y1), Vector2(_x(a), y1)])
	if b - a < inclinacao:
		pts = PackedVector2Array([Vector2(_x(a), y0), Vector2(_x(b), y0), Vector2(_x(b), y1), Vector2(_x(a), y1)])
	draw_colored_polygon(pts, cor)
