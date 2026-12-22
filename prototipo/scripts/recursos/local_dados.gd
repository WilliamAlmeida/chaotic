class_name LocalDados
extends Resource
## Carta de Local: a arena (cena), quem tem a iniciativa e os bônus elementais.

@export var nome := ""
@export_multiline var descricao := ""
## Caminho da cena da arena (raiz Arena): chão, céu, luz, obstáculos e perigos.
@export_file("*.tscn") var cena_arena: String = ""
## O que varia na arena a cada luta (SorteioArrumacao); null = sempre como na cena.
@export var arrumacao: ArrumacaoDados
@export_enum("agilidade", "forca", "mente", "animo") var iniciativa := "forca"
## Dano extra para ataques do elemento (o atacante precisa ter o elemento).
@export var modificadores: Dictionary[String, int] = {}
## Rajadas de vento empurram os dois lutadores de tempos em tempos.
@export var vento := false
## Traços declarados (períodos e climas do estado inicial; vazio = nunca dá bônus, R14).
@export var tracos: Array[StringName] = []

@export_group("Cores da carta")
@export var cor_chao := Color("#443")
@export var cor_ceu_topo := Color("#334")
@export var cor_ceu_horizonte := Color("#889")
## Paisagem desenhada no fundo da carta (ArteLocal.PAISAGENS): só apresentação, não muda a arena.
@export_enum("montanhas", "floresta", "vulcao", "dunas", "farol", "torres", "pedreira", "coliseu", "condutores")
var paisagem := "montanhas"

var id: String:
	get:
		return resource_path.get_file().get_basename()

var _resumo: Dictionary = {}


## Obstáculos e perigos da arena, para a arte da carta e a descrição dos perigos.
## {"obstaculos": [{posicao: Vector2, raio, altura, estilo}], "perigos": [{tipo, posicao: Vector2, raio}]}
func resumo_arena() -> Dictionary:
	if _resumo.is_empty() and not cena_arena.is_empty():
		var arena: Arena = carregar_arena().instantiate()
		_resumo = arena.resumo()
		arena.free()
	return _resumo


## Carrega a cena da arena a partir do caminho (null se o arquivo não existir).
func carregar_arena() -> PackedScene:
	if cena_arena.is_empty() or not ResourceLoader.exists(cena_arena):
		return null
	return load(cena_arena) as PackedScene
