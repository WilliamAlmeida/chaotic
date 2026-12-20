class_name LeituraCarta
extends RefCounted
## O que a carta de poder mostra na luta, calculado sem desenhar (testável): dano com o bônus de elemento,
## recarga, chips de efeito e de condição, o estado de cada espaço da mão e qual carta volta a cada espaço.
## Só lê as regras (Combate, Atributos, CondicaoDados.avaliar, MaoCartas); não muda nada.

## Estado de um espaço da mão, como a carta o mostra.
enum Estado {
	## Sem carta e sem recarga (antes da luta).
	VAZIA,
	## Carta na mão e o lutador pode usá-la.
	PRONTA,
	## Carta na mão, mas o lutador não pode agir (atordoado ou cantando).
	BLOQUEADA,
	## Espaço recarregando: mostra a carta que volta.
	RECARREGANDO,
}

## Tipos de chip.
const CHIP_CONDICAO := &"condicao"
const CHIP_EFEITO := &"efeito"
const CHIP_TIPO := &"tipo"

## Rótulo curto do efeito de cada condição (o texto completo fica na Pasta).
const EFEITO_CONDICAO := {
	"dano_extra": "+%d dano",
	"atordoar": "Atordoa",
	"empurrar": "Arremessa",
	"cura": "Cura %d",
	"roubar_carga": "-1 carga",
}
## Ícone do efeito de cada condição (Icones.efeito).
const ICONE_CONDICAO := {
	"dano_extra": "dano", "atordoar": "atordoa", "empurrar": "arremessa", "cura": "cura", "roubar_carga": "carga",
}


## Dano mostrado na carta: dano base + bônus dos elementos que o monstro tem (+ o modificador do Local para
## esses elementos), a mesma soma de Combate.elemental. Sem clima, passivas, crítico ou condição.
static func dano_total(p: PoderDados, elementos: Array, local: LocalDados = null) -> int:
	if p == null:
		return 0
	var els: Array[String] = []
	for el in elementos:
		els.append(str(el))
	return int(roundf(p.dano_base + Combate.elemental(p, els, local)))


## Elementos do poder que o monstro tem (os que somam no dano).
static func elementos_acesos(p: PoderDados, elementos: Array) -> Array[String]:
	var saida: Array[String] = []
	if p == null:
		return saida
	for el: String in p.bonus_elemento:
		if elementos.has(el):
			saida.append(el)
	return saida


## Bônus elemental que entra no dano mostrado (0 se o monstro não tem nenhum elemento do poder).
static func bonus_aceso(p: PoderDados, elementos: Array, local: LocalDados = null) -> int:
	if p == null:
		return 0
	return dano_total(p, elementos, local) - int(roundf(p.dano_base))


## Recarga (s) que a carta terá ao ser usada, a mesma conta de MaoCartas.usar com a Mente do dono.
static func recarga(p: PoderDados, dono: Lutador = null) -> float:
	if p == null:
		return 0.0
	var aj: AjustesCombate = null
	if dono != null:
		aj = dono.ajustes
	if aj == null:
		aj = Dados.ajustes(&"combate") as AjustesCombate
	if aj == null:
		aj = AjustesCombate.new()
	var mult := 1.0
	if dono != null:
		mult = Atributos.mult_recarga(dono.atributo("mente"), aj)
	return Atributos.recarga_carta_base(p.custo, aj) * mult


## Estado da condição contra o oponente atual: -1 sem condição visível, 0 apagada, 1 acesa (vale agora).
static func condicao_ativa(p: PoderDados, dono: Lutador, alvo: Lutador, cantico: bool) -> int:
	if p == null or p.condicao == null:
		return -1
	if p.condicao.depende_de_cantico() and not cantico:
		return -1
	if dono == null or alvo == null:
		return 0
	return 1 if p.condicao.avaliar(dono, alvo) else 0


