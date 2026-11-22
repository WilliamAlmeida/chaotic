class_name CartaVisual
extends Control
## Carta (cena carta.tscn) desenhada em _draw conforme a "Folha de Componentes"
## (docs/gui-conceito.md): faixa de nome + selo, arte, painel de atributos, caixa de texto
## e rodapé. Estados: normal, hover, selecionada, desabilitada e recarregando.
## Se existir res://arte/cartas/<id>.png, ele substitui a arte procedural.

signal clicada(carta: CartaVisual)

const BASE_RETRATO := Vector2(280, 420)
const BASE_ATAQUE := Vector2(240, 300)
## Proporção da miniatura (só moldura e arte), usada nos slots compactos da Tela da pasta.
const BASE_MINIATURA := Vector2(280, 176)
const CENA_RETRATO := preload("res://cenas/ui/retrato_monstro.tscn")

@export_enum("monstro", "equipamento", "cantico", "local", "ataque") var tipo := "monstro"
## MonstroDados, EquipamentoDados, CanticoDados, LocalDados ou PoderDados.
## Local null = verso "Local sorteado"; Ataque null = espaço vazio da mão.
var recurso: Resource
## Os estados redesenham a carta só quando mudam.
var selecionada := false:
	set(valor):
		if valor != selecionada:
			selecionada = valor
			queue_redraw()
var desabilitada := false:
	set(valor):
		if valor != desabilitada:
			desabilitada = valor
			queue_redraw()
## 0..1; abaixo de 1 mostra o estado "recarregando".
var progresso := 1.0:
	set(valor):
		if valor != progresso:
			progresso = valor
			queue_redraw()
## Contexto da luta (acende elementos e condições): o monstro que usa a carta e o alvo.
var dono: Lutador
var alvo: Lutador
## Contexto do loadout: elementos do monstro escolhido.
var elementos_dono: Array = []
@export var interativa := false
## Miniatura: desenha só a moldura e a arte, sem os textos da carta (Equipamento e Local nos slots da pasta).
@export var miniatura := false

var _hover := false
var _pulso := 0.0
## Brilho de "carta pronta" (1 → 0), aceso por pulsar().
var _brilho_pronta := 0.0
var _retrato: RetratoMonstro
var _base := BASE_RETRATO
## Arte final (res://arte/cartas/<id>.png), resolvida em definir().
var _arte: Texture2D

## Cache de _ajustar_fonte: [texto, largura, máximo] -> tamanho.
static var _tamanhos_fonte: Dictionary = {}


