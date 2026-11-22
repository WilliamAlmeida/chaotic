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

@export_group("Tick e ritmo")
## Período do tick de decisão do CerebroCriatura (s). Origem: ADR-0010 §5 (10 Hz).
@export var periodo_tick := 0.1
## f_ritmo do poder espontâneo no auge e enfurecida. Origem: ia-de-criatura.md, Formulas (0,7 e 0,5; R8).
@export var f_ritmo_auge := 0.7
@export var f_ritmo_furia := 0.5

@export_group("Rotina")
## Velocidade de passeio entre pontos de interesse (m/s). Origem: playtest scan-observacao-concept.
@export var velocidade_rotina := 2.2
## Espera parada em cada ponto de interesse (s, min/max sorteado com o rng da criatura).
@export var espera_ponto_min := 1.5
@export var espera_ponto_max := 4.0
## Distância horizontal em que o ponto conta como alcançado (m).
@export var raio_chegada := 0.8
## Trajeto que passa disso desiste e escolhe o próximo ponto (s; navmesh ainda não sincronizado, ponto inalcançável).
@export var tempo_max_trajeto := 15.0
## Mira do poder espontâneo: distância à frente da criatura (m).
@export var distancia_mira_poder := 3.0
## Giro do corpo para a direção do passo (rad/s).
@export var giro := 8.0
## Gravidade aplicada às criaturas de chão (m/s²).
@export var gravidade := 20.0

@export_group("Navegação")
## Bitmask de navigation_layers: 1 = chão, 2 = voo (ADR-0010 §6). Nunca deixar o padrão (todas).
@export_flags_3d_navigation var camada_nav_chao := 1
@export_flags_3d_navigation var camada_nav_voo := 2
## Altura de voo sobre o caminho (m). Origem: ia-de-criatura.md (1,6 m).
@export var altura_voo := 1.6

@export_group("Estímulos (provocacao-e-estimulos.md)")
## Faixas da intensidade percebida: < limiar_investigar notar; < limiar_reagir investigar; senão reagir (regra 3).
@export_range(0.0, 1.0) var limiar_investigar := 0.3
@export_range(0.0, 1.0) var limiar_reagir := 0.6
## Habituação: cada estímulo anterior do mesmo tipo na janela multiplica por habito_base (regra 16: 0,7 e 20 s).
@export_range(0.5, 0.9) var habito_base := 0.7
@export_range(10.0, 40.0) var habito_janela := 20.0
## Tempo entre o estímulo e o início do anúncio do poder (s). Com o anúncio de 0,6 s, a reação sai em ~1 s.
## Origem: provocacao-e-estimulos.md, Game Feel (reação em até 0,5 s).
@export var atraso_reacao := 0.4
## Tempo investigando o ponto de um estímulo médio (s).
@export var tempo_investigar := 3.0
## Aviso antes do poder espontâneo (s): o indicador "!" aparece na criatura. Origem: playtest do Marco A
## (2026-11-21: "não dá para saber quando ele vai usar").
@export var aviso_previo_poder := 1.5
