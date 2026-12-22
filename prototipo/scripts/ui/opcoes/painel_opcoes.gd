class_name PainelOpcoes
extends Control
## Painel "Opções" (padrão único da tela inicial e da Pausa): Som (geral, música, efeitos, interface), Câmera
## (sensibilidades, eixo Y, lado da mira), Tela (tela cheia) e Efeitos (tremor e flash). Cada mudança vale na hora e
## fica gravada (volumes em Som, o resto em Preferencias). Só controle: esquerda/direita nos deslizantes, A nos
## botões, B ou o botão Voltar fecham. Vem instanciado e invisível dentro de quem o abre, que ouve `fechado`,
## devolve o foco ao próprio botão e esconde o que está por baixo enquanto `aberto()`.

## O painel foi fechado (B, Esc ou Voltar).
signal fechado

## Barramento de cada deslizante de volume.
const BARRAMENTOS := {
	&"geral": Som.BUS_MASTER, &"musica": Som.BUS_MUSICA, &"efeitos": Som.BUS_EFEITOS, &"interface": Som.BUS_INTERFACE,
}

@onready var _linhas: Dictionary = {
	&"geral": %Geral, &"musica": %Musica, &"efeitos": %Efeitos, &"interface": %Interface,
	&"sens_analogico": %SensAnalogico, &"sens_mouse": %SensMouse,
}
@onready var _inverter_y: LinhaBotao = %InverterY
@onready var _lado_mira: LinhaBotao = %LadoMira
@onready var _tela_cheia: LinhaBotao = %TelaCheia
@onready var _efeitos_tela: LinhaBotao = %EfeitosTela
@onready var _voltar: Button = %Voltar


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	visible = false
	for id: StringName in BARRAMENTOS:
		var linha: LinhaSlider = _linhas[id]
		linha.valor_mudou.connect(_ao_volume_mudou.bind(BARRAMENTOS[id]))
		linha.soltou.connect(Som.salvar_volumes)
	(_linhas[&"sens_analogico"] as LinhaSlider).valor_mudou.connect(
			func(v: float, _arrastando: bool) -> void: Preferencias.definir_sensibilidade_analogico(v))
	(_linhas[&"sens_mouse"] as LinhaSlider).valor_mudou.connect(
			func(v: float, _arrastando: bool) -> void: Preferencias.definir_sensibilidade_mouse(v))
	_inverter_y.apertado.connect(alternar_inverter_y)
	_lado_mira.apertado.connect(alternar_lado_mira)
	_tela_cheia.apertado.connect(alternar_tela_cheia)
	_efeitos_tela.apertado.connect(alternar_efeitos_tela)
	_voltar.pressed.connect(fechar)
	# Tags (padrão do GlifoBotao): o A aparece no botão com o foco. Sem a tag fixa do B/Esc no Voltar (pedido de
	# 2026-12-22): quem abre as Opções já sabe que o B/Esc fecha.
	for b: Node in find_children("*", "Button", true, false):
		GlifoBotao.no_foco(b as Button)
	# O foco dá a volta: de cima do primeiro item vai ao Voltar e de baixo do Voltar, ao primeiro.
	var primeiro := (_linhas[&"geral"] as LinhaSlider).slider()
	primeiro.focus_neighbor_top = primeiro.get_path_to(_voltar)
	_voltar.focus_neighbor_bottom = _voltar.get_path_to(primeiro)


## Mostra o painel com os valores gravados e põe o foco no primeiro deslizante.
func abrir() -> void:
	atualizar()
	visible = true
	foco_inicial()


## Esconde o painel e avisa quem o abriu.
func fechar() -> void:
	if not visible:
		return
	visible = false
	fechado.emit()


## O painel está à vista.
func aberto() -> bool:
	return visible


