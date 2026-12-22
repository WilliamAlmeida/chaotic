class_name ArrumacaoDados
extends Resource
## O que varia na arena de uma carta de Local a cada luta (dados/arrumacoes/<id do local>.tres). O sorteio e as regras
## de justiça ficam em SorteioArrumacao; as cores vêm da cena da arena.

## Quantos obstáculos a arena tem, no mínimo e no máximo.
@export var quantidade_obstaculos := Vector2i(3, 8)
@export var obstaculos: Array[PecaArrumacao] = []
## Os tipos têm de ser os mesmos da cena da arena: é ela que a carta de Local mostra.
@export var perigos: Array[PecaArrumacao] = []
## Surpresas que os lutadores acionam (Armadilha.criar).
@export var armadilhas: Array[PecaArrumacao] = []
## Como a arena muda da 2ª rodada em diante (vazio = não muda).
@export var rodadas: Array[EstadoRodada] = []


## Estado da arena na rodada `numero` (1 em diante); null = como começou. Depois da última, repete a última.
func rodada(numero: int) -> EstadoRodada:
	if numero < 2 or rodadas.is_empty():
		return null
	return rodadas[mini(numero - 2, rodadas.size() - 1)]
