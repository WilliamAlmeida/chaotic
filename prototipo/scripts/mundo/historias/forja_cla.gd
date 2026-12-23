class_name ForjaCla
extends LugarHistoria
## A forja do Clã, nas Encostas de Cinza: sete lâminas no varal, cada uma com um nome, e a roda do rito com sete assentos. A sétima
## lâmina guarda a acusação contra a Costa.

const SETIMA := Vector3(-2.8, 1.2, -2.55)


func _fala_de_chegada() -> StringName:
	return &"forja_chega"


func _preparar() -> void:
	leitura(Vector3(-3.6, 1.0, -0.6), "Ler os nomes das lâminas", "Sete lâminas, sete nomes",
		"Seis nomes são do Clã da Brasa. O sétimo está gravado com o mesmo capricho, e ninguém do Clã usaria.", Callable(), 2.3)
	leitura(Vector3(0.6, 0.3, 1.6), "Olhar a roda", "A roda do rito", "Sete assentos de pedra. Seis ainda têm o pano. O sétimo está limpo, como se esperasse alguém.",
		func() -> bool: return not virou(), 2.4)
	acao_em(SETIMA, "Tocar a lâmina acesa", lembrar, virou, 2.6)


func atualizar() -> void:
	($Varal/BrilhoLamina as Node3D).visible = virou()
	($FogoRito as Node3D).visible = virou()
	($BrasaFornalha as Node3D).visible = vista()


func acender_rito() -> void:
	($FogoRito as Node3D).visible = true
	Som.tocar(&"impacto_projetil_brasa", to_global(Vector3(0.6, 0.5, 1.6)))


## Um fogo igual ao da roda, para ele cantar em outro lugar.
func novo_fogo() -> Node3D:
	var f := $FogoRito.duplicate() as Node3D
	f.visible = true
	return f


func _figuras() -> FigurasDeLuz:
	return FigurasRegioes.new()


func _tela_de_luz() -> Array:
	return [Vector3(0, 1.95, -2.5), 3.6, Vector3(-1.0, 0, 0.9), Vector3(0.5, 1.5, 0.9)]


func _alvos() -> Dictionary:
	var l := to_global(SETIMA)
	var rumo := atan2(-global_basis.z.x, -global_basis.z.z)
	return {&"objeto": func() -> Array: return [l, rumo]}
