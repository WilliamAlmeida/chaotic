class_name HudExploracao
extends Control
## Feedback do scan e da provocação NO MUNDO (playtest do Marco A, 2026-11-21: "não dá para saber quando ele vai
## usar"; hud-exploracao.md). Camada 2D sobre a cena, que só reage a sinais (Scan, Criatura) e projeta a posição das
## criaturas pela câmera: textos flutuantes ("MARCADA!", "REGISTRADO: nome", "fora da tela: não contou"),
## colchetes e contador na criatura marcada, seta na borda quando ela sai da tela, "!" quando uma criatura vai
## usar um poder, um flash e um bip curtos. Não consome entrada e não escreve em nada do jogo.
## No mundo de Teralume (MundoTeralume) também mostra a faixa com o nome da região ao entrar numa nova e a bússola
## no topo, com os pontos cardeais, os Nós (e a distância) e a criatura marcada; dos lados da bússola, o período (com
## o anel do tempo até a virada) e o clima da região atual; sob a criatura marcada, os favoritos dela com o que vale
## agora (tempo-e-clima.md, UI Requirements).

const VERDE := Color(0.4, 1.0, 0.55)
const AMARELO := Color(1.0, 0.86, 0.3)
const CINZA := Color(0.86, 0.88, 0.92)
const VERMELHO := Color(1.0, 0.52, 0.42)

## Duração de um texto flutuante (s) e quanto ele sobe (px).
@export var duracao_texto := 1.8
@export var subida_texto := 80.0
## Margem da borda da tela para a seta e os textos de criatura fora da tela (px).
@export var margem_borda := 90.0
## Altura usada para o contorno da criatura (m, vezes a escala da espécie).
@export var altura_criatura := 2.3

var _olho: Camera3D
var _scan: Scan
var _marcada: Criatura
var _registrados := 0
var _total := 0
var _duracao_anuncio := 0.6
## Criatura -> segundos restantes do indicador "vai usar um poder".
var _preparando: Dictionary = {}
var _textos: Array[Dictionary] = []
var _flash: ColorRect
var _som: AudioStreamPlayer
var _fonte: Font
var _fonte_titulo: Font
var _relogio := 0.0
## Bússola: [{"id", "nome", "no": Node3D}] (vazio = sem bússola).
var _alvos_bussola: Array[Dictionary] = []
## Faixa da região: texto, subtítulo, cor e tempo desde o anúncio.
var _regiao_nome := ""
var _regiao_sub := ""
var _regiao_cor := Color.WHITE
var _regiao_t := 99.0

## Bússola: largura (px), altura (px), topo (px) e o campo de visão que ela cobre (graus de cada lado).
@export var largura_bussola := 620.0
@export var altura_bussola := 34.0
@export var topo_bussola := 8.0
@export var campo_bussola := 100.0
## Faixa da região: segundos aparecendo, inteira e sumindo (~3 s no total), e a altura dela (fração da tela: no
## terço de baixo, longe do visor de mira no centro).
@export var faixa_entrada := 0.3
@export var faixa_inteira := 2.0
@export var faixa_saida := 0.7
@export var faixa_altura := 0.7

## Relógio do mundo (período, clima e tempo até a virada) e a função que diz a região atual; null = sem tempo.
var _relogio_mundo: Object
var _regiao_agora: Callable = Callable()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fonte = Tema.fonte("texto_negrito")
	if _fonte == null:
		_fonte = ThemeDB.fallback_font
	_fonte_titulo = Tema.fonte("titulo")
	if _fonte_titulo == null:
		_fonte_titulo = _fonte
	_flash = ColorRect.new()
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 1, 1, 0)
	add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_som = AudioStreamPlayer.new()
	_som.stream = _criar_bip()
	_som.volume_db = -14.0
	add_child(_som)


## Liga a camada à câmera, ao Scan e às criaturas da Região (a raiz chama). duracao_anuncio = AjustesPoderes.
func ligar(camera: CameraOrbita, scan: Scan, criaturas: Array[Criatura], duracao_anuncio: float) -> void:
	_olho = camera.camera
	_scan = scan
	_duracao_anuncio = duracao_anuncio
	scan.criatura_marcada.connect(_ao_marcar)
	scan.poder_registrado.connect(_ao_registrar)
	scan.poder_ignorado.connect(_ao_ignorar)
	scan.marca_perdida.connect(_ao_perder_marca)
	scan.progresso_zerado.connect(_ao_zerar)
	scan.carta_concluida.connect(_ao_concluir)
	for c: Criatura in criaturas:
		c.estimulo_recebido.connect(_ao_estimulo)
		c.preparando_poder.connect(_ao_preparar)
		c.poder_anunciado.connect(_ao_anunciar)


