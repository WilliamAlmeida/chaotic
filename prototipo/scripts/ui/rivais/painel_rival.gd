class_name PainelRival
extends VBoxContainer
## Painel do rival escolhido na tela Rivais (TelaRivais): nome e degrau; a criatura (retrato, nome e
## elementos); a foto do Cenário; como ele luta e o que ajuda; e a fala dele. Ainda não encontrado na região (H1): a
## criatura, o Cenário e o estilo ficam em segredo e, no lugar da fala, a pista de onde procurar. Bloqueado: a fala diz
## o que falta. A situação não é escrita: a escada e a moldura da TelaRivais já mostram. Layout estável: trocar de rival só troca o conteúdo.

const SEGREDO := "???"

var npc: NpcDados
var situacao := EscadaNpcs.Situacao.BLOQUEADO

var _especie: MonstroDados

@onready var _nome: Label = %NomeRival
@onready var _degrau: Label = %Degrau
@onready var _retrato: Control = %Retrato
@onready var _criatura: Label = %Criatura
@onready var _elementos: ElementosPasta = %Elementos
@onready var _cenario: Control = %Cenario
@onready var _estilo: Label = %Estilo
@onready var _dica: Label = %Dica
@onready var _fala: Label = %Fala


func _ready() -> void:
	_retrato.draw.connect(_desenhar_retrato)
	_cenario.draw.connect(_desenhar_cenario)
	_elementos.com_nome = false
	_elementos.raio_icone = 15.0


## Mostra o rival na situação dada; `requisito` é o que falta para poder desafiar ("" se nada).
func mostrar(novo: NpcDados, sit: EscadaNpcs.Situacao, requisito := "") -> void:
	npc = novo
	situacao = sit
	var segredo := sit == EscadaNpcs.Situacao.DESCONHECIDO
	_especie = Dados.monstro(novo.monstro.especie_id) if novo.monstro != null and not segredo else null
	_nome.text = novo.nome.to_upper()
	_degrau.text = "Degrau %d  ·  %s" % [novo.posicao_escada, String(EscadaNpcs.NIVEIS.get(novo.nivel, novo.nivel))]
	_criatura.text = _especie.nome if _especie != null else SEGREDO
	_elementos.definir(_especie.elementos if _especie != null else [])
	var partes := novo.estilo.split(":", true, 1)
	var dica := partes[1].strip_edges() if partes.size() > 1 else ""
	_estilo.text = SEGREDO if segredo else partes[0].strip_edges()
	_dica.text = "Converse com %s para saber." % ("ela" if novo.artigo == "a" else "ele") if segredo \
			else dica.left(1).to_upper() + dica.substr(1)
	_fala.text = _texto_da_fala(requisito)
	_retrato.queue_redraw()
	_cenario.queue_redraw()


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


func _desenhar_retrato() -> void:
	var r := Rect2(Vector2.ZERO, _retrato.size)
	var cor := _especie.faccao.cor if _especie != null and _especie.faccao != null else Tema.MEDIO
	_retrato.draw_style_box(Tema.caixa(Tema.CARVAO, Tema.OURO_ESCURO, 2, 8), r)
	Tema.gradiente(_retrato, r.grow(-3), Color(cor.darkened(0.2), 0.9), Color(cor.darkened(0.75), 0.95))
	var textura := RetratoDuelista.criatura(_especie) if _especie != null else null
	if textura != null:
		_retrato.draw_texture_rect(textura, r.grow(-3), false)
	else:
		_interrogacao(_retrato, r, 54)


func _desenhar_cenario() -> void:
	var r := Rect2(Vector2.ZERO, _cenario.size)
	var segredo := situacao == EscadaNpcs.Situacao.DESCONHECIDO
	var local := npc.local if npc != null and npc.local != null else Dados.local(&"central_da_rede")
	var textura := ArteLocal.textura(local) if local != null and not segredo else null
	if textura != null:
		ArteLocal.cobrir(_cenario, r, textura)
	else:
		Tema.gradiente(_cenario, r, Color("1b2350"), Color("0d1024"))
	var faixa := Rect2(0.0, r.size.y - 36.0, r.size.x, 36.0)
	_cenario.draw_rect(faixa, Color(0.04, 0.05, 0.1, 0.78))
	var nome := SEGREDO if segredo else (local.nome if local != null else "Santuário")
	_cenario.draw_string(Tema.fonte("texto_negrito"), Vector2(12, r.size.y - 11.0), nome, HORIZONTAL_ALIGNMENT_LEFT,
			r.size.x - 24.0, 21, Tema.TEXTO)
	if segredo:
		_interrogacao(_cenario, Rect2(r.position, r.size - Vector2(0, 36)), 60)


func _interrogacao(ci: CanvasItem, r: Rect2, tamanho: int) -> void:
	ci.draw_string(Tema.fonte("titulo"), Vector2(r.position.x, r.get_center().y + tamanho * 0.36), "?",
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, tamanho, Tema.TEXTO_SUAVE)
