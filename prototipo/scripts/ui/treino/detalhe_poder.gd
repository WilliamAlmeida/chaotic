class_name DetalhePoderTreino
extends PanelContainer
## Painel pequeno com um poder por extenso (cena detalhe_poder.tscn): ícone, nome, tipo, dano, recarga e o
## efeito completo. Na grade do deck mostra a ficha em foco ou sob o mouse; no bestiário mostra os poderes que
## as teclas 1 e 2 forçam (com a tecla desenhada).

## Texto mostrado quando não há poder.
@export_multiline var texto_vazio := "Passe o mouse ou o foco por uma habilidade para ver o efeito completo."

## Poder mostrado (null = vazio).
var poder: PoderDados

var _tecla := ""


func _ready() -> void:
	%Tecla.draw.connect(func() -> void:
		if _tecla != "":
			EstiloTreino.tecla(%Tecla, Rect2(Vector2(0, 6), Vector2(40, 40)), _tecla, 26))
	%Icone.draw.connect(func() -> void:
		if poder != null:
			EstiloTreino.icone_poder(%Icone, poder, Vector2(%Icone.size.x / 2.0, 28.0), 26.0))
	limpar()


## Mostra o poder `p`. `tecla` desenha uma tecla à esquerda; `estado` é o selo à direita do nome ("No deck").
func mostrar(p: PoderDados, tecla := "", estado := "") -> void:
	if p == null:
		limpar()
		return
	poder = p
	_tecla = tecla
	%Tecla.visible = tecla != ""
	_aparecer(%Icone, true)
	%Nome.text = p.nome
	%Nome.add_theme_color_override(&"font_color", Tema.TEXTO)
	%Estado.text = estado
	%Numeros.text = EstiloTreino.texto_numeros(p)
	_aparecer(%Numeros, true)
	var efeito := EstiloTreino.texto_efeito(p)
	var dono: MonstroDados = Dados.monstro(p.origem)
	if dono != null:
		efeito += " Habilidade inata de %s." % dono.nome
	%Efeito.text = efeito
	%Tecla.queue_redraw()
	%Icone.queue_redraw()


## Volta ao texto de vazio.
func limpar() -> void:
	poder = null
	_tecla = ""
	%Tecla.visible = false
	_aparecer(%Icone, false)
	%Nome.text = ""
	%Estado.text = ""
	_aparecer(%Numeros, false)
	%Efeito.text = texto_vazio


## Texto do efeito mostrado (testes).
func texto_efeito() -> String:
	return %Efeito.text


## Nome mostrado (testes).
func nome() -> String:
	return %Nome.text

## Layout estável: a peça fica no lugar e só aparece (alfa) quando tem o que mostrar; o texto ao lado não anda.
func _aparecer(no: CanvasItem, sim: bool) -> void:
	no.visible = true
	no.modulate.a = 1.0 if sim else 0.0
