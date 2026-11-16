## Sorteio: utilitário estático de aleatoriedade determinística (ADR-0005).
## Cada domínio de jogo tem o seu gerador, derivado de uma semente-mãe.
class_name Sorteio
extends RefCounted


## Cria um gerador independente para um domínio, a partir da semente-mãe.
static func gerador(semente: int, dominio: StringName) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = ("%d:%s" % [semente, dominio]).hash()
	return rng


## Embaralha a lista no lugar (Fisher-Yates) com o gerador dado.
static func embaralhar(lista: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(lista.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = lista[i]
		lista[i] = lista[j]
		lista[j] = tmp


## Escolhe um elemento da lista com o gerador dado; null se a lista estiver vazia.
static func escolher(lista: Array, rng: RandomNumberGenerator) -> Variant:
	if lista.is_empty():
		return null
	return lista[rng.randi_range(0, lista.size() - 1)]


## Devolve true com probabilidade p (0.0 a 1.0).
static func chance(p: float, rng: RandomNumberGenerator) -> bool:
	return rng.randf() < p
