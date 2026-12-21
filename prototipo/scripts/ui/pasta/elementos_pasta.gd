class_name ElementosPasta
extends Control
## Elementos em linha (ícone octogonal e nome de cada um), usados no painel do monstro e na faixa do oponente.
## Sem `com_nome`, só os ícones (faixa do oponente; pedido de 2026-12-20: menos texto, mais compacta).

@export var tamanho_fonte := 22
@export var raio_icone := 14.0
@export var com_nome := true

var _elementos: Array = []


## Mostra os elementos (ids de Regras.ELEMENTOS) e ajusta o tamanho mínimo.
func definir(elementos: Array) -> void:
	_elementos = elementos.duplicate()
	custom_minimum_size = Vector2(_largura(), maxf(raio_icone * 2.0 + 4.0, tamanho_fonte + 8.0))
	queue_redraw()


func _largura() -> float:
	var f := Tema.fonte("texto_negrito")
	var x := 0.0
	for el: String in _elementos:
		x += raio_icone * 2.0 + 6.0 + 16.0
		if com_nome:
			x += f.get_string_size(_nome(el), HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte).x
		else:
			x -= 10.0
	return maxf(0.0, x - (16.0 if com_nome else 12.0))


func _nome(el: String) -> String:
	return str(Regras.ELEMENTOS[el]["nome"]) if Regras.ELEMENTOS.has(el) else el


func _draw() -> void:
	var f := Tema.fonte("texto_negrito")
	var x := 0.0
	var meio := size.y / 2.0
	for el: String in _elementos:
		Icones.elemento(self, el, Vector2(x + raio_icone, meio), raio_icone, true)
		x += raio_icone * 2.0 + 6.0
		if not com_nome:
			x += 6.0
			continue
		var cor: Color = Regras.ELEMENTOS[el]["clara"] if Regras.ELEMENTOS.has(el) else Tema.TEXTO
		var nome := _nome(el)
		Tema.texto(self, f, Vector2(x, meio + tamanho_fonte * 0.36), nome, tamanho_fonte, cor)
		x += f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte).x + 16.0