func definir(novo_tipo: String, novo: Resource) -> void:
	tipo = novo_tipo
	recurso = novo
	_base = BASE_ATAQUE if tipo == "ataque" else BASE_RETRATO
	if miniatura:
		_base = BASE_MINIATURA
	_arte = null
	if recurso:
		var caminho := "res://arte/cartas/%s.png" % recurso.get("id")
		if ResourceLoader.exists(caminho):
			_arte = load(caminho)
	if recurso is MonstroDados:
		if _retrato == null:
			_retrato = CENA_RETRATO.instantiate()
			add_child(_retrato)
		_retrato.definir(recurso)
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP if interativa else Control.MOUSE_FILTER_IGNORE
	mouse_entered.connect(func(): _hover = true; queue_redraw())
	mouse_exited.connect(func(): _hover = false; queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	var botao := event as InputEventMouseButton
	if interativa and botao and botao.pressed and botao.button_index == MOUSE_BUTTON_LEFT:
		clicada.emit(self)
		accept_event()
	elif interativa and has_focus() and event.is_action_pressed(&"ui_accept"):
		# Controle/teclado (ADR-0006): A/Enter na carta focada vale o clique.
		clicada.emit(self)
		accept_event()


## Só a carta selecionada anima (brilho pulsante). O retrato 3D é uma ViewportTexture:
## ela se atualiza sozinha, sem redesenhar a carta.
func _process(delta: float) -> void:
	if selecionada:
		_pulso += delta * 3.0
		queue_redraw()
	if _brilho_pronta > 0.0:
		_brilho_pronta = maxf(0.0, _brilho_pronta - delta * 1.8)
		queue_redraw()


## Pulso de "carta pronta" (HUD da luta): a carta salta um pouco e acende um contorno dourado que some.
func pulsar() -> void:
	_brilho_pronta = 1.0
	queue_redraw()


func _draw() -> void:
	var s := minf(size.x / _base.x, size.y / _base.y)
	if _hover and interativa and not desabilitada:
		s *= 1.03
	s *= 1.0 + 0.08 * _brilho_pronta
	draw_set_transform((size - _base * s) / 2.0, 0.0, Vector2(s, s))
	if miniatura:
		_carta_miniatura()
	else:
		match tipo:
			"monstro":
				_carta_monstro()
			"equipamento":
				_carta_equipamento()
			"cantico":
				_carta_cantico()
			"local":
				_carta_local()
			"ataque":
				_carta_ataque()
	if desabilitada:
		draw_style_box(Tema.caixa(Color(0.07, 0.09, 0.13, 0.62), Color(0, 0, 0, 0), 0, 16), Rect2(Vector2.ZERO, _base))
	if progresso < 1.0:
		_sobreposicao_recarga()
	if _brilho_pronta > 0.0:
		# Em degraus: Tema.caixa guarda cada combinação de cores em cache.
		var b := snappedf(_brilho_pronta, 0.1)
		draw_style_box(Tema.caixa(Color(1, 1, 1, 0.22 * b), Color(Tema.OURO_CLARO, b), 5, 18,
			Color(Tema.OURO, 0.75 * b), 16), Rect2(Vector2(-4, -4), _base + Vector2(8, 8)))
	if has_focus():
		# Foco do controle (tela-da-pasta regra 3): contorno dourado.
		draw_style_box(Tema.caixa(Color(0, 0, 0, 0), Tema.OURO_CLARO, 5, 18), Rect2(Vector2(-5, -5), _base + Vector2(10, 10)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# =====================================================================
# Tipos de carta
# =====================================================================

func _carta_monstro() -> void:
	var m := recurso as MonstroDados
	if m == null:
		return
	var f := m.faccao
	var cor := f.cor
	var escura := f.cor_escura
	var clara := f.cor_clara
	_moldura(escura, cor, clara)
	_faixa_nome(m.nome, cor, 196)
	_selo(str(m.cargas_cantico), escura)

	var arte := Rect2(14, 62, 252, 192)
	_fundo_arte(arte, clara, cor.darkened(0.35), escura)
	if not _desenhar_arte_arquivo(arte):
		if _retrato:
			var lado := arte.size.y
			draw_texture_rect(_retrato.get_texture(), Rect2(arte.get_center() - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), false)
	if m.voa:
		_chip_texto(Vector2(arte.position.x + 6, arte.position.y + 6), "VOA", clara)
	# Chips sobre a arte: Energia (esquerda) e elementos (direita).
	_chip_valor(Vector2(arte.position.x + 6, arte.end.y - 36), "coracao", str(m.energia), Color("#ff6b6b"))
	var els := m.elementos
	for i in els.size():
		Icones.elemento(self, str(els[i]), Vector2(arte.end.x - 20 - i * 34, arte.end.y - 20), 15, true)

	var faixa := Rect2(14, 258, 252, 50)
	draw_style_box(Tema.caixa(escura.darkened(0.25), cor.darkened(0.1), 2, 6), faixa)
	var coluna := 0
	for chave in ["agilidade", "forca", "mente", "animo"]:
		var x := faixa.position.x + 6 + coluna * 62
		Icones.atributo(self, chave, Vector2(x + 15, faixa.get_center().y), 14)
		Tema.texto(self, Tema.fonte("numero"), Vector2(x + 31, faixa.get_center().y + 9), str(int(m.atributo(chave))), 24, Tema.TEXTO, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)
		coluna += 1

	_caixa_texto(Rect2(14, 312, 252, 80), m.passiva_nome if m.passiva_nome != "" else _titulo(m.passiva), m.passiva_descricao)
	_rodape("Monstro", f.marca, cor, escura)
	if selecionada:
		_fita(Rect2(), "Selecionada", cor)


func _carta_equipamento() -> void:
	var e := recurso as EquipamentoDados
	if e == null:
		return
	var escura: Color = Tema.MOLDURA_EQUIPAMENTO[0]
	var cor: Color = Tema.MOLDURA_EQUIPAMENTO[1]
	var clara: Color = Tema.MOLDURA_EQUIPAMENTO[2]
	var cor_item := e.cor
	_moldura(escura, cor, clara)
	_faixa_nome(e.nome, cor, 196)
	var el := e.elemento
	_selo("", escura)
	if el != "":
		Icones.elemento(self, el, Vector2(246, 34), 17, true, false)

	var arte := Rect2(14, 62, 252, 192)
	_fundo_arte(arte, cor_item.lightened(0.45), cor_item.darkened(0.55), escura)
	if not _desenhar_arte_arquivo(arte):
		_arte_equipamento(arte, e)

	var faixa := Rect2(14, 258, 252, 50)
	draw_style_box(Tema.caixa(escura.darkened(0.2), cor.darkened(0.2), 2, 6), faixa)
	var x := faixa.position.x + 10
	var passivo := e.bonus_atributos
	for chave in passivo:
		if Regras.ATRIBUTOS.has(chave):
			Icones.atributo(self, str(chave), Vector2(x + 15, faixa.get_center().y), 14)
			Tema.texto(self, Tema.fonte("numero"), Vector2(x + 32, faixa.get_center().y + 9), "+%d" % int(passivo[chave]), 24, Tema.TEXTO, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)
			x += 84
	if el != "":
		Icones.elemento(self, el, Vector2(x + 15, faixa.get_center().y), 14, true)
		Tema.texto(self, Tema.fonte("texto_negrito"), Vector2(x + 34, faixa.get_center().y + 6), str(Regras.ELEMENTOS[el]["nome"]), 16, Tema.TEXTO, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)

	_caixa_texto(Rect2(14, 312, 252, 80), "", e.descricao + " Fica oculto até o início da luta.")
	_rodape("Equipamento", "espada", cor, escura)
	if selecionada:
		_fita(Rect2(), "Selecionada", cor)


## Arte procedural do equipamento (brilho, ícone do modelo e estrelas), proporcional à altura da arte.
func _arte_equipamento(arte: Rect2, e: EquipamentoDados) -> void:
	var k := arte.size.y / 192.0
	var c := arte.get_center() + Vector2(0, 4) * k
	Tema.brilho_radial(self, c, 95 * k, Color(e.cor.lightened(0.6), 0.9))
	Icones.marca(self, e.modelo, c, 72 * k, e.cor.lightened(0.25))
	for p: Vector2 in [Vector2(-80, -55), Vector2(85, -40), Vector2(70, 60), Vector2(-90, 50)]:
		_estrela(c + p * k, 7 * k, Color(1, 1, 1, 0.85))


## Miniatura: moldura do tipo e a arte ocupando a carta inteira (Equipamento ou Local).
func _carta_miniatura() -> void:
	var arte := Rect2(Vector2(10, 10), _base - Vector2(20, 20))
	var e := recurso as EquipamentoDados
	var loc := recurso as LocalDados
	if e != null:
		var escura: Color = Tema.MOLDURA_EQUIPAMENTO[0]
		_moldura(escura, Tema.MOLDURA_EQUIPAMENTO[1], Tema.MOLDURA_EQUIPAMENTO[2])
		_fundo_arte(arte, e.cor.lightened(0.45), e.cor.darkened(0.55), escura)
		if not _desenhar_arte_arquivo(arte):
			_arte_equipamento(arte, e)
		if e.elemento != "":
			Icones.elemento(self, e.elemento, Vector2(arte.end.x - 24, arte.position.y + 24), 17, true)
	elif loc != null:
		var escura: Color = Tema.MOLDURA_LOCAL[0]
		_moldura(escura, Tema.MOLDURA_LOCAL[1], Tema.MOLDURA_LOCAL[2])
		draw_style_box(Tema.caixa(escura, Color(0, 0, 0, 0.9), 2, 6), arte)
		if not _desenhar_arte_arquivo(arte):
			_paisagem(arte.grow(-2), loc)
	else:
		_carta_vazia()


func _carta_cantico() -> void:
	var c := recurso as CanticoDados
	if c == null:
		return
	var f := c.faccao
	var cor := f.cor
	var escura := f.cor_escura
	var clara := f.cor_clara
	_moldura(escura, cor, clara)
	_faixa_nome(c.nome, cor, 196)
	_selo("1", escura)

	var arte := Rect2(14, 62, 252, 192)
	_fundo_arte(arte, escura.lightened(0.15), Color("#07070f"), escura)
	if not _desenhar_arte_arquivo(arte):
		var centro := arte.get_center()
		Tema.brilho_radial(self, centro, 110, Color(cor, 0.9))
		# Pauta musical ondulando atrás do símbolo.
		for linha in 5:
			var pts := PackedVector2Array()
			for k in 26:
				var x := arte.position.x + 4 + (arte.size.x - 8) * k / 25.0
				pts.append(Vector2(x, centro.y - 30 + linha * 15 + sin(k * 0.45 + _pulso * 0.3) * 8))
			draw_polyline(pts, Color(clara, 0.35), 1.5, true)
		Icones.simbolo_cantico(self, centro, 62, cor, "nota", 0.8)

	var faixa := Rect2(14, 258, 252, 50)
	draw_style_box(Tema.caixa(escura.darkened(0.25), cor.darkened(0.1), 2, 6), faixa)
	var tipo_c := c.tipo
	var nomes := {"cura": "Cura", "dano": "Dano", "escudo": "Escudo"}
	var icone := {"cura": "animo", "dano": "forca", "escudo": "mente"}
	Icones.atributo(self, str(icone.get(tipo_c, "mente")), Vector2(faixa.position.x + 22, faixa.get_center().y), 14)
	Tema.texto(self, Tema.fonte("texto_negrito"), Vector2(faixa.position.x + 42, faixa.get_center().y + 7), str(nomes.get(tipo_c, tipo_c)), 18, Tema.TEXTO, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)
	Tema.texto(self, Tema.fonte("numero"), Vector2(faixa.position.x + 112, faixa.get_center().y + 10), str(int(c.valor)), 28, Tema.OURO_CLARO, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)
	Icones.emblema(self, f, Vector2(faixa.end.x - 22, faixa.get_center().y), 16)

	_caixa_texto(Rect2(14, 312, 252, 80), "", "%s Monstro da mesma facção: +15%%." % c.descricao)
	_rodape("Cântico", "nota", cor, escura)
	if selecionada:
		_fita(Rect2(), "Selecionada", cor)


func _carta_local() -> void:
	var escura: Color = Tema.MOLDURA_LOCAL[0]
	var cor: Color = Tema.MOLDURA_LOCAL[1]
	var clara: Color = Tema.MOLDURA_LOCAL[2]
	var loc := recurso as LocalDados
	if loc == null:
		_verso_carta()
		return
	_moldura(escura, cor, clara)
	_faixa_nome(loc.nome, cor, 196)
	_selo("", escura)
	var attr := loc.iniciativa
	Icones.atributo(self, attr, Vector2(246, 34), 15, false)

	var arte := Rect2(14, 62, 252, 192)
	draw_style_box(Tema.caixa(escura, Color(0, 0, 0, 0.9), 2, 6), arte)
	if not _desenhar_arte_arquivo(arte):
		_paisagem(arte.grow(-2), loc)

	var faixa := Rect2(14, 258, 252, 50)
	draw_style_box(Tema.caixa(escura.darkened(0.2), cor.darkened(0.25), 2, 6), faixa)
	Icones.atributo(self, attr, Vector2(faixa.position.x + 20, faixa.get_center().y), 14)
	Tema.texto(self, Tema.fonte("texto_negrito"), Vector2(faixa.position.x + 38, faixa.get_center().y + 6), "Iniciativa", 15, Tema.TEXTO, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)
	var x := faixa.position.x + 128
	for el in loc.modificadores:
		Icones.elemento(self, el, Vector2(x, faixa.get_center().y), 13, true)
		Tema.texto(self, Tema.fonte("numero"), Vector2(x + 15, faixa.get_center().y + 8), "+%d" % loc.modificadores[el], 20, Tema.TEXTO, -1, HORIZONTAL_ALIGNMENT_LEFT, 3)
		x += 52
	var perigos := PackedStringArray()
	for p in loc.resumo_arena().get("perigos", []):
		var nome_p: String = {"lava": "lava", "agua": "água", "mato": "capim alto (esconde)", "nevoa": "névoa (esconde)"}.get(str(p["tipo"]), str(p["tipo"]))
		if not perigos.has(nome_p):
			perigos.append(nome_p)
	if loc.vento:
		perigos.append("vento")
	var extra := "" if perigos.is_empty() else " Perigos: %s." % ", ".join(perigos)
	_caixa_texto(Rect2(14, 312, 252, 80), "", loc.descricao + extra)
	_rodape("Local", "castelo", cor, escura)
	if selecionada:
		_fita(Rect2(), "Selecionada", cor)


func _verso_carta() -> void:
	var escura := Color("#101826")
	var cor := Tema.OURO
	_moldura(escura, cor, Tema.OURO_CLARO)
	var r := Rect2(Vector2.ZERO, _base).grow(-14)
	Tema.gradiente(self, r, Color("#1c2a44"), Color("#0b111c"))
	for i in 4:
		draw_polyline(Icones.fechar(Icones.octogono(r.get_center(), 40.0 + i * 28.0)), Color(cor, 0.18 - i * 0.03), 2.0, true)
	Icones.simbolo_cantico(self, r.get_center() + Vector2(0, -20), 70, cor, "interrogacao", 0.7)
	Tema.texto(self, Tema.fonte("titulo"), Vector2(14, 330), "Local Sorteado", 22, Tema.OURO_CLARO, 252, HORIZONTAL_ALIGNMENT_CENTER, 4)
	draw_multiline_string(Tema.fonte("texto"), Vector2(30, 360), "O cenário é sorteado entre as cartas de Local no início da luta.", HORIZONTAL_ALIGNMENT_CENTER, 220, 14, 3, Tema.TEXTO_SUAVE)


func _carta_ataque() -> void:
	var atk := recurso as PoderDados
	if atk == null:
		_carta_vazia()
		return
	var el := atk.elemento_principal()
	var escura: Color = Regras.ELEMENTOS[el]["escura"] if el != "" else Tema.MOLDURA_NEUTRA[0]
	var cor: Color = Regras.ELEMENTOS[el]["cor"] if el != "" else Tema.MOLDURA_NEUTRA[1]
	var clara: Color = Regras.ELEMENTOS[el]["clara"] if el != "" else Tema.MOLDURA_NEUTRA[2]
	_moldura(escura, cor, clara)
	_faixa_nome(atk.nome, cor, 166, Rect2(10, 10, 220, 38))
	_selo(str(atk.custo), escura, Vector2(210, 30), 21)

	var arte := Rect2(12, 52, 216, 118)
	_fundo_arte(arte, clara, cor.darkened(0.45), escura)
	if not _desenhar_arte_arquivo(arte):
		var c := arte.get_center() + Vector2(0, -6)
		Tema.brilho_radial(self, c, 70, Color(1, 1, 1, 0.7))
		_glifo_arquetipo(atk.arquetipo, c, 36, Color(1, 1, 1, 0.95))
	_chip_valor(Vector2(arte.position.x + 5, arte.end.y - 34), "espada", str(int(atk.dano_base)), Color("#e6e6e6"))
	var bonus := atk.bonus_elemento
	var bx := arte.end.x - 18
	for b in bonus:
		var aceso := _tem_elemento(str(b))
		Tema.texto(self, Tema.fonte("numero"), Vector2(bx - 44, arte.end.y - 9), "+%d" % int(bonus[b]), 20, Tema.TEXTO if aceso else Tema.TEXTO_SUAVE, 28, HORIZONTAL_ALIGNMENT_RIGHT, 3)
		Icones.elemento(self, str(b), Vector2(bx, arte.end.y - 16), 13, aceso)
		bx -= 66

	var caixa := Rect2(12, 174, 216, 90)
	draw_style_box(Tema.caixa(Tema.PERGAMINHO, escura.lightened(0.1), 2, 6), caixa)
	var linha := "%s  ·  Dano %d" % [PoderDados.ARQUETIPOS.get(atk.arquetipo, ""), int(atk.dano_base)]
	Tema.texto(self, Tema.fonte("texto_negrito"), caixa.position + Vector2(8, 19), linha, 13, Tema.TEXTO_ESCURO, caixa.size.x - 16)
	var cond := atk.condicao
	var texto_cond := "" if cond == null else cond.descrever_para_jogador(cantico_habilitado())
	if texto_cond == "":
		texto_cond = "Sem efeito extra."
		cond = null
	var cor_cond := Tema.TEXTO_ESCURO
	if cond != null and dono != null and alvo != null:
		var ativa := cond.avaliar(dono, alvo)
		texto_cond = ("ATIVA: " if ativa else "inativa: ") + texto_cond
		cor_cond = Tema.VERDE_ATIVO if ativa else Color("#8a8070")
	draw_multiline_string(Tema.fonte("texto"), caixa.position + Vector2(8, 38), texto_cond, HORIZONTAL_ALIGNMENT_LEFT, caixa.size.x - 16, 12, 4, cor_cond)
	_rodape("Ataque", "", cor, escura, 300.0)
	if selecionada:
		_fita(Rect2(), "Selecionada", cor)


## Cântico ligado nos AjustesCombate (false no MVP, A4): esconde o texto das condições que dependem dele.
static func cantico_habilitado() -> bool:
	var aj := Dados.ajustes(&"combate") as AjustesCombate
	return aj != null and aj.cantico_habilitado


func _carta_vazia() -> void:
	draw_style_box(Tema.caixa(Color(Tema.CARVAO, 0.6), Color(Tema.MEDIO, 0.7), 3, 16), Rect2(Vector2.ZERO, _base))
	if progresso >= 1.0:
		Tema.texto(self, Tema.fonte("titulo"), Vector2(0, _base.y / 2.0), "—", 30, Tema.TEXTO_SUAVE, _base.x, HORIZONTAL_ALIGNMENT_CENTER)


# =====================================================================
# Partes da carta
# =====================================================================

func _moldura(escura: Color, cor: Color, clara: Color) -> void:
	var r := Rect2(Vector2.ZERO, _base)
	var brilho := Color(0, 0, 0, 0)
	var tamanho_brilho := 0
	if selecionada:
		brilho = Color(clara.lerp(cor, 0.3), 0.55 + 0.3 * sin(_pulso))
		tamanho_brilho = 20
	elif _hover and interativa and not desabilitada:
		brilho = Color(clara, 0.35)
		tamanho_brilho = 10
	draw_style_box(Tema.caixa(escura, cor, 5, 16, brilho, tamanho_brilho), r)
	Tema.gradiente(self, r.grow(-9), Color(cor, 0.22), Color(0, 0, 0, 0.3))
	var linha := Tema.caixa(Color(0, 0, 0, 0), Color(Tema.OURO, 0.7), 1, 12, Color(0, 0, 0, 0), 0, false)
	draw_style_box(linha, r.grow(-7))


func _faixa_nome(nome: String, cor: Color, largura_texto: float, r := Rect2(12, 12, 256, 44)) -> void:
	draw_style_box(Tema.caixa(Tema.PERGAMINHO, cor.darkened(0.25), 2, 6), r)
	Tema.gradiente(self, Rect2(r.position + Vector2(2, r.size.y * 0.55), Vector2(r.size.x - 4, r.size.y * 0.45 - 2)),
		Color(Tema.PERGAMINHO_ESCURO, 0.0), Color(Tema.PERGAMINHO_ESCURO, 0.9))
	var f := Tema.fonte("titulo")
	var tamanho := _ajustar_fonte(nome, f, largura_texto, int(r.size.y * 0.45), 11)
	Tema.texto(self, f, Vector2(r.position.x + 10, r.position.y + r.size.y * 0.5 + tamanho * 0.36), nome, tamanho, Tema.TEXTO_ESCURO, largura_texto)


func _selo(texto: String, fundo: Color, c := Vector2(246, 34), r := 24.0) -> void:
	draw_circle(c, r + 3, Icones.CONTORNO)
	draw_circle(c, r, Tema.OURO)
	draw_circle(c, r - 4, fundo)
	draw_arc(c, r - 6, PI * 1.1, PI * 1.9, 12, Color(1, 1, 1, 0.25), 2.0, true)
	if texto != "":
		Tema.texto(self, Tema.fonte("numero"), c + Vector2(-r, r * 0.42), texto, int(r * 1.25), Tema.TEXTO, r * 2, HORIZONTAL_ALIGNMENT_CENTER, 3)


func _fundo_arte(r: Rect2, topo: Color, base: Color, borda: Color) -> void:
	draw_style_box(Tema.caixa(borda, Color(0, 0, 0, 0.9), 2, 6), r)
	var interno := r.grow(-2)
	Tema.gradiente(self, interno, topo, base)
	# Linhas de velocidade estilo mangá saindo do centro.
	var c := interno.get_center()
	var alcance := minf(interno.size.x, interno.size.y) * 0.5
	for i in 24:
		var a := i * TAU / 24.0 + 0.1
		var d := Vector2(cos(a), sin(a))
		draw_line(c + d * alcance * 0.35, c + d * alcance * 0.98, Color(1, 1, 1, 0.12), 2.0, true)


func _desenhar_arte_arquivo(r: Rect2) -> bool:
	if _arte == null:
		return false
	draw_texture_rect(_arte, r.grow(-2), false)
	return true


func _caixa_texto(r: Rect2, titulo: String, corpo: String) -> void:
	draw_style_box(Tema.caixa(Tema.PERGAMINHO, Tema.PERGAMINHO_ESCURO.darkened(0.3), 2, 6), r)
	var y := r.position.y + 18
	if titulo != "":
		Tema.texto(self, Tema.fonte("texto_negrito"), Vector2(r.position.x + 9, y), titulo, 14, Tema.TEXTO_ESCURO, r.size.x - 18)
		y += 16
	var linhas := 4 if titulo == "" else 3
	draw_multiline_string(Tema.fonte("texto"), Vector2(r.position.x + 9, y), corpo, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 18, 13, linhas, Tema.TEXTO_ESCURO)


func _rodape(nome_tipo: String, marca: String, cor: Color, escura: Color, altura_carta := 420.0) -> void:
	var y := altura_carta - 30.0
	var r := Rect2(14, y, _base.x - 28, 20)
	draw_style_box(Tema.caixa(Color(escura.darkened(0.4), 0.9), Color(cor, 0.6), 1, 4), r)
	Tema.texto(self, Tema.fonte("titulo"), Vector2(r.position.x, r.position.y + 15), nome_tipo, 13, Tema.OURO_CLARO, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 2)
	if marca != "":
		Icones.marca(self, marca, Vector2(r.position.x + 13, r.get_center().y), 8, cor.lightened(0.3))
		Icones.marca(self, marca, Vector2(r.end.x - 13, r.get_center().y), 8, cor.lightened(0.3))


func _fita(_arte: Rect2, texto: String, cor: Color) -> void:
	var r := Rect2(10, _base.y - 34, _base.x - 20, 26)
	draw_rect(r, Color(cor.darkened(0.55), 0.92))
	draw_line(r.position, Vector2(r.end.x, r.position.y), Tema.OURO, 1.5)
	Tema.texto(self, Tema.fonte("titulo"), Vector2(r.position.x, r.position.y + 16), texto, 14, Tema.OURO_CLARO, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 2)


func _chip_valor(pos: Vector2, icone: String, valor: String, cor_icone: Color) -> void:
	var r := Rect2(pos, Vector2(70, 30))
	draw_style_box(Tema.caixa(Color(Tema.CARVAO, 0.88), Tema.OURO, 2, 6), r)
	var c := Vector2(r.position.x + 15, r.get_center().y)
	if icone == "coracao":
		draw_circle(c + Vector2(-4, -3), 5.5, cor_icone)
		draw_circle(c + Vector2(4, -3), 5.5, cor_icone)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-9.5, -1), c + Vector2(9.5, -1), c + Vector2(0, 9)]), cor_icone)
	else:
		Icones.marca(self, icone, c, 10, cor_icone)
	Tema.texto(self, Tema.fonte("numero"), Vector2(r.position.x + 28, r.get_center().y + 9), valor, 24, Tema.TEXTO, 40, HORIZONTAL_ALIGNMENT_LEFT, 3)