## Chips da carta, na ordem em que aparecem: a condição (acende quando vale contra o oponente) e os efeitos
## do golpe. Cada chip: {tipo, icone, texto, aceso, atributo}. Sem nenhum, um chip neutro com o arquétipo.
static func chips(p: PoderDados, dono: Lutador, alvo: Lutador, cantico: bool) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if p == null:
		return lista
	var ativa := condicao_ativa(p, dono, alvo, cantico)
	if ativa >= 0:
		var c := p.condicao
		var texto: String = EFEITO_CONDICAO.get(c.efeito, "")
		if texto.contains("%d"):
			texto = texto % int(c.efeito_valor)
		lista.append({"tipo": CHIP_CONDICAO, "icone": str(ICONE_CONDICAO.get(c.efeito, "dano")), "texto": texto,
			"aceso": ativa == 1, "atributo": c.atributo, "neutro": dono == null or alvo == null})
	if p.teleguiado > 0.0:
		lista.append(_chip_efeito("persegue", "Persegue"))
	if p.empurrao > 0.0:
		lista.append(_chip_efeito("empurra", "Empurra"))
	if p.atordoamento > 0.0:
		lista.append(_chip_efeito("atordoa", "Atordoa"))
	if p.area_lancada():
		lista.append(_chip_efeito("distancia", "À distância"))
	if lista.is_empty():
		lista.append({"tipo": CHIP_TIPO, "icone": "", "texto": str(PoderDados.ARQUETIPOS.get(p.arquetipo, "")),
			"aceso": false, "atributo": ""})
	return lista


static func _chip_efeito(icone: String, texto: String) -> Dictionary:
	return {"tipo": CHIP_EFEITO, "icone": icone, "texto": texto, "aceso": true, "atributo": ""}


## true depois que a mão recebeu o deck (Lutador.iniciar_round). Antes disso (a abertura da luta) não há monte,
## descarte nem carta em espaço nenhum: é o mesmo teste que o Lutador usa para decidir entre iniciar e reiniciar.
static func mao_iniciada(mao: MaoCartas) -> bool:
	if mao == null:
		return false
	return not (mao.compra.is_empty() and mao.descarte.is_empty() and mao.slots.count(null) == mao.slots.size())


## Estado do espaço `i` da mão (bloqueado = o lutador não pode agir agora). Mão ainda não preenchida: VAZIA
## (sem relógio "0,0" e sem nome provisório na abertura da luta).
static func estado_espaco(mao: MaoCartas, i: int, bloqueado: bool) -> int:
	if mao == null or i < 0 or i >= mao.slots.size() or not mao_iniciada(mao):
		return Estado.VAZIA
	if mao.slots[i] != null:
		return Estado.BLOQUEADA if bloqueado else Estado.PRONTA
	return Estado.RECARREGANDO


## Para cada espaço vazio, a carta que ele vai comprar quando a recarga acabar (null = espaço com carta, ou
## a carta ainda não é conhecida porque o descarte vai ser embaralhado). Quem termina antes compra o topo do
## monte (MaoCartas._comprar tira do fim de `compra`).
static func cartas_que_voltam(mao: MaoCartas) -> Array[PoderDados]:
	var saida: Array[PoderDados] = []
	if mao == null:
		return saida
	saida.resize(mao.slots.size())
	var vazios: Array[int] = []
	for i in mao.slots.size():
		if mao.slots[i] == null:
			vazios.append(i)
	vazios.sort_custom(func(a: int, b: int) -> bool: return mao.recarga[a] < mao.recarga[b] or (mao.recarga[a] == mao.recarga[b] and a < b))
	for ordem in vazios.size():
		var indice := mao.compra.size() - 1 - ordem
		saida[vazios[ordem]] = mao.compra[indice] if indice >= 0 else null
	return saida


## Segundos que faltam para o espaço `i` voltar (0 com carta).
static func restante(mao: MaoCartas, i: int) -> float:
	if mao == null or i < 0 or i >= mao.slots.size() or mao.slots[i] != null:
		return 0.0
	return maxf(0.0, mao.recarga[i])


## Segundos formatados para a carta: "2,4" (uma casa, vírgula).
static func segundos(valor: float) -> String:
	return ("%.1f" % maxf(0.0, valor)).replace(".", ",")
