class_name AjustesMao
extends Resource
## Deck e mão (limites de cartas e orçamento). Um .tres por domínio em res://dados/ajustes/ (id = nome do arquivo); lido por Dados.ajustes(&"mao").

## Origem: dados-de-cartas.md R4 (deck 3-8, orçamento 20); Regras ainda tem 6-10/20 do protótipo.
@export var deck_min := 3
@export var deck_max := 8
@export var orcamento_deck := 20
## Kit inicial do jogador novo (pasta.md R2): poderes da Rede e equipamentos.
@export var kit_poderes := 3
@export var kit_equipamentos := 2