## Liga a bússola do topo aos Nós do mundo: [{"id": StringName, "nome": String, "no": Node3D}].
func ligar_bussola(alvos: Array[Dictionary]) -> void:
	_alvos_bussola = alvos


## Liga o período e o clima ao relógio do mundo; `regiao_agora` devolve o id da região onde o jogador está.
func ligar_tempo(relogio: Object, regiao_agora: Callable) -> void:
	_relogio_mundo = relogio
	_regiao_agora = regiao_agora


## Texto do período e do clima mostrados agora (testes e capturas), ex.: "Noite · chuva".
func texto_tempo() -> String:
	if _relogio_mundo == null:
		return ""
	var periodo: StringName = _relogio_mundo.call(&"periodo")
	return "%s · %s" % [RegrasTempo.NOMES_PERIODO.get(periodo, ""), RegrasTempo.NOMES_CLIMA.get(_clima_agora(), "")]


## Favoritos da criatura marcada com o que vale agora: [{"texto", "vale": bool, "tipo": &"periodo"|&"clima"}].
func favoritos_marcada() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var c := criatura_marcada()
	if c == null or c.especie == null or c.relogio == null:
		return r
	var periodo: StringName = c.relogio.call(&"periodo")
	var clima: StringName = c.relogio.call(&"clima", c.regiao_clima)
	for p: StringName in c.especie.periodos_favoritos:
		r.append({"texto": String(RegrasTempo.NOMES_PERIODO.get(p, String(p))).to_lower(), "vale": p == periodo, "tipo": &"periodo"})
	for k: StringName in c.especie.climas_favoritos:
		r.append({"texto": String(RegrasTempo.NOMES_CLIMA.get(k, String(k))), "vale": k == clima, "tipo": &"clima"})
	return r


func _clima_agora() -> StringName:
	if _relogio_mundo == null:
		return &""
	var reg: StringName = _regiao_agora.call() if _regiao_agora.is_valid() else &""
	return _relogio_mundo.call(&"clima", reg)


## true com a bússola ligada.
func tem_bussola() -> bool:
	return not _alvos_bussola.is_empty()


## Mostra a faixa com o nome da região (aparece, fica e some).
func anunciar_regiao(nome: String, subtitulo: String, cor: Color) -> void:
	_regiao_nome = nome
	_regiao_sub = subtitulo
	_regiao_cor = cor
	_regiao_t = 0.0


## Nome da região na faixa enquanto ela está na tela ("" depois que sumiu).
func texto_regiao() -> String:
	return _regiao_nome if _regiao_t < faixa_entrada + faixa_inteira + faixa_saida else ""


## Itens que a bússola desenha agora: [{"rotulo": String, "x": float (px a partir do centro), "tipo": &"no" |
## &"marcada" | &"cardeal", "distancia": float}]. Os que estão fora do campo da bússola não entram.
func itens_bussola() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	if _olho == null or not _olho.is_inside_tree() or _alvos_bussola.is_empty():
		return r
	var frente: Vector3 = -_olho.global_basis.z
	var rumo: float = atan2(frente.x, -frente.z)
	var cardeais := {"N": Vector3(0, 0, -1), "L": Vector3(1, 0, 0), "S": Vector3(0, 0, 1), "O": Vector3(-1, 0, 0)}
	for nome: String in cardeais:
		var dc: Vector3 = cardeais[nome]
		_item_bussola(r, nome, atan2(dc.x, -dc.z) - rumo, &"cardeal", 0.0)
	var olho: Vector3 = _olho.global_position
	for a: Dictionary in _alvos_bussola:
		var no: Node3D = a["no"]
		if not is_instance_valid(no):
			continue
		var d: Vector3 = no.global_position - olho
		_item_bussola(r, String(a["nome"]), atan2(d.x, -d.z) - rumo, &"no", Vector2(d.x, d.z).length())
	var m: Criatura = criatura_marcada()
	if m != null and m.is_inside_tree():
		var dm: Vector3 = m.global_position - olho
		_item_bussola(r, "MARCADA", atan2(dm.x, -dm.z) - rumo, &"marcada", Vector2(dm.x, dm.z).length())
	return r


