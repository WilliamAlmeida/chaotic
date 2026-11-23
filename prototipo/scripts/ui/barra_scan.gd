class_name BarraScan
extends Control
## Painel do scan no topo da HUD de exploração (design/gdd/hud-exploracao.md regra 1 e 2; scan-por-observacao.md
## UI Requirements; story exploracao-e-scan/003): segmentos [Marca] [Poder 1] [Poder 2], barra e linha de status.
## Só reage aos sinais do Scan (ligar); não consulta o Scan por quadro.

const COR_APAGADO := Color(0.23, 0.27, 0.34, 0.9)

## Tamanho da fonte dos segmentos e do status.
@export var tamanho_fonte := 18

var _total := 2
var _segmentos: Array[Label] = []
var _nome_especie := ""

@onready var painel: PanelContainer = $Painel
@onready var segmentos: HBoxContainer = $Painel/Coluna/Segmentos
@onready var barra: ProgressBar = $Painel/Coluna/Barra
@onready var status: Label = $Painel/Coluna/Status


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(Tema.CARVAO, 0.82)
	fundo.border_color = Tema.MEDIO
	fundo.set_border_width_all(2)
	fundo.set_corner_radius_all(6)
	fundo.set_content_margin_all(10)
	painel.add_theme_stylebox_override(&"panel", fundo)
	status.add_theme_font_size_override(&"font_size", tamanho_fonte)
	status.add_theme_color_override(&"font_color", Tema.TEXTO)
	_montar_segmentos(2)
	_mostrar_livre()


## Liga o painel aos sinais do Scan (a raiz chama).
func ligar(scan: Scan) -> void:
	scan.marcacao_mudou.connect(_ao_mudar_marcacao)
	scan.criatura_marcada.connect(_ao_marcar)
	scan.poder_registrado.connect(_ao_registrar)
	scan.poder_ignorado.connect(_ao_ignorar)
	scan.perda_marca_mudou.connect(_ao_contar_perda)
	scan.marca_perdida.connect(_ao_perder_marca)
	scan.carta_concluida.connect(_ao_concluir)


func _montar_segmentos(total: int) -> void:
	_total = total
	for s in _segmentos:
		s.free()
	_segmentos.clear()
	var nomes: Array[String] = ["Marca"]
	for i in total:
		nomes.append("Habilidade %d" % (i + 1))
	for n in nomes:
		var l := Label.new()
		l.text = n
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size = Vector2(120, 30)
		l.add_theme_font_size_override(&"font_size", tamanho_fonte)
		segmentos.add_child(l)
		_segmentos.append(l)
		_pintar(l, COR_APAGADO, Tema.TEXTO_SUAVE)


func _pintar(l: Label, fundo: Color, texto: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fundo
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(4)
	l.add_theme_stylebox_override(&"normal", sb)
	l.add_theme_color_override(&"font_color", texto)


func _cor_barra(c: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(3)
	barra.add_theme_stylebox_override(&"fill", sb)
	var bg := StyleBoxFlat.new()
	bg.bg_color = COR_APAGADO
	bg.set_corner_radius_all(3)
	barra.add_theme_stylebox_override(&"background", bg)


func _mostrar_livre() -> void:
	for l in _segmentos:
		_pintar(l, COR_APAGADO, Tema.TEXTO_SUAVE)
	_cor_barra(Tema.OURO)
	barra.value = 0.0
	status.text = "Mire (botão direito) e segure Escanear (botão esquerdo) para marcar"


func _ao_mudar_marcacao(progresso: float, estado: StringName, _c: Criatura) -> void:
	if estado == Scan.MARCANDO:
		_cor_barra(Tema.OURO)
		barra.value = progresso
		_pintar(_segmentos[0], Color(Tema.OURO_ESCURO, 0.95), Tema.OURO_CLARO)
		status.text = "Marcando... %d%%" % int(round(progresso * 100.0))
	elif estado == Scan.LIVRE and barra.value < 1.0:
		_mostrar_livre()


func _ao_marcar(c: Criatura, total: int) -> void:
	_nome_especie = c.especie.nome
	if total != _total:
		_montar_segmentos(total)
	for l in _segmentos:
		_pintar(l, COR_APAGADO, Tema.TEXTO_SUAVE)
	_pintar(_segmentos[0], Tema.VERDE_ATIVO, Tema.TEXTO)
	_segmentos[0].text = "MARCADA"
	_cor_barra(Tema.VERDE_ATIVO)
	barra.value = 0.0
	status.text = "MARCADA! Acompanhe as habilidades de %s na tela (não precisa mirar)" % _nome_especie


func _ao_registrar(poder: PoderDados, registrados: int, total: int) -> void:
	var i := clampi(registrados, 1, _segmentos.size() - 1)
	_pintar(_segmentos[i], Tema.VERDE_ATIVO, Tema.TEXTO)
	_segmentos[i].text = poder.nome
	barra.value = float(registrados) / float(maxi(1, total))
	status.text = "REGISTRADO: %s" % poder.nome


func _ao_ignorar(poder: PoderDados, motivo: StringName) -> void:
	match motivo:
		RegrasScan.FORA_DA_TELA:
			status.text = "%s fora da tela: não contou" % poder.nome
		RegrasScan.JA_REGISTRADO:
			status.text = "%s: já registrado" % poder.nome
		_:
			status.text = "Marque a criatura para registrar"


func _ao_contar_perda(restante: float) -> void:
	if restante >= 0.0:
		status.text = "Longe demais: a marca some em %d s" % ceili(restante)


func _ao_perder_marca(_c: Criatura) -> void:
	_pintar(_segmentos[0], COR_APAGADO, Tema.TEXTO_SUAVE)
	_segmentos[0].text = "Marca"
	status.text = "Marca perdida (as habilidades registradas continuam)"


func _ao_concluir(scan: ScanDados) -> void:
	for l in _segmentos:
		_pintar(l, Tema.OURO, Tema.TEXTO_ESCURO)
	_cor_barra(Tema.OURO)
	barra.value = 1.0
	status.text = "CARTA NOVA: %s (%s)" % [_nome_especie, scan.estado]
