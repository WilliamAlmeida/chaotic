class_name PessoaTransformacao
extends RefCounted
## Quem aparece antes da criatura na transformação da entrada da luta (H6): o boneco do Explorador (lado do jogador)
## ou a figura do rival (FiguraDuelista). Só monta o nó parado; quem posiciona e anima é TransformacaoLutador.

const CENA_EXPLORADOR := "res://cenas/mundo/explorador.tscn"


## O boneco do Explorador (nó `Malha` de explorador.tscn, sem o corpo físico, o controle e o scan).
static func explorador() -> ModeloExplorador:
	var cena := load(CENA_EXPLORADOR) as PackedScene
	if cena == null:
		return null
	var raiz := cena.instantiate()
	var malha := raiz.get_node_or_null(^"Malha") as ModeloExplorador
	if malha != null:
		raiz.remove_child(malha)
		_soltar_dono(malha)
	raiz.free()
	return malha


## A figura do rival; null se ele não tem visual.
static func rival(npc: NpcDados) -> FiguraDuelista:
	if npc == null:
		return null
	return FiguraDuelista.do_npc(npc)


## A pessoa de um lado da luta: o Explorador do jogador, a figura do rival ou nada (criatura selvagem, Treino).
static func do_lado(do_jogador: bool, npc: NpcDados) -> Node3D:
	return explorador() if do_jogador else rival(npc)


static func _soltar_dono(no: Node) -> void:
	no.owner = null
	for filho in no.get_children():
		_soltar_dono(filho)
