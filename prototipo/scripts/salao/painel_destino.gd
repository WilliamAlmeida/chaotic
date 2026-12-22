class_name PainelDestino
extends VBoxContainer
## Painel da região escolhida na tela "Para onde?" (MapaDestinos): nome, foto do lugar e, se liberada, o período e o
## clima de agora, as espécies escaneadas e a pista de horário; travada, a foto apagada e como liberar. Layout estável:
## trocar de região só troca o conteúdo.

const TEXTO_TRAVADA := "Escaneie uma criatura aqui para viajar direto"

var _id: StringName = &""
var _livre := false
var _periodo: StringName = RegrasTempo.DIA
var _clima: StringName = RegrasTempo.LIMPO
var _vistas := 0
var _total := 0
var _pista := ""

@onready var _nome: Label = %NomeRegiao
@onready var _foto: Control = %Foto
@onready var _detalhes: Control = %Detalhes


func _ready() -> void:
	_foto.draw.connect(_desenhar_foto)
	_detalhes.draw.connect(_desenhar_detalhes)


## Mostra a região `id` com a situação de agora.
func mostrar(id: StringName, livre: bool, periodo: StringName, clima: StringName, scans: Array[ScanDados]) -> void:
	_id = id
	_livre = livre
	_periodo = periodo
	_clima = clima
	_vistas = RegrasViagem.especies_escaneadas(id, scans)
	_total = (RegrasViagem.ESPECIES.get(id, []) as Array).size()
	_pista = RegrasViagem.pista_horario(id, periodo, clima)
	var regiao := Dados.regiao(id)
	_nome.text = (regiao.nome if regiao != null else String(id)).to_upper()
	_foto.queue_redraw()
	_detalhes.queue_redraw()


## Texto principal do painel, para testes: as espécies ou como liberar.
func texto() -> String:
	return "%d de %d espécies" % [_vistas, _total] if _livre else TEXTO_TRAVADA


func _desenhar_foto() -> void:
	if _id == &"":
		return
	var area := Rect2(Vector2.ZERO, _foto.size)
	var regiao := Dados.regiao(_id)
	var cor := regiao.cor_destaque if regiao != null else Tema.OURO
	var local := Dados.local(RegrasViagem.LOCAIS.get(_id, &""))
	var textura := ArteLocal.textura(local) if local != null else null
	if textura != null:
		ArteLocal.cobrir(_foto, area, textura)
	elif regiao != null:
		Tema.gradiente(_foto, area, regiao.ceu_topo, regiao.cor_chao)
	if not _livre:
		_foto.draw_rect(area, Color(0.05, 0.06, 0.1, 0.74))
		PlacasIlhas.desenhar_cadeado(_foto, area.get_center(), 64.0)
	_foto.draw_rect(Rect2(0, area.size.y - 4.0, area.size.x, 4.0), cor)


func _desenhar_detalhes() -> void:
	if _id == &"":
		return
	var largura := _detalhes.size.x
	var fonte := Tema.fonte("texto")
	if not _livre:
		_detalhes.draw_multiline_string(fonte, Vector2(20, 62), TEXTO_TRAVADA, HORIZONTAL_ALIGNMENT_CENTER, largura - 40.0,
				25, 3, Tema.TEXTO)
		return
	var tempo := "%s · %s" % [RegrasTempo.NOMES_PERIODO.get(_periodo, ""), RegrasTempo.NOMES_CLIMA.get(_clima, "")]
	var x := (largura - fonte.get_string_size(tempo, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x - 84.0) * 0.5
	IconesTempo.periodo(_detalhes, Vector2(x + 16, 28), 15.0, _periodo)
	IconesTempo.clima(_detalhes, Vector2(x + 56, 28), 15.0, _clima)
	_detalhes.draw_string(fonte, Vector2(x + 84, 36), tempo, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Tema.TEXTO)
	_detalhes.draw_string(Tema.fonte("numero"), Vector2(0, 98), texto(), HORIZONTAL_ALIGNMENT_CENTER, largura, 30,
			Tema.OURO_CLARO)
	for i in _total:
		var c := Vector2(largura * 0.5 + (i - (_total - 1) * 0.5) * 36.0, 130.0)
		var vista := i < _vistas
		if vista:
			_detalhes.draw_circle(c, 10.0, ConstrutorTema.CIANO, true, -1.0, true)
		_detalhes.draw_arc(c, 11.0, 0.0, TAU, 32, ConstrutorTema.CIANO if vista else Tema.TEXTO_SUAVE, 2.0, true)
	if _pista != "":
		_detalhes.draw_multiline_string(fonte, Vector2(10, 196), _pista, HORIZONTAL_ALIGNMENT_CENTER, largura - 20.0, 21, 3,
				Tema.TEXTO_SUAVE)
