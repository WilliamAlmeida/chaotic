class_name PainelRival
extends Control
## Coluna do rival escolhido na tela Rivais (TelaRivais), no visual da "Para onde?": nasce escura na borda direita e some
## para a escada. De cima para baixo: a foto do Cenário, o nome e o degrau; a criatura (retrato, nome e elementos); o
## Cenário; como ele luta e o que ajuda; e a fala dele. Ainda não encontrado na região (H1): a criatura, o Cenário e o
## estilo ficam em segredo e, no lugar da fala, a pista de onde procurar. Bloqueado: a fala diz o que falta. A situação
## não é escrita: a escada já mostra, e no vencido os filetes e o aro do retrato ficam verdes. Layout estável: trocar de
## rival só troca o conteúdo.

const SEGREDO := "???"
const FUNDO := Color(0.035, 0.05, 0.095, 0.95)
## Quanto do lado esquerdo da coluna é o degradê que some (px).
const DEGRADE := 100.0
const RAIO_RETRATO := 54.0
const DESLIZE_ENTRADA := 140.0
const DURACAO_ENTRADA := 0.4
const DESLIZE_TROCA := 26.0
const DURACAO_TROCA := 0.24

var npc: NpcDados
var situacao := EscadaNpcs.Situacao.BLOQUEADO

var _especie: MonstroDados
var _troca: Tween

@onready var _nome: Label = %NomeRival
@onready var _degrau: Label = %Degrau
@onready var _foto: ColorRect = %Foto
@onready var _textos: Control = %Textos
@onready var _retrato: Control = %Retrato
@onready var _criatura: Label = %Criatura
@onready var _elementos: ElementosPasta = %Elementos
@onready var _cenario: Label = %Cenario
@onready var _estilo: Label = %Estilo
@onready var _dica: Label = %Dica
@onready var _fala: Label = %Fala


func _ready() -> void:
	_retrato.draw.connect(_desenhar_retrato)
	_elementos.com_nome = false
	_elementos.raio_icone = 15.0
	_foto.resized.connect(_ajustar_foto)
	_ajustar_foto()


## Entrada da tela: a coluna desliza da borda direita.
func entrar() -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	modulate.a = 0.0
	tw.tween_property(self, ^"modulate:a", 1.0, DURACAO_ENTRADA * 0.6)
	_textos.position.x = DESLIZE_ENTRADA
	tw.tween_property(_textos, ^"position:x", 0.0, DURACAO_ENTRADA)


## Mostra o rival na situação dada; `requisito` é o que falta para poder desafiar ("" se nada).
func mostrar(novo: NpcDados, sit: EscadaNpcs.Situacao, requisito := "") -> void:
	var trocou := npc != null and npc != novo
	npc = novo
	situacao = sit
	var segredo := sit == EscadaNpcs.Situacao.DESCONHECIDO
	_especie = Dados.monstro(novo.monstro.especie_id) if novo.monstro != null and not segredo else null
	_nome.text = novo.nome
	_degrau.text = "Degrau %d  ·  %s" % [novo.posicao_escada, String(EscadaNpcs.NIVEIS.get(novo.nivel, novo.nivel))]
	_criatura.text = _especie.nome if _especie != null else SEGREDO
	_elementos.definir(_especie.elementos if _especie != null else [])
	var partes := novo.estilo.split(":", true, 1)
	var dica := partes[1].strip_edges() if partes.size() > 1 else ""
	_estilo.text = SEGREDO if segredo else partes[0].strip_edges()
	_dica.text = "Converse com %s para saber." % ("ela" if novo.artigo == "a" else "ele") if segredo \
			else dica.left(1).to_upper() + dica.substr(1)
	_fala.text = _texto_da_fala(requisito)
	_mostrar_cenario(segredo)
	(%Filete as ColorRect).color = Color(cor_filete(), 0.75)
	(%FaixaFala as FaixaEsmaecida).filete = cor_filete()
	_retrato.queue_redraw()
	if trocou and is_inside_tree():
		_animar_troca()


## Cor dos filetes e do aro: verde no vencido, dourada nos outros.
func cor_filete() -> Color:
	return BaseRival.COR_VENCIDO if situacao == EscadaNpcs.Situacao.VENCIDO else Tema.OURO


## Texto da fala mostrada (testes).
func texto_fala() -> String:
	return _fala.text


func _texto_da_fala(requisito: String) -> String:
	match situacao:
		EscadaNpcs.Situacao.DESCONHECIDO:
			return "%s e converse com %s antes de desafiar." % [requisito, "ela" if npc.artigo == "a" else "ele"]
		EscadaNpcs.Situacao.BLOQUEADO:
			return "Ainda não aceita o seu desafio. %s." % requisito
	return "“%s”" % npc.fala_apresentacao if npc.fala_apresentacao != "" else ""


func _mostrar_cenario(segredo: bool) -> void:
	var local := npc.local if npc.local != null else Dados.local(&"central_da_rede")
	var textura := ArteLocal.textura(local) if local != null and not segredo else null
	(_foto.material as ShaderMaterial).set_shader_parameter(&"foto", textura)
	_foto.visible = textura != null
	(%Segredo as Label).visible = segredo
	_cenario.text = SEGREDO if segredo else (local.nome if local != null else "Santuário")


## A foto acende e os textos entram da direita.
func _animar_troca() -> void:
	if _troca != null:
		_troca.kill()
	_troca = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_foto.modulate.a = 0.15
	_troca.tween_property(_foto, ^"modulate:a", 1.0, DURACAO_TROCA * 1.4)
	_textos.modulate.a = 0.0
	_troca.tween_property(_textos, ^"modulate:a", 1.0, DURACAO_TROCA)
	_textos.position.x = DESLIZE_TROCA
	_troca.tween_property(_textos, ^"position:x", 0.0, DURACAO_TROCA)


func _ajustar_foto() -> void:
	(_foto.material as ShaderMaterial).set_shader_parameter(&"proporcao", _foto.size.x / maxf(_foto.size.y, 1.0))


func _draw() -> void:
	var some := Color(FUNDO, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(DEGRADE, 0), Vector2(DEGRADE, size.y), Vector2(0, size.y)]),
			PackedColorArray([some, FUNDO, FUNDO, some]))
	draw_rect(Rect2(DEGRADE, 0.0, size.x - DEGRADE, size.y), FUNDO)


## Retrato redondo da criatura, com o aro na cor da situação; em segredo, só a interrogação.
func _desenhar_retrato() -> void:
	var c := _retrato.size * 0.5
	var cor := _especie.faccao.cor if _especie != null and _especie.faccao != null else Color("#31405f")
	_retrato.draw_circle(c, RAIO_RETRATO, cor.darkened(0.45), true, -1.0, true)
	var textura := RetratoDuelista.criatura(_especie) if _especie != null else null
	if textura != null:
		ArteHud.circulo(_retrato, textura, c, RAIO_RETRATO)
	else:
		_retrato.draw_string(Tema.fonte("titulo"), Vector2(0.0, c.y + 20.0), "?", HORIZONTAL_ALIGNMENT_CENTER,
				_retrato.size.x, 54, Tema.TEXTO_SUAVE)
	_retrato.draw_arc(c, RAIO_RETRATO, 0.0, TAU, 64, cor_filete() if _especie != null else Color(Tema.TEXTO_SUAVE, 0.4),
			3.0, true)
