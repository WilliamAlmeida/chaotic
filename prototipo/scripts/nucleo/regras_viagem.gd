class_name RegrasViagem
extends RefCounted
## Viagem direta pelo Portal (fluxo-de-cenas.md, regra 5a; plano de regiões, E1, 2026-12-13). Uma região vira
## destino quando o jogador conclui o 1º scan nela; a inicial e a de origem estão sempre liberadas. Com 2+ destinos,
## sair do Salão abre o mapa "Para onde?"; com 1, a saída é direta.
##
## O destino é a região do mundo (bioma: bosque, cinzas, marés, rocha, dunas). Enquanto uma região não tem cena
## própria, ela fica dentro da cena única de Teralume e se chega pelo Nó dela (CHEGADAS). As Cinzas já têm cena
## própria (E2): chega-se no Portal delas.

## Regiões, na ordem do mapa (a de MapaTeralume.IDS).
const REGIOES: Array[StringName] = [&"bosque", &"cinzas", &"mares", &"rocha", &"dunas"]
## Região inicial (a do Nó central, onde o jogo novo começa).
const INICIAL: StringName = &"bosque"
## Onde se chega em cada região: [id da cena em AjustesFluxo.cenas_regiao, id do Nó/Portal de chegada].
const CHEGADAS := {
	&"bosque": [&"teralume", &"central"],
	&"cinzas": [&"cinzas", &"cinzas"],
	&"mares": [&"teralume", &"mares"],
	&"rocha": [&"teralume", &"rocha"],
	&"dunas": [&"teralume", &"dunas"],
}


## true se `id` é uma região que pode virar destino.
static func e_regiao(id: StringName) -> bool:
	return REGIOES.has(id)


## Destinos à escolha ao sair do Salão, na ordem do mapa: os liberados, a inicial e a de origem.
static func destinos(liberados: Array[StringName], origem: StringName) -> Array[StringName]:
	var r: Array[StringName] = []
	for id: StringName in REGIOES:
		if id == INICIAL or id == origem or liberados.has(id):
			r.append(id)
	return r


## true se a saída do Salão abre o mapa (2+ destinos).
static func precisa_mapa(liberados: Array[StringName], origem: StringName) -> bool:
	return destinos(liberados, origem).size() >= 2


## [id da cena, id da chegada] da região `id` (a inicial, se desconhecida).
static func chegada(id: StringName) -> Array:
	return CHEGADAS.get(id, CHEGADAS[INICIAL])


## Região onde fica o Nó `no` de Teralume (central = bosque); &"" se não é Nó de Teralume.
static func regiao_do_no(no: StringName) -> StringName:
	for id: StringName in CHEGADAS:
		if (CHEGADAS[id] as Array)[1] == no:
			return id
	return &""


## Regiões liberadas que se deduzem das cartas (saves de antes da lista de destinos): a região que a carta guarda
## nos traços.
static func deduzir_das_cartas(scans: Array[ScanDados]) -> Array[StringName]:
	var r: Array[StringName] = []
	for s: ScanDados in scans:
		if s == null:
			continue
		for t: StringName in s.tracos:
			if e_regiao(t) and not r.has(t):
				r.append(t)
	return r
