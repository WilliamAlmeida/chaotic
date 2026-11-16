class_name DicasControle
extends Label
## Instruções de controle discretas no canto inferior esquerdo (story luta-com-carta/003: o jogador joga o Marco A
## sem tutorial). Troca o texto quando o dispositivo muda (Entrada.dispositivo_mudou). Não consome entrada.

const TEXTOS := {
	&"regiao": {
		&"teclado_mouse": "WASD mover · Mouse câmera · Shift correr · Espaço pular · Esc pausa\n"
			+ "Scan: segure Botão direito (mirar) + Botão esquerdo (escanear) sobre a criatura até MARCADA;\n"
			+ "depois mantenha-a na tela até registrar os poderes · E no Nó azul: voltar ao Salão",
		&"controle": "Analógico esq. mover · Analógico dir. câmera · A pular · Start pausa\n"
			+ "Scan: segure LT (mirar) + RT (escanear) sobre a criatura até MARCADA;\n"
			+ "depois mantenha-a na tela até registrar os poderes · X no Nó azul: voltar ao Salão",
	},
	&"salao": {
		&"teclado_mouse": "WASD mover · Mouse câmera · E usar estação (Pasta, Desafiar, Saída) · Esc pausa",
		&"controle": "Analógico esq. mover · Analógico dir. câmera · X usar estação (Pasta, Desafiar, Saída) · Start pausa",
	},
	&"luta": {
		&"teclado_mouse": "WASD mover · J ou clique ataque · 1 2 3 cartas · E F assinaturas\n"
			+ "Shift esquiva · Espaço pular · Tab travar câmera · Esc pausa",
		&"controle": "Analógico esq. mover · X ataque · LB Y RB cartas · LT L3 assinaturas\n"
			+ "B esquiva · A pular · R3 travar câmera · Start pausa",
	},
}

## Qual tela: &"regiao", &"salao" ou &"luta".
@export var cena: StringName = &"regiao"
## Margem (px) da borda inferior esquerda.
@export var margem := 14.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = margem
	offset_bottom = -margem
	offset_top = -margem
	add_theme_font_size_override(&"font_size", 15)
	add_theme_color_override(&"font_color", Color(1, 1, 1, 0.72))
	add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
	add_theme_constant_override(&"outline_size", 4)
	Entrada.dispositivo_mudou.connect(_ao_mudar_dispositivo)
	atualizar()


## Reescreve o texto para o dispositivo atual.
func atualizar() -> void:
	var por_dispositivo: Dictionary = TEXTOS.get(cena, {})
	text = por_dispositivo.get(Entrada.dispositivo, por_dispositivo.get(Entrada.TECLADO_MOUSE, ""))


func _ao_mudar_dispositivo(_tipo: StringName) -> void:
	atualizar()
