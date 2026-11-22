class_name FiltroColecao
extends HBoxContainer
## Chips de filtro da coleção por tipo de poder (cena filtro_colecao.tscn): Todos, Projétil, Área, Investida e
## Salto. Só um fica ligado; `mudou` avisa a Tela da pasta.

## Trocou o filtro; "" = todos os tipos.
signal mudou(arquetipo: String)

## Nome do botão na cena -> arquétipo de PoderDados.
const TIPOS := {"Todos": "", "Projetil": "projetil", "Area": "area", "Investida": "investida", "Salto": "salto"}

## Arquétipo filtrado ("" = todos).
var atual := ""


func _ready() -> void:
	for filho in get_children():
		var botao := filho as Button
		if botao != null and TIPOS.has(String(botao.name)):
			botao.toggled.connect(_ao_alternar.bind(String(TIPOS[String(botao.name)])))


## O poder passa pelo filtro atual.
func aceita(p: PoderDados) -> bool:
	return atual == "" or p.arquetipo == atual


## Os chips, na ordem da tela.
func botoes() -> Array[Button]:
	var lista: Array[Button] = []
	for filho in get_children():
		var botao := filho as Button
		if botao != null:
			lista.append(botao)
	return lista


## O chip ligado (o primeiro, se nenhum estiver).
func botao_ativo() -> Button:
	var lista := botoes()
	for botao in lista:
		if botao.button_pressed:
			return botao
	return lista[0] if not lista.is_empty() else null


## Liga o chip do arquétipo dado ("" = Todos).
func escolher(arquetipo: String) -> void:
	for filho in get_children():
		var botao := filho as Button
		if botao != null and TIPOS.get(String(botao.name), "?") == arquetipo:
			botao.button_pressed = true


func _ao_alternar(ligado: bool, arquetipo: String) -> void:
	if ligado and arquetipo != atual:
		atual = arquetipo
		mudou.emit(atual)
