class_name RegrasViagem
extends RefCounted
## Viagem direta pelo Portal (fluxo-de-cenas.md, regra 5a; plano de regiões, E1, 2026-12-13). Uma região vira
## destino quando o jogador conclui o 1º scan nela; a inicial e a de origem estão sempre liberadas. Com 2+ destinos,
## sair do Salão abre o mapa "Para onde?" quando há uma região liberada por scan além da de origem; senão, a saída é
## direta.
##
## O destino é a região do mundo (bioma: bosque, cinzas, marés, rocha, dunas). Enquanto uma região não tem cena
## própria, ela fica dentro da cena única de Teralume e se chega pelo Nó dela (CHEGADAS). As Cinzas já têm cena
## própria (E2), e a Costa das Marés e o Mar de Dunas também (E4): chega-se no Portal delas.

## Regiões, na ordem do mapa (a de MapaTeralume.IDS).
const REGIOES: Array[StringName] = [&"bosque", &"cinzas", &"mares", &"rocha", &"dunas"]
## Região inicial (a do Nó central, onde o jogo novo começa).
const INICIAL: StringName = &"bosque"
## Onde se chega em cada região: [id da cena em AjustesFluxo.cenas_regiao, id do Nó/Portal de chegada].
const CHEGADAS := {
	&"bosque": [&"teralume", &"central"],
	&"cinzas": [&"cinzas", &"cinzas"],
	&"mares": [&"mares", &"mares"],
	&"rocha": [&"teralume", &"rocha"],
	&"dunas": [&"dunas", &"dunas"],
}


## Espécies de cada região (as que se pode escanear nela; mundo-de-teralume.md e a tabela de aparições das Cinzas).
const ESPECIES := {
	&"bosque": [&"fumarel", &"craguil", &"velamar"],
	&"cinzas": [&"cindravil", &"fumarel", &"pirocanto", &"cinzalar", &"braseonte"],
	&"mares": [&"velamar", &"abissarca", &"nacarim"],
	&"rocha": [&"craguil", &"talhuno", &"prismolito"],
	&"dunas": [&"sirocal", &"dunamonte", &"miralume", &"aerisca"],
}
## Tabela de aparições das regiões que já têm (para a pista de horário do mapa).
const TABELAS := {&"cinzas": "res://dados/regioes/cinzas_aparicoes.tres", &"mares": "res://dados/regioes/mares_aparicoes.tres",
	&"dunas": "res://dados/regioes/dunas_aparicoes.tres"}
## Local (arena) que dá a foto do cartão de cada região no mapa.
const LOCAIS := {&"bosque": &"bosque_sussurrante", &"cinzas": &"caldeira_rubra", &"mares": &"terraco_mares",
	&"rocha": &"pedreira_viva", &"dunas": &"dunas_vidro"}


## Quantas espécies da região `id` já foram escaneadas lá.
static func especies_escaneadas(id: StringName, scans: Array[ScanDados]) -> int:
	return vistas_na_regiao(id, scans).size()


## Espécies da região `id` já escaneadas lá (cartas com a região nos traços).
static func vistas_na_regiao(id: StringName, scans: Array[ScanDados]) -> Array[StringName]:
	var vistas: Array[StringName] = []
	var da_regiao: Array = ESPECIES.get(id, [])
	for s: ScanDados in scans:
		if s == null or not s.tracos.has(id):
			continue
		var e := StringName(s.especie_id)
		if da_regiao.has(e) and not vistas.has(e):
			vistas.append(e)
	return vistas


## Pista de horário da região (fluxo-de-cenas.md, regra 5a): quantas espécies dela aparecem em outro período ou clima.
static func pista_horario(id: StringName, periodo: StringName, clima: StringName) -> String:
	var caminho: String = TABELAS.get(id, "")
	if caminho == "" or not ResourceLoader.exists(caminho):
		return ""
	var tabela := load(caminho) as TabelaAparicoes
	var n := tabela.fora_de_hora(periodo, clima).size() if tabela != null else 0
	if n <= 0:
		return ""
	return "Em outro horário: %d %s que não %s agora" % [n, "espécie" if n == 1 else "espécies", "aparece" if n == 1 else "aparecem"]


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


## true se a saída do Salão abre o mapa: há ao menos uma região liberada por scan além da de origem (pedido do
## William, 2026-12-13: "se você não tem nenhuma região em aberto ainda, vai normal"). Sem isso, a saída é direta
## para a origem, mesmo que ela não seja a inicial.
static func precisa_mapa(liberados: Array[StringName], origem: StringName) -> bool:
	for id: StringName in liberados:
		if id != origem and e_regiao(id):
			return true
	return false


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
