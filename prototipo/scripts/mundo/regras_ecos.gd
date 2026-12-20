class_name RegrasEcos
extends RefCounted
## Regras puras dos ecos (design/gdd/poderes-assinatura.md, regras 14–15): o explorador equipa até `max` habilidades
## registradas como ecos e troca o ativo. Funções estáticas sobre listas de ids (Colecao.ecos).


## Equipa `id` se ele está registrado, ainda não está nos ecos e há lugar. Altera `ecos`; devolve true se equipou.
static func equipar(ecos: Array[StringName], id: StringName, registrados: Array[StringName], maximo: int) -> bool:
	if id == &"" or ecos.has(id) or not registrados.has(id) or ecos.size() >= maximo:
		return false
	ecos.append(id)
	return true


## Tira `id` dos ecos; devolve true se estava lá.
static func desequipar(ecos: Array[StringName], id: StringName) -> bool:
	var i := ecos.find(id)
	if i < 0:
		return false
	ecos.remove_at(i)
	return true


## Ecos depois de registrar habilidades novas (playtest de 2026-12-12): cada nova entra num lugar vago; com os ecos
## cheios, nenhum sai sozinho (o jogador escolhe na roda de ecos).
static func com_novos(ecos: Array[StringName], novos: Array[StringName], maximo: int) -> Array[StringName]:
	var r: Array[StringName] = ecos.duplicate()
	for id: StringName in novos:
		if id == &"" or r.has(id) or r.size() >= maximo:
			continue
		r.append(id)
	return r


## Ids de `disponiveis` que não estão nos ecos (os que a roda oferece para trocar), na ordem.
static func fora(ecos: Array[StringName], disponiveis: Array[StringName]) -> Array[StringName]:
	var r: Array[StringName] = []
	for id: StringName in disponiveis:
		if not ecos.has(id):
			r.append(id)
	return r


## Escolha na roda: se `id` já está equipado, só vira o ativo; se há lugar, entra no fim e vira o ativo; com os ecos
## cheios, entra no lugar do ativo. Devolve {"ecos": Array[StringName], "ativo": int}.
static func escolher(ecos: Array[StringName], ativo: int, id: StringName, maximo: int) -> Dictionary:
	var r: Array[StringName] = ecos.duplicate()
	var i := r.find(id)
	if id == &"":
		return {"ecos": r, "ativo": ativo_valido(ativo, r.size())}
	if i >= 0:
		return {"ecos": r, "ativo": i}
	if r.size() < maximo:
		r.append(id)
		return {"ecos": r, "ativo": r.size() - 1}
	var a := ativo_valido(ativo, r.size())
	r[a] = id
	return {"ecos": r, "ativo": a}


## Índice do próximo eco ativo (ciclo); 0 sem ecos.
static func proximo(ativo: int, total: int) -> int:
	if total <= 0:
		return 0
	return (ativo + 1) % total


## Índice ativo dentro da lista (a lista pode ter encolhido).
static func ativo_valido(ativo: int, total: int) -> int:
	if total <= 0:
		return 0
	return clampi(ativo, 0, total - 1)


## true se a habilidade tem algum uso de travessia (as básicas da Rede não têm, A8).
static func serve_de_eco(p: PoderDados) -> bool:
	return not RegrasTravessia.efeitos_do_poder(p).is_empty()