func _item_bussola(lista: Array[Dictionary], rotulo: String, angulo: float, tipo: StringName, distancia: float) -> void:
	var a: float = rad_to_deg(wrapf(angulo, -PI, PI))
	if absf(a) > campo_bussola:
		return
	lista.append({"rotulo": rotulo, "x": a / campo_bussola * largura_bussola * 0.5, "tipo": tipo, "distancia": distancia})


## Textos visíveis agora (testes e ferramentas de captura).
func textos_visiveis() -> PackedStringArray:
	var r := PackedStringArray()
	for e: Dictionary in _textos:
		r.append(String(e["texto"]))
	return r


## Criatura com o contorno de marcada (null se nenhuma).
func criatura_marcada() -> Criatura:
	return _marcada if is_instance_valid(_marcada) else null


## true enquanto o indicador "vai usar um poder" está sobre a criatura.
func avisando_poder(c: Criatura) -> bool:
	return _preparando.has(c)


## Texto flutuante sobre uma criatura (sobe e some). Os textos anteriores da mesma criatura sobem para dar lugar.
func mostrar_texto(texto: String, cor: Color, tamanho: int, c: Criatura) -> void:
	for e: Dictionary in _textos:
		if not bool(e["fixo"]) and e["criatura"] == c:
			e["desvio"] = float(e["desvio"]) + float(tamanho) + 10.0
	var pos: Vector3 = c.global_position if is_instance_valid(c) and c.is_inside_tree() else Vector3.ZERO
	_textos.append({"texto": texto, "cor": cor, "tam": tamanho, "criatura": c, "pos": pos, "fixo": false,
			"tela": Vector2.ZERO, "t": 0.0, "dur": duracao_texto, "desvio": 0.0})


## Aviso preso num ponto da tela (fração da largura e da altura), para o momento da carta nova.
func mostrar_aviso(texto: String, cor: Color, tamanho: int, tela: Vector2, duracao: float) -> void:
	_textos.append({"texto": texto, "cor": cor, "tam": tamanho, "criatura": null, "pos": Vector3.ZERO,
			"fixo": true, "tela": tela, "t": 0.0, "dur": duracao, "desvio": 0.0})


func _process(delta: float) -> void:
	_relogio += delta
	_regiao_t += delta
	for i: int in range(_textos.size() - 1, -1, -1):
		var e: Dictionary = _textos[i]
		e["t"] = float(e["t"]) + delta
		if float(e["t"]) >= float(e["dur"]):
			_textos.remove_at(i)
	for c: Variant in _preparando.keys():
		var resto: float = float(_preparando[c]) - delta
		if resto <= 0.0 or not is_instance_valid(c):
			_preparando.erase(c)
		else:
			_preparando[c] = resto
	queue_redraw()


func _ao_marcar(c: Criatura, total: int) -> void:
	_marcada = c
	_registrados = _scan.n_registrados()
	_total = total
	mostrar_texto("MARCADA!", VERDE, 46, c)
	_piscar(VERDE)
	_bip(1.0)


func _ao_registrar(poder: PoderDados, registrados: int, total: int) -> void:
	_registrados = registrados
	_total = total
	mostrar_texto("REGISTRADO: %s" % poder.nome, VERDE, 42, _criatura_do_scan())
	_piscar(VERDE)
	_bip(1.35)


func _ao_ignorar(poder: PoderDados, motivo: StringName) -> void:
	var c: Criatura = _criatura_do_scan()
	if c == null:
		return
	match motivo:
		RegrasScan.FORA_DA_TELA:
			mostrar_texto("%s fora da tela: não contou" % poder.nome, VERMELHO, 36, c)
			_piscar(VERMELHO)
		RegrasScan.JA_REGISTRADO:
			mostrar_texto("%s: já registrado" % poder.nome, CINZA, 30, c)
		_:
			mostrar_texto("marque primeiro: não contou", AMARELO, 32, c)


func _ao_perder_marca(c: Criatura) -> void:
	_marcada = null
	if is_instance_valid(c):
		mostrar_texto("marca perdida", VERMELHO, 34, c)


func _ao_zerar() -> void:
	_marcada = null
	_registrados = 0


