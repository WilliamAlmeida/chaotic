class_name AparicaoDados
extends Resource
## Uma linha da tabela de aparições de uma região (ia-de-criatura.md, regra 2a; plano de regiões, E1): qual espécie
## pode surgir, onde, em que períodos e climas, e com que chance.

## Espécie (id do MonstroDados).
@export var especie: StringName = &""
## Pontos de origem onde pode surgir (nomes dos marcadores da região); vazio = qualquer ponto.
@export var pontos: Array[StringName] = []
## Períodos em que aparece (RegrasTempo.PERIODOS); vazio = todos.
@export var periodos: Array[StringName] = []
## Climas em que aparece (RegrasTempo.CLIMAS); vazio = todos.
@export var climas: Array[StringName] = []
## Peso no sorteio do ponto (0–1). A soma dos pesos válidos num ponto abaixo de 1 deixa a sobra como "vazio".
@export_range(0.0, 1.0, 0.01) var chance := 1.0


## true se a linha vale no ponto, período e clima dados.
func vale(ponto: StringName, periodo: StringName, clima: StringName) -> bool:
	if especie == &"" or chance <= 0.0:
		return false
	if not pontos.is_empty() and not pontos.has(ponto):
		return false
	if not periodos.is_empty() and not periodos.has(periodo):
		return false
	return climas.is_empty() or climas.has(clima)
