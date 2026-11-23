class_name ColunaLoadout
extends Control
## Uma coluna do loadout (cena coluna_loadout.tscn): ícone e título do tipo, a carta escolhida
## com setas para trocar, o símbolo octogonal e a legenda embaixo.

signal mudou(passo: int)

const TITULOS := {"monstro": "Criatura", "equipamento": "Equipamento", "cantico": "Cântico", "local": "Cenário"}
const SUBTITULOS := {
	"monstro": "O Eco que você controla na arena.",
	"equipamento": "Bônus à criatura, oculto até a luta.",
	"cantico": "Magia musical: Q e a sequência.",
	"local": "A arena e quem tem a iniciativa.",
}

@export_enum("monstro", "equipamento", "cantico", "local") var tipo := "monstro"

var recurso: Resource

var _t := 0.0

@onready var _carta: CartaVisual = %Carta
@onready var _titulo: Label = %Titulo
@onready var _legenda: Label = %Legenda


func _ready() -> void:
	_titulo.text = TITULOS[tipo]
	%Subtitulo.text = SUBTITULOS[tipo]
	%Fundo.draw.connect(func():
		%Fundo.draw_style_box(Tema.caixa(Color(Tema.CARVAO, 0.55), Color(Tema.MEDIO, 0.7), 1, 10), Rect2(Vector2.ZERO, %Fundo.size)))
	%Icone.draw.connect(_desenhar_icone.bind(%Icone))
	%Simbolo.draw.connect(_desenhar_simbolo.bind(%Simbolo))
	%SetaEsquerda.pressed.connect(mudou.emit.bind(-1))
	%SetaDireita.pressed.connect(mudou.emit.bind(1))
	_carta.clicada.connect(func(_c: CartaVisual): mudou.emit(1))


func _process(delta: float) -> void:
	_t += delta
	%Simbolo.queue_redraw()


func mostrar(novo: Resource, legenda: String, cor_titulo: Color) -> void:
	recurso = novo
	_carta.visible = true
	%SetaEsquerda.visible = true
	%SetaDireita.visible = true
	_carta.definir(tipo, novo)
	_legenda.text = legenda
	_titulo.add_theme_color_override("font_color", cor_titulo)
	%Icone.queue_redraw()


func _faccao() -> FaccaoDados:
	if recurso is MonstroDados or recurso is CanticoDados:
		return recurso.faccao
	return null


func _desenhar_icone(ci: Control) -> void:
	var c := ci.size / 2.0
	match tipo:
		"monstro":
			if _faccao():
				Icones.emblema(ci, _faccao(), c, 26)
		"equipamento":
			Icones.chip(ci, c, 26, Tema.MOLDURA_EQUIPAMENTO[1])
			Icones.espada(ci, c, 16, Tema.MOLDURA_EQUIPAMENTO[2])
		"cantico":
			if _faccao():
				Icones.chip(ci, c, 26, _faccao().cor)
				Icones.nota(ci, c, 14, _faccao().cor_clara)
		"local":
			Icones.chip(ci, c, 26, Tema.OURO)
			Icones.castelo(ci, c, 15, Tema.OURO_CLARO)


func _desenhar_simbolo(ci: Control) -> void:
	var c := ci.size / 2.0
	var brilho := 0.6 + 0.25 * sin(_t * 2.2)
	match tipo:
		"monstro":
			if _faccao():
				Icones.simbolo_cantico(ci, c, 84, _faccao().cor, _faccao().marca, brilho)
		"equipamento":
			Icones.simbolo_cantico(ci, c, 84, Color("#4f8fd6"), "espada", brilho)
		"cantico":
			if _faccao():
				Icones.simbolo_cantico(ci, c, 84, _faccao().cor, "nota", brilho)
		"local":
			Icones.simbolo_cantico(ci, c, 84, Tema.OURO, "castelo", brilho)


## Carta da coluna (a Tela da pasta a deixa focável).
func carta() -> CartaVisual:
	return _carta


## Coluna sem carta (Cântico "em breve", A4; Monstro sem scan ou Incompleta, A6): esconde a carta e as setas.
func bloquear(texto: String) -> void:
	recurso = null
	_carta.visible = false
	%SetaEsquerda.visible = false
	%SetaDireita.visible = false
	_legenda.text = texto
	definir_selo("", Tema.TEXTO_SUAVE)
	%Icone.queue_redraw()


## Selo sobre o símbolo (estado da carta de monstro e "NOVA", tela-da-pasta regra 6).
func definir_selo(texto: String, cor: Color) -> void:
	%Selo.text = texto
	%Selo.add_theme_color_override("font_color", cor)


func selo() -> String:
	return %Selo.text
