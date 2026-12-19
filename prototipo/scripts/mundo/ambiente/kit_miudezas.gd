class_name KitMiudezas
extends Resource
## Um tipo de miudeza do chão (frente G5): uma forma pequena de FormasMiudezas (seixos, flores, conchas, brasas...)
## espalhada perto do jogador onde a região dela domina (MiudezasChao). Só visual: sem colisão, baixa (não esconde
## criatura nem tapa a mira do scan). Fica numa TabelaMiudezas (res://dados/enfeites/miudezas.tres).

## Região dona (MapaTeralume.IDS): a miudeza só aparece onde o peso dela no ponto passa de `peso_min`.
@export var regiao: StringName = &"bosque"
## Forma de FormasMiudezas.FORMAS.
@export var forma := "seixos"
## Instâncias por metro quadrado onde a região domina.
@export var densidade := 0.1
@export var peso_min := 0.5
## normal.y mínima do chão (encosta mais íngreme fica sem).
@export var inclinacao := 0.8

@export_group("Forma")
@export var escala_min := 0.8
@export var escala_max := 1.3
## Cores da forma (o que cada uma pinta depende da forma).
@export var cor_a := Color(0.5, 0.5, 0.5)
@export var cor_b := Color(0.6, 0.6, 0.6)
@export var cor_c := Color(0.8, 0.8, 0.8)
## Tintas sorteadas por instância (multiplicam a cor; vazio = branco).
@export var tintas: PackedColorArray = PackedColorArray()
## Brilho das partes emissivas da forma (brasas, cristais).
@export var emissao := 2.0
