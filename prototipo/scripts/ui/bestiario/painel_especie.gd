class_name PainelEspecie
extends PanelContainer
## Detalhe de uma espécie no Bestiário (cena painel_especie.tscn). Só leitura; acompanha o foco da grade.
## Uma coluna estreita à direita, sem moldura (docs/gui-conceito/telas-novas/bestiario.webp, 2026-12-22): a criatura em
## 3D fica no fundo da tela (HabitatEspecie). Escaneada: nome, elementos, estado da melhor carta, os atributos dela,
## onde e quando aparece, as habilidades inatas (as registradas aparecem com nome) e a descrição. Não escaneada: "???" e
## uma pista de região.
## Layout estável (guia de interface, regra 7): os mesmos blocos, do mesmo tamanho, nos dois casos; o que falta vira
## "???" ou "?" no mesmo lugar.

const COR_VISTO := Color("#4fd27a")
const COR_DESCONHECIDO := Color("#7f8da0")
const COR_VIDA := Color("#ff6b6b")
## Linhas da faixa "onde e quando" e da faixa de habilidades (alturas das áreas desenhadas).
const ALTURA_LINHA := 34.0
const DURACAO_TROCA := 0.2

## Entrada mostrada (null antes do primeiro mostrar).
var entrada: EntradaBestiario

var _nomes_regioes := {}

@onready var _barras: Dictionary = {
	"agilidade": %Agilidade, "forca": %Forca, "mente": %Mente, "animo": %Animo,
}


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	%Vida.draw.connect(_desenhar_vida)
	%Info.draw.connect(_desenhar_info)
	%Habilidades.draw.connect(_desenhar_habilidades)
	%Vida.tooltip_text = str(Regras.AJUDA_ATRIBUTOS["energia"])


## Mostra a espécie. `nomes_regioes` = {id da região: nome mostrado}.
func mostrar(e: EntradaBestiario, nomes_regioes: Dictionary = {}) -> void:
	entrada = e
	_nomes_regioes = nomes_regioes
	var m := e.especie
	var vista := e.escaneada
	%Nome.text = m.nome if vista else "???"
	%Elementos.definir(m.elementos if vista else [])
	var estado := e.melhor.estado if vista else &""
	# Estado da melhor carta em estrelas (tooltip com o nome); sem carta, só o texto "NÃO ESCANEADA".
	# Layout estável: o rótulo guarda sempre o mesmo tamanho; escaneada, ele fica transparente e as estrelas (filhas
	# dele) aparecem no lugar.
	%Estado.text = "NÃO ESCANEADA"
	%Estado.self_modulate.a = 0.0 if vista else 1.0
	%Estado.add_theme_color_override(&"font_color", COR_DESCONHECIDO)
	%Estrelas.estado = estado
	%Cartas.text = ("%d %s" % [e.cartas, "carta" if e.cartas == 1 else "cartas"]) if vista else "Sem cartas"
	for chave: String in _barras:
		(_barras[chave] as BarraAtributoBestiario).definir(int(e.melhor.atributo(chave)) if vista else -1)
	%Descricao.text = m.descricao if vista else "Escaneie esta criatura em Teralume para registrá-la no Bestiário."
	var passiva := ""
	if vista and m.passiva_nome != "":
		passiva = "%s: %s" % [m.passiva_nome, m.passiva_descricao]
	%Passiva.text = passiva if vista else ""
	%Passiva.visible = %Passiva.text != ""
	# O bloco de texto tem altura fixa (pedido de 2026-12-22: trocar de espécie mudava o tamanho do painel); texto
	# maior rola, e cada espécie começa do topo.
	(%Rolagem as ScrollContainer).scroll_vertical = 0
	%Vida.queue_redraw()
	%Info.queue_redraw()
	%Habilidades.queue_redraw()
	# Troca de espécie: os textos reaparecem num instante (só opacidade: nada muda de lugar).
	if is_inside_tree():
		%Conteudo.modulate.a = 0.25
		create_tween().tween_property(%Conteudo, ^"modulate:a", 1.0, DURACAO_TROCA)


## Texto das três linhas de "onde e quando" (testes e captura): [onde, período do auge, clima do auge].
func linhas_info() -> PackedStringArray:
	if entrada == null:
		return PackedStringArray()
	var m := entrada.especie
	var onde: String
	if entrada.escaneada:
		onde = RegrasBestiario.lista_texto(entrada.regioes, _nomes_regioes)
	elif entrada.regiao_pista != &"":
		onde = "Pista: %s" % _nomes_regioes.get(entrada.regiao_pista, String(entrada.regiao_pista))
	else:
		onde = "???"
	var periodo := "???"
	var clima := "???"
	if entrada.escaneada:
		periodo = RegrasBestiario.lista_texto(m.periodos_favoritos, RegrasTempo.NOMES_PERIODO, true)
		clima = RegrasBestiario.lista_texto(m.climas_favoritos, RegrasTempo.NOMES_CLIMA, true)
	return PackedStringArray([onde, periodo, clima])