func _ao_concluir(s: ScanDados) -> void:
	_marcada = null
	_registrados = 0
	var especie: MonstroDados = Dados.monstro(s.especie_id)
	var nome: String = especie.nome if especie != null else String(s.especie_id)
	mostrar_aviso("CARTA NOVA: %s" % nome, Tema.OURO_CLARO, 60, Vector2(0.5, 0.36), 4.0)
	if especie != null and not especie.poderes_assinatura.is_empty():
		var nomes := PackedStringArray()
		for p: PoderDados in especie.poderes_assinatura:
			nomes.append(p.nome)
		mostrar_aviso("+ cartas de habilidade para o deck: %s" % ", ".join(nomes), VERDE, 34, Vector2(0.5, 0.44), 4.0)
	_piscar(Tema.OURO)
	_bip(1.7)


func _ao_estimulo(c: Criatura, tipo: StringName, faixa: StringName) -> void:
	match faixa:
		RegrasProvocacao.INVESTIGAR:
			if tipo == Estimulo.IMPACTO_DIRETO:
				mostrar_texto("acostumou com a pedra: espere um pouco", CINZA, 30, c)
			else:
				mostrar_texto("?", CINZA, 60, c)
		RegrasProvocacao.NOTAR:
			mostrar_texto("...", CINZA, 44, c)


func _ao_preparar(c: Criatura, segundos: float) -> void:
	_preparando[c] = segundos + _duracao_anuncio


func _ao_anunciar(_poder: PoderDados, c: Criatura) -> void:
	_preparando[c] = _duracao_anuncio


func _criatura_do_scan() -> Criatura:
	if _scan == null:
		return null
	if is_instance_valid(_scan.marcada):
		return _scan.marcada
	if is_instance_valid(_scan.alvo):
		return _scan.alvo
	return criatura_marcada()


func _piscar(cor: Color) -> void:
	_flash.color = Color(cor, 0.2)
	var tw: Tween = _flash.create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 0.3)


func _bip(tom: float) -> void:
	_som.pitch_scale = tom
	_som.play()


