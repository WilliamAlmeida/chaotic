class_name EstadoJogo
extends Resource
## Estado persistente entre cenas. Só dados: nunca Node, Callable, Signal ou PackedScene.
## Leitura livre; a escrita passa só pelos métodos da autoload Jogo (ADR-0002).

@export var semente_mundo: int = 0
@export var colecao: Colecao = Colecao.new()
@export var montagens: Array[Montagem] = []
@export var regioes: Dictionary[StringName, EstadoRegiao] = {}
@export var npcs_vencidos: Array[StringName] = []
## Último Nó usado; o jogo novo já registra o Nó inicial (R10).
@export var ultimo_no: StringName = &""
## Cartas novas cujo painel espera o Salão (R12).
@export var cartas_novas_pendentes: Array[ScanDados] = []
