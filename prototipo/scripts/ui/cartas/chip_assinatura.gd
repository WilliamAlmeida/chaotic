class_name ChipAssinatura
extends Control
## Poder-assinatura (E/F; LT/L3) ao lado da mão (cena cartas/chip_assinatura.tscn), na mesma linguagem da
## carta da mão: tecla, ícone do arquétipo na cor do elemento, nome, dano grande e chips de efeito. Recarregando,
## escurece com o relógio radial no ícone e os segundos; ao ficar pronta, acende um brilho. Base 300x72 px.

const BASE := Vector2(300, 72)
const FONTE_NOME := 22
const FONTE_MINIMA := 21
const FONTE_DANO := 38
const FONTE_CHIP := 21
const FONTE_TECLA := 26
const FONTE_SEGUNDOS := 36

var poder: PoderDados
var tecla := "E"
var dono: Lutador
var alvo: Lutador
var pronta := true
var bloqueada := false
var restante := 0.0
var progresso := 1.0
var cantico := false

var _brilho := 0.0
var _t := 0.0
var _desenhado: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Atualiza a assinatura; acende o brilho quando ela acabou de ficar pronta.
func atualizar(p: PoderDados, p_pronta: bool, p_bloqueada: bool, p_restante: float, p_progresso: float) -> void:
	if p_pronta and not pronta and poder == p:
		_brilho = 1.0
	poder = p
	pronta = p_pronta
	bloqueada = p_bloqueada
	restante = p_restante
	progresso = p_progresso
	var chave := [p, p_pronta, p_bloqueada, snappedf(p_restante, 0.1), tecla, LeituraCarta.condicao_ativa(p, dono, alvo, cantico)]
	if chave != _desenhado:
		_desenhado = chave
		queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if _brilho > 0.0:
		_brilho = maxf(0.0, _brilho - delta * 1.6)
		queue_redraw()


func _draw() -> void:
	if poder == null:
		return
	var s := minf(size.x / BASE.x, size.y / BASE.y)
	draw_set_transform((size - BASE * s) / 2.0, 0.0, Vector2(s, s))
	var r := Rect2(Vector2.ZERO, BASE)
	var cs := DesenhoPoder.cores(poder)
	var escura: Color = cs[0]
	var cor: Color = cs[1]
	var clara: Color = cs[2]
	var ativa := pronta and not bloqueada
	var borda := cor.lightened(0.25) if ativa else Color(Tema.MEDIO, 0.95)
	if bloqueada and pronta:
		borda = DesenhoPoder.COR_BLOQUEIO
	DesenhoPoder.fundo(self, r, cor if ativa else Color(cor, 0.5), borda, 3, Color(cor, 0.45) if ativa else Color(0, 0, 0, 0), 8 if ativa else 0)
	DesenhoPoder.tecla(self, Rect2(6, 6, 46, 30), tecla, escura.darkened(0.2), Tema.OURO if ativa else Color(Tema.MEDIO, 0.9), FONTE_TECLA,
		Tema.OURO_CLARO if ativa else Tema.TEXTO_SUAVE)
	DesenhoPoder.arquetipo(self, Vector2(29, 55), 13, poder, not pronta)
	var fn := Tema.fonte("texto_negrito")
	var tn := DesenhoPoder.ajustar(poder.nome, fn, BASE.x - 70, FONTE_NOME, FONTE_MINIMA)
	Tema.texto(self, fn, Vector2(60, 27), poder.nome, tn, clara.lightened(0.5) if pronta else Tema.TEXTO_SUAVE, BASE.x - 66,
		HORIZONTAL_ALIGNMENT_LEFT, 3)
	var els: Array = dono.elementos if dono != null else []
	var local: LocalDados = dono.local if dono != null else null
	var largura := DesenhoPoder.dano(self, Vector2(60, 66), LeituraCarta.dano_total(poder, els, local), FONTE_DANO,
		Tema.TEXTO if pronta else Tema.TEXTO_SUAVE)
	var x := 60 + largura + 10
	DesenhoPoder.chips(self, LeituraCarta.chips(poder, dono, alvo, cantico), Rect2(x, 38, BASE.x - x - 8, 28), FONTE_CHIP, cor)
	if not pronta:
		draw_style_box(Tema.caixa(Color(0.03, 0.05, 0.08, 0.55), Color(0, 0, 0, 0), 0, 12), r)
		DesenhoPoder.relogio_radial(self, Vector2(29, 55), 14, progresso, 3)
		var f := Tema.fonte("numero")
		var texto := LeituraCarta.segundos(restante) + "s"
		Tema.texto(self, f, Vector2(0, 66), texto, FONTE_SEGUNDOS, DesenhoPoder.COR_RECARGA, BASE.x - 10, HORIZONTAL_ALIGNMENT_RIGHT, 5)
	elif bloqueada:
		draw_style_box(Tema.caixa(Color(0.04, 0.05, 0.08, 0.55), Color(0, 0, 0, 0), 0, 12), r)
	if _brilho > 0.0:
		var b := snappedf(_brilho, 0.1)
		draw_style_box(Tema.caixa(Color(1, 1, 1, 0.14 * b), Color(Tema.OURO_CLARO, b), 4, 14, Color(cor, 0.8 * b), 18), r.grow(3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