## Bip curto gerado em código (sem arquivo de áudio): senoide de 880 Hz com queda.
func _criar_bip() -> AudioStreamWAV:
	var taxa: int = 22050
	var n: int = int(float(taxa) * 0.12)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	for i: int in n:
		var queda: float = 1.0 - float(i) / float(n)
		dados.encode_s16(i * 2, int(sin(TAU * 880.0 * float(i) / float(taxa)) * queda * 9000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = taxa
	w.data = dados
	return w


## Projeta um ponto do mundo na tela. {"pos": Vector2, "fora": bool, "dir": Vector2}: fora da tela (ou atrás da
## câmera), `pos` fica preso à margem da borda e `dir` aponta para onde a criatura está.
func _projetar(p3: Vector3) -> Dictionary:
	var tam: Vector2 = size
	var centro: Vector2 = tam * 0.5
	var atras: bool = _olho.is_position_behind(p3)
	var p: Vector2 = _olho.unproject_position(p3)
	if atras:
		p = centro - (p - centro)
	var dentro: bool = not atras and Rect2(Vector2.ZERO, tam).grow(-margem_borda * 0.4).has_point(p)
	if dentro:
		return {"pos": p, "fora": false, "dir": Vector2.ZERO}
	var d: Vector2 = p - centro
	if d.length() < 1.0:
		d = Vector2.DOWN
	var lim: Vector2 = centro - Vector2(margem_borda, margem_borda)
	var kx: float = lim.x / absf(d.x) if absf(d.x) > 0.001 else INF
	var ky: float = lim.y / absf(d.y) if absf(d.y) > 0.001 else INF
	return {"pos": centro + d * minf(kx, ky), "fora": true, "dir": d.normalized()}


func _draw() -> void:
	if _olho == null or not _olho.is_inside_tree():
		return
	if is_instance_valid(_marcada) and _marcada.is_inside_tree():
		_desenhar_marcada()
	for c: Variant in _preparando.keys():
		if is_instance_valid(c) and (c as Criatura).is_inside_tree():
			_desenhar_aviso_poder(c as Criatura)
	for e: Dictionary in _textos:
		_desenhar_texto(e)
	if not _alvos_bussola.is_empty():
		_desenhar_bussola()
	if _relogio_mundo != null:
		_desenhar_tempo()
	_desenhar_faixa_regiao()


## Período e clima da região à esquerda da bússola (o canto direito é do painel do scan): o ícone do período tem o
## anel do tempo até a virada (tempo-e-clima.md, UI Requirements: anel, não números).
func _desenhar_tempo() -> void:
	var y: float = topo_bussola + altura_bussola * 0.5
	var periodo: StringName = _relogio_mundo.call(&"periodo")
	var clima: StringName = _clima_agora()
	var fundo := Color(Tema.CARVAO, 0.78)
	var c_ico := Vector2(size.x * 0.5 - largura_bussola * 0.5 - 24.0, y)
	var p_ico := c_ico - Vector2(44.0, 0.0)
	draw_circle(p_ico, 19.0, fundo)
	var fracao: float = _relogio_mundo.call(&"fracao_periodo")
	draw_arc(p_ico, 17.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - fracao), 32, Color(Tema.OURO, 0.85), 2.5, true)
	IconesTempo.periodo(self, p_ico, 10.0, periodo)
	draw_circle(c_ico, 19.0, fundo)
	IconesTempo.clima(self, c_ico, 10.0, clima)
	var texto := texto_tempo()
	var largura: float = _fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	_texto_lateral(texto, Vector2(p_ico.x - 26.0 - largura, y + 7.0), 20, Tema.TEXTO)


func _texto_lateral(texto: String, p: Vector2, tamanho: int, cor: Color) -> void:
	draw_string_outline(_fonte, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 8, Color(0, 0, 0, 0.85))
	draw_string(_fonte, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)


func _desenhar_bussola() -> void:
	var cx: float = size.x * 0.5
	var r := Rect2(cx - largura_bussola * 0.5, topo_bussola, largura_bussola, altura_bussola)
	draw_style_box(Tema.caixa(Color(Tema.CARVAO, 0.78), Color(Tema.OURO, 0.55), 1, 6), r)
	var meio_y: float = r.position.y + r.size.y * 0.5
	# Marcas a cada 15 graus (as de 45 maiores).
	if _olho != null and _olho.is_inside_tree():
		var frente: Vector3 = -_olho.global_basis.z
		var rumo: float = rad_to_deg(atan2(frente.x, -frente.z))
		var a: float = ceilf((rumo - campo_bussola) / 15.0) * 15.0
		while a <= rumo + campo_bussola:
			var x: float = cx + (a - rumo) / campo_bussola * largura_bussola * 0.5
			var alto: float = 7.0 if int(roundf(a)) % 45 == 0 else 4.0
			draw_line(Vector2(x, r.end.y - 3.0), Vector2(x, r.end.y - 3.0 - alto), Color(Tema.TEXTO_SUAVE, 0.6), 1.5)
			a += 15.0
	draw_line(Vector2(cx, r.position.y - 2.0), Vector2(cx, r.position.y + 6.0), Tema.OURO_CLARO, 2.0)
	var itens := itens_bussola()
	# Só o Nó mais perto do centro da bússola ganha nome e distância (sem textos encavalados).
	var rotulado: Dictionary = {}
	for it: Dictionary in itens:
		if it["tipo"] == &"no" and absf(float(it["x"])) < largura_bussola * 0.22 				and (rotulado.is_empty() or absf(float(it["x"])) < absf(float(rotulado["x"]))):
			rotulado = it
	for it: Dictionary in itens:
		var x: float = cx + float(it["x"])
		var tipo: StringName = it["tipo"]
		var borda_k: float = 1.0 - smoothstep(0.75, 1.0, absf(float(it["x"])) / (largura_bussola * 0.5))
		var p := Vector2(x, meio_y)
		if tipo == &"cardeal":
			var cor: Color = Tema.OURO_CLARO if String(it["rotulo"]) == "N" else Tema.TEXTO
			_texto_centro(String(it["rotulo"]), Vector2(x, meio_y + 7.0), 20, Color(cor, borda_k))
		elif tipo == &"no":
			var lado: float = 7.0
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -lado), p + Vector2(lado, 0), p + Vector2(0, lado),
					p + Vector2(-lado, 0)]), Color(0.35, 0.88, 1.0, borda_k))
			if it == rotulado:
				var rot: String = "%s  %d m" % [String(it["rotulo"]), int(float(it["distancia"]))]
				_texto_centro(rot, Vector2(x, r.end.y + 18.0), 17, Color(0.7, 0.93, 1.0, borda_k))
		else:
			draw_circle(p, 6.5, Color(VERDE, borda_k))
			draw_arc(p, 9.0, 0.0, TAU, 16, Color(0, 0, 0, 0.7 * borda_k), 2.0)