func _chip_texto(pos: Vector2, texto: String, cor: Color) -> void:
	var r := Rect2(pos, Vector2(58, 26))
	draw_style_box(Tema.caixa(Color(Tema.CARVAO, 0.88), Tema.OURO, 2, 6), r)
	Tema.texto(self, Tema.fonte("titulo"), Vector2(r.position.x, r.position.y + 19), texto, 15, cor, r.size.x, HORIZONTAL_ALIGNMENT_CENTER, 2)


func _estrela(c: Vector2, r: float, cor: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.25, -r * 0.25), c + Vector2(r, 0),
		c + Vector2(r * 0.25, r * 0.25), c + Vector2(0, r), c + Vector2(-r * 0.25, r * 0.25), c + Vector2(-r, 0), c + Vector2(-r * 0.25, -r * 0.25)]), cor)


func _glifo_arquetipo(arquetipo: String, c: Vector2, r: float, cor: Color) -> void:
	Icones.arquetipo(self, arquetipo, c, r, cor)


func _paisagem(r: Rect2, loc: LocalDados) -> void:
	var topo := loc.cor_ceu_topo
	var horizonte := loc.cor_ceu_horizonte
	var chao := loc.cor_chao
	var resumo := loc.resumo_arena()
	var linha_horizonte := r.position.y + r.size.y * 0.52
	Tema.gradiente(self, Rect2(r.position, Vector2(r.size.x, linha_horizonte - r.position.y)), topo, horizonte)
	Tema.brilho_radial(self, Vector2(r.position.x + r.size.x * 0.72, linha_horizonte - 22), 46, Color(horizonte.lightened(0.6), 0.9))
	# Montanhas ao fundo.
	var montanhas := PackedVector2Array([Vector2(r.position.x, linha_horizonte)])
	for i in 9:
		var x := r.position.x + r.size.x * i / 8.0
		montanhas.append(Vector2(x, linha_horizonte - 12 - 22 * absf(sin(i * 1.9 + 0.5))))
	montanhas.append(Vector2(r.end.x, linha_horizonte))
	draw_colored_polygon(montanhas, horizonte.darkened(0.4))
	Tema.gradiente(self, Rect2(r.position.x, linha_horizonte, r.size.x, r.end.y - linha_horizonte), chao.lightened(0.2), chao.darkened(0.35))
	# A arena vista de cima, achatada em perspectiva.
	var centro := Vector2(r.get_center().x, linha_horizonte + (r.end.y - linha_horizonte) * 0.5)
	var rx := r.size.x * 0.44
	var ry := (r.end.y - linha_horizonte) * 0.42
	_elipse(centro, rx, ry, chao.lightened(0.3))
	_elipse_contorno(centro, rx, ry, Color(Tema.OURO, 0.6))
	for p in resumo.get("perigos", []):
		var pos: Vector2 = centro + Vector2(p["posicao"].x / 20.0 * rx, p["posicao"].y / 20.0 * ry)
		var cor_p: Color = {"lava": Color("#ff6a1f"), "agua": Color("#3f9bff"), "mato": Color("#4f9a3a"), "nevoa": Color(1, 1, 1, 0.55)}.get(str(p["tipo"]), Color("#3f9bff"))
		_elipse(pos, float(p["raio"]) / 20.0 * rx, float(p["raio"]) / 20.0 * ry, cor_p)
	for o in resumo.get("obstaculos", []):
		var base: Vector2 = centro + Vector2(o["posicao"].x / 20.0 * rx, o["posicao"].y / 20.0 * ry)
		var largura := float(o["raio"]) / 20.0 * rx * 1.6
		var altura := float(o["altura"]) * 5.0
		match o["estilo"]:
			"arvore":
				draw_rect(Rect2(base - Vector2(largura * 0.2, altura * 0.6), Vector2(largura * 0.4, altura * 0.6)), Color("#5a3a20"))
				draw_circle(base - Vector2(0, altura * 0.75), largura * 1.2, Color("#2f7a3a"))
			"pilar":
				draw_rect(Rect2(base - Vector2(largura * 0.5, altura), Vector2(largura, altura)), Color("#e6e2d6"))
				draw_rect(Rect2(base - Vector2(largura * 0.75, altura + 3), Vector2(largura * 1.5, 4)), Color("#f4f0e6"))
			_:
				draw_colored_polygon(PackedVector2Array([base + Vector2(-largura, 0), base + Vector2(-largura * 0.35, -altura),
					base + Vector2(largura * 0.4, -altura * 0.8), base + Vector2(largura, 0)]), chao.lightened(0.4))
	if loc.vento:
		for i in 3:
			var pts := PackedVector2Array()
			for k in 16:
				var x := r.position.x + 20 + k * 12
				pts.append(Vector2(x, r.position.y + 28 + i * 18 + sin(k * 0.8 + i) * 4))
			draw_polyline(pts, Color(1, 1, 1, 0.55), 2.0, true)


