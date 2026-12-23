class_name ConversaRival
extends Control
## Conversa com um rival no acampamento dele (cena conversa_rival.tscn; plano de finalização v1, H1): caixa na parte
## de baixo da tela, no kit dourado: a placa com o nome passa da moldura, e dentro ficam o retrato
## (MiniaturaRival, só com uma linha fina), o degrau, a região (na cor do rival), os losangos das falas (PassosFala) e as falas dele uma de cada
## vez, escritas letra a letra (como o balão do Lume). A confirma: completa a fala que está sendo escrita ou passa à
## próxima; na última, encerra. B encerra na hora. Camada do Fluxo (só controle basta: foco no botão Continuar).
## Layout estável: a caixa tem tamanho fixo; trocar de fala só troca o texto.

## A conversa acabou (`completa` = o jogador viu todas as falas; false = saiu com B antes).
signal terminada(npc: NpcDados, completa: bool)

## Uma fala começou a ser escrita (a cena de câmera troca de plano junto).
signal fala_mudou(indice: int)

## Entrada da caixa: sobe estes pixels em tantos segundos.
const SUBIDA := 36.0
const ENTRADA := 0.28
## Letras por segundo ao escrever (as mesmas do balão do companheiro).
const LETRAS_POR_SEGUNDO := BalaoCompanheiro.LETRAS_POR_SEGUNDO

var npc: NpcDados
## Texto do botão na última fala.
var texto_fim := "Até mais"
## Índice da fala mostrada.
var indice := 0

var _falas: PackedStringArray = []
@onready var _caixa: Control = %Caixa
@onready var _retrato: MiniaturaRival = %Retrato
@onready var _nome: Label = %Nome
@onready var _sub: Label = %Sub
@onready var _texto: Label = %Texto
@onready var _passos: PassosFala = %Passos
@onready var _sair: Button = %Sair
@onready var _continuar: Button = %Continuar
var _tween: Tween
var _fechada := false


func _ready() -> void:
	add_to_group(Fluxo.GRUPO_FOCO)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_sair.pressed.connect(encerrar.bind(false))
	GlifoBotao.no_botao(_sair, &"voltar")
	_continuar.pressed.connect(avancar)
	GlifoBotao.no_foco(_continuar)
	_entrar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		encerrar(false)


## Começa a conversa com o rival: as falas do acampamento dele (ou `falas`, se dadas).
func mostrar(p_npc: NpcDados, falas: PackedStringArray = PackedStringArray()) -> void:
	npc = p_npc
	_falas = falas if not falas.is_empty() else (p_npc.acampamento.falas if p_npc.acampamento != null
		else PackedStringArray([p_npc.fala_apresentacao]))
	_retrato.definir(p_npc, MiniaturaRival.Estado.NEUTRO)
	_nome.text = p_npc.nome
	# A cor do rival, clara o bastante para ler sobre o painel escuro.
	_sub.add_theme_color_override(&"font_color", VisualDuelista.cor_do_npc(p_npc, VisualDuelista.do_npc(p_npc)).lerp(
		Color.WHITE, 0.45))
	if p_npc is NpcSalaoDados:
		_sub.text = (p_npc as NpcSalaoDados).funcao
	else:
		_sub.text = _degrau(p_npc)
	indice = 0
	_escrever()


## Linha embaixo do nome de um rival: degrau, nível e onde ele fica.
static func _degrau(p_npc: NpcDados) -> String:
	var nivel := String(EscadaNpcs.NIVEIS.get(p_npc.nivel, p_npc.nivel))
	var onde := Jogo.nome_da_regiao(p_npc.acampamento.regiao) if p_npc.acampamento != null else "Salão"
	return "Degrau %d  ·  %s  ·  %s" % [p_npc.posicao_escada, nivel, onde]


## A (ou clique no Continuar): completa a fala sendo escrita; senão passa à próxima; depois da última, encerra.
func avancar() -> void:
	if _fechada:
		return
	if escrevendo():
		_tween.kill()
		_texto.visible_ratio = 1.0
		return
	if indice + 1 >= _falas.size():
		encerrar(true)
		return
	indice += 1
	_escrever()


## Fecha a conversa (`completa` = viu a última fala).
func encerrar(completa: bool) -> void:
	if _fechada:
		return
	_fechada = true
	if _tween != null:
		_tween.kill()
	terminada.emit(npc, completa)


## true enquanto a fala ainda está sendo escrita.
func escrevendo() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()


## Fala mostrada agora (inteira, mesmo que ainda esteja sendo escrita).
func texto_atual() -> String:
	return _texto.text


## Quantas falas a conversa tem.
func total() -> int:
	return _falas.size()


## Foco no Continuar (Fluxo.GRUPO_FOCO: o controle sem foco volta para cá).
func foco_inicial() -> void:
	if _continuar != null:
		_continuar.grab_focus()


func _escrever() -> void:
	var fala := _falas[indice] if indice < _falas.size() else ""
	_texto.text = fala
	_texto.visible_ratio = 0.0
	_passos.definir(indice, _falas.size())
	var ultima := indice + 1 >= _falas.size()
	_continuar.text = texto_fim if ultima else "Continuar"
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_texto, ^"visible_ratio", 1.0, maxf(0.15, fala.length() / LETRAS_POR_SEGUNDO))
	foco_inicial.call_deferred()
	fala_mudou.emit(indice)


## A caixa aparece subindo um pouco (o texto já começa a ser escrito junto).
func _entrar() -> void:
	var y := _caixa.position.y
	_caixa.modulate.a = 0.0
	_caixa.position.y = y + SUBIDA
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_caixa, ^"modulate:a", 1.0, ENTRADA)
	tw.tween_property(_caixa, ^"position:y", y, ENTRADA)
