class_name EscadaNpcs
extends RefCounted
## Escada de NPCs da Rede (ia-de-duelista.md, regra 12; fluxo-de-cenas.md R9): seis degraus, do Novato à Campeã
## (plano de finalização v1, F1). O 1º da escada está sempre destravado; cada um dos outros só pode ser desafiado com
## duas condições (H1, rivais dentro das regiões):
## - **conhecido**: o jogador o encontrou no acampamento dele numa região e conversou (EstadoJogo.npcs_conhecidos);
##   o 1º da escada, quem não tem acampamento e quem já foi vencido contam como conhecidos;
## - **todos os anteriores vencidos** (um save de quando a escada tinha 3 degraus, com o Mestre vencido, não pula os
##   degraus novos que vieram antes dele).
## Lógica pura: recebe a lista em ordem (Dados.npcs_em_ordem), os ids vencidos (EstadoJogo.npcs_vencidos) e os
## conhecidos. `conhecidos` omitido (null) = os do jogo atual (Jogo.estado.npcs_conhecidos), para quem chama sem eles.

enum Situacao { BLOQUEADO, DISPONIVEL, VENCIDO, DESCONHECIDO }

## Nome mostrado de cada nível (NpcDados.nivel).
const NIVEIS := {"novato": "Novato", "duelista": "Duelista", "mestre": "Mestre", "campeao": "Desafio final"}


## Situação do NPC na escada: vencido; desconhecido (ainda não encontrado na região); disponível (pode desafiar) ou
## bloqueado (conhecido, mas falta vencer um anterior).
static func situacao(npc: NpcDados, ordem: Array[NpcDados], vencidos: Array[StringName],
		conhecidos: Variant = null) -> Situacao:
	if vencidos.has(StringName(npc.id)):
		return Situacao.VENCIDO
	if not conhecido(npc, ordem, vencidos, conhecidos):
		return Situacao.DESCONHECIDO
	return Situacao.DISPONIVEL if destravado(npc, ordem, vencidos, conhecidos) else Situacao.BLOQUEADO


## true = o jogador já conhece o rival: é o 1º da escada, não tem acampamento, já foi vencido ou está em `conhecidos`.
static func conhecido(npc: NpcDados, ordem: Array[NpcDados], vencidos: Array[StringName],
		conhecidos: Variant = null) -> bool:
	if npc == null:
		return false
	if npc.acampamento == null or ordem.find(npc) <= 0:
		return true
	var id := StringName(npc.id)
	return vencidos.has(id) or _lista(conhecidos).has(id)


## true = o jogador pode desafiar o NPC: conhecido e com todos os anteriores vencidos (o 1º sempre).
static func destravado(npc: NpcDados, ordem: Array[NpcDados], vencidos: Array[StringName],
		conhecidos: Variant = null) -> bool:
	return pendente_antes(npc, ordem, vencidos) == null and conhecido(npc, ordem, vencidos, conhecidos)


## 1º NPC antes deste na escada que ainda não foi vencido (null = nenhum).
static func pendente_antes(npc: NpcDados, ordem: Array[NpcDados], vencidos: Array[StringName]) -> NpcDados:
	var i := ordem.find(npc)
	for k in maxi(i, 0):
		if not vencidos.has(StringName(ordem[k].id)):
			return ordem[k]
	return null


## Grava o rival como conhecido na lista (a do EstadoJogo). Devolve true se ele era novo.
static func marcar_conhecido(conhecidos: Array[StringName], npc: NpcDados) -> bool:
	if npc == null:
		return false
	var id := StringName(npc.id)
	if conhecidos.has(id):
		return false
	conhecidos.append(id)
	return true


## Pista de onde achar o rival ainda desconhecido ("Procure na Colmeia de Rocha"; "" se ele não tem acampamento).
static func pista(npc: NpcDados) -> String:
	if npc == null or npc.acampamento == null:
		return ""
	return npc.acampamento.pista()


## Conhecidos do jogo atual (vazio sem estado).
static func conhecidos_atuais() -> Array[StringName]:
	if Jogo.estado == null:
		return []
	return Jogo.estado.npcs_conhecidos


## Último degrau da escada (o campeão; null com a escada vazia).
static func ultimo(ordem: Array[NpcDados]) -> NpcDados:
	return ordem[ordem.size() - 1] if not ordem.is_empty() else null