## Relê tudo o que está gravado e mostra nas linhas (sem emitir mudanças).
func atualizar() -> void:
	for id: StringName in BARRAMENTOS:
		(_linhas[id] as LinhaSlider).definir(Som.volume(BARRAMENTOS[id]))
	(_linhas[&"sens_analogico"] as LinhaSlider).definir(Preferencias.sensibilidade_analogico())
	(_linhas[&"sens_mouse"] as LinhaSlider).definir(Preferencias.sensibilidade_mouse())
	_mostrar_inverter_y()
	_mostrar_lado_mira()
	_mostrar_tela_cheia()
	_mostrar_efeitos_tela()


## Primeiro item do painel (Fluxo.GRUPO_FOCO).
func foco_inicial() -> void:
	(_linhas[&"geral"] as LinhaSlider).slider().grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar()


## Troca o ombro da câmera (direito <-> esquerdo); a câmera desliza para o outro lado.
func alternar_lado_mira() -> void:
	Preferencias.definir_lado_mira(-Preferencias.lado_mira())
	_mostrar_lado_mira()


## Inverte o eixo Y da câmera (mouse e analógico).
func alternar_inverter_y() -> void:
	Preferencias.definir_inverter_y(not Preferencias.inverter_y())
	_mostrar_inverter_y()


## Tela cheia <-> janela; muda a janela na hora.
func alternar_tela_cheia() -> void:
	var nova := not Preferencias.tela_cheia()
	Preferencias.definir_tela_cheia(nova)
	AplicarOpcoes.tela_cheia(nova)
	_mostrar_tela_cheia()


## Tremor e flash: normal → reduzido → desligado.
func alternar_efeitos_tela() -> void:
	Preferencias.definir_intensidade_efeitos(
			Preferencias.proxima_intensidade_efeitos(Preferencias.intensidade_efeitos()))
	_mostrar_efeitos_tela()


## Linha de deslizante pelo id (&"geral", &"musica", &"efeitos", &"interface", &"sens_analogico", &"sens_mouse").
func linha(id: StringName) -> LinhaSlider:
	return _linhas.get(id)


## Deslizante pelo id (testes e foco).
func slider(id: StringName) -> HSlider:
	return (_linhas[id] as LinhaSlider).slider() if _linhas.has(id) else null


## Botão Voltar (foco e testes).
func botao_voltar() -> Button:
	return _voltar


func texto_inverter_y() -> String:
	return _inverter_y.texto()


func texto_lado_mira() -> String:
	return _lado_mira.texto()


func texto_tela_cheia() -> String:
	return _tela_cheia.texto()


func texto_efeitos_tela() -> String:
	return _efeitos_tela.texto()


func botao_inverter_y() -> Button:
	return _inverter_y.botao()


func botao_lado_mira() -> Button:
	return _lado_mira.botao()


func botao_tela_cheia() -> Button:
	return _tela_cheia.botao()


func botao_efeitos_tela() -> Button:
	return _efeitos_tela.botao()


func _ao_volume_mudou(valor: float, arrastando: bool, barramento: StringName) -> void:
	# Arrastando: só aplica; grava ao soltar. Teclado e controle: aplica e grava a cada passo.
	Som.definir_volume(barramento, valor, not arrastando)
	if barramento == Som.BUS_EFEITOS:
		Som.tocar(&"impacto_leve")
	else:
		Som.tocar(&"ui_clique")


func _mostrar_inverter_y() -> void:
	_inverter_y.mostrar("Invertido" if Preferencias.inverter_y() else "Normal")


func _mostrar_lado_mira() -> void:
	_lado_mira.mostrar("Ombro direito" if Preferencias.lado_mira() > 0.0 else "Ombro esquerdo")


func _mostrar_tela_cheia() -> void:
	_tela_cheia.mostrar("Tela cheia" if Preferencias.tela_cheia() else "Janela")
	_tela_cheia.definir_icone(&"tela_cheia" if Preferencias.tela_cheia() else &"janela")


func _mostrar_efeitos_tela() -> void:
	var v := Preferencias.intensidade_efeitos()
	_efeitos_tela.mostrar("Normal" if v > 0.75 else ("Reduzido" if v > 0.25 else "Desligado"))
