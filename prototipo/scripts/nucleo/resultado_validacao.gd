class_name ResultadoValidacao
extends RefCounted
## Resultado de validar uma montagem: a lista de motivos (vazia = válida).

## Motivos de uma montagem não estar pronta para o Lutar.
enum Motivo {
	SEM_MONSTRO, ## o jogador ainda não tem nenhuma carta de monstro
	INCOMPLETA, ## a carta de monstro da montagem foi descartada (A6)
	DECK_CURTO,
	DECK_LONGO,
	ORCAMENTO,
	ASSINATURA_PROPRIA,
	CARTA_REPETIDA, ## o mesmo poder duas vezes no deck
	PODER_NAO_REGISTRADO, ## poder que o jogador não tem
	EXCLUSIVA_DE_OUTRA, ## carta exclusiva de outra espécie (só a dona a leva)
}

var motivos: Array[Motivo] = []


## Válida: nenhum motivo.
func ok() -> bool:
	return motivos.is_empty()


func tem(motivo: Motivo) -> bool:
	return motivos.has(motivo)


## Só o Lutar é bloqueado por motivos; o Desafiar só não abre sem nenhuma carta de monstro (A6).
func pode_abrir_pre_luta() -> bool:
	return not motivos.has(Motivo.SEM_MONSTRO)


func pode_lutar() -> bool:
	return ok()


## Texto de tela de um motivo.
static func texto(motivo: Motivo) -> String:
	match motivo:
		Motivo.SEM_MONSTRO: return "Escaneie uma criatura primeiro"
		Motivo.INCOMPLETA: return "A Formação perdeu a criatura: escolha outra"
		Motivo.DECK_CURTO: return "O deck tem cartas de menos"
		Motivo.DECK_LONGO: return "O deck tem cartas demais"
		Motivo.ORCAMENTO: return "O deck passa do orçamento de pontos"
		Motivo.ASSINATURA_PROPRIA: return "O deck tem a habilidade inata da própria espécie"
		Motivo.CARTA_REPETIDA: return "O deck tem uma carta repetida"
		Motivo.PODER_NAO_REGISTRADO: return "O deck tem uma habilidade que você não tem"
		Motivo.EXCLUSIVA_DE_OUTRA: return "O deck tem uma carta exclusiva de outra espécie"
	return ""


## Textos de todos os motivos, na ordem.
func textos() -> Array[String]:
	var lista: Array[String] = []
	for m in motivos:
		lista.append(texto(m))
	return lista
