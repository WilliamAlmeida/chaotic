class_name DicasControle
extends Label
## Instruções de controle discretas no canto inferior esquerdo (story luta-com-carta/003: o jogador joga o Marco A
## sem tutorial). Troca o texto quando o dispositivo muda (Entrada.dispositivo_mudou). Não consome entrada.
## Com `temporaria` (luta), começa escondida: aparece por um tempo quando alguém chama mostrar_por() (o HUD chama
## no início do 1º round) e enquanto o jogador aperta ou segura F1 (Back/View no controle), e some com um fade.

const TEXTOS := {
	&"regiao": {
		&"teclado_mouse": "WASD mover · Mouse câmera · Shift liga/desliga correr · Espaço pular · Esc pausa\n"
			+ "Scan: segure Botão direito (mirar) + Botão esquerdo (escanear) sobre a criatura até MARCADA\n"
			+ "Pedra: segure F (arco) e solte para provocar; E cancela · E no Portal azul: voltar ao Salão",
		&"controle": "Analógico esq. mover · Analógico dir. câmera · L3 liga/desliga correr · A pular · Start pausa\n"
			+ "Scan: segure LT (mirar) + RT (escanear) sobre a criatura até MARCADA\n"
			+ "Pedra: segure Y (arco) e solte para provocar; X cancela · X no Portal azul: voltar ao Salão",
	},
	&"salao": {
		&"teclado_mouse": "WASD mover · Mouse câmera · Shift liga/desliga correr · E usar estação (Acervo, Desafiar, Saída) · Esc pausa",
		&"controle": "Analógico esq. mover · Analógico dir. câmera · X usar estação (Acervo, Desafiar, Saída) · Start pausa",
	},
	&"luta": {
		&"teclado_mouse": "WASD mover · Clique ou J ataque · 1 2 3 cartas · E F habilidades\n"
			+ "Botão direito esquiva · Espaço pula · Tab trava câmera · Esc pausa",
		&"controle": "Analógico mover · X ataque · LB Y RB cartas · LT L3 habilidades\n"
			+ "B esquiva · A pula · R3 trava câmera · Start pausa",
	},
}

## Qual tela: &"regiao", &"salao" ou &"luta".
@export var cena: StringName = &"regiao"
## Margem (px) da borda inferior esquerda.
@export var margem := 14.0
## Distância extra (px) da borda de baixo (na luta, as dicas ficam acima da faixa da mão).
@export var acima := 0.0
@export var tamanho_fonte := 15
## Só aparece quando pedida (mostrar_por, F1) e some com um fade.
@export var temporaria := false
## Quanto tempo (s) fica na tela depois de soltar F1.
@export var duracao_f1 := 5.0
## Duração do fade de saída (s).
@export var duracao_fade := 0.6

var _restante := 0.0
var _segurando := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 1.0
	anchor_bottom = 1.0
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = margem
	offset_bottom = -margem - acima
	offset_top = -margem - acima
	add_theme_font_size_override(&"font_size", tamanho_fonte)
	add_theme_color_override(&"font_color", Color(1, 1, 1, 0.85 if temporaria else 0.72))
	add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
	add_theme_constant_override(&"outline_size", 5 if temporaria else 4)
	Entrada.dispositivo_mudou.connect(_ao_mudar_dispositivo)
	atualizar()
	if temporaria:
		modulate.a = 0.0
	set_process(temporaria)


## Reescreve o texto para o dispositivo atual.
func atualizar() -> void:
	var por_dispositivo: Dictionary = TEXTOS.get(cena, {})
	text = por_dispositivo.get(Entrada.dispositivo, por_dispositivo.get(Entrada.TECLADO_MOUSE, ""))


## Mostra as dicas por `segundos` (depois somem com um fade). Sem efeito fora do modo temporário.
func mostrar_por(segundos: float) -> void:
	if not temporaria:
		return
	_restante = maxf(_restante, segundos)
	modulate.a = 1.0


## As dicas estão (ao menos em parte) visíveis.
func visivel_agora() -> bool:
	return modulate.a > 0.0


func _input(event: InputEvent) -> void:
	if not temporaria:
		return
	var tecla := event as InputEventKey
	var botao := event as InputEventJoypadButton
	if (tecla != null and tecla.keycode == KEY_F1) or (botao != null and botao.button_index == JOY_BUTTON_BACK):
		_segurando = event.is_pressed()
		if _segurando:
			mostrar_por(duracao_f1)
		else:
			_restante = maxf(_restante, duracao_f1)


func _process(delta: float) -> void:
	if _segurando:
		modulate.a = 1.0
		return
	if _restante > 0.0:
		_restante = maxf(0.0, _restante - delta)
		modulate.a = 1.0
	elif modulate.a > 0.0:
		modulate.a = maxf(0.0, modulate.a - delta / maxf(duracao_fade, 0.01))


func _ao_mudar_dispositivo(_tipo: StringName) -> void:
	atualizar()
