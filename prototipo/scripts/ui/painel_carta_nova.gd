class_name PainelCartaNova
extends Control
## Painel de carta nova (R12, hud-exploracao.md, adiado ao Salão): mostra cada carta escaneada desde a última
## visita (espécie, estado, atributos) e fecha. Não tira o selo NOVA: isso só acontece quando a Pasta a mostra.
## Camada do Fluxo (ADR-0004), operável só com o controle (A avança/fecha, B fecha).

## O jogador fechou o painel.
signal fechado

const ESTADOS_TEXTO := {&"ferida": "Ferida", &"normal": "Normal", &"auge": "Auge"}

## Cor do nome quando a carta é uma versão melhor da espécie (Ouro claro do guia de interface).
const OURO := Color("#ffd27a")

var _cartas: Array[ScanDados] = []
## Animação da revelação em curso (morta ao trocar de carta).
var _revelacao: Tween
var _indice := 0
## Dicas de botão embaixo do Fechar (BarraGlifos): A faz o que o Fechar/Próxima diz; B fecha tudo.
var _dicas: BarraGlifos


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	%Fechar.pressed.connect(avancar)
	_dicas = BarraGlifos.criar([[&"confirmar", %Fechar.text], [&"voltar", "Fechar tudo"]])
	%Fechar.get_parent().add_child(_dicas)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		fechado.emit()


## Mostra as cartas, uma por vez.
func mostrar(cartas: Array[ScanDados]) -> void:
	_cartas = cartas.duplicate()
	_indice = 0
	_exibir()
	%Fechar.grab_focus()


## Carta mostrada agora (ou null).
func carta_atual() -> ScanDados:
	return _cartas[_indice] if _indice < _cartas.size() else null


## Próxima carta, ou fecha depois da última.
func avancar() -> void:
	_indice += 1
	if _indice >= _cartas.size():
		fechado.emit()
	else:
		_exibir()


func _exibir() -> void:
	var s := carta_atual()
	if s == null:
		return
	var m := Dados.monstro(s.especie_id)
	if m != null:
		(%Carta as CartaVisual).scan = s
		%Carta.definir("monstro", m)
	%Especie.text = m.nome if m != null else String(s.especie_id)
	var melhor: bool = Jogo.estado != null and Pasta.versao_melhor(Jogo.estado.colecao, s)
	if melhor:
		%Especie.text += "   •   + VERSÃO MELHOR"
	%Especie.modulate = OURO if melhor else Color.WHITE
	%Estado.text = "Estado: %s" % ESTADOS_TEXTO.get(s.estado, String(s.estado))
	_escrever_atributos(s, 1.0)
	_revelar(s, melhor)
	%Contador.text = "Carta %d de %d  •  já está no seu Acervo" % [_indice + 1, _cartas.size()]
	%Fechar.text = "Próxima" if _indice + 1 < _cartas.size() else "Fechar"
	if _dicas != null:
		(_dicas.get_child(1) as Label).text = %Fechar.text


## Números da carta, contados até a fração `f` (a revelação conta de 0 até o valor).
func _escrever_atributos(s: ScanDados, f: float) -> void:
	%Atributos.text = "Agilidade %d   •   Força %d   •   Mente %d   •   Coragem %d   •   Vida %d" % [
		roundi(s.agilidade * f), roundi(s.forca * f), roundi(s.mente * f), roundi(s.animo * f),
		roundi(s.energia * f)]


## Revelação (juice do scan, AjustesJuice): a carta entra girando e cresce com overshoot, e depois os números contam.
func _revelar(s: ScanDados, melhor: bool) -> void:
	var aj := AjustesJuice.padrao()
	if _revelacao != null:
		_revelacao.kill()
	var carta := %Carta as Control
	_entrada_carta(0.0, carta, aj)
	_escrever_atributos(s, 0.0)
	Som.tocar(&"ui_carta_nova", null, 7.0 if melhor else 0.0)
	_revelacao = create_tween()
	_revelacao.tween_method(_entrada_carta.bind(carta, aj), 0.0, 1.0, aj.revelar_entrar)
	_revelacao.tween_method(func(f: float) -> void: _escrever_atributos(s, f), 0.0, 1.0, aj.revelar_contar) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_revelacao.tween_callback((carta as CartaVisual).pulsar)


func _entrada_carta(t: float, carta: Control, aj: AjustesJuice) -> void:
	carta.pivot_offset = carta.size * 0.5
	var esc := lerpf(aj.revelar_escala_inicial, 1.0, JuiceScan.ease_back(t))
	var giro := maxf(absf(cos(t * TAU)), 0.04)
	carta.scale = Vector2(esc * giro, esc)
	carta.modulate.a = clampf(t * 3.0, 0.0, 1.0)


## Foco no Fechar/Próxima (Fluxo.GRUPO_FOCO).
func foco_inicial() -> void:
	%Fechar.grab_focus()
