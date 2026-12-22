class_name PainelEspecie
extends PanelContainer
## Detalhe de uma espécie no Bestiário (cena painel_especie.tscn). Só leitura; acompanha o foco da grade.
## Escaneada: modelo 3D vivo (só desta espécie; o resto da tela usa imagem leve), nome, elementos, estado da melhor
## carta, os atributos dela, onde e quando aparece, as habilidades inatas (as registradas aparecem com nome) e a
## descrição. Não escaneada: silhueta, "???" e uma pista de região.
## Layout estável (guia de interface, regra 7): os mesmos blocos, do mesmo tamanho, nos dois casos; o que falta vira
## "???" ou "?" no mesmo lugar.

const COR_SILHUETA := Color(0.02, 0.03, 0.05, 0.96)
const COR_VISTO := Color("#4fd27a")
const COR_DESCONHECIDO := Color("#7f8da0")
const COR_VIDA := Color("#ff6b6b")
## Linhas da faixa "onde e quando" e da faixa de habilidades (alturas das áreas desenhadas).
const ALTURA_LINHA := 38.0
const X_VALOR := 228.0

## Entrada mostrada (null antes do primeiro mostrar).
var entrada: EntradaBestiario

var _nomes_regioes := {}

@onready var _barras: Dictionary = {
	"agilidade": %Agilidade, "forca": %Forca, "mente": %Mente, "animo": %Animo,
}


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	%Imagem.texture = %Retrato3D.get_texture()
	%Retrato3D.render_target_update_mode = SubViewport.UPDATE_DISABLED
	%Palco.draw.connect(_desenhar_palco)
	%Emblema.draw.connect(_desenhar_emblema)
	%Vida.draw.connect(_desenhar_vida)
	%Info.draw.connect(_desenhar_info)
	%Habilidades.draw.connect(_desenhar_habilidades)
	# Caixa dos textos: ocupa a altura que sobra até a margem de baixo (sem vão no pé do painel).
	%Textos.add_theme_stylebox_override(&"panel", EstiloPasta.painel(Color(0.04, 0.06, 0.09, 0.7), Color(Tema.OURO_ESCURO, 0.6), 1, 8, 16, 10))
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
	# Palco: modelo 3D só para a espécie escaneada em foco; a não escaneada é uma silhueta de imagem leve.
	%Imagem.visible = vista
	%Silhueta.visible = not vista
	%Retrato3D.render_target_update_mode = SubViewport.UPDATE_ALWAYS if vista else SubViewport.UPDATE_DISABLED
	if vista:
		%Retrato3D.definir(m)
	else:
		var caminho := RetratoMonstro.caminho_assado(String(e.id), "corpo")
		%Silhueta.texture = load(caminho) as Texture2D if ResourceLoader.exists(caminho) else null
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
	%Palco.queue_redraw()
	%Emblema.queue_redraw()
	%Vida.queue_redraw()
	%Info.queue_redraw()
	%Habilidades.queue_redraw()


## Pausa o 3D (a tela foi fechada ou escondida).
func parar() -> void:
	%Retrato3D.render_target_update_mode = SubViewport.UPDATE_DISABLED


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


func _desenhar_palco() -> void:
	var ci: Control = %Palco
	var f: FaccaoDados = entrada.especie.faccao if entrada != null else null
	var viva: Color = f.cor if f != null else Tema.MEDIO
	var escura: Color = f.cor_escura if f != null else Tema.PAINEL
	var vista := entrada != null and entrada.escaneada
	Tema.gradiente(ci, Rect2(Vector2.ZERO, ci.size), escura.lerp(viva, 0.25 if vista else 0.08), Tema.CARVAO)
	Tema.brilho_radial(ci, Vector2(ci.size.x * 0.5, ci.size.y * 0.55), ci.size.x * 0.55, Color(viva, 0.22 if vista else 0.06))
	# Chão: elipse escura sob a criatura.
	ci.draw_set_transform(Vector2(ci.size.x * 0.5, ci.size.y * 0.88), 0.0, Vector2(1.0, 0.22))
	ci.draw_circle(Vector2.ZERO, ci.size.x * 0.3, Color(0, 0, 0, 0.4))
	ci.draw_set_transform(Vector2.ZERO)
	ci.draw_style_box(Tema.caixa(Color(0, 0, 0, 0), Color(viva, 0.7 if vista else 0.3), 2, 10, Color(0, 0, 0, 0), 0, false),
			Rect2(Vector2.ZERO, ci.size))