func _desenhar_faixa_regiao() -> void:
	var total: float = faixa_entrada + faixa_inteira + faixa_saida
	if _regiao_nome == "" or _regiao_t >= total:
		return
	var a: float = 1.0
	if _regiao_t < faixa_entrada:
		a = _regiao_t / faixa_entrada
	elif _regiao_t > faixa_entrada + faixa_inteira:
		a = 1.0 - (_regiao_t - faixa_entrada - faixa_inteira) / faixa_saida
	a = clampf(a, 0.0, 1.0)
	var y: float = size.y * faixa_altura
	var largura: float = minf(size.x * 0.6, 640.0)
	var r := Rect2(size.x * 0.5 - largura * 0.5, y - 38.0, largura, 76.0)
	var meio := Color(Tema.CARVAO, 0.72 * a)
	var nada := Color(Tema.CARVAO, 0.0)
	var c := r.get_center()
	draw_polygon(PackedVector2Array([r.position, Vector2(c.x, r.position.y), Vector2(c.x, r.end.y),
			Vector2(r.position.x, r.end.y)]), PackedColorArray([nada, meio, meio, nada]))
	draw_polygon(PackedVector2Array([Vector2(c.x, r.position.y), Vector2(r.end.x, r.position.y), r.end,
			Vector2(c.x, r.end.y)]), PackedColorArray([meio, nada, nada, meio]))
	draw_line(Vector2(r.position.x + 60.0, r.position.y), Vector2(r.end.x - 60.0, r.position.y), Color(_regiao_cor, 0.8 * a), 2.0)
	draw_line(Vector2(r.position.x + 60.0, r.end.y), Vector2(r.end.x - 60.0, r.end.y), Color(_regiao_cor, 0.8 * a), 2.0)
	var tam: int = 38
	var largura_nome: float = _fonte_titulo.get_string_size(_regiao_nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var pn := Vector2(size.x * 0.5 - largura_nome * 0.5, y + 4.0)
	draw_string_outline(_fonte_titulo, pn, _regiao_nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 8, Color(0, 0, 0, 0.85 * a))
	draw_string(_fonte_titulo, pn, _regiao_nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(_regiao_cor, a))
	_texto_centro(_regiao_sub, Vector2(size.x * 0.5, y + 29.0), 18, Color(Tema.TEXTO, 0.9 * a))


func _texto_centro(texto: String, pos: Vector2, tamanho: int, cor: Color) -> void:
	var largura: float = _fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	var x: float = clampf(pos.x - largura * 0.5, 10.0, maxf(10.0, size.x - largura - 10.0))
	var p := Vector2(x, pos.y)
	draw_string_outline(_fonte, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 10, Color(0, 0, 0, 0.9 * cor.a))
	draw_string(_fonte, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)


func _desenhar_marcada() -> void:
	var escala: float = _marcada.especie.escala if _marcada.especie != null else 1.0
	var altura: float = altura_criatura * escala
	var base3: Vector3 = _marcada.global_position
	var pr: Dictionary = _projetar(base3 + Vector3.UP * altura * 0.5)
	var pos: Vector2 = pr["pos"]
	var vai_usar: bool = _preparando.has(_marcada)
	var cor: Color = VERDE
	if vai_usar and fmod(_relogio * 6.0, 1.0) < 0.5:
		cor = AMARELO
	if bool(pr["fora"]):
		var dir: Vector2 = pr["dir"]
		var perp := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([pos + dir * 26.0, pos - dir * 12.0 + perp * 20.0,
				pos - dir * 12.0 - perp * 20.0]), cor)
		var aviso: String = "VAI USAR HABILIDADE: VIRE!" if vai_usar else "MARCADA"
		_texto_centro(aviso, pos - dir * 54.0 + Vector2(0, 8), 26, cor)
		return
	var topo: Vector2 = _olho.unproject_position(base3 + Vector3.UP * altura)
	var pe: Vector2 = _olho.unproject_position(base3)
	var h: float = maxf(56.0, absf(pe.y - topo.y) * 1.15)
	var w: float = h * 0.8
	var r := Rect2(pos - Vector2(w, h) * 0.5, Vector2(w, h))
	var aba: float = minf(w, h) * 0.24
	var cantos: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var sx: Array[float] = [1.0, -1.0, -1.0, 1.0]
	var sy: Array[float] = [1.0, 1.0, -1.0, -1.0]
	for i: int in 4:
		draw_polyline(PackedVector2Array([cantos[i] + Vector2(0, sy[i] * aba), cantos[i],
				cantos[i] + Vector2(sx[i] * aba, 0)]), cor, 4.0, true)
	_texto_centro("MARCADA  %d/%d" % [_registrados, _total], Vector2(pos.x, r.end.y + 30.0), 24, cor)
	_desenhar_favoritos(Vector2(pos.x, r.end.y + 58.0))


