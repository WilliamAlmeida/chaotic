class_name CondicaoDados
extends Resource
## Condição de uma carta de Ataque (regra herdada do card game):
##   Desafio: atributo do atacante >= atributo do alvo + margem
##   Teste:   atributo do atacante >= valor
##   Falha:   atributo do alvo < valor

const NOMES := {"desafio": "Duelo", "teste": "Requisito", "falha": "Brecha"}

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
			texto = "Se sua %s superar a do alvo" % attr
			if margem > 1:
				texto += " por %d ou mais" % margem
		"teste":
			texto = "Se sua %s for %d ou mais" % [attr, valor]
		"falha":
			texto = "Se a %s do alvo for menor que %d" % [attr, valor]
	return texto + ": " + descrever_efeito() + "."


## A condição só faz sentido com o Cântico ligado (efeito roubar_carga).
func depende_de_cantico() -> bool:
	return efeito == "roubar_carga"


## Texto para o jogador; vazio quando a condição depende do Cântico e ele está desligado (MVP, A4).
func descrever_para_jogador(cantico_habilitado: bool) -> String:
	if depende_de_cantico() and not cantico_habilitado:
		return ""
	return descrever()


func descrever_efeito() -> String:
	match efeito:
		"dano_extra":
			return "+%d de dano" % int(efeito_valor)
		"atordoar":
			return ("atordoa o alvo por %.1f s" % efeito_valor).replace(".", ",")
		"empurrar":
			return "arremessa o alvo"
		"cura":
			return "cura %d" % int(efeito_valor)
		"roubar_carga":
			return "alvo perde 1 carga de Cântico"
	return ""
