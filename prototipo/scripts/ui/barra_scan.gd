class_name BarraScan
extends Control
## Painel do scan no topo da HUD de exploração (design/gdd/hud-exploracao.md regra 1 e 2; scan-por-observacao.md
## UI Requirements; story exploracao-e-scan/003): segmentos [Marca] [Poder 1] [Poder 2], barra e linha de status.
## Só reage aos sinais do Scan (ligar); não consulta o Scan por quadro.

const COR_APAGADO := Color(0.13, 0.165, 0.227, 0.92)

## Tamanho da fonte dos segmentos e do status.
@export var tamanho_fonte := 18

var _total := 2
var _segmentos: Array[Label] = []
var _nome_especie := ""
var _marcada := false
var _ativo_t := 0.0

## Segundos que o painel continua na tela depois do último acontecimento do scan (sem criatura marcada).
@export var tempo_visivel := 5.0
## Mostrar o painel no canto. Desligado na direção F + H do HUD: o progresso vive na etiqueta presa à criatura
## (HudExploracao); o painel continua acompanhando o Scan (status e segmentos) para depuração.
@export var mostrar_painel := false

@onready var painel: PanelContainer = $Painel
@onready var segmentos: HBoxContainer = $Painel/Coluna/Segmentos
@onready var barra: ProgressBar = $Painel/Coluna/Barra
@onready var status: Label = $Painel/Coluna/Status


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.theme_type_variation = &"PainelHUD"
	Entrada.ligar_enquanto(self, func(_t: StringName) -> void:
		if barra.value <= 0.0 and _segmentos[0].text == "Marca":
			_mostrar_livre())
	status.add_theme_font_size_override(&"font_size", tamanho_fonte)
	status.add_theme_color_override(&"font_color", Tema.TEXTO)
	_montar_segmentos(2)
	_mostrar_livre()
	painel.visible = false


## O painel só aparece com o scan em andamento: marcando, com criatura marcada ou logo depois de um acontecimento
## (hud-exploracao.md, regra 1). Parado, o canto fica livre.
func _process(delta: float) -> void:
	_ativo_t = maxf(0.0, _ativo_t - delta)
	painel.visible = mostrar_painel and em_uso()


## true enquanto o painel deve estar na tela.
func em_uso() -> bool:
	return _marcada or _ativo_t > 0.0


func _acordar() -> void:
	_ativo_t = tempo_visivel
	painel.visible = mostrar_painel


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
	var aceso := fundo != COR_APAGADO
	var sb := ConstrutorTema.caixa(fundo, ConstrutorTema.CONTORNO if aceso else ConstrutorTema.BORDA, 2,
			ConstrutorTema.CANTO_CHIP, Color(0, 0, 0, 0), 0, Vector4(6, 3, 6, 3))
	l.add_theme_stylebox_override(&"normal", sb)
	l.add_theme_color_override(&"font_color", texto)


func _cor_barra(c: Color) -> void:
	barra.add_theme_stylebox_override(&"fill", ConstrutorTema.caixa(c, ConstrutorTema.CONTORNO, 2,
			ConstrutorTema.CANTO_CHIP, Color(0, 0, 0, 0), 0, Vector4(0, 0, 0, 0)))


func _mostrar_livre() -> void:
	for l in _segmentos:
		_pintar(l, COR_APAGADO, Tema.TEXTO_SUAVE)
	_cor_barra(Tema.OURO)
	barra.value = 0.0
	status.text = NomesBotoes.formatar("Mire ({expl_mirar}) e segure {expl_escanear} para marcar", Entrada.dispositivo)


func _ao_mudar_marcacao(progresso: float, estado: StringName, _c: Criatura) -> void:
	if estado == Scan.MARCANDO:
		_acordar()
		_cor_barra(Tema.OURO)
		barra.value = progresso
		_pintar(_segmentos[0], Color(Tema.OURO_ESCURO, 0.95), Tema.OURO_CLARO)
		status.text = "Marcando... %d%%" % int(round(progresso * 100.0))
	elif estado == Scan.LIVRE and barra.value < 1.0:
		_mostrar_livre()


func _ao_marcar(c: Criatura, total: int) -> void:
	_nome_especie = c.especie.nome
	_marcada = true
	_acordar()
	if total != _total:
		_montar_segmentos(total)
	for l in _segmentos:
		_pintar(l, COR_APAGADO, Tema.TEXTO_SUAVE)
	_pintar(_segmentos[0], ConstrutorTema.VIDA, ConstrutorTema.CARVAO)
	_segmentos[0].text = "MARCADA"
	_cor_barra(ConstrutorTema.VIDA)
	barra.value = 0.0
	status.text = "MARCADA! Acompanhe as habilidades de %s na tela (não precisa mirar)" % _nome_especie


func _ao_registrar(poder: PoderDados, registrados: int, total: int) -> void:
	_acordar()
	var i := clampi(registrados, 1, _segmentos.size() - 1)
	_pintar(_segmentos[i], ConstrutorTema.VIDA, ConstrutorTema.CARVAO)
	_segmentos[i].text = poder.nome
	barra.value = float(registrados) / float(maxi(1, total))
	status.text = "REGISTRADO: %s" % poder.nome


func _ao_ignorar(poder: PoderDados, motivo: StringName) -> void:
	_acordar()
	match motivo:
		RegrasScan.FORA_DA_TELA:
			status.text = "%s fora da tela: não contou" % poder.nome
		RegrasScan.JA_REGISTRADO:
			status.text = "%s: já registrado" % poder.nome
		_:
			status.text = "Marque a criatura para registrar"


func _ao_contar_perda(restante: float) -> void:
	if restante >= 0.0:
		_acordar()
		status.text = "Longe demais: a marca some em %d s" % ceili(restante)


func _ao_perder_marca(_c: Criatura) -> void:
	_marcada = false
	_acordar()
	_pintar(_segmentos[0], COR_APAGADO, Tema.TEXTO_SUAVE)
	_segmentos[0].text = "Marca"
	status.text = "Marca perdida (as habilidades registradas continuam)"


func _ao_concluir(scan: ScanDados) -> void:
	_marcada = false
	_acordar()
	for l in _segmentos:
		_pintar(l, Tema.OURO, Tema.TEXTO_ESCURO)
	_cor_barra(Tema.OURO)
	barra.value = 1.0
	# O estado aparece em estrelas na carta e no aviso da HUD; aqui só o nome.
	status.text = "CARTA NOVA: %s" % _nome_especie
