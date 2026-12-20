class_name AparenciaGrota
extends Resource
## Aparência da Grota Velha (frente H4): cores da rocha, do musgo e dos brilhos, e quantas peças de cada tipo. Só
## visual (nada aqui muda colisão nem percurso). Valores em res://dados/enfeites/grota.tres.

@export_group("Rocha")
## Tons dos estratos da rocha, de baixo para cima (repetem).
@export var cores_estrato: PackedColorArray = PackedColorArray([Color(0.46, 0.45, 0.43), Color(0.37, 0.37, 0.4),
	Color(0.5, 0.47, 0.42), Color(0.41, 0.4, 0.4), Color(0.34, 0.34, 0.37)])
## Rocha do fundo das bocas e da base úmida.
@export var cor_escura := Color(0.17, 0.17, 0.2)
## Musgo das faces viradas para cima (o shader pinta) e das cortinas de raízes.
@export var cor_musgo := Color(0.3, 0.47, 0.22)
## Altura (m) de cada estrato.
@export var altura_estrato := 0.95
## Quanto a crista do paredão avança para dentro (m, mínimo e máximo): o beiral de onde pendem as estalactites.
@export var beiral_min := 0.35
@export var beiral_max := 1.5

@export_group("Peças")
@export var n_estalactites := 90
@export var n_estalagmites := 34
@export var n_entulho := 70
@export var n_seixos := 160
@export var n_cristais := 9
@export var n_fungos := 14
@export var n_raizes := 10

@export_group("Brilho")
@export var cor_cristal := Color(0.36, 0.96, 0.86)
@export var cor_cristal_b := Color(0.72, 0.52, 1.0)
@export var cor_fungo := Color(0.62, 1.0, 0.55)
## Luzes pontuais (sem sombra) dos aglomerados de cristal maiores.
@export var n_luzes := 3
@export var energia_luz := 1.1
@export var alcance_luz := 6.5

@export_group("Ar")
@export var n_poeira := 220
@export var cor_poeira := Color(1.0, 0.95, 0.8)
@export var cor_nevoa := Color(0.62, 0.78, 0.76)
@export var opacidade_nevoa := 0.2
