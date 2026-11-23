class_name CartaMao
extends Control
## Carta da mão na luta (cena cartas/carta_mao.tscn), feita para ser lida em 1 segundo: tecla, ícone do
## arquétipo na cor do elemento, dano em número grande (com o bônus de elemento já somado), recarga, nome e
## os chips de efeito; o chip da condição acende quando ela vale contra o oponente atual.
## Estados: pronta, bloqueada (atordoado/cantando), recarregando (a carta que volta, escurecida, com relógio
## radial e os segundos), acabou de voltar (brilho) e usada (pulso). Base 272x152 px na tela 1920x1080.

const BASE := Vector2(272, 152)
## Tamanhos de fonte na base 1920x1080 (x 2/3 em 1280x720): 21 -> 14 px reais.
const FONTE_NOME := 23
const FONTE_MINIMA := 21
const FONTE_DANO := 60
const FONTE_CHIP := 21
const FONTE_RECARGA := 25
const FONTE_TECLA := 32
const FONTE_SEGUNDOS := 54

## Poder mostrado: o da mão, ou o que volta ao espaço quando recarrega (null = ainda desconhecido).
var poder: PoderDados
var estado: int = LeituraCarta.Estado.VAZIA
## Rótulo da tecla ("1", "LB"...).
var tecla := "1"
## Quem usa a carta e o oponente atual (acendem a condição e somam o bônus de elemento).
var dono: Lutador
var alvo: Lutador
## Recarga: segundos que faltam e progresso (0..1).
var restante := 0.0
var progresso := 1.0
## Motivo do bloqueio ("ATORDOADO", "CANTANDO").
var motivo_bloqueio := ""
## Cântico ligado (mostra as condições que dependem dele).
var cantico := false

## Brilho de "acabou de voltar" (1 -> 0) e pulso de "usada" (1 -> 0).
var _brilho := 0.0
var _usada := 0.0
var _desenhado: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Atualiza o que a carta mostra; só redesenha quando algo visível muda.
func atualizar(p: PoderDados, novo_estado: int, p_restante := 0.0, p_progresso := 1.0, motivo := "") -> void:
	poder = p
	estado = novo_estado
	restante = p_restante
	progresso = p_progresso
	motivo_bloqueio = motivo
	var chave := [p, novo_estado, snappedf(p_restante, 0.1), snappedf(p_progresso, 0.01), motivo, tecla,
		LeituraCarta.condicao_ativa(p, dono, alvo, cantico), LeituraCarta.dano_total(p, _elementos(), _local())]
	if chave != _desenhado:
		_desenhado = chave
		queue_redraw()


## A carta chegou à mão: salta e acende um contorno dourado que some.
func pulsar() -> void:
	_brilho = 1.0
	queue_redraw()


## A carta acabou de ser usada: pulso branco.
func marcar_usada() -> void:
	_usada = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	if _brilho > 0.0 or _usada > 0.0:
		_brilho = maxf(0.0, _brilho - delta * 2.0)
		_usada = maxf(0.0, _usada - delta * 3.0)
		queue_redraw()


## Dano que a carta mostra (dano base + bônus dos elementos que o dono tem + modificador do Local).
func dano_mostrado() -> int:
	return LeituraCarta.dano_total(poder, _elementos(), _local())


## Chips que a carta mostra agora (a condição acesa ou apagada contra o alvo atual).
func chips_mostrados() -> Array[Dictionary]:
	return LeituraCarta.chips(poder, dono, alvo, cantico)


func _elementos() -> Array:
	return dono.elementos if dono != null else []


func _local() -> LocalDados:
	return dono.local if dono != null else null


