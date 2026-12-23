extends Node
## Ferramenta de teste: abre direto a sala cinza com uma criatura solta (SalaBestiario), que saiu da Sala de Treino em
## 2026-12-22. 1 e 2 forçam as habilidades, L abre o registro, M (Back no controle) o menu da sala, Esc a Pausa.
## Roda sem ligar a gravação: não toca o save do jogador (main.tscn como filha).
##   godot --path prototipo res://ferramentas/sala_criatura.tscn -- --criatura=fumarel
## Sem --criatura, abre o Fumarel. Um id errado lista os que existem.

const PADRAO: StringName = &"fumarel"


func _ready() -> void:
	var id := PADRAO
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--criatura="):
			id = StringName(arg.get_slice("=", 1).to_lower())
	if Dados.monstro(id) == null:
		var ids := Dados.catalogo.monstros.map(func(m: MonstroDados) -> String: return m.id)
		printerr("Criatura \"%s\" não existe. Use uma destas: %s" % [id, ", ".join(ids)])
		get_tree().quit(1)
		return
	Fluxo.fades_zero = true
	add_child((load("res://main.tscn") as PackedScene).instantiate())
	await Fluxo.cena_trocada
	Fluxo.ir_para_treino_mundo(id)
