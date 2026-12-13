class_name AjustesScan
extends Resource
## Scan de criaturas. Um .tres por domínio em res://dados/ajustes/ (id = nome do arquivo); lido por Dados.ajustes(&"scan").

## Faixa de atributos de uma ScanDados.
@export var atributo_min := 0
@export var atributo_max := 100

## Alcance para marcar (m). Origem: scan-por-observacao.md R-marcar (30 m).
@export var alcance_marcar := 30.0
## Alcance para marcar uma anciã (m): ela só se deixa marcar de perto, de dentro do lugar dela (a Abissarca anciã
## não se marca do píer, a 14 m). Origem: playtest de 2026-12-13; scan-por-observacao.md, regra 2.
@export var alcance_marcar_ancia := 10.0
## Segurar Escanear para marcar (s). Origem: scan-por-observacao.md Tuning Knobs (protótipo: 1,2).
@export var tempo_marcar := 1.2
## Distância que faz a marca se perder (m). Origem: scan-por-observacao.md (35 m; o GDD prevalece sobre os 40 m da story, ADR-0001).
@export var distancia_perda_marca := 35.0
## Segundos seguidos além da distância até perder a marca. Origem: scan-por-observacao.md R8 (5 s).
@export var tempo_perda_marca := 5.0
## Fração da barra perdida ao perder o alvo por 0,5 s. Origem: scan-por-observacao.md (A2: 0,25).
@export var queda_barra_sem_alvo := 0.25
## Quanto a barra de marcação esvazia por segundo fora da mira (/s). Origem: scan-por-observacao.md Formulas
## (protótipo: 0,5; equivale a queda_barra_sem_alvo em 0,5 s).
@export_range(0.2, 2.0) var taxa_esvaziar := 0.5
## Tolerância em volta do eixo da mira (graus). Origem: scan-por-observacao.md R2 (12°).
@export_range(6.0, 20.0) var angulo_visor := 12.0
## Alcance para acompanhar (registrar) um poder visto na tela (m). Origem: scan-por-observacao.md R6 (35 m).
@export var alcance_acompanhar := 35.0
## Altura do ponto mirado na criatura, acima da origem dela (m).
@export var altura_mira := 0.8
## Assistência de mira: ângulo máximo (graus) entre a mira e a criatura para a câmera puxar, mirando e segurando
## Escanear antes de marcar. Origem: scan-por-observacao.md regra 4 e Formulas (protótipo validado: 20°).
@export_range(10.0, 30.0) var angulo_assist := 20.0
## Força da puxada da assistência (1/s): com 4, 63% do erro some em 0,25 s. Origem: scan-por-observacao.md Formulas.
@export_range(1.0, 8.0) var k_assist := 4.0
