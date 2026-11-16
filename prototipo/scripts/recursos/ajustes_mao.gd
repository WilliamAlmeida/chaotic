class_name AjustesMao
extends Resource
## Deck e mão (limites de cartas e orçamento). Um .tres por domínio em res://dados/ajustes/ (id = nome do arquivo); lido por Dados.ajustes(&"mao").

@export var deck_min := 3
@export var deck_max := 8
@export var orcamento_deck := 20
