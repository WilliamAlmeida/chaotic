class_name EntradaSom
extends Resource
## Uma linha da tabela de sons (AjustesSom): o evento (id) e como ele toca. Trocar um som é trocar o arquivo.

## Id do evento, ex.: &"ui_clique", &"lancar_projetil_brasa", &"musica_luta".
@export var id: StringName = &""
## Arquivos do som (res://audio/...). Com mais de um, cada toque escolhe um (variações dos passos).
@export var arquivos: PackedStringArray = PackedStringArray()
## Volume base (dB), antes da variação.
@export_range(-60.0, 12.0) var volume_db := 0.0
## Variação aleatória de tom por toque: ± este tanto em semitons.
@export_range(0.0, 6.0) var variacao_tom := 0.0
## Variação aleatória de volume por toque: ± este tanto em dB.
@export_range(0.0, 6.0) var variacao_volume_db := 0.0
## Barramento: "Efeitos", "Interface" ou "Musica".
@export var barramento: StringName = &"Efeitos"
## Intervalo mínimo entre dois toques deste id (s); 0 = sem limite.
@export var intervalo_min := 0.0
## 0 = pode ser cortado por qualquer um; maior = corta sons de prioridade menor quando as vozes acabam.
@export_range(0, 3) var prioridade := 1
## Toca em laço (ambiente, scan, música).
@export var laco := false