func _draw() -> void:
	var s := minf(size.x / BASE.x, size.y / BASE.y)
	s *= 1.0 + 0.06 * _brilho
	draw_set_transform((size - BASE * s) / 2.0, 0.0, Vector2(s, s))
	if estado == LeituraCarta.Estado.VAZIA:
		draw_style_box(Tema.caixa(Color(Tema.CARVAO, 0.6), Color(Tema.MEDIO, 0.7), 2, 12), Rect2(Vector2.ZERO, BASE))
		DesenhoPoder.tecla(self, Rect2(8, 8, 50, 40), tecla, Tema.CARVAO, Color(Tema.MEDIO, 0.9), FONTE_TECLA, Tema.TEXTO_SUAVE)
	else:
		_desenhar_carta()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _desenhar_carta() -> void:
	var r := Rect2(Vector2.ZERO, BASE)
	var cs := DesenhoPoder.cores(poder)
	var escura: Color = cs[0]
	var cor: Color = cs[1]
	var clara: Color = cs[2]
	var pronta := estado == LeituraCarta.Estado.PRONTA
	var recarregando := estado == LeituraCarta.Estado.RECARREGANDO
	var bloqueada := estado == LeituraCarta.Estado.BLOQUEADA
	var borda := cor.lightened(0.2) if pronta else Color(Tema.MEDIO, 0.95)
	if bloqueada:
		borda = DesenhoPoder.COR_BLOQUEIO
	var halo := Color(cor, 0.45) if pronta else Color(0, 0, 0, 0)
	DesenhoPoder.fundo(self, r, cor if not recarregando else Color(cor, 0.5), borda, 3, halo, 8 if pronta else 0)

	# Linha de cima: tecla, arquétipo, dano (+ bônus) e, à direita, recarga e custo.
	DesenhoPoder.tecla(self, Rect2(8, 8, 50, 42), tecla, escura.darkened(0.2), Tema.OURO if pronta else Color(Tema.MEDIO, 0.9),
		FONTE_TECLA, Tema.OURO_CLARO if pronta else Tema.TEXTO_SUAVE)
	DesenhoPoder.arquetipo(self, Vector2(88, 30), 25, poder, recarregando)
	if poder != null:
		var els := _elementos()
		var valor := dano_mostrado()
		var cor_dano := Tema.TEXTO if not recarregando else Tema.TEXTO_SUAVE
		var largura := DesenhoPoder.dano(self, Vector2(120, 55), valor, FONTE_DANO, cor_dano)
		if not recarregando:
			DesenhoPoder.bonus(self, Vector2(126 + largura, 50), poder, LeituraCarta.elementos_acesos(poder, els),
				LeituraCarta.bonus_aceso(poder, els, _local()), 24)

	# Nome.
	var nome := poder.nome if poder != null else "Embaralhando"
	var fn := Tema.fonte("texto_negrito")
	var tn := DesenhoPoder.ajustar(nome, fn, BASE.x - 20, FONTE_NOME, FONTE_MINIMA)
	Tema.texto(self, fn, Vector2(10, 91), nome, tn, clara.lightened(0.5) if not recarregando else Tema.TEXTO_SUAVE, BASE.x - 20,
		HORIZONTAL_ALIGNMENT_LEFT, 3)

	# Chips de efeito e condição; à direita, a recarga que a carta terá ao ser usada (o custo da Pasta vira tempo).
	if poder != null:
		var largura_chips := BASE.x - 20
		if not recarregando:
			var seg := LeituraCarta.segundos(LeituraCarta.recarga(poder, dono)) + "s"
			var f := Tema.fonte("numero")
			var w := f.get_string_size(seg, HORIZONTAL_ALIGNMENT_LEFT, -1, FONTE_RECARGA).x
			Tema.texto(self, f, Vector2(BASE.x - 10 - w, 134), seg, FONTE_RECARGA, Tema.TEXTO_SUAVE, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)
			Icones.relogio(self, Vector2(BASE.x - 22 - w, 125), 8, Tema.TEXTO_SUAVE)
			largura_chips -= w + 30
		DesenhoPoder.chips(self, chips_mostrados(), Rect2(10, 107, largura_chips, 34), FONTE_CHIP, cor)

	if recarregando:
		_sobreposicao_recarga()
	elif bloqueada:
		draw_style_box(Tema.caixa(Color(0.04, 0.05, 0.08, 0.6), Color(0, 0, 0, 0), 0, 12), r)
		# Faixa no meio da carta com o motivo, sobre o nome.
		var faixa := Rect2(3, 62, BASE.x - 6, 38)
		draw_rect(faixa, Color(0.16, 0.05, 0.02, 0.94))
		draw_line(faixa.position, Vector2(faixa.end.x, faixa.position.y), DesenhoPoder.COR_BLOQUEIO, 2.0)
		draw_line(Vector2(faixa.position.x, faixa.end.y), faixa.end, DesenhoPoder.COR_BLOQUEIO, 2.0)
		Tema.texto(self, Tema.fonte("titulo"), Vector2(0, faixa.get_center().y + 9), motivo_bloqueio if motivo_bloqueio != "" else "BLOQUEADA",
			25, DesenhoPoder.COR_BLOQUEIO, BASE.x, HORIZONTAL_ALIGNMENT_CENTER, 4)
	if _brilho > 0.0:
		var b := snappedf(_brilho, 0.1)
		draw_style_box(Tema.caixa(Color(0, 0, 0, 0), Color(Tema.OURO_CLARO, b), 4, 14, Color(Tema.OURO, 0.75 * b), 16, false),
			r.grow(3))
	if _usada > 0.0:
		var u := snappedf(_usada, 0.1)
		draw_style_box(Tema.caixa(Color(clara, 0.35 * u), Color(Color.WHITE, u), 3, 14, Color(clara, 0.6 * u), 20), r.grow(2 + 6 * (1.0 - u)))


## Recarregando: a carta que volta fica escurecida, com o relógio radial no ícone e os segundos grandes.
func _sobreposicao_recarga() -> void:
	draw_style_box(Tema.caixa(Color(0.03, 0.05, 0.08, 0.5), Color(0, 0, 0, 0), 0, 12), Rect2(Vector2.ZERO, BASE))
	DesenhoPoder.relogio_radial(self, Vector2(88, 30), 27, progresso, 5)
	var f := Tema.fonte("numero")
	var texto := LeituraCarta.segundos(restante)
	var w := f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, FONTE_SEGUNDOS).x
	var x := BASE.x - 34 - w
	Tema.texto(self, f, Vector2(x, 56), texto, FONTE_SEGUNDOS, DesenhoPoder.COR_RECARGA, -1, HORIZONTAL_ALIGNMENT_LEFT, 5)
	Tema.texto(self, f, Vector2(x + w + 3, 56), "s", 30, DesenhoPoder.COR_RECARGA, -1, HORIZONTAL_ALIGNMENT_LEFT, 4)
	# Barra fina de progresso na base.
	var barra := Rect2(12, BASE.y - 7, BASE.x - 24, 4)
	draw_rect(barra, Color(0, 0, 0, 0.6))
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * clampf(progresso, 0.0, 1.0), barra.size.y)), DesenhoPoder.COR_RECARGA)
