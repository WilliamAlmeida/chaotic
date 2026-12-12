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


## Ecos depois de registrar habilidades novas (decisão provisória enquanto o Acervo não tem a aba Ecos): cada nova
## entra no lugar vago; com os ecos cheios, entra no lugar do eco mais antigo (o primeiro da lista).
static func com_novos(ecos: Array[StringName], novos: Array[StringName], maximo: int) -> Array[StringName]:
	var r: Array[StringName] = ecos.duplicate()
	for id: StringName in novos:
		if id == &"" or r.has(id):
			continue
		if r.size() >= maximo:
			r.remove_at(0)
		r.append(id)
	return r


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