## Linhas das habilidades (testes e captura): [{"nome", "detalhe", "registrada"}], sempre MAX_HABILIDADES.
func linhas_habilidades() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	if entrada == null:
		return r
	var poderes := entrada.especie.poderes_assinatura
	for i: int in RegrasBestiario.MAX_HABILIDADES:
		var p: PoderDados = poderes[i] if i < poderes.size() else null
		var registrada := entrada.escaneada and p != null and entrada.poder_registrado(p)
		var nome := "—"
		var detalhe := ""
		if p == null:
			detalhe = ""
		elif registrada:
			nome = p.nome
			detalhe = "%s · Dano %d" % [PoderDados.ARQUETIPOS.get(p.arquetipo, p.arquetipo), int(p.dano_base)]
		else:
			nome = "???"
			detalhe = "Ainda não registrada" if entrada.escaneada else ""
		r.append({"nome": nome, "detalhe": detalhe, "registrada": registrada})
	return r


func _desenhar_vida() -> void:
	var ci: Control = %Vida
	var vista := entrada != null and entrada.escaneada
	var meio := ci.size.y / 2.0
	EstiloPasta.coracao(ci, Vector2(16, meio + 1), 11, COR_VIDA if vista else COR_DESCONHECIDO)
	Tema.texto(ci, Tema.fonte("texto_negrito"), Vector2(40, meio + 8), "Vida", 22, Tema.TEXTO if vista else Tema.TEXTO_SUAVE)
	var energia := 0
	if vista:
		energia = entrada.melhor.energia if entrada.melhor.energia > 0 else entrada.especie.energia
	Tema.texto(ci, Tema.fonte("numero"), Vector2(ci.size.x - 120, meio + 12), str(energia) if vista else "?", 36,
			Tema.TEXTO if vista else Tema.TEXTO_SUAVE, 120, HORIZONTAL_ALIGNMENT_RIGHT)


func _desenhar_info() -> void:
	var ci: Control = %Info
	if entrada == null:
		return
	var vista := entrada.escaneada
	var m := entrada.especie
	Tema.texto(ci, Tema.fonte("titulo"), Vector2(0, 24), "ONDE E QUANDO", 24, Tema.OURO)
	var valores := linhas_info()
	for i: int in 3:
		var y := 34.0 + i * ALTURA_LINHA
		var centro := Vector2(14, y + ALTURA_LINHA * 0.5)
		match i:
			0:
				_pino(ci, centro, Tema.OURO if vista else COR_DESCONHECIDO)
			1:
				if vista and not m.periodos_favoritos.is_empty():
					IconesTempo.periodo(ci, centro, 12.0, m.periodos_favoritos[0])
				else:
					_pontos(ci, centro)
			2:
				if vista and not m.climas_favoritos.is_empty():
					IconesTempo.clima(ci, centro, 12.0, m.climas_favoritos[0])
				else:
					_pontos(ci, centro)
		var cor_valor := Tema.TEXTO if (vista or i == 0 and entrada.regiao_pista != &"") else Tema.TEXTO_SUAVE
		Tema.texto(ci, Tema.fonte("texto"), Vector2(38, y + 25), valores[i], 22, cor_valor, ci.size.x - 38.0)


func _desenhar_habilidades() -> void:
	var ci: Control = %Habilidades
	if entrada == null:
		return
	Tema.texto(ci, Tema.fonte("titulo"), Vector2(0, 24), "HABILIDADES INATAS", 24, Tema.OURO)
	var linhas := linhas_habilidades()
	for i: int in linhas.size():
		var l: Dictionary = linhas[i]
		var y := 34.0 + i * ALTURA_LINHA
		var centro := Vector2(14, y + ALTURA_LINHA * 0.5)
		if l["registrada"]:
			Icones.chip(ci, centro, 12.0, COR_VISTO)
			Tema.visto(ci, centro, 8.0, COR_VISTO)
		else:
			Icones.chip(ci, centro, 12.0, Color(Tema.MEDIO, 0.9))
		var cor := Tema.TEXTO if l["registrada"] else Tema.TEXTO_SUAVE
		var detalhe: String = l["detalhe"]
		var largura_detalhe := Tema.fonte("texto").get_string_size(detalhe, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		Tema.texto(ci, Tema.fonte("texto_negrito"), Vector2(38, y + 25), str(l["nome"]), 22, cor, ci.size.x - 48.0 - largura_detalhe)
		Tema.texto(ci, Tema.fonte("texto"), Vector2(ci.size.x - largura_detalhe, y + 25), detalhe, 20, Tema.TEXTO_SUAVE)


## Pino de mapa (onde aparece).
static func _pino(ci: CanvasItem, c: Vector2, cor: Color) -> void:
	ci.draw_circle(c + Vector2(0, -3), 8.0, cor)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-6.5, 2), c + Vector2(6.5, 2), c + Vector2(0, 12)]), cor)
	ci.draw_circle(c + Vector2(0, -3), 3.0, Tema.CARVAO)


## Três pontos (informação desconhecida).
static func _pontos(ci: CanvasItem, c: Vector2) -> void:
	for k: int in 3:
		ci.draw_circle(c + Vector2((k - 1) * 8.0, 0), 2.5, COR_DESCONHECIDO)
