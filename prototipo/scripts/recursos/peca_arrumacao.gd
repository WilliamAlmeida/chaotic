class_name PecaArrumacao
extends Resource
## Um tipo de peça que o sorteio da arrumação pode pôr na arena (ArrumacaoDados): obstáculo, perigo ou
## armadilha.

## Estilo do Obstaculo ("arvore", "rocha"...) tipo do Perigo ("agua", "lava", "mato", "nevoa") ou da
## Armadilha ("cogumelo_mola", "geiser", "pilar_instavel", "redemoinho",
## "jato_agua", "torre_choque").
@export var forma := ""
## Raio mínimo e máximo (m).
@export var raio := Vector2(1.0, 1.0)
## Altura mínima e máxima (m); só obstáculos.
@export var altura := Vector2(2.0, 2.0)
## Obstáculos: chance relativa de sair no sorteio.
@export var peso := 1
## Perigos e armadilhas: quantos deste tipo entram, no mínimo e no máximo.
@export var quantidade := Vector2i(1, 1)
