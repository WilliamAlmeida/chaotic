class_name CartaoEspecie
extends Control
## Cartão de uma espécie na grade do Bestiário (cena cartao_especie.tscn): o rosto da criatura sobre a cor da facção e
## o nome. Escaneada: rosto colorido e nome; não escaneada: silhueta escura e "???". Anciã escaneada ganha uma estrela.
## O foco do controle (ou o mouse) acende a borda e avisa a tela (`focado`), que mostra o detalhe dele. O A não faz nada
## aqui (é só leitura), então o cartão não mostra tag de A (e, por não ser Button, não toca o som de clique do A).
## O rosto vem da imagem leve já gerada (res://ui/criaturas/<id>_rosto.webp): nada de 3D na grade.

## Ganhou o foco ou o mouse: a tela mostra o detalhe desta espécie.
signal focado(entrada: EntradaBestiario)

const TAMANHO := Vector2(160, 200)
## Altura da faixa do nome; o rosto ocupa o resto (o cartão estica para preencher a altura da grade).
const ALTURA_NOME := 48.0
const COR_SILHUETA := Color(0.03, 0.04, 0.07, 0.94)
const COR_ANCIA := Color("#c7e5ff")

static var _texturas: Dictionary = {}

var entrada: EntradaBestiario

var _rosto: Texture2D
var _mouse := false
## false = o mouse não move o foco (testes).
var usar_mouse := true


func _ready() -> void:
	custom_minimum_size = TAMANHO
	focus_mode = Control.FOCUS_ALL
	focus_entered.connect(func() -> void:
		queue_redraw()
		if entrada != null:
			focado.emit(entrada))
	focus_exited.connect(queue_redraw)
	mouse_entered.connect(func() -> void:
		_mouse = true
		if usar_mouse and entrada != null:
			grab_focus()
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_mouse = false
		queue_redraw())


## Liga o cartão a uma entrada do Bestiário.
func definir(e: EntradaBestiario) -> void:
	entrada = e
	_rosto = _carregar_rosto(e.id)
	name = "Cartao_%s" % e.id
	tooltip_text = ""
	queue_redraw()


## Texto lido pelos testes: o nome ou "???".
func nome_mostrado() -> String:
	if entrada == null or not entrada.escaneada:
		return "???"
	return entrada.especie.nome


static func _carregar_rosto(id: StringName) -> Texture2D:
	if _texturas.has(id):
		return _texturas[id]
	var caminho := RetratoMonstro.caminho_assado(String(id), "rosto")
	var t: Texture2D = load(caminho) as Texture2D if ResourceLoader.exists(caminho) else null
	_texturas[id] = t
	return t


func _draw() -> void:
	if entrada == null:
		return
	var r := Rect2(Vector2.ZERO, size)
	var f: FaccaoDados = entrada.especie.faccao
	var escura: Color = f.cor_escura if f != null else Tema.PAINEL
	var viva: Color = f.cor if f != null else Tema.MEDIO
	var vista := entrada.escaneada
	var realce := has_focus() or _mouse
	var fundo := escura.lerp(Tema.CARVAO, 0.3 if vista else 0.55)
	if realce:
		fundo = escura.lerp(viva, 0.22)
	draw_style_box(Tema.caixa(fundo, Color(0, 0, 0, 0), 0, 8), r)
	# Rosto (ou silhueta) na área de cima.
	var area := Rect2(Vector2(6, 6), Vector2(size.x - 12.0, size.y - ALTURA_NOME - 6.0))
	if _rosto != null:
		draw_texture_rect(_rosto, _quadrado(area), false, Color.WHITE if vista else COR_SILHUETA)
	else:
		var c := area.get_center()
		draw_circle(c, area.size.y * 0.32, entrada.especie.cor if vista else COR_SILHUETA, true, -1.0, true)
	# Faixa do nome.
	var faixa := Rect2(Vector2(0, size.y - ALTURA_NOME), Vector2(size.x, ALTURA_NOME))
	draw_rect(faixa, Color(0.03, 0.05, 0.08, 0.55))
	draw_rect(Rect2(faixa.position, Vector2(size.x, 3)), Color(viva, 0.9 if vista else 0.3))
	var nome := nome_mostrado()
	Tema.texto(self, Tema.fonte("texto_negrito"), Vector2(10, faixa.position.y + 33), nome, 22,
			Tema.TEXTO if vista else Tema.TEXTO_SUAVE, size.x - 20.0, HORIZONTAL_ALIGNMENT_CENTER)
	if vista and entrada.ancia_vista:
		Icones.estrela(self, Vector2(size.x - 20.0, 22.0), 12.0, COR_ANCIA)
	# Borda: ciano de foco do controle (regra 3 do guia) e brilho.
	var borda := Color(viva, 0.55 if vista else 0.3)
	var largura := 2
	if has_focus():
		borda = ConstrutorTema.CIANO
		largura = 4
	elif _mouse:
		borda = viva.lightened(0.4)
	draw_style_box(Tema.caixa(Color(0, 0, 0, 0), borda, largura, 8, Color(ConstrutorTema.CIANO, 0.45) if has_focus() else Color(0, 0, 0, 0),
			6 if has_focus() else 0, false), r)


## Maior quadrado centrado em `area` (o rosto é quadrado e não pode esticar).
static func _quadrado(area: Rect2) -> Rect2:
	var lado := minf(area.size.x, area.size.y)
	return Rect2(area.get_center() - Vector2(lado, lado) * 0.5, Vector2(lado, lado))