func _elipse(c: Vector2, rx: float, ry: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var a := i * TAU / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, cor)


func _elipse_contorno(c: Vector2, rx: float, ry: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := i * TAU / 32.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, cor, 2.0, true)


func _sobreposicao_recarga() -> void:
	draw_style_box(Tema.caixa(Color(0.03, 0.04, 0.07, 0.68), Color(0, 0, 0, 0), 0, 16), Rect2(Vector2.ZERO, _base))
	var c := Vector2(_base.x / 2.0, _base.y * 0.38)
	var r := minf(_base.x, _base.y) * 0.2
	draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.15), r * 0.22, true)
	draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * progresso, 48, Color("#7fd3ff"), r * 0.22, true)
	for i in 12:
		var a := i * TAU / 12.0
		draw_line(c + Vector2(cos(a), sin(a)) * r * 0.78, c + Vector2(cos(a), sin(a)) * r * 1.22, Color(0, 0, 0, 0.5), 2.0)
	Tema.texto(self, Tema.fonte("texto_negrito"), Vector2(0, c.y + r * 1.9), "Recarregando...", 18, Tema.TEXTO, _base.x, HORIZONTAL_ALIGNMENT_CENTER, 4)


# =====================================================================
# Utilitários
# =====================================================================

func _tem_elemento(el: String) -> bool:
	if dono != null:
		return dono.elementos.has(el)
	if not elementos_dono.is_empty():
		return elementos_dono.has(el)
	return true


func _ajustar_fonte(texto: String, f: Font, largura: float, maximo: int, minimo: int) -> int:
	var chave := [texto, largura, maximo]
	if _tamanhos_fonte.has(chave):
		return _tamanhos_fonte[chave]
	var tamanho := maximo
	while tamanho > minimo and f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > largura:
		tamanho -= 1
	_tamanhos_fonte[chave] = tamanho
	return tamanho


func _titulo(identificador: String) -> String:
	var partes := identificador.split("_")
	var saida := PackedStringArray()
	for p in partes:
		if p.length() > 2 or saida.is_empty():
			saida.append(p.capitalize())
		else:
			saida.append(p)
	return " ".join(saida)
