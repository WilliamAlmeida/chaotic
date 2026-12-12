class_name EscadaNpcs
extends RefCounted
## Escada de NPCs da Rede (ia-de-duelista.md, regra 12; fluxo-de-cenas.md R9): Novato -> Duelista -> Mestre.
## O 1º da escada está sempre destravado; cada um dos outros destrava quando o anterior foi vencido.
## Lógica pura: recebe a lista em ordem (Dados.npcs_em_ordem) e os ids vencidos (EstadoJogo.npcs_vencidos).

enum Situacao { BLOQUEADO, DISPONIVEL, VENCIDO }


## Situação do NPC na escada.
static func situacao(npc: NpcDados, ordem: Array[NpcDados], vencidos: Array[StringName]) -> Situacao:
	if vencidos.has(StringName(npc.id)):
		return Situacao.VENCIDO
	return Situacao.DISPONIVEL if destravado(npc, ordem, vencidos) else Situacao.BLOQUEADO


## true = o jogador pode desafiar o NPC (o 1º sempre; os outros depois de vencer o anterior).
static func destravado(npc: NpcDados, ordem: Array[NpcDados], vencidos: Array[StringName]) -> bool:
	var anterior := npc_anterior(npc, ordem)
	return anterior == null or vencidos.has(StringName(anterior.id))


## NPC antes deste na escada (null para o 1º ou para quem não está na lista).
static func npc_anterior(npc: NpcDados, ordem: Array[NpcDados]) -> NpcDados:
	var i := ordem.find(npc)
	return ordem[i - 1] if i > 0 else null


## NPC depois deste na escada (null para o último).
static func npc_seguinte(npc: NpcDados, ordem: Array[NpcDados]) -> NpcDados:
	var i := ordem.find(npc)
	return ordem[i + 1] if i >= 0 and i + 1 < ordem.size() else null


## Adversários que o jogador pode escolher agora, em ordem.
static func destravados(ordem: Array[NpcDados], vencidos: Array[StringName]) -> Array[NpcDados]:
	var lista: Array[NpcDados] = []
	for npc in ordem:
		if destravado(npc, ordem, vencidos):
			lista.append(npc)
	return lista


## Próximo desafio da escada: o 1º destravado ainda não vencido; com todos vencidos, o último.
static func proximo(ordem: Array[NpcDados], vencidos: Array[StringName]) -> NpcDados:
	for npc in ordem:
		if destravado(npc, ordem, vencidos) and not vencidos.has(StringName(npc.id)):
			return npc
	return ordem[ordem.size() - 1] if not ordem.is_empty() else null


## Adversário da estação Desafiar: o escolhido, se existe e está destravado; senão o próximo da escada.
static func adversario(ordem: Array[NpcDados], vencidos: Array[StringName], escolhido: StringName) -> NpcDados:
	for npc in ordem:
		if StringName(npc.id) == escolhido and escolhido != &"" and destravado(npc, ordem, vencidos):
			return npc
	return proximo(ordem, vencidos)


## Texto do requisito de um NPC bloqueado ("Vença o Novato da Rede"); "" se já está destravado.
static func requisito(npc: NpcDados, ordem: Array[NpcDados], vencidos: Array[StringName]) -> String:
	if destravado(npc, ordem, vencidos):
		return ""
	var anterior := npc_anterior(npc, ordem)
	return "Vença %s" % nome_com_artigo(anterior)


## "o Novato da Rede" / "a Duelista ..." pelo artigo do nome (padrão: "o").
static func nome_com_artigo(npc: NpcDados) -> String:
	if npc == null:
		return "o oponente anterior"
	return "%s %s" % [npc.artigo, npc.nome]
