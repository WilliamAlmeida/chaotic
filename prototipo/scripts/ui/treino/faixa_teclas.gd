class_name FaixaTeclasTreino
extends PanelContainer
## Faixa discreta de teclas (cena faixa_teclas.tscn), usada na luta de treino onde o mouse fica preso e um
## botão não serviria: "R reiniciar · L log · Esc pausa", com as teclas em dourado.

const COR_TECLA := "#ffe3a0"
const COR_ACAO := "#d3dbe6"
const COR_PONTO := "#8490a3"


## Mostra os pares [tecla, ação] na ordem, separados por um ponto.
func definir(pares: Array[PackedStringArray]) -> void:
	var partes := PackedStringArray()
	for par in pares:
		partes.append("[b][color=%s]%s[/color][/b] [color=%s]%s[/color]" % [COR_TECLA, par[0], COR_ACAO, par[1]])
	%Texto.text = ("  [color=%s]·[/color]  " % COR_PONTO).join(partes)


## Texto mostrado, sem as marcações (testes).
func texto() -> String:
	return %Texto.get_parsed_text()
