class_name HudExploracao
extends Control
## Feedback do scan e da provocação NO MUNDO (playtest do Marco A, 2026-11-21: "não dá para saber quando ele vai
## usar"; hud-exploracao.md). Camada 2D sobre a cena, que só reage a sinais (Scan, Criatura) e projeta a posição das
## criaturas pela câmera: textos flutuantes ("MARCADA!", "REGISTRADO: nome", "fora da tela: não contou"),
## colchetes e contador na criatura marcada, seta na borda quando ela sai da tela, "!" quando uma criatura vai
## usar um poder, um flash e um bip curtos. Não consome entrada e não escreve em nada do jogo.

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
var _relogio := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fonte = Tema.fonte("texto_negrito")
	if _fonte == null:
		_fonte = ThemeDB.fallback_font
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
		mostrar_aviso("+ cartas de poder para o deck: %s" % ", ".join(nomes), VERDE, 34, Vector2(0.5, 0.44), 4.0)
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
		var aviso: String = "VAI USAR PODER: VIRE!" if vai_usar else "MARCADA"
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
