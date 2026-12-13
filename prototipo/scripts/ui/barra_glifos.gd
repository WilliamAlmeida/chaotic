class_name BarraGlifos
extends HBoxContainer
## Linha de dicas de botão no padrão do guia de interface (regra 4): pares [glifo da ação, o que ela faz], como
## "(A) Desafiar   (B) Voltar". Os glifos (GlifoBotao) trocam sozinhos entre teclado e controle; nada de "[A]"
## escrito à mão, que fica errado no teclado (auditoria de controle de 2026-12-13).

const ESPACO_PARES := 22.0


## Cria a linha com `pares` = [[ação, texto], ...], centralizada.
static func criar(pares: Array, altura_glifo := 26.0, tamanho_texto := 18, cor := Tema.TEXTO_SUAVE) -> BarraGlifos:
	var b := BarraGlifos.new()
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_theme_constant_override(&"separation", 8)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i: int in pares.size():
		var par: Array = pares[i]
		if i > 0:
			var espaco := Control.new()
			espaco.custom_minimum_size = Vector2(ESPACO_PARES, 0)
			espaco.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(espaco)
		var glifo := GlifoBotao.criar(StringName(par[0]), altura_glifo)
		glifo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.add_child(glifo)
		var rotulo := Label.new()
		rotulo.text = String(par[1])
		rotulo.add_theme_font_override(&"font", Tema.fonte("texto"))
		rotulo.add_theme_font_size_override(&"font_size", tamanho_texto)
		rotulo.add_theme_color_override(&"font_color", cor)
		rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(rotulo)
	return b


## Textos dos pares, na ordem (testes).
func textos() -> PackedStringArray:
	var r := PackedStringArray()
	for filho: Node in get_children():
		if filho is Label:
			r.append((filho as Label).text)
	return r
