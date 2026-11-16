class_name AjustesCombate
extends Resource
## Valores de ajuste do combate. Um .tres por domínio em res://dados/ajustes/ (id = nome do arquivo); lido por Dados.ajustes(&"combate").

## Fator de dano com vantagem/neutro/desvantagem elemental.
## Origem: protótipo (combate).
@export var fator_vantagem := 1.1
@export var fator_neutro := 1.0
@export var fator_desvantagem := 0.7
