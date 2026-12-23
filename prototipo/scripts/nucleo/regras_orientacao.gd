class_name RegrasOrientacao
extends RefCounted
## Para que lado fica cada região (pedido do William, 2026-12-23: "como o jogador descobre os outros ambientes?").
## O Bosque é o centro: Cinzas ao Norte, Marés ao Sul, Dunas a Leste (por passagem) e a Rocha a Oeste (a pé, na mesma
## cena); as outras só voltam para o Bosque. Regras puras: a bússola, o objetivo, o mapa "Para onde?" e a placa da
## Clareira usam os mesmos textos.

## Região do centro, ligada a todas as outras.
const CENTRO: StringName = &"bosque"
## Lado do Bosque em que fica cada região: [com preposição, nome do lado].
const LADOS := {
	&"cinzas": ["ao Norte", "Norte"],
	&"mares": ["ao Sul", "Sul"],
	&"dunas": ["a Leste", "Leste"],
	&"rocha": ["a Oeste", "Oeste"],
}
## Lado por onde se volta ao Bosque, saindo de cada região.
const VOLTAS := {&"cinzas": "ao Sul", &"mares": "ao Norte", &"dunas": "a Oeste", &"rocha": "a Leste"}
## Nome na bússola de uma região em que o jogador nunca entrou.
const DESCONHECIDA := "???"


## Onde a região fica em relação ao Bosque ("a Leste do Bosque"; "" para o próprio Bosque).
static func onde_fica(id: StringName) -> String:
	return "%s do Bosque" % LADOS[id][0] if LADOS.has(id) else ""


## Para que lado seguir de `de` até `para` ("a Leste"); "" se já está lá ou não se sabe. Fora do Bosque, é o lado da
## volta para ele: todo caminho passa por lá.
static func lado(de: StringName, para: StringName) -> String:
	if de == para or de == &"" or para == &"":
		return ""
	return LADOS[para][0] if de == CENTRO and LADOS.has(para) else String(VOLTAS.get(de, ""))


## true se, para ir de `de` a `para`, é preciso atravessar o Bosque.
static func passa_pelo_bosque(de: StringName, para: StringName) -> bool:
	return de != para and de != CENTRO and para != CENTRO


## Nome da região na bússola: `nome` se já visitada (o Bosque sempre é), senão "???".
static func nome_na_bussola(id: StringName, nome: String, visitadas: Array[StringName]) -> String:
	return nome if id == CENTRO or visitadas.has(id) else DESCONHECIDA


## Região do mundo a que uma passagem leva (a cena de Teralume é o Bosque).
static func regiao_do_destino(cena: StringName) -> StringName:
	return CENTRO if cena == &"teralume" else cena


## Regiões em que um save antigo já entrou: as liberadas por scan e as que têm a cena de chegada vista.
static func deduzir_visitadas(liberados: Array[StringName], cenas_vistas: Array[StringName]) -> Array[StringName]:
	var r: Array[StringName] = []
	for id: StringName in RegrasViagem.REGIOES:
		if liberados.has(id) or cenas_vistas.has(StringName("chegada_%s" % id)):
			r.append(id)
	return r
