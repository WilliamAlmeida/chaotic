class_name Loadout
extends Control
## Tela "Carregamento de Combate" (cena loadout.tscn, mockup em docs/gui-conceito.md):
## 4 colunas de carta (Monstro, Equipamento, Cântico, Local) e o deck de ataques à direita
## (orçamento de 20 pontos, de 6 a 10 cartas).

## local null = sorteado na luta.
signal lutar(jogador: ConfigLutador, local: LocalDados)

const CENA_CARTA := preload("res://cenas/ui/carta.tscn")
const TIPOS := ["monstro", "equipamento", "cantico", "local"]

var config_inicial: ConfigLutador
var local_inicial: LocalDados

var _opcoes: Dictionary = {}
var _indice: Dictionary = {"monstro": 0, "equipamento": 0, "cantico": 0, "local": 0}
var _deck: Array[AtaqueDados] = []
var _cartas_ataque: Dictionary = {}

@onready var _colunas: Dictionary = {
	"monstro": %ColunaMonstro, "equipamento": %ColunaEquipamento, "cantico": %ColunaCantico, "local": %ColunaLocal,
}
@onready var _barras: Array[Control] = [%BarraDeck, %BarraRodape]


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var locais: Array = [null]
	locais.append_array(Dados.catalogo.locais)
	_opcoes = {
		"monstro": Dados.catalogo.monstros,
		"equipamento": Dados.catalogo.equipamentos,
		"cantico": Dados.catalogo.canticos,
		"local": locais,
	}
	for tipo in TIPOS:
		_colunas[tipo].mudou.connect(_mudar.bind(tipo))
	%RosaDosVentos.draw.connect(func(): _rosa_dos_ventos(%RosaDosVentos, %RosaDosVentos.size / 2.0, 34.0))
	%Linha.draw.connect(func():
		%Linha.draw_line(Vector2(0, 0), Vector2(%Linha.size.x, 0), Color(Tema.OURO, 0.35), 1.5)
		_losango(%Linha, Vector2(%Linha.size.x / 2.0, 0), 5.0, Tema.OURO))
	%FundoDeck.draw.connect(func():
		%FundoDeck.draw_style_box(Tema.caixa(Color(Tema.CARVAO, 0.7), Color(Tema.OURO, 0.45), 2, 12), Rect2(Vector2.ZERO, %FundoDeck.size)))
	%IconeDeck.draw.connect(func():
		Icones.chip(%IconeDeck, %IconeDeck.size / 2.0, 28, Tema.OURO)
		Icones.espada(%IconeDeck, %IconeDeck.size / 2.0, 18, Tema.TEXTO))
	for barra in _barras:
		barra.draw.connect(_barra_segmentada.bind(barra))
	%Ajuda.draw.connect(func():
		var c: Vector2 = %Ajuda.size / 2.0
		%Ajuda.draw_circle(c, 20, Color(Tema.CARVAO, 0.9))
		%Ajuda.draw_arc(c, 20, 0, TAU, 32, Tema.OURO, 2.0, true)
		Tema.texto(%Ajuda, Tema.fonte("titulo"), Vector2(0, 31), "?", 26, Tema.OURO_CLARO, %Ajuda.size.x, HORIZONTAL_ALIGNMENT_CENTER))
	%IconeLutar.draw.connect(func():
		Icones.simbolo_cantico(%IconeLutar, Vector2(40, 48), 26, Tema.OURO, "", 0.0)
		_rosa_dos_ventos(%IconeLutar, Vector2(40, 48), 12.0))
	%Sugerir.pressed.connect(_sugerir_deck)
	%Limpar.pressed.connect(func():
		_deck.clear()
		_atualizar())
	%Lutar.pressed.connect(_on_lutar)
	_criar_cartas_ataque()
	_aplicar_config()
	_atualizar()


func _process(_delta: float) -> void:
	for barra in _barras:
		barra.queue_redraw()


func _draw() -> void:
	# Fundo: gradiente noturno com octógonos ornamentais (o "salão" da Rede).
	var r := Rect2(Vector2.ZERO, size)
	Tema.gradiente(self, r, Color("#0c121c"), Color("#151d2b"))
	var c := size / 2.0
	for i in 6:
		draw_polyline(Icones.fechar(Icones.octogono(c + Vector2(0, 120), 220.0 + i * 140.0)), Color(Tema.OURO, 0.05), 2.0, true)
	Tema.brilho_radial(self, Vector2(size.x * 0.35, size.y * 0.55), size.y * 0.6, Color(0.25, 0.35, 0.6, 0.25), 8)


func _criar_cartas_ataque() -> void:
	var ataques: Array[AtaqueDados] = Dados.catalogo.ataques.duplicate()
	ataques.sort_custom(func(a: AtaqueDados, b: AtaqueDados):
		return a.custo < b.custo if a.custo != b.custo else a.nome < b.nome)
	for atk in ataques:
		var carta: CartaVisual = CENA_CARTA.instantiate()
		carta.custom_minimum_size = Vector2(180, 225)
		carta.interativa = true
		carta.definir("ataque", atk)
		carta.clicada.connect(func(_c: CartaVisual): _alternar_ataque(atk))
		%Grade.add_child(carta)
		_cartas_ataque[atk] = carta


# ---------------------------------------------------------------------
# Comportamento
# ---------------------------------------------------------------------

func _mudar(passo: int, tipo: String) -> void:
	_indice[tipo] = wrapi(int(_indice[tipo]) + passo, 0, (_opcoes[tipo] as Array).size())
	_atualizar()


func _escolha(tipo: String) -> Resource:
	return _opcoes[tipo][int(_indice[tipo])]


func _alternar_ataque(atk: AtaqueDados) -> void:
	if _deck.has(atk):
		_deck.erase(atk)
	else:
		_deck.append(atk)
	_atualizar()


