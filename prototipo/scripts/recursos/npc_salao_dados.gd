class_name NpcSalaoDados
extends NpcDados
## Pessoa do Salão que não é rival (não está na escada nem no catálogo): conversa e abre a estação onde fica (NpcSalao).
## Arquivos em res://dados/npcs/salao/<id>.tres; a aparência é a de dados/npcs/visuais/<id>.tres, como a dos rivais.

## O que a pessoa faz, embaixo do nome na conversa.
@export var funcao := ""
## Ação na dica de perto ("Falar com a Treinadora Nara").
@export var acao := ""
## Conversa enquanto a estação está travada (jogo novo, sem nenhuma carta).
@export var falas_travada: PackedStringArray = []
## Primeira conversa com a estação aberta.
@export var falas_primeira: PackedStringArray = []
## Segunda conversa: algo que intriga a pessoa. Uma vez; vazia = não há.
@export var falas_misterio: PackedStringArray = []
## Primeira conversa depois do final da história. Uma vez; vazia = não há.
@export var falas_final: PackedStringArray = []
## Conversa das outras vezes.
@export var falas_volta: PackedStringArray = []
## Botão da última fala: abre a estação / só encerra (estação travada).
@export var texto_abrir := "Vamos lá!"
@export var texto_travada := "Até mais"
