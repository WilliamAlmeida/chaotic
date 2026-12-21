class_name ConfigTreino
extends Resource
## Escolhas da tela de configuração da Sala de Treino. Ignora a coleção e o orçamento: qualquer monstro,
## qualquer poder e qualquer Local do catálogo. montar_partida() transforma as escolhas na ConfigPartida da luta.

## O que o oponente faz. IA_DIFICIL fica no fim para não mudar o número das opções já salvas.
enum Comportamento { PARADO, ESQUIVA, IA, IA_DIFICIL }

## Nome de cada opção, na ordem do enum (botões da etapa Regras, cartão do resumo e log do treino).
const NOMES_COMPORTAMENTO: Array[String] = ["Boneco parado", "Só esquiva", "IA do Novato", "IA da Campeã"]

@export var monstro_id: StringName = &""
@export var oponente_id: StringName = &""
@export var deck_ids: Array[StringName] = []
## true = as assinaturas de assinatura_ids substituem as da espécie em E/F.
@export var trocar_assinaturas := false
@export var assinatura_ids: Array[StringName] = [&"", &""]
@export var local_id: StringName = &""
@export var comportamento: Comportamento = Comportamento.PARADO
@export var energia_infinita := false
@export var recargas_instantaneas := false
@export var camera_lenta := false
## Espécie da opção "Criatura no mundo".
@export var especie_mundo_id: StringName = &""


## "" se dá para entrar; senão, o motivo em texto para a tela.
func validar(aj: AjustesFluxo) -> String:
	if Dados.monstro(monstro_id) == null:
		return "Escolha a sua criatura."
	if Dados.monstro(oponente_id) == null:
		return "Escolha a criatura do oponente."
	if Dados.local(local_id) == null:
		return "Escolha um Cenário."
	var n: int = poderes_do_deck().size()
	if n < aj.deck_treino_min or n > aj.deck_treino_max:
		return "O deck precisa de %d a %d habilidades (tem %d)." % [aj.deck_treino_min, aj.deck_treino_max, n]
	if trocar_assinaturas and assinaturas_trocadas().is_empty():
		return "Escolha ao menos uma habilidade inata para trocar."
	return ""


func poderes_do_deck() -> Array[PoderDados]:
	var lista: Array[PoderDados] = []
	for id in deck_ids:
		var p: PoderDados = Dados.poder(id)
		if p != null:
			lista.append(p)
	return lista


## Assinaturas escolhidas no lugar das da espécie (até 2; vazias ficam de fora).
func assinaturas_trocadas() -> Array[PoderDados]:
	var lista: Array[PoderDados] = []
	for id in assinatura_ids:
		var p: PoderDados = Dados.poder(id)
		if p != null and lista.size() < 2:
			lista.append(p)
	return lista


## Assinaturas que o seu monstro leva para a luta (as trocadas ou as da espécie).
func assinaturas_efetivas() -> Array[PoderDados]:
	if trocar_assinaturas:
		return assinaturas_trocadas()
	var m: MonstroDados = Dados.monstro(monstro_id)
	var lista: Array[PoderDados] = []
	if m != null:
		lista.assign(m.poderes_assinatura.slice(0, 2))
	return lista


## A partida de treino (modo_treino = true). O oponente leva o deck sugerido da espécie; sem equipamento e
## sem Cântico nos dois lados (MVP).
func montar_partida(semente: int) -> ConfigPartida:
	var partida := ConfigPartida.new()
	partida.modo_treino = true
	partida.treino = duplicate() as ConfigTreino
	partida.semente = semente
	partida.local = Dados.local(local_id)
	var jog := ConfigLutador.new()
	jog.monstro = Dados.monstro(monstro_id)
	jog.scan = ConfigLutador.scan_da_especie(jog.monstro)
	jog.deck = poderes_do_deck()
	if trocar_assinaturas:
		jog.assinaturas = assinaturas_trocadas()
	partida.jogador = jog
	var opo := ConfigLutador.new()
	opo.monstro = Dados.monstro(oponente_id)
	opo.scan = ConfigLutador.scan_da_especie(opo.monstro)
	opo.deck = Dados.deck_sugerido(opo.monstro)
	partida.inimigo = opo
	partida.npc = npc_da_ia(Dados.ajustes(&"fluxo") as AjustesFluxo)
	return partida


## true se o oponente luta com uma IA (Novato ou a difícil).
func usa_ia() -> bool:
	return comportamento == Comportamento.IA or comportamento == Comportamento.IA_DIFICIL


## NPC cuja IA o oponente usa (os ids ficam em `aj`); null nos bonecos.
func npc_da_ia(aj: AjustesFluxo) -> NpcDados:
	match comportamento:
		Comportamento.IA:
			return Dados.npc(aj.npc_ia_treino)
		Comportamento.IA_DIFICIL:
			return Dados.npc(aj.npc_ia_dificil_treino)
	return null
