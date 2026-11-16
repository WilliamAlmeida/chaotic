class_name AjustesFluxo
extends Resource
## Fades e caminhos de cena. Um .tres por domínio em res://dados/ajustes/ (id = nome do arquivo); lido por Dados.ajustes(&"fluxo").

## Duração dos fades de cena (s).
@export var duracao_fade := 0.4

## Cenas do fluxo. Origem: story jogo-e-fluxo/003 (arquivos criados lá; aqui só o caminho).
@export var cena_salao := "res://cenas/salao.tscn"
@export var cena_regiao := "res://cenas/regiao_cinza.tscn"
## Luta (arena composta pela própria cena). Origem: story jogo-e-fluxo/003.
@export var cena_luta := "res://cenas/batalha.tscn"
## Pré-luta (camada aberta pelo Desafiar do Salão). Origem: story pasta-e-salao/002.
@export var cena_pre_luta := "res://cenas/ui/pre_luta.tscn"
## Estação Pasta do Salão (camada). Origem: story pasta-e-salao/002.
@export var cena_tela_pasta := "res://cenas/ui/tela_pasta.tscn"
## Painel de carta nova ao chegar ao Salão (R12). Origem: story pasta-e-salao/002.
@export var cena_painel_carta_nova := "res://cenas/ui/painel_carta_nova.tscn"
## Menu da Pausa.
@export var cena_menu_pausa := "res://cenas/ui/menu_pausa.tscn"
## Resultado da luta (camada). Origem: story luta-com-carta/002.
@export var cena_resultado := "res://cenas/ui/resultado.tscn"
