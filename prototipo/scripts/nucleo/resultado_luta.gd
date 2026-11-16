class_name ResultadoLuta
extends Resource
## Resultado de uma luta, emitido pelo Fluxo em luta_terminou.

@export var vitoria_jogador := false
@export var vencedor := ""
@export var perdedor := ""
@export var local_id := ""
@export var tempo := 0.0
@export var motivo := ""
@export var energia_restante := 0.0
## Configuração da partida que gerou o resultado.
var config: ConfigPartida


## Monta o resultado a partir do dicionário de detalhes que a Batalha emite.
static func de_detalhes(vitoria: bool, detalhes: Dictionary, partida: ConfigPartida) -> ResultadoLuta:
	var r := ResultadoLuta.new()
	r.vitoria_jogador = vitoria
	r.vencedor = str(detalhes.get("vencedor", ""))
	r.perdedor = str(detalhes.get("perdedor", ""))
	r.local_id = str(detalhes.get("local", ""))
	r.tempo = float(detalhes.get("tempo", 0.0))
	r.motivo = str(detalhes.get("motivo", ""))
	r.energia_restante = float(detalhes.get("energia_restante", 0.0))
	r.config = partida
	return r
