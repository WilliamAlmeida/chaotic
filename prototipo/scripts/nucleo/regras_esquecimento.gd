class_name RegrasEsquecimento
extends RefCounted
## A Costa das Marés sendo esquecida (design/conteudo/historia-completa.md, seção 5, item 11): da luz do Mestre até a
## sexta luz, o nome dela perde as últimas letras em tudo o que vem da Rede (mapa, bússola, anúncio, conversas). Placas
## de madeira e pedra não mudam: na Rede some, nos objetos fica. Regras puras.

const REGIAO: StringName = &"mares"
## Letras que somem do fim do nome e o que fica no lugar de cada uma.
const LETRAS := 2
const VAZIO := "_"


## true enquanto o nome está incompleto.
static func esquecendo(vistas: Array[StringName]) -> bool:
	return vistas.has(RegrasCena.luz("mestre")) and not vistas.has(RegrasCena.luz("campeao"))


## `nome` sem as últimas `letras` ("Costa das Mar__").
static func apagado(nome: String, letras := LETRAS) -> String:
	var n := clampi(letras, 0, nome.length())
	return nome.left(nome.length() - n) + VAZIO.repeat(n)


## Nome da região `id` como a Rede o mostra agora.
static func nome(id: StringName, inteiro: String, vistas: Array[StringName]) -> String:
	return apagado(inteiro) if id == REGIAO and esquecendo(vistas) else inteiro
