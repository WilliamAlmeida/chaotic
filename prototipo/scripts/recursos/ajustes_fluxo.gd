class_name AjustesFluxo
extends Resource
## Fades e caminhos de cena. Um .tres por domínio em res://dados/ajustes/ (id = nome do arquivo); lido por Dados.ajustes(&"fluxo").

## Duração dos fades de cena (s).
@export var duracao_fade := 0.4

## Cenas do fluxo. Origem: story jogo-e-fluxo/003 (arquivos criados lá; aqui só o caminho).
@export var cena_salao := "res://cenas/salao.tscn"
@export var cena_regiao := "res://cenas/regiao_cinza.tscn"
