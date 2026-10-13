class_name CondicaoDados
extends Resource
## Condição de uma carta de Ataque (regra herdada do card game):
##   Desafio: atributo do atacante >= atributo do alvo + margem
##   Teste:   atributo do atacante >= valor
##   Falha:   atributo do alvo < valor

const NOMES := {"desafio": "Desafio", "teste": "Teste", "falha": "Falha"}

@export_enum("desafio", "teste", "falha") var tipo := "teste"
@export_enum("agilidade", "forca", "mente", "animo") var atributo := "agilidade"
## Usado por Teste e Falha.
@export var valor := 0
## Usado por Desafio.
@export var margem := 1

@export_group("Efeito")
@export_enum("dano_extra", "atordoar", "empurrar", "cura", "roubar_carga") var efeito := "dano_extra"
## Dano extra, segundos de atordoamento, força do empurrão (1 a 10) ou cura.
@export var efeito_valor := 0.0


func avaliar(atacante: Lutador, alvo: Lutador) -> bool:
	if atacante == null or alvo == null:
		return false
	match tipo:
		"desafio":
			return atacante.atributo(atributo) >= alvo.atributo(atributo) + margem
		"teste":
			return atacante.atributo(atributo) >= valor
		"falha":
			return alvo.atributo(atributo) < valor
	return false


func descrever() -> String:
	var attr: String = Regras.ATRIBUTOS.get(atributo, atributo)
	var texto := ""
	match tipo:
		"desafio":
			texto = "Desafio de %s" % attr
			if margem > 1:
				texto += " (+%d)" % margem
		"teste":
			texto = "Teste: %s >= %d" % [attr, valor]
		"falha":
			texto = "Falha: %s do alvo < %d" % [attr, valor]
	return texto + " -> " + descrever_efeito()


func descrever_efeito() -> String:
	match efeito:
		"dano_extra":
			return "+%d de dano" % int(efeito_valor)
		"atordoar":
			return "atordoa %.1fs" % efeito_valor
		"empurrar":
			return "arremessa o alvo"
		"cura":
			return "cura %d" % int(efeito_valor)
		"roubar_carga":
			return "alvo perde 1 carga de Cântico"
	return ""
