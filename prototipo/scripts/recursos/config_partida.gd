class_name ConfigPartida
extends Resource
## Tudo o que uma batalha precisa: os dois lutadores e o Local.

@export var jogador: ConfigLutador
@export var inimigo: ConfigLutador
@export var local: LocalDados
## O Local foi sorteado (a carta escolhida era "aleatório").
@export var local_sorteado := false
## IA contra IA, sem janela de resultado (modo --simular).
## Semente da luta (ADR-0005).
@export var semente := 0
@export var simulacao := false
## Oponente da Rede (null nas partidas do protótipo e em --simular).
@export var npc: NpcDados
## Os dois candidatos a Local (jogador e NPC), para a Revanche sortear de novo (fluxo-de-cenas R7).
@export var locais_candidatos: Array[LocalDados] = []
## Sala de Treino: sem rounds nem tempo, não registra vitória nem muda a coleção.
@export var modo_treino := false
## Opções do treino (comportamento do oponente, interruptores); null fora do treino.
@export var treino: ConfigTreino


## Revanche (fluxo-de-cenas AC 6): mesma pasta, mesmo oponente, Local sorteado de novo, semente nova.
func revanche(rng: RandomNumberGenerator) -> ConfigPartida:
	var nova := ConfigPartida.new()
	nova.jogador = jogador
	nova.inimigo = inimigo
	nova.npc = npc
	nova.simulacao = simulacao
	nova.locais_candidatos = locais_candidatos.duplicate()
	if locais_candidatos.is_empty():
		nova.local = local
		nova.local_sorteado = local_sorteado
	else:
		nova.local = Sorteio.escolher(locais_candidatos, rng) as LocalDados
		nova.local_sorteado = true
	nova.semente = rng.randi()
	return nova
