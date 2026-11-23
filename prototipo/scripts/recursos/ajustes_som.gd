class_name AjustesSom
extends Resource
## Tabela de sons como dados (res://dados/ajustes/som.tres, carregada pelo autoload Som pelo caminho; não entra no
## catálogo). Gerada por ferramentas/gerar_sons.py --tabela; depois os volumes podem ser ajustados à mão.

## Uma linha por evento de som.
@export var entradas: Array[EntradaSom] = []
## Vozes simultâneas de efeitos sem posição (2D) e com posição (3D).
@export_range(2, 32) var vozes_2d := 12
@export_range(2, 32) var vozes_3d := 8
## Semente do gerador de variação de tom/volume (próprio do som; nunca o Sorteio dos domínios de jogo).
@export var semente := 20261122
## Efeitos 3D: distância em que o som cai a ~metade (m) e distância máxima (m).
@export var unidade_3d := 9.0
@export var distancia_max_3d := 45.0
## Troca de música: duração padrão da transição (s).
@export var transicao_musica := 1.4
## Pausa: corte do filtro passa-baixa da música (Hz) e tempo da transição (s).
@export var abafo_hz := 800.0
@export var abafo_tempo := 0.25
## Desvio de tom máximo por poder (± semitons), fixo pelo id do poder.
@export var desvio_tom_poder := 1.5

var _por_id: Dictionary = {}


## Entrada do id (null se não existir).
func entrada(id: StringName) -> EntradaSom:
	if _por_id.is_empty() and not entradas.is_empty():
		for e in entradas:
			_por_id[e.id] = e
	return _por_id.get(id) as EntradaSom