func _desenhar_emblema() -> void:
	var ci: Control = %Emblema
	if entrada == null or entrada.especie.faccao == null:
		return
	var c := ci.size / 2.0
	if entrada.escaneada:
		Icones.emblema(ci, entrada.especie.faccao, c, 30.0)
	else:
		Icones.chip(ci, c, 30.0, Color(Tema.MEDIO, 0.9))
		Tema.texto(ci, Tema.fonte("titulo"), Vector2(0, c.y + 11), "?", 30, Tema.TEXTO_SUAVE, ci.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _desenhar_vida() -> void:
	var ci: Control = %Vida
	var vista := entrada != null and entrada.escaneada
	var meio := ci.size.y / 2.0
	ci.draw_style_box(Tema.caixa(Color("#0a0f17"), Color(COR_VIDA, 0.55 if vista else 0.25), 2, 8), Rect2(Vector2.ZERO, ci.size))
	EstiloPasta.coracao(ci, Vector2(24, meio + 1), 11, COR_VIDA if vista else COR_DESCONHECIDO)
	Tema.texto(ci, Tema.fonte("texto_negrito"), Vector2(46, meio + 8), "Vida", 22, Tema.TEXTO if vista else Tema.TEXTO_SUAVE)
	var energia := 0
	if vista:
		energia = entrada.melhor.energia if entrada.melhor.energia > 0 else entrada.especie.energia
	Tema.texto(ci, Tema.fonte("numero"), Vector2(ci.size.x - 132, meio + 12), str(energia) if vista else "?", 36,
			Tema.TEXTO if vista else Tema.TEXTO_SUAVE, 120, HORIZONTAL_ALIGNMENT_RIGHT)


func _desenhar_info() -> void:
	var ci: Control = %Info
	if entrada == null:
		return
	var vista := entrada.escaneada
	var m := entrada.especie
	Tema.texto(ci, Tema.fonte("titulo"), Vector2(0, 24), "ONDE E QUANDO", 24, Tema.OURO)
	var rotulos := ["Onde aparece", "Período do auge", "Clima do auge"]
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
		Tema.texto(ci, Tema.fonte("texto_negrito"), Vector2(38, y + 27), rotulos[i], 20, Tema.OURO_CLARO if vista else Tema.TEXTO_SUAVE,
				X_VALOR - 48.0)
		var cor_valor := Tema.TEXTO if (vista or i == 0 and entrada.regiao_pista != &"") else Tema.TEXTO_SUAVE
		Tema.texto(ci, Tema.fonte("texto"), Vector2(X_VALOR, y + 27), valores[i], 21, cor_valor, ci.size.x - X_VALOR)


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
		Tema.texto(ci, Tema.fonte("texto_negrito"), Vector2(38, y + 27), str(l["nome"]), 22, cor, ci.size.x - 48.0 - largura_detalhe)
		Tema.texto(ci, Tema.fonte("texto"), Vector2(ci.size.x - largura_detalhe, y + 26), detalhe, 20, Tema.TEXTO_SUAVE)


## Pino de mapa (onde aparece).
static func _pino(ci: CanvasItem, c: Vector2, cor: Color) -> void:
	ci.draw_circle(c + Vector2(0, -3), 8.0, cor)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-6.5, 2), c + Vector2(6.5, 2), c + Vector2(0, 12)]), cor)
	ci.draw_circle(c + Vector2(0, -3), 3.0, Tema.CARVAO)


## Três pontos (informação desconhecida).
static func _pontos(ci: CanvasItem, c: Vector2) -> void:
	for k: int in 3:
		ci.draw_circle(c + Vector2((k - 1) * 8.0, 0), 2.5, COR_DESCONHECIDO)
