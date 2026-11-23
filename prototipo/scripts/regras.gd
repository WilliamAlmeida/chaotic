class_name Regras
extends RefCounted
## Constantes de regra usadas pelas cartas, pelo combate e pela interface.
## Fica fora do autoload Dados para que os Resources das cartas não dependam dele.

const ATRIBUTOS := {"agilidade": "Agilidade", "forca": "Força", "mente": "Mente", "animo": "Coragem"}

## Texto de ajuda (tooltip) de cada atributo e da Vida (chave "energia"); fonte: design/glossario.md.
const AJUDA_ATRIBUTOS := {
	"agilidade": "Agilidade: velocidade de movimento e recarga da esquiva.",
	"forca": "Força: dano físico, força do empurrão e resistência a golpes.",
	"mente": "Mente: recarga das habilidades e força dos Cânticos.",
	"animo": "Coragem: chance de crítico e resistência a atordoamento. No início da luta, decide se a criatura fica inspirada (bônus) ou abalada (penalidade).",
	"energia": "Vida: quanto dano a criatura aguenta antes de perder a rodada.",
}

## Paleta dos elementos (docs/gui-conceito.md). "escura"/"clara" pintam as cartas de Ataque.
const ELEMENTOS := {
	"brasa": {"nome": "Brasa", "cor": Color("#ff5a2a"), "escura": Color("#5a1410"), "clara": Color("#ffb38a")},
	"tempestade": {"nome": "Tempestade", "cor": Color("#3fc8f0"), "escura": Color("#0f3446"), "clara": Color("#bff0ff")},
	"pedra": {"nome": "Pedra", "cor": Color("#d08a3c"), "escura": Color("#3d2410"), "clara": Color("#f0c890")},
	"mare": {"nome": "Maré", "cor": Color("#2f7fe0"), "escura": Color("#0e2a5c"), "clara": Color("#9fd4ff")},
}

## Montagem do deck de ataques (herdada do card game: 20 pontos de orçamento).
const ORCAMENTO_DECK := 20
const DECK_MIN := 6
const DECK_MAX := 10


static func cor_elemento(elemento: String) -> Color:
	if ELEMENTOS.has(elemento):
		return ELEMENTOS[elemento]["cor"]
	return Color(0.95, 0.95, 0.95)
