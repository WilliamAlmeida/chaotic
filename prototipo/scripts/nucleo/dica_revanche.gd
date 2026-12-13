class_name DicaRevanche
extends RefCounted
## Dica para a revanche (melhorias P5, 2026-12-13): na derrota, a área da recompensa do Resultado mostra o que
## ajudaria na próxima tentativa, em vez de ficar vazia. A dica sai do que decidiu o último round (`motivo` do
## ResultadoLuta) e do estilo do rival (NpcDados.estilo, escrito à mão para cada duelista).

const TITULO := "— DICA PARA A REVANCHE —"

## Frase pelo motivo do último round (sem frase para o nocaute: aí vale o estilo do rival).
const POR_MOTIVO := {
	"ring_out": "Você caiu da arena no round decisivo: lute longe das bordas e fuja dos empurrões.",
	"tempo": "O round decisivo acabou no tempo: arrisque mais quando estiver atrás.",
	"desempate": "Foi no desempate: um round a mais de vantagem teria bastado.",
}


## Texto da dica (até 2 frases). Vazio se não há o que dizer.
static func texto(motivo: String, npc: NpcDados) -> String:
	var partes: PackedStringArray = []
	var frase: String = POR_MOTIVO.get(motivo, "")
	if frase != "":
		partes.append(frase)
	if npc != null and npc.estilo.strip_edges() != "":
		var quem := npc.nome if npc.nome != "" else "o rival"
		partes.append("Como %s luta: %s" % [quem, npc.estilo.strip_edges()])
	if partes.is_empty():
		return "Troque o deck ou o equipamento na Pré-luta e tente de novo."
	return "\n".join(partes)
