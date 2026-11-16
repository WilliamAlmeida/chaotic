class_name AjustesScan
extends Resource
## Scan de criaturas. Um .tres por domínio em res://dados/ajustes/ (id = nome do arquivo); lido por Dados.ajustes(&"scan").

## Faixa de atributos de uma ScanDados.
@export var atributo_min := 0
@export var atributo_max := 100

## Alcance para marcar (m). Origem: scan-por-observacao.md R-marcar (30 m).
@export var alcance_marcar := 30.0
## Segurar Escanear para marcar (s). Origem: scan-por-observacao.md Tuning Knobs (protótipo: 1,2).
@export var tempo_marcar := 1.2
## Distância que faz a marca se perder (m). Origem: scan-por-observacao.md (35 m; o GDD prevalece sobre os 40 m da story, ADR-0001).
@export var distancia_perda_marca := 35.0
## Segundos seguidos além da distância até perder a marca. Origem: scan-por-observacao.md R8 (5 s).
@export var tempo_perda_marca := 5.0
## Fração da barra perdida ao perder o alvo por 0,5 s. Origem: scan-por-observacao.md (A2: 0,25).
@export var queda_barra_sem_alvo := 0.25
