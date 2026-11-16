class_name AjustesCriatura
extends Resource
## IA de criatura (temperamentos). Um .tres por domínio em res://dados/ajustes/ (id = nome do arquivo); lido por Dados.ajustes(&"criatura").

## Segundos entre decisões da IA de criatura.
@export var intervalo_decisao := 0.5

## Poder espontâneo a cada N s (min/max). Origem: ia-de-criatura (protótipo: 20-35 s).
@export var poder_espontaneo_min := 20.0
@export var poder_espontaneo_max := 35.0
## Primeiro uso após ficar visível (s). Origem: story dados-de-cartas/002 (12-20 s).
@export var primeiro_uso_min := 12.0
@export var primeiro_uso_max := 20.0
## Distância do LOD (m). Origem: story dados-de-cartas/002 (60 m).
@export var distancia_lod := 60.0
