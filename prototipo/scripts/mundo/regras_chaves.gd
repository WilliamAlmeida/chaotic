class_name RegrasChaves
extends RefCounted
## Regras puras das chaves (design/gdd/travessia-e-bloqueios.md, regras 1–3, revisão de 2026-12-20): 4 chaves, uma
## por elemento, aprendidas no 1º scan concluído de qualquer criatura do elemento (o principal da espécie). Funções
## estáticas sobre listas de elementos (Colecao.chaves). Substitui as RegrasEcos (ecos por habilidade).

## Ordem fixa das chaves (a lista da coleção segue esta ordem, para a troca ser sempre igual).
const ELEMENTOS: Array[StringName] = [&"brasa", &"pedra", &"tempestade", &"mare"]
## Efeito de terreno de cada chave (ids internos dos bloqueios: dados/bloqueios/*.tres).
const EFEITO := {&"brasa": &"incendiar", &"pedra": &"quebrar", &"tempestade": &"soprar", &"mare": &"encharcar"}
## Verbo mostrado ao jogador.
const VERBO := {&"brasa": "Queimar", &"pedra": "Quebrar", &"tempestade": "Soprar", &"mare": "Molhar"}


## Elemento que a espécie ensina: o principal (o primeiro de `elementos`); &"" se não tem elemento conhecido.
static func elemento_da_especie(m: MonstroDados) -> StringName:
	if m == null or m.elementos.is_empty():
		return &""
	var el := StringName(m.elementos[0])
	return el if ELEMENTOS.has(el) else &""


## Aprende a chave `elemento` em `chaves` (na ordem de ELEMENTOS). true se era nova.
static func aprender(chaves: Array[StringName], elemento: StringName) -> bool:
	if not ELEMENTOS.has(elemento) or chaves.has(elemento):
		return false
	chaves.append(elemento)
	chaves.sort_custom(func(a: StringName, b: StringName) -> bool: return ELEMENTOS.find(a) < ELEMENTOS.find(b))
	return true


## Chaves deduzidas das cartas da coleção (save antigo, sem o campo `chaves`), na ordem de ELEMENTOS.
static func deduzir(scans: Array[ScanDados]) -> Array[StringName]:
	var r: Array[StringName] = []
	for s: ScanDados in scans:
		if s != null:
			aprender(r, elemento_da_especie(Dados.monstro(s.especie_id)))
	return r


## Efeito de terreno da chave (&"" se o elemento não é uma chave).
static func efeito(elemento: StringName) -> StringName:
	return EFEITO.get(elemento, &"")


## Verbo da chave ("" se o elemento não é uma chave).
static func verbo(elemento: StringName) -> String:
	return VERBO.get(elemento, "")


## Verbo de um efeito de terreno ("Queimar" para &"incendiar"); o próprio id se não for de chave.
static func verbo_do_efeito(efeito_id: StringName) -> String:
	for el: StringName in ELEMENTOS:
		if EFEITO[el] == efeito_id:
			return VERBO[el]
	return String(efeito_id)


## Elemento cuja chave aplica `efeito_id` (&"" se nenhum).
static func elemento_do_efeito(efeito_id: StringName) -> StringName:
	for el: StringName in ELEMENTOS:
		if EFEITO[el] == efeito_id:
			return el
	return &""


## Índice da próxima chave ativa (ciclo); 0 sem chaves.
static func proximo(ativo: int, total: int) -> int:
	if total <= 0:
		return 0
	return (ativo + 1) % total


## Índice ativo dentro da lista (a lista pode ter crescido ou encolhido).
static func ativo_valido(ativo: int, total: int) -> int:
	if total <= 0:
		return 0
	return clampi(ativo, 0, total - 1)