func _custo_deck() -> int:
	var custo := 0
	for atk in _deck:
		custo += atk.custo
	return custo


func _sugerir_deck() -> void:
	_deck = Dados.deck_sugerido(_escolha("monstro"))
	_atualizar()


func _aplicar_config() -> void:
	if config_inicial == null:
		_sugerir_deck()
		return
	var escolhidos := {"monstro": config_inicial.monstro, "equipamento": config_inicial.equipamento,
		"cantico": config_inicial.cantico, "local": local_inicial}
	for tipo in TIPOS:
		_indice[tipo] = maxi(0, (_opcoes[tipo] as Array).find(escolhidos[tipo]))
	_deck = config_inicial.deck.duplicate()


func _config() -> ConfigLutador:
	var cfg := ConfigLutador.new()
	cfg.monstro = _escolha("monstro")
	cfg.equipamento = _escolha("equipamento")
	cfg.cantico = _escolha("cantico")
	cfg.deck = _deck.duplicate()
	return cfg


func _atualizar() -> void:
	var m: MonstroDados = _escolha("monstro")
	var cantico: CanticoDados = _escolha("cantico")
	var local: LocalDados = _escolha("local")
	_colunas["monstro"].mostrar(m, m.faccao.nome, m.faccao.cor.lightened(0.15))
	_colunas["equipamento"].mostrar(_escolha("equipamento"), "Revelado no início da luta", Tema.MOLDURA_EQUIPAMENTO[1])
	var bonus := "  •  +15%" if cantico.faccao == m.faccao else ""
	_colunas["cantico"].mostrar(cantico, cantico.faccao.nome + bonus, cantico.faccao.cor.lightened(0.2))
	var legenda_local := "Sorteado na luta" if local == null else "Iniciativa: " + str(Dados.ATRIBUTOS[local.iniciativa])
	_colunas["local"].mostrar(local, legenda_local, Tema.OURO)

	# Elementos do monstro + equipamento acendem os bônus nas cartas de ataque.
	var elementos := _config().elementos()
	for atk in _cartas_ataque:
		var carta: CartaVisual = _cartas_ataque[atk]
		carta.selecionada = _deck.has(atk)
		carta.elementos_dono = elementos
		carta.queue_redraw()

	var custo := _custo_deck()
	%CustoTotal.text = "%d/%d" % [custo, Dados.ORCAMENTO_DECK]
	%CustoTotal.add_theme_color_override("font_color", Tema.VERMELHO if custo > Dados.ORCAMENTO_DECK else Tema.OURO)
	%CustoRodape.text = "CUSTO DO DECK:  %d/%d" % [custo, Dados.ORCAMENTO_DECK]
	%Contagem.text = "Cartas: %d (de %d a %d)" % [_deck.size(), Dados.DECK_MIN, Dados.DECK_MAX]
	var problemas := PackedStringArray()
	if custo > Dados.ORCAMENTO_DECK:
		problemas.append("orçamento estourado")
	if _deck.size() < Dados.DECK_MIN:
		problemas.append("faltam cartas (mínimo %d)" % Dados.DECK_MIN)
	if _deck.size() > Dados.DECK_MAX:
		problemas.append("cartas demais (máximo %d)" % Dados.DECK_MAX)
	%Lutar.disabled = not problemas.is_empty()
	if problemas.is_empty():
		%Dica.text = "DICA: monstros lutam, equipamentos os fortalecem, Cânticos mudam o curso da batalha e Locais transformam o campo. Bônus elementais acesos valem para o seu monstro."
		%Dica.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	else:
		%Dica.text = "Deck inválido: " + ", ".join(problemas) + "."
		%Dica.add_theme_color_override("font_color", Color("#ff7a66"))


func _on_lutar() -> void:
	lutar.emit(_config(), _escolha("local"))


# ---------------------------------------------------------------------
# Desenhos auxiliares
# ---------------------------------------------------------------------

func _barra_segmentada(ci: Control) -> void:
	var valor := _custo_deck()
	var segmentos := Dados.ORCAMENTO_DECK
	var largura := ci.size.x / segmentos
	for i in segmentos:
		var r := Rect2(i * largura + 1, 0, largura - 2, ci.size.y)
		var cheio := i < valor
		var cor := Color("#3fa9ff") if cheio else Color(Tema.MEDIO, 0.6)
		if cheio and valor > segmentos:
			cor = Tema.VERMELHO
		ci.draw_rect(r, cor)
		if cheio:
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.4)), Color(1, 1, 1, 0.25))
	ci.draw_rect(Rect2(Vector2.ZERO, ci.size), Color(Tema.OURO, 0.5), false, 1.0)


func _rosa_dos_ventos(ci: CanvasItem, c: Vector2, r: float) -> void:
	for i in 8:
		var a := i * TAU / 8.0 - PI / 2.0
		var comprimento := r if i % 2 == 0 else r * 0.55
		var ponta := c + Vector2(cos(a), sin(a)) * comprimento
		var l1 := c + Vector2(cos(a + 0.4), sin(a + 0.4)) * r * 0.16
		var l2 := c + Vector2(cos(a - 0.4), sin(a - 0.4)) * r * 0.16
		ci.draw_colored_polygon(PackedVector2Array([ponta, l1, c]), Tema.TEXTO if i % 2 == 0 else Tema.TEXTO_SUAVE)
		ci.draw_colored_polygon(PackedVector2Array([ponta, c, l2]), Tema.MEDIO)
	ci.draw_arc(c, r * 0.72, 0, TAU, 32, Color(Tema.TEXTO_SUAVE, 0.6), 1.5, true)


func _losango(ci: CanvasItem, c: Vector2, r: float, cor: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), cor)
