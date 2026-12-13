class_name HubCriatura
extends Control
## Centro do hub da Formação (Acervo B): a criatura escolhida em pé sobre um pedestal de luz, com o nome e o
## estado da carta embaixo. Usa a imagem gerada da espécie (RetratoMonstro.caminho_assado, "corpo"); sem
## criatura, um pedestal vazio com o convite para escanear.

var _imagem: Texture2D
var _nome := ""
var _info := ""
var _cor := Tema.OURO
var _t := 0.0


## Mostra a espécie `m` (null = sem criatura); `info` é a linha embaixo do nome.
func mostrar(m: MonstroDados, info: String) -> void:
	_imagem = null
	_nome = ""
	_info = info
	if m != null:
		_nome = m.nome
		_cor = m.cor_detalhe if m.get(&"cor_detalhe") != null else Tema.OURO
		var caminho := RetratoMonstro.caminho_assado(m.id, "corpo")
		if ResourceLoader.exists(caminho):
			_imagem = load(caminho) as Texture2D
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var base := Vector2(size.x * 0.5, size.y * 0.80)
	var luz := Color(_cor, 1.0).lightened(0.2)
	# Pedestal: elipses com brilho que respira devagar.
	var pulso := 0.85 + 0.15 * sin(_t * 1.6)
	Tema.brilho_radial(self, base + Vector2(0.0, -size.y * 0.32), size.x * 0.42, Color(luz, 0.22 * pulso), 14)
	_elipse(base + Vector2(0.0, 10.0), Vector2(250.0, 62.0), Color(0, 0, 0, 0.45))
	_elipse(base, Vector2(236.0, 54.0), Color("#1a2638"))
	_elipse(base + Vector2(0.0, -6.0), Vector2(222.0, 46.0), Color("#243552"))
	_anel(base + Vector2(0.0, -6.0), Vector2(222.0, 46.0), Color(Tema.OURO, 0.9), 3.0)
	_anel(base + Vector2(0.0, -6.0), Vector2(180.0, 36.0), Color(luz, 0.55 * pulso), 2.0)
	if _imagem != null:
		# Só a parte visível da imagem, com os pés no meio do pedestal.
		CartaoArte.conter(self, Rect2(80.0, 30.0, size.x - 160.0, base.y - 30.0 - 4.0), _imagem, true)
	var f := Tema.fonte("titulo")
	if _nome != "":
		Tema.texto(self, f, Vector2(0.0, size.y - 46.0), _nome.to_upper(), 46, Tema.OURO_CLARO, size.x,
			HORIZONTAL_ALIGNMENT_CENTER, 8)
	if _info != "":
		Tema.texto(self, Tema.fonte("texto_negrito"), Vector2(0.0, size.y - 10.0), _info, 22, Tema.TEXTO_SUAVE,
			size.x, HORIZONTAL_ALIGNMENT_CENTER, 6)


func _elipse(c: Vector2, r: Vector2, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * float(i) / 48.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, cor)


func _anel(c: Vector2, r: Vector2, cor: Color, largura: float) -> void:
	var pts := PackedVector2Array()
	for i in 49:
		var a := TAU * float(i) / 48.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_polyline(pts, cor, largura, true)
