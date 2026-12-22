class_name DicaRevanche
extends RefCounted
## Dica para a revanche (melhorias P5, 2026-12-13; encurtada em 2026-12-22): na derrota, o Resultado diz em uma ou duas
## frases curtas o que fazer diferente. A dica sai do que decidiu o último round (`motivo` do ResultadoLuta) e do
## conselho contra o rival (a parte de NpcDados.estilo depois da primeira frase, escrita à mão para cada duelista).

const TITULO := "DICA PARA A REVANCHE"

## Frase pelo motivo do último round (sem frase para o nocaute: aí vale só o conselho contra o rival).
const POR_MOTIVO := {
	"ring_out": "Lute longe das bordas e fuja dos empurrões.",
	# A Batalha manda "queda" para o ring-out (Batalha._motivo_texto).
	"queda": "Lute longe das bordas e fuja dos empurrões.",
	"tempo": "Arrisque mais quando o tempo estiver acabando.",
	"desempate": "Faltou um golpe a mais para vencer o desempate.",
}


## Texto da dica: a frase do motivo numa linha e o conselho contra o rival na outra.
static func texto(motivo: String, npc: NpcDados) -> String:
	var partes: PackedStringArray = []
	var frase: String = POR_MOTIVO.get(motivo, "")
	if frase != "":
		partes.append(frase)
	var conselho := _conselho(npc)
	if conselho != "":
		partes.append(conselho)
	if partes.is_empty():
		return "Troque o deck ou o equipamento na Pré-luta e tente de novo."
	return "\n".join(partes)


## O que ajuda contra o rival: o estilo sem a primeira frase, que só descreve como ele luta.
static func _conselho(npc: NpcDados) -> String:
	if npc == null:
		return ""
	var fim := npc.estilo.find(". ")
	return npc.estilo.substr(fim + 2).strip_edges() if fim >= 0 else ""
