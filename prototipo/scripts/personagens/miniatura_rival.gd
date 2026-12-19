class_name MiniaturaRival
extends Control
## Retrato pequeno de um rival (plano de finalização v1, G1): moldura chanfrada no degradê da cor dele (facção da
## criatura), o busto já renderizado (RetratoDuelista, sem 3D) e o estado da escada: bloqueado vira silhueta escura com
## cadeado, vencido ganha o selo verde, disponível ganha a borda dourada. Usada nas linhas da escada, na faixa do
## oponente da Preparação e no Resultado. Tudo no `_draw` (uma textura e poucos polígonos).

## Estado mostrado (o mesmo de EscadaNpcs.Situacao, mais NEUTRO para quem não está na escada).
enum Estado { BLOQUEADO, DISPONIVEL, VENCIDO, NEUTRO }

## Espessura da borda (px) e raio do chanfro.
@export var borda := 2
@export var chanfro := 8
## Desenha o selo de vencido / o cadeado do bloqueado num canto.
@export var com_selo := true

var npc: NpcDados
var estado: int = Estado.NEUTRO

var _textura: Texture2D
var _cor := Tema.MEDIO


## Mostra o rival num estado.
func definir(novo: NpcDados, novo_estado: int = Estado.NEUTRO) -> void:
	npc = novo
	estado = novo_estado
	_textura = RetratoDuelista.textura(novo, "rosto")
	var v := VisualDuelista.do_npc(novo)
	_cor = VisualDuelista.cor_do_npc(novo, v) if novo != null else Tema.MEDIO
	queue_redraw()


## Estado da miniatura a partir da situação na escada.
static func estado_da_situacao(sit: EscadaNpcs.Situacao) -> int:
	match sit:
		EscadaNpcs.Situacao.BLOQUEADO:
			return Estado.BLOQUEADO
		EscadaNpcs.Situacao.VENCIDO:
			return Estado.VENCIDO
	return Estado.DISPONIVEL


## true quando a imagem do rival está carregada (testes).
func tem_retrato() -> bool:
	return _textura != null


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var bloqueado := estado == Estado.BLOQUEADO
	var cor := _cor if not bloqueado else Tema.MEDIO
	var cor_borda := Tema.OURO if estado == Estado.DISPONIVEL else (Tema.VERDE_ATIVO if estado == Estado.VENCIDO else
		(Tema.MEDIO if bloqueado else Tema.OURO_ESCURO))
	draw_style_box(Tema.caixa(Tema.CARVAO, Color(0, 0, 0, 0), 0, chanfro), r)
	Tema.gradiente(self, r.grow(-borda - 1), Color(cor.darkened(0.15), 0.95), Color(cor.darkened(0.7), 0.98))
	if _textura != null:
		var dentro := r.grow(-borda - 1)
		var modula := RetratoDuelista.COR_SILHUETA if bloqueado else Color.WHITE
		draw_texture_rect(_textura, dentro, false, modula)
	var moldura := Tema.caixa(Color(0, 0, 0, 0), cor_borda, borda, chanfro)
	moldura.draw_center = false
	draw_style_box(moldura, r)
	if not com_selo:
		return
	var raio := clampf(size.x * 0.14, 8.0, 14.0)
	var canto := Vector2(size.x - raio - 2.0, size.y - raio - 2.0)
	if estado == Estado.VENCIDO:
		Tema.visto(self, canto, raio)
	elif bloqueado:
		_cadeado(canto, raio)


func _cadeado(c: Vector2, r: float) -> void:
	draw_circle(c, r, Color(0.05, 0.06, 0.09, 0.92), true, -1.0, true)
	var cor := Tema.TEXTO_SUAVE
	draw_arc(c + Vector2(0, -r * 0.12), r * 0.36, PI, TAU, 12, cor, maxf(1.5, r * 0.16), true)
	draw_rect(Rect2(c + Vector2(-r * 0.5, -r * 0.1), Vector2(r, r * 0.66)), cor)
