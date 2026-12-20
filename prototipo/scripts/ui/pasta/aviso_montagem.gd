class_name AvisoMontagem
extends PanelContainer
## Aviso junto das ações da Tela da pasta (cena aviso_montagem.tscn): o que falta para lutar (vermelho),
## "pronto para lutar" (verde) ou a dica da tela (neutro), com ícone, título e texto.

enum Tipo { DICA, PRONTO, ERRO }

const CORES := {
	Tipo.DICA: Color("#ffe3a0"),
	Tipo.PRONTO: Color("#7fe09d"),
	Tipo.ERRO: Color("#ff8a78"),
}
const FUNDOS := {
	Tipo.DICA: Color(0.09, 0.11, 0.15, 0.9),
	Tipo.PRONTO: Color(0.07, 0.15, 0.1, 0.9),
	Tipo.ERRO: Color(0.2, 0.07, 0.06, 0.92),
}

## Linhas de texto que a caixa reserva (igual a EstadoTelaPasta.LINHAS_AVISO). A caixa tem sempre a mesma altura:
## texto maior que isso não cabe, então os textos do aviso são escritos para caber (teste aviso_montagem_test).
const LINHAS_TEXTO := 3

var _tipo: Tipo = Tipo.DICA


func _ready() -> void:
	%Icone.draw.connect(_desenhar_icone)
	_reservar_altura()
	_estilo()


## Troca o aviso inteiro.
func mostrar(novo_tipo: Tipo, novo_titulo: String, novo_texto: String) -> void:
	_tipo = novo_tipo
	var cor: Color = CORES[novo_tipo]
	%Titulo.text = novo_titulo
	%Titulo.add_theme_color_override(&"font_color", cor)
	%Texto.text = novo_texto
	%Icone.queue_redraw()
	_estilo()


## Texto do aviso (a dica ou os motivos do bloqueio).
func texto() -> String:
	return %Texto.text


## Título do aviso.
func titulo() -> String:
	return %Titulo.text


## Tipo mostrado (DICA, PRONTO ou ERRO).
func tipo() -> Tipo:
	return _tipo


## Reserva a altura do título (1 linha) e do texto (LINHAS_TEXTO linhas) pela fonte: a caixa não pula entre dicas.
func _reservar_altura() -> void:
	var titulo: Label = %Titulo
	var texto: Label = %Texto
	titulo.custom_minimum_size.y = titulo.get_line_height()
	texto.custom_minimum_size.y = texto.get_line_height() * LINHAS_TEXTO
	texto.max_lines_visible = LINHAS_TEXTO


func _estilo() -> void:
	var cor: Color = CORES[_tipo]
	var fundo: Color = FUNDOS[_tipo]
	add_theme_stylebox_override(&"panel", EstiloPasta.painel(fundo, Color(cor, 0.85), 2, 12, 14, 10))


func _desenhar_icone() -> void:
	var ci: Control = %Icone
	var c := ci.size / 2.0
	var cor: Color = CORES[_tipo]
	match _tipo:
		Tipo.ERRO:
			var pts := PackedVector2Array([c + Vector2(0, -15), c + Vector2(16, 13), c + Vector2(-16, 13)])
			ci.draw_colored_polygon(pts, cor)
			ci.draw_line(c + Vector2(0, -6), c + Vector2(0, 4), Tema.CARVAO, 3.5, true)
			ci.draw_circle(c + Vector2(0, 9), 2.2, Tema.CARVAO)
		Tipo.PRONTO:
			ci.draw_circle(c, 15, cor)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-7, 0), c + Vector2(-2, 6), c + Vector2(8, -6)]),
				Tema.CARVAO, 3.5, true)
		_:
			ci.draw_circle(c, 15, cor)
			ci.draw_line(c + Vector2(0, -2), c + Vector2(0, 8), Tema.CARVAO, 3.5, true)
			ci.draw_circle(c + Vector2(0, -8), 2.4, Tema.CARVAO)
