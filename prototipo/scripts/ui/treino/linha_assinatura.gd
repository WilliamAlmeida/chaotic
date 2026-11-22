class_name LinhaAssinaturaTreino
extends HBoxContainer
## Um poder de assinatura em uma linha (cena linha_assinatura.tscn): tecla (E, F, 1, 2 ou nenhuma), ícone do
## tipo, nome e dano. Sem poder, mostra só o texto de vazio.

var poder: PoderDados

var _tecla := ""


func _ready() -> void:
	%Tecla.draw.connect(func() -> void:
		if _tecla != "":
			EstiloTreino.tecla(%Tecla, Rect2(Vector2(0, 1), Vector2(30, 30)), _tecla, 20))
	%Icone.draw.connect(func() -> void:
		if poder != null:
			EstiloTreino.icone_poder(%Icone, poder, %Icone.size / 2.0, 15.0))
	%Impacto.draw.connect(func() -> void:
		EstiloTreino.impacto(%Impacto, %Impacto.size / 2.0, 9.0, Tema.OURO))


## Mostra `p` com a tecla `tecla` ("" = sem tecla). p null = linha vazia com o texto `vazio`.
func definir(p: PoderDados, tecla: String, vazio := "") -> void:
	poder = p
	_tecla = tecla
	%Tecla.visible = tecla != ""
	%Icone.visible = p != null
	%Impacto.visible = p != null
	%Dano.visible = p != null
	%Nome.text = p.nome if p != null else vazio
	%Nome.add_theme_color_override(&"font_color", Tema.TEXTO if p != null else Tema.TEXTO_SUAVE)
	if p != null:
		%Dano.text = str(int(p.dano_base))
	%Tecla.queue_redraw()
	%Icone.queue_redraw()
