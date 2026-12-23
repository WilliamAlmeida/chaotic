class_name OficinaPedra
extends LugarHistoria
## A oficina da Colmeia, no cânion: uma parede cheia de nomes gravados, com um pedaço raspado. O Leitor lê por baixo da raspagem.


func _preparar() -> void:
	leitura(Vector3(-5.0, 0.6, 2.2), "Olhar a bancada", "Bancada da oficina", "Uma raspadeira com cabo violeta, ainda com pó de pedra na lâmina. Alguém passou horas nisto.")
	acao_em(Vector3(0, 1.0, 0.8), "Ler por baixo da raspagem", lembrar, virou, 3.0)


func atualizar() -> void:
	($NomesLuz as Node3D).visible = vista()


func _figuras() -> FigurasDeLuz:
	return FigurasRegioes.new()


func _tela_de_luz() -> Array:
	return [Vector3(0, 1.95, 0.42), 3.3, Vector3(-0.7, 0, 3.5), Vector3(2.0, 1.6, 4.2)]


func _alvos() -> Dictionary:
	var p := to_global(Vector3(0, 1.8, 0.35))
	var rumo := atan2(-global_basis.z.x, -global_basis.z.z)
	return {&"objeto": func() -> Array: return [p, rumo]}