## true = todos os NPCs da escada foram vencidos (escada vazia não conta como completa).
static func completa(ordem: Array[NpcDados], vencidos: Array[StringName]) -> bool:
	if ordem.is_empty():
		return false
	for npc in ordem:
		if not vencidos.has(StringName(npc.id)):
			return false
	return true


## Quantos NPCs da escada foram vencidos (ids fora da escada não contam).
static func quantos_vencidos(ordem: Array[NpcDados], vencidos: Array[StringName]) -> int:
	var n := 0
	for npc in ordem:
		if vencidos.has(StringName(npc.id)):
			n += 1
	return n


## NPC antes deste na escada (null para o 1º ou para quem não está na lista).
static func npc_anterior(npc: NpcDados, ordem: Array[NpcDados]) -> NpcDados:
	var i := ordem.find(npc)
	return ordem[i - 1] if i > 0 else null


## NPC depois deste na escada (null para o último).
static func npc_seguinte(npc: NpcDados, ordem: Array[NpcDados]) -> NpcDados:
	var i := ordem.find(npc)
	return ordem[i + 1] if i >= 0 and i + 1 < ordem.size() else null


## Adversários que o jogador pode escolher agora, em ordem.
static func destravados(ordem: Array[NpcDados], vencidos: Array[StringName], conhecidos: Variant = null) -> Array[NpcDados]:
	var c := _lista(conhecidos)
	var lista: Array[NpcDados] = []
	for npc in ordem:
		if destravado(npc, ordem, vencidos, c):
			lista.append(npc)
	return lista


## Próximo degrau a vencer: o 1º não vencido com todos os anteriores vencidos (conhecido ou não); com todos vencidos,
## o último.
static func proximo(ordem: Array[NpcDados], vencidos: Array[StringName]) -> NpcDados:
	for npc in ordem:
		if not vencidos.has(StringName(npc.id)) and pendente_antes(npc, ordem, vencidos) == null:
			return npc
	return ordem[ordem.size() - 1] if not ordem.is_empty() else null


## Adversário de agora: o escolhido, se está destravado; senão o próximo da escada, se já é conhecido;
## senão o último destravado (revanche, enquanto o próximo não é encontrado na região).
static func adversario(ordem: Array[NpcDados], vencidos: Array[StringName], escolhido: StringName,
		conhecidos: Variant = null) -> NpcDados:
	var c := _lista(conhecidos)
	for npc in ordem:
		if StringName(npc.id) == escolhido and escolhido != &"" and destravado(npc, ordem, vencidos, c):
			return npc
	var p := proximo(ordem, vencidos)
	if p != null and destravado(p, ordem, vencidos, c):
		return p
	var ultimo_destravado: NpcDados = null
	for npc in ordem:
		if destravado(npc, ordem, vencidos, c):
			ultimo_destravado = npc
	if ultimo_destravado != null:
		return ultimo_destravado
	return ordem[0] if not ordem.is_empty() else null


## O que falta para desafiar o NPC ("" se já está destravado): desconhecido, a pista de onde achá-lo ("Procure na
## Colmeia de Rocha"); conhecido, o degrau a vencer ("Vença o Novato da Rede": o imediatamente anterior; se ele já foi
## vencido, save de quando a escada era menor, o 1º que falta).
static func requisito(npc: NpcDados, ordem: Array[NpcDados], vencidos: Array[StringName],
		conhecidos: Variant = null) -> String:
	if destravado(npc, ordem, vencidos, conhecidos):
		return ""
	if not conhecido(npc, ordem, vencidos, conhecidos):
		return pista(npc)
	var anterior := npc_anterior(npc, ordem)
	if anterior == null or vencidos.has(StringName(anterior.id)):
		anterior = pendente_antes(npc, ordem, vencidos)
	return "Vença %s" % nome_com_artigo(anterior)


## "o Novato da Rede" / "a Duelista ..." pelo artigo do nome (padrão: "o").
static func nome_com_artigo(npc: NpcDados) -> String:
	if npc == null:
		return "o oponente anterior"
	return "%s %s" % [npc.artigo, npc.nome]


## A lista de conhecidos dada ou, sem ela (null), a do jogo atual.
static func _lista(conhecidos: Variant) -> Array[StringName]:
	if conhecidos == null:
		return conhecidos_atuais()
	if conhecidos is Array[StringName]:
		return conhecidos
	var r: Array[StringName] = []
	for id: Variant in conhecidos:
		r.append(StringName(id))
	return r
