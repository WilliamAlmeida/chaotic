class_name PainelDestino
extends Control
## Coluna da região escolhida na tela "Para onde?" (MapaDestinos; docs/gui-conceito/telas-novas/para-onde.webp,
## 2026-12-22): nasce escura na borda direita e some para as ilhas. De cima para baixo: a foto do lugar, o nome e, se
## liberada, o período e o clima de agora, as espécies (as escaneadas com retrato, as outras em silhueta) e a pista de
## horário; travada, a foto apagada com o cadeado e como liberar. Layout estável: trocar de região só troca o conteúdo.

const TEXTO_TRAVADA := "Escaneie uma criatura aqui para viajar direto"
const FUNDO := Color(0.035, 0.05, 0.095, 0.95)
## Quanto do lado esquerdo da coluna é o degradê que some (px).
const DEGRADE := 110.0
const RAIO_RETRATO := 40.0
const PASSO_RETRATO := 96.0
const DESLIZE := 26.0
const DURACAO_TROCA := 0.24

var _id: StringName = &""
var _livre := false
var _especies: Array = []
var _vistas: Array[StringName] = []
var _troca: Tween
## Imagens dos vultos: o desenho só guarda o RID, então alguém precisa segurar a textura.
var _vultos: Dictionary[StringName, Texture2D] = {}

@onready var _foto: ColorRect = %Foto
@onready var _textos: Control = %Textos


func _ready() -> void:
	%Retratos.draw.connect(_desenhar_retratos)
	%Cadeado.draw.connect(func() -> void: PlacasIlhas.desenhar_cadeado(%Cadeado, %Cadeado.size * 0.5, 72.0))
	_foto.resized.connect(_ajustar_foto)
	_ajustar_foto()


## Mostra a região `id` com a situação de agora.
func mostrar(id: StringName, livre: bool, periodo: StringName, clima: StringName, scans: Array[ScanDados]) -> void:
	var trocou := id != _id
	_id = id
	_livre = livre
	_especies = RegrasViagem.ESPECIES.get(id, [])
	_vistas = RegrasViagem.vistas_na_regiao(id, scans)
	var regiao := Dados.regiao(id)
	%NomeRegiao.text = regiao.nome if regiao != null else String(id)
	var local := Dados.local(RegrasViagem.LOCAIS.get(id, &""))
	var mat := _foto.material as ShaderMaterial
	mat.set_shader_parameter(&"foto", ArteLocal.textura(local) if local != null else null)
	mat.set_shader_parameter(&"apagada", 0.0 if livre else 1.0)
	%Cadeado.visible = not livre
	%Livre.visible = livre
	%Travada.visible = not livre
	%Travada.text = texto_travada(id)
	(%IconePeriodo as IconeTempo).id = periodo
	(%IconeClima as IconeTempo).id = clima
	%NomePeriodo.text = RegrasTempo.NOMES_PERIODO.get(periodo, "")
	%NomeClima.text = String(RegrasTempo.NOMES_CLIMA.get(clima, "")).capitalize()
	%Contagem.text = "%d de %d" % [_vistas.size(), _especies.size()]
	%Pista.text = RegrasViagem.pista_horario(id, periodo, clima)
	%Retratos.queue_redraw()
	if trocou and is_inside_tree():
		_animar_troca()


## Texto principal do painel, para testes: as espécies ou como liberar.
func texto() -> String:
	return "%d de %d espécies" % [_vistas.size(), _especies.size()] if _livre else texto_travada(_id)


## Travada: onde a região fica e como liberar a viagem direta.
static func texto_travada(id: StringName) -> String:
	var onde := RegrasOrientacao.onde_fica(id)
	return TEXTO_TRAVADA if onde == "" else "Fica %s\n%s" % [onde, TEXTO_TRAVADA]


## A foto acende e os textos sobem um pouco.
func _animar_troca() -> void:
	if _troca != null:
		_troca.kill()
	_troca = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_foto.modulate.a = 0.15
	_troca.tween_property(_foto, ^"modulate:a", 1.0, DURACAO_TROCA * 1.4)
	_textos.modulate.a = 0.0
	_troca.tween_property(_textos, ^"modulate:a", 1.0, DURACAO_TROCA)
	_textos.position.x = DESLIZE
	_troca.tween_property(_textos, ^"position:x", 0.0, DURACAO_TROCA)


func _ajustar_foto() -> void:
	(_foto.material as ShaderMaterial).set_shader_parameter(&"proporcao", _foto.size.x / maxf(_foto.size.y, 1.0))


func _draw() -> void:
	var some := Color(FUNDO, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(DEGRADE, 0), Vector2(DEGRADE, size.y), Vector2(0, size.y)]),
			PackedColorArray([some, FUNDO, FUNDO, some]))
	draw_rect(Rect2(DEGRADE, 0.0, size.x - DEGRADE, size.y), FUNDO)


## Um retrato redondo por espécie da região: colorido com aro ciano se já foi escaneada lá, senão só o vulto.
func _desenhar_retratos() -> void:
	var ci := %Retratos as Control
	for i in _especies.size():
		var c := Vector2(ci.size.x * 0.5 + (i - (_especies.size() - 1) * 0.5) * PASSO_RETRATO, ci.size.y * 0.5)
		var id := StringName(_especies[i])
		var vista := _vistas.has(id)
		ci.draw_circle(c, RAIO_RETRATO, Color("#31405f"), true, -1.0, true)
		if vista:
			var foto := ArteHud.retrato(id)
			if foto != null:
				ArteHud.circulo(ci, foto, c, RAIO_RETRATO)
		elif _vulto(id) != null:
			ArteHud.circulo(ci, _vulto(id), c, RAIO_RETRATO, Color(0.05, 0.07, 0.12))
		ci.draw_arc(c, RAIO_RETRATO, 0.0, TAU, 48, ConstrutorTema.CIANO if vista else Color(Tema.TEXTO_SUAVE, 0.4),
				3.0 if vista else 2.0, true)


func _vulto(id: StringName) -> Texture2D:
	if not _vultos.has(id):
		var caminho := RetratoMonstro.caminho_assado(id, "rosto")
		_vultos[id] = load(caminho) as Texture2D if ResourceLoader.exists(caminho) else null
	return _vultos[id]
