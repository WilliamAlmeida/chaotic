class_name PainelCartaNova
extends Control
## Painel de carta nova (R12, hud-exploracao.md, adiado ao Salão): mostra cada carta escaneada desde a última
## visita (espécie, estado, atributos) e fecha. Não tira o selo NOVA: isso só acontece quando a Pasta a mostra.
## Camada do Fluxo (ADR-0004), operável só com o controle (A avança/fecha, B fecha).

## O jogador fechou o painel.
signal fechado

const ESTADOS_TEXTO := {&"ferida": "Ferida", &"normal": "Normal", &"auge": "Auge"}

var _cartas: Array[ScanDados] = []
var _indice := 0


func _ready() -> void:
	%Fechar.pressed.connect(avancar)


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
	%Estado.text = "Estado: %s" % ESTADOS_TEXTO.get(s.estado, String(s.estado))
	%Atributos.text = "Agilidade %d   •   Força %d   •   Mente %d   •   Coragem %d   •   Vida %d" % [
		s.agilidade, s.forca, s.mente, s.animo, s.energia]
	%Contador.text = "Carta %d de %d  •  já está no seu Acervo" % [_indice + 1, _cartas.size()]
	%Fechar.text = "Próxima" if _indice + 1 < _cartas.size() else "Fechar"
