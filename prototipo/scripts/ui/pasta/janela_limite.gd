class_name JanelaLimite
extends Control
## Janela de ajuste da Formação (cena janela_limite.tscn), no estilo da confirmação da tela inicial (PainelOuro sobre
## a tela escurecida). Dois usos (pedidos de 2026-12-20):
## - limite: ao abrir o Acervo ou a Preparação com o deck salvo acima do máximo de cartas ou do orçamento (só
##   acontece se as regras mudarem depois); `mostrar(frases)`;
## - deck incompleto: ao tentar sair do Acervo com o deck abaixo do mínimo; `mostrar_incompleto(...)`, que pode
##   oferecer o "Sugerir deck" ao lado do "Ajustar o deck".
## "Ajustar o deck" leva direto à etapa Deck; B/Esc fazem o mesmo (a TelaPasta trata). Só apresentação: emite sinais.

## O jogador pediu para ajustar o deck (botão ou B).
signal ajustar_pedido
## O jogador pediu para completar o deck com o Sugerir (só no deck incompleto).
signal sugerir_pedido

const TITULO_LIMITE := "Formação acima do limite"
const TITULO_INCOMPLETO := "Deck incompleto"

@onready var _ajustar: Button = %Ajustar
@onready var _sugerir: Button = %Sugerir


func _ready() -> void:
	visible = false
	_ajustar.pressed.connect(ajustar_pedido.emit)
	_sugerir.pressed.connect(sugerir_pedido.emit)
	GlifoBotao.no_foco(_ajustar)
	GlifoBotao.no_foco(_sugerir)
	_ligar_foco()


## Mostra a janela do limite com as frases do que passou (uma por linha) e põe o foco no botão.
func mostrar(frases: PackedStringArray) -> void:
	_abrir(TITULO_LIMITE, "As regras do deck mudaram e a sua Formação passou do limite:\n%s\nTire habilidades do deck para continuar."
		% "\n".join(frases), false)


## Mostra a janela do deck abaixo do mínimo (`tem` de no mínimo `minimo`); `com_sugerir` oferece o "Sugerir deck".
func mostrar_incompleto(tem: int, minimo: int, com_sugerir: bool) -> void:
	var nome := "habilidade" if tem == 1 else "habilidades"
	var texto := "O deck precisa de no mínimo %d habilidades e tem %d %s.\nComplete o deck para sair do Acervo." \
		% [minimo, tem, nome]
	if com_sugerir:
		texto += "\nO Sugerir monta um deck completo para a sua criatura."
	_abrir(TITULO_INCOMPLETO, texto, com_sugerir)


func fechar() -> void:
	visible = false


func aberta() -> bool:
	return visible


## Põe o foco no botão da janela (Fluxo.GRUPO_FOCO pela TelaPasta).
func foco_inicial() -> void:
	_ajustar.grab_focus()


## Título mostrado agora (testes e capturas).
func titulo() -> String:
	return %Titulo.text


## Texto mostrado agora (testes e capturas).
func texto() -> String:
	return %Texto.text


## Botão "Ajustar o deck" (testes).
func botao() -> Button:
	return _ajustar


## Botão "Sugerir deck" (testes; visível só no deck incompleto que o Sugerir consegue completar).
func botao_sugerir() -> Button:
	return _sugerir


func _abrir(titulo_janela: String, texto_janela: String, com_sugerir: bool) -> void:
	%Titulo.text = titulo_janela
	%Texto.text = texto_janela
	_sugerir.visible = com_sugerir
	_ligar_foco()
	visible = true
	if is_inside_tree():
		_ajustar.grab_focus()


## O foco do controle não sai da janela: os botões só têm um ao outro (ou a si mesmo) como vizinhos.
func _ligar_foco() -> void:
	var outro := NodePath("../Sugerir") if _sugerir.visible else NodePath(".")
	for lado: StringName in [&"focus_neighbor_top", &"focus_neighbor_bottom"]:
		_ajustar.set(lado, NodePath("."))
		_sugerir.set(lado, NodePath("."))
	for lado: StringName in [&"focus_neighbor_left", &"focus_neighbor_right", &"focus_next", &"focus_previous"]:
		_ajustar.set(lado, outro)
		_sugerir.set(lado, NodePath("../Ajustar"))
