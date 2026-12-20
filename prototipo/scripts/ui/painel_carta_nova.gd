class_name PainelCartaNova
extends Control
## Painel de carta nova (R12, hud-exploracao.md, adiado ao Salão): mostra cada carta escaneada desde a última
## visita e fecha. A carta já traz nome, estado, Vida e atributos, então o painel não repete nada disso embaixo
## (playtest de 2026-12-19): só o título, a carta e os botões. Não tira o selo NOVA: isso só acontece quando a Pasta
## a mostra. Camada do Fluxo (ADR-0004), operável só com o controle: A = o botão Fechar/Próxima (com o glifo dentro);
## B = Fechar tudo, que só aparece quando ainda há outra carta (na última, Fechar já fecha tudo).

## O jogador fechou o painel.
signal fechado

const TITULO_NOVA := "NOVA CARTA ESCANEADA"
const TITULO_MELHOR := "VERSÃO MELHOR ESCANEADA"

var _cartas: Array[ScanDados] = []
## Animação da revelação em curso (morta ao trocar de carta).
var _revelacao: Tween
var _indice := 0


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	%Fechar.pressed.connect(avancar)
	%FecharTudo.pressed.connect(fechado.emit)
	# B fixo no Fechar tudo (o B sempre fecha tudo); o A aperta o botão com o foco, e a dica dele vai junto.
	GlifoBotao.no_botao(%FecharTudo, &"voltar")
	# Sem ícone nos botões (pedido de 2026-12-20): a tag do Enter/A já diz o que o Fechar faz.
	for b: Button in [%Fechar, %FecharTudo]:
		GlifoBotao.no_foco(b)
	%Fechar.focus_neighbor_right = %Fechar.get_path_to(%FecharTudo)
	%FecharTudo.focus_neighbor_left = %FecharTudo.get_path_to(%Fechar)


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
		%Fechar.grab_focus()


func _exibir() -> void:
	var s := carta_atual()
	if s == null:
		return
	var m := Dados.monstro(s.especie_id)
	if m != null:
		(%Carta as CartaVisual).scan = s
		%Carta.definir("monstro", m)
	var melhor: bool = Jogo.estado != null and Pasta.versao_melhor(Jogo.estado.colecao, s)
	%Titulo.text = TITULO_MELHOR if melhor else TITULO_NOVA
	_revelar(melhor)
	var tem_proxima := _indice + 1 < _cartas.size()
	%Fechar.text = "Próxima" if tem_proxima else "Fechar"
	%FecharTudo.visible = tem_proxima


## Revelação (juice do scan, AjustesJuice): a carta entra girando e cresce com overshoot, e no fim acende.
func _revelar(melhor: bool) -> void:
	var aj := AjustesJuice.padrao()
	if _revelacao != null:
		_revelacao.kill()
	var carta := %Carta as Control
	_entrada_carta(0.0, carta, aj)
	Som.tocar(&"ui_carta_nova", null, 7.0 if melhor else 0.0)
	_revelacao = create_tween()
	_revelacao.tween_method(_entrada_carta.bind(carta, aj), 0.0, 1.0, aj.revelar_entrar)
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
