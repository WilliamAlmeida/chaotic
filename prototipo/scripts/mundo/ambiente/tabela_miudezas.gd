class_name TabelaMiudezas
extends Resource
## Miudezas do chão de todas as regiões (frente G5; res://dados/enfeites/miudezas.tres) e o alcance delas em volta do
## jogador (MiudezasChao). Cada kit vira um MultiMesh (uma chamada de desenho) refeito por pedaços quando o jogador
## anda ou gira a câmera: só o que está na frente e perto é desenhado.

@export var kits: Array[KitMiudezas] = []
## Raio (m) em volta do jogador em que as miudezas aparecem.
@export var raio := 18.0
## Lado (m) de cada pedaço do mapa (sorteado uma vez e guardado).
@export var pedaco := 8.0
## Quanto (m) atrás do jogador ainda entra (a câmera fica atrás dele).
@export var atras := 5.0
## Giro da câmera (graus) que pede para refazer o que está na frente.
@export var giro_refazer := 25.0
## Pedaços novos sorteados por quadro, no máximo (espalha o custo).
@export var pedacos_por_quadro := 2
