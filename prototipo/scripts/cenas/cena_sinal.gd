class_name CenaSinal
extends CenaLuneta
## O sinal da ilha partida, no final (cena "sinal"): ela pisca três vezes, o jogador responde cobrindo a lente e alguém,
## lá, faz festa. É a única cena em que o jogador age: o plano da resposta espera por ele o tempo que for.

const EVENTO_PISCAR: StringName = &"piscar"
const EVENTO_RESPONDER: StringName = &"responder"
const EVENTO_CALAR: StringName = &"calar"
const EVENTO_FESTA: StringName = &"festa"
## Espera (s) entre a primeira vez que ela pisca e a segunda.
const DE_NOVO := 2.6

var resposta: RespostaSinal


static func criar(salao: Salao, cena: CenaDados) -> CenaLuneta:
	return CenaSinal.new()._abrir(salao, cena)


## A ilha que se partiu, a mais distante.
func ilha() -> IlhaTelescopio:
	return palco.ilha(palco.quantas() - 1)


func _ao_evento(nome: StringName) -> void:
	match nome:
		EVENTO_PISCAR:
			ilha().sinalizar()
			get_tree().create_timer(DE_NOVO, false).timeout.connect(func() -> void:
				if resposta == null and is_instance_valid(palco):
					ilha().sinalizar())
		EVENTO_RESPONDER:
			ilha().calar()
			resposta = RespostaSinal.criar(self, self, RAIO, abertura, 70.0)
			resposta.respondeu.connect(_ao_responder)
			if diretor != null:
				diretor.confirmou.connect(resposta.cobrir)
		EVENTO_CALAR:
			ilha().calar()
		EVENTO_FESTA:
			ilha().definir_acesa(true)
			ilha().festejar()
			Som.tocar(&"cena_festa")


func _ao_responder() -> void:
	if diretor != null:
		diretor.avancar()


func _ao_terminar(completa: bool) -> void:
	if resposta != null:
		resposta.dica.esconder()
	super(completa)