## Favoritos da marcada sob o contador: ✓ verde no que vale agora, ✗ cinza no que falta ("vale esperar ou
## descansar"); "NO AUGE" dourado quando os dois valem.
func _desenhar_favoritos(centro: Vector2) -> void:
	var favs := favoritos_marcada()
	if favs.is_empty():
		return
	var tam: int = 20
	var larguras: Array[float] = []
	var total := 0.0
	for f: Dictionary in favs:
		var l: float = _fonte.get_string_size(String(f["texto"]), HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + 26.0
		larguras.append(l)
		total += l + 14.0
	var x: float = centro.x - total * 0.5
	for i: int in favs.size():
		var f: Dictionary = favs[i]
		var vale: bool = f["vale"]
		var cor: Color = VERDE if vale else Color(0.75, 0.78, 0.84)
		var marca := Vector2(x + 8.0, centro.y - 6.0)
		if vale:
			draw_polyline(PackedVector2Array([marca + Vector2(-6, 0), marca + Vector2(-1, 5), marca + Vector2(7, -6)]), cor, 3.0, true)
		else:
			draw_line(marca + Vector2(-5, -5), marca + Vector2(5, 5), cor, 2.5, true)
			draw_line(marca + Vector2(-5, 5), marca + Vector2(5, -5), cor, 2.5, true)
		_texto_lateral(String(f["texto"]), Vector2(x + 20.0, centro.y), tam, cor)
		x += larguras[i] + 14.0
	if _marcada != null and _marcada.estado_atual == RegrasCriatura.AUGE:
		_texto_centro("NO AUGE", Vector2(centro.x, centro.y + 26.0), 22, Tema.OURO_CLARO)


func _desenhar_aviso_poder(c: Criatura) -> void:
	var escala: float = c.especie.escala if c.especie != null else 1.0
	var pr: Dictionary = _projetar(c.global_position + Vector3.UP * (altura_criatura * escala + 1.3))
	if bool(pr["fora"]):
		return
	var pos: Vector2 = pr["pos"]
	var pulso: float = 1.0 + 0.18 * sin(_relogio * 20.0)
	var lado: float = 30.0 * pulso
	draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -lado), pos + Vector2(lado, lado * 0.8),
			pos + Vector2(-lado, lado * 0.8)]), Color(0.1, 0.08, 0.02, 0.9))
	draw_polyline(PackedVector2Array([pos + Vector2(0, -lado), pos + Vector2(lado, lado * 0.8),
			pos + Vector2(-lado, lado * 0.8), pos + Vector2(0, -lado)]), AMARELO, 4.0, true)
	_texto_centro("!", pos + Vector2(0, lado * 0.62), int(40.0 * pulso), AMARELO)


func _desenhar_texto(e: Dictionary) -> void:
	var k: float = clampf(float(e["t"]) / float(e["dur"]), 0.0, 1.0)
	var pos: Vector2
	if bool(e["fixo"]):
		var tela: Vector2 = e["tela"]
		pos = Vector2(size.x * tela.x, size.y * tela.y)
	else:
		var c: Variant = e["criatura"]
		if is_instance_valid(c) and (c as Criatura).is_inside_tree():
			var cr: Criatura = c as Criatura
			var escala: float = cr.especie.escala if cr.especie != null else 1.0
			e["pos"] = cr.global_position + Vector3.UP * (altura_criatura * escala + 0.4)
		var p3: Vector3 = e["pos"]
		var pr: Dictionary = _projetar(p3)
		pos = pr["pos"]
		if bool(pr["fora"]):
			var dir: Vector2 = pr["dir"]
			pos -= dir * 110.0
		pos.y -= subida_texto * k + float(e["desvio"])
	var alfa: float = 1.0 if k < 0.7 else 1.0 - (k - 0.7) / 0.3
	var cor: Color = e["cor"]
	_texto_centro(String(e["texto"]), pos, int(e["tam"]), Color(cor, alfa))
