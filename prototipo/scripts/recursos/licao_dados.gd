class_name LicaoDados
extends Resource
## Uma lição "faça para aprender" (playtest de 2026-12-12: ensinar cada comando na primeira vez, pedindo para o
## jogador fazer). Os dados ficam em dados/licoes/licoes.tres: mudar o gameplay é editar o arquivo, não o código.
## O texto usa marcadores {acao} do Input Map (NomesBotoes), então trocar um botão troca a lição sozinho.

## Identificador gravado em Preferencias quando aprendida.
@export var id: StringName
## Cena onde vale: &"regiao", &"salao" ou &"" (qualquer uma).
@export var cena: StringName = &""
## Texto com marcadores {acao}. Diz o que fazer, sem números de ajuste (para não ficar errado quando eles mudarem).
@export_multiline var texto := ""
## Apertar qualquer uma destas ações conta como feito (mesmo antes de a lição aparecer: aí ela nem aparece).
@export var acoes: Array[StringName] = []
## Evento que também conta como feito (TutorLicoes.notificar; ex.: &"roda_aberta", &"camera").
@export var evento: StringName = &""
## Chaves do estado da cena que precisam estar verdadeiras para a lição aparecer (vazio = sempre).
@export var condicoes: Array[StringName] = []
## Lições que precisam ter sido aprendidas antes.
@export var requer: Array[StringName] = []
## Menor aparece primeiro quando várias podem aparecer.
@export var prioridade := 100
## Segundos com as condições verdadeiras antes de aparecer (evita piscar ao passar perto).
@export_range(0.0, 10.0) var atraso := 1.0
