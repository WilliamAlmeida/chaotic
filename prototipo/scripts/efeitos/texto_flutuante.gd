class_name TextoFlutuante
extends Label3D
## Texto 3D que sobe e some (cena texto_flutuante.tscn): dano, nomes de golpes e avisos.


func iniciar(texto: String, cor: Color, tamanho: int) -> void:
	text = texto
	modulate = cor
	font_size = tamanho
	var numero := texto.is_valid_int() or texto.begins_with("+") or texto.begins_with("-")
	font = Tema.fonte("numero") if numero else Tema.fonte("texto_negrito")
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "global_position:y", global_position.y + 1.3, 0.9)
	tw.tween_property(self, "transparency", 1.0, 0.6).set_delay(0.35)
	tw.chain().tween_callback(queue_free)
