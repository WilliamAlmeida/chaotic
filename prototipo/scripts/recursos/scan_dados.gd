class_name ScanDados
extends Resource
## Carta escaneada: o momento capturado de uma espécie. Referencia a espécie só por `especie_id`
## (resolvida por Dados.monstro) para ser serializável como dados simples. Criada em jogo.

const ESTADOS: Array[StringName] = [&"ferida", &"normal", &"auge"]

## Id (nome do arquivo) da espécie em Dados.
@export var especie_id: StringName = &""
## &"ferida", &"normal" ou &"auge".
@export var estado: StringName = &"normal"
@export_range(0, 100) var agilidade := 0
@export_range(0, 100) var forca := 0
@export_range(0, 100) var mente := 0
@export_range(0, 100) var animo := 0
@export var energia := 0
## Períodos, climas e locais do scan; &"calejada" se ferida.
@export var tracos: Array[StringName] = []
## Momento do scan (tempo Unix).
@export var data_scan := 0
## Ainda não vista na Pasta.
@export var nova := true


## Valor do atributo (0 a 100); chave inválida devolve 0. Mesma assinatura de MonstroDados.atributo().
func atributo(chave: String) -> float:
	return float(clampi(int(get(chave)), 0, 100)) if chave in Regras.ATRIBUTOS else 0.0


## Espécie no catálogo, ou null se foi removida (a carta fica "indisponível").
func especie() -> MonstroDados:
	return Dados.monstro(especie_id)
