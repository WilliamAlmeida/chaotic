class_name AjustesFluxo
extends Resource
## Fades e caminhos de cena. Um .tres por domínio em res://dados/ajustes/ (id = nome do arquivo); lido por Dados.ajustes(&"fluxo").

## Duração dos fades de cena (s).
@export var duracao_fade := 0.4

## Cenas do fluxo. Origem: story jogo-e-fluxo/003 (arquivos criados lá; aqui só o caminho).
@export var cena_salao := "res://cenas/salao.tscn"
@export var cena_regiao := "res://cenas/regiao_cinza.tscn"
## Cena de cada região por id (as que não estão aqui usam cena_regiao). Origem: mundo-de-teralume.md (2026-11-22).
## As Encostas de Cinza têm cena própria desde o plano de regiões (E2, 2026-12-13).
@export var cenas_regiao: Dictionary = {&"teralume": "res://cenas/mundo/teralume.tscn",
	&"cinzas": "res://cenas/mundo/cinzas.tscn", &"mares": "res://cenas/mundo/mares.tscn",
	&"dunas": "res://cenas/mundo/dunas.tscn"}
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

## Sala de Treino (ferramenta de teste do dono). Telas e cena do bestiário.
@export var cena_treino_config := "res://cenas/ui/treino_config.tscn"
@export var cena_treino_mundo := "res://cenas/mundo/sala_bestiario.tscn"
## Tamanho do deck no treino (sem orçamento). Origem: pedido do dono (3 a 8 cartas).
@export var deck_treino_min := 3
@export var deck_treino_max := 8
## Escala do relógio com "câmera lenta" ligada. Origem: pedido do dono (0,5x).
@export var escala_camera_lenta_treino := 0.5
## Pausa (s) entre um KO no treino e o reinício do round. Origem: estimativa do protótipo.
@export var atraso_reinicio_treino := 1.5
## Sem acerto nem desvio nesse tempo (s) depois do uso, o golpe conta como erro no log. Origem: estimativa.
@export var janela_erro_treino := 2.5
## Distância (m) em que o boneco que só esquiva reage a golpes e projéteis. Origem: estimativa do protótipo.
@export var raio_reacao_boneco := 7.0
## NPC (id em dados/npcs) cuja IA o oponente usa na opção "IA do Novato" do treino.
@export var npc_ia_treino: StringName = &"novato"
## NPC da opção de IA difícil do treino. Origem: pedido do dono (2026-12-20): uma IA mais difícil que a do
## Novato; a da Campeã da Rede, o último degrau da escada (pensa mais rápido e tem o perfil mais completo).
@export var npc_ia_dificil_treino: StringName = &"campeao"
## Arquivo do log do treino.
@export var caminho_log_treino := "user://treino_log.txt"
## Linhas guardadas no painel do log (o arquivo guarda todas).
@export var linhas_painel_log := 400


## Caminho da cena da região `id` (cenas_regiao, ou cena_regiao se o id não estiver lá).
func cena_da_regiao(id: StringName) -> String:
	return String(cenas_regiao.get(id, cenas_regiao.get(String(id), cena_regiao)))
