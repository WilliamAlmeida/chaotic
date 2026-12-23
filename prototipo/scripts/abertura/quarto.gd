class_name Quarto
extends Node3D
## Quarto da abertura (cena gerada por gerar_quarto.py): alguém lê num tablet, as palavras somem da página, a tela dá
## estática e a mão encosta nela. Só anima o que é do quarto, a pedido dos eventos da cena "abertura"; as câmeras são do
## DiretorCena e a passagem para o Salão é da AberturaQuarto.

const EVENTO_SUMIR: StringName = &"sumir"
const EVENTO_COCHILAR: StringName = &"cochilar"
const EVENTO_ESTATICA: StringName = &"estatica"
const EVENTO_TOCAR: StringName = &"tocar"

## Na volta (cena "quarto_final"): a linha que não estava lá, as três piscadas e a mão que chega perto.
const EVENTO_LINHA: StringName = &"linha_nova"
const EVENTO_PISCAR: StringName = &"piscar"
const EVENTO_APROXIMAR: StringName = &"aproximar"
const LINHA_NOVA := "Alguém ainda estava lendo."
const TINTA_NOVA := Color(0.05, 0.42, 0.66)
const TEMPO_LINHA := 2.4
## Até onde a mão vai na volta (1 = encosta na tela).
const QUASE := 0.62

## A página que está sendo lida. A última palavra é a que sobra.
const TITULO := "Ecos de Aetheris"
const TEXTO := "A Rede guardava o Eco de todas as criaturas. Até que, uma noite, os nomes começaram a sumir. Ninguém percebeu. Só quem ainda estava lendo."
const TAMANHO := 46
const PIXEL := 0.00042
## Meia largura e topo (m) do texto na página e altura da linha.
const MARGEM := 0.185
const TOPO := 0.038
const LINHA := 0.027
const TINTA := Color(0.1, 0.12, 0.24)
## Segundos para todas as palavras sumirem.
const TEMPO_SUMIR := 3.4

var palavras: Array[Label3D] = []
## true = o final da história: ninguém cochila, nada some.
var de_volta := false
var linha_nova: Array[Label3D] = []

var _t := 0.0
var _sumindo := -1.0
var _sono := 0.0
var _sono_alvo := 0.0
var _estatica := 0.0
var _estatica_alvo := 0.0
var _toque := -1.0
var _escrevendo := -1.0
var _piscando := -1.0
var _cabeca_x := 0.0
var _braco: Vector3
var _antebraco: Vector3
var _chiado: AudioStreamPlayer

@onready var _tronco: Node3D = $Pessoa/Tronco
@onready var _cabeca: Node3D = $Pessoa/Tronco/Cabeca
@onready var _braco_dir: Node3D = $Pessoa/Tronco/BracoDir
@onready var _antebraco_dir: Node3D = $Pessoa/Tronco/BracoDir/Antebraco
@onready var _tela: ShaderMaterial = ($Tablet/Tela as MeshInstance3D).material_override
@onready var _luz: OmniLight3D = $Tablet/Luz


func _ready() -> void:
	_cabeca_x = _cabeca.rotation.x
	_braco = _braco_dir.rotation
	_antebraco = _antebraco_dir.rotation
	_escrever()
	_aplicar()
	_tocar_som("res://audio/sfx/abertura_quarto.ogg")


## Um plano da cena pediu alguma coisa.
func ao_evento(nome: StringName) -> void:
	match nome:
		EVENTO_SUMIR:
			_sumindo = 0.0
		EVENTO_COCHILAR:
			_sono_alvo = 1.0
		EVENTO_ESTATICA:
			_estatica_alvo = 1.0
			if _chiado == null:
				_chiado = _tocar_som("res://audio/sfx/abertura_estatica.ogg")
		EVENTO_TOCAR:
			_sono_alvo = 0.35
			_toque = 0.0
		EVENTO_LINHA:
			_escrevendo = 0.0
		EVENTO_PISCAR:
			_piscando = 0.0
		EVENTO_APROXIMAR:
			_toque = 0.0


## Quantas palavras ainda dá para ler.
func legiveis() -> int:
	return palavras.filter(func(l: Label3D) -> bool: return l.modulate.a > 0.5).size()


## Alvo dos planos: [pé, rumo] de uma parte do quarto.
func alvo(nome: StringName) -> Array:
	match nome:
		&"tablet":
			return [($Tablet as Node3D).global_position, PI]
		&"relogio":
			return [($Relogio as Node3D).global_position, 0.0]
	return [($Pessoa as Node3D).global_position, 0.0]


func _process(delta: float) -> void:
	_t += delta
	if _sumindo >= 0.0:
		_sumindo += delta / TEMPO_SUMIR
		_apagar_palavras()
	_sono = move_toward(_sono, _sono_alvo, delta * 0.6)
	_estatica = move_toward(_estatica, _estatica_alvo, delta * 1.1)
	if _toque >= 0.0:
		_toque = minf(_toque + delta / (3.2 if de_volta else 1.5), QUASE if de_volta else 1.0)
	if _escrevendo >= 0.0:
		_escrevendo += delta / TEMPO_LINHA
		for i in linha_nova.size():
			var vez := float(i) / linha_nova.size()
			linha_nova[i].modulate.a = smoothstep(vez, vez + 0.3, _escrevendo)
	if _piscando >= 0.0:
		_piscando += delta
	_aplicar()


func _aplicar() -> void:
	var respiro := sin(_t * 1.7)
	_tronco.scale = Vector3(1.0, 1.0 + 0.012 * respiro, 1.0 + 0.02 * respiro)
	# Pesca: a cabeça cai aos poucos e volta de leve.
	var pesca := _sono * (0.26 + 0.09 * sin(_t * 1.3))
	_cabeca.rotation = Vector3(_cabeca_x - pesca + 0.015 * respiro, 0.05 * sin(_t * 0.5), 0.12 * _sono)
	var pisca := fposmod(_t, 3.7) < 0.12 or _sono > 0.72 or (_sono > 0.3 and fposmod(_t, 1.3) < 0.45 * _sono + 0.2)
	$Pessoa/Tronco/Cabeca/OlhosAbertos.visible = not pisca
	$Pessoa/Tronco/Cabeca/OlhosFechados.visible = pisca
	var toque := smoothstep(0.0, 0.75, maxf(_toque, 0.0))
	# A mão direita solta a borda do tablet e vem para o meio da tela.
	_braco_dir.rotation = _braco + Vector3(0.22, 0.0, 0.0) * sin(PI * toque) + Vector3(0.06, 0.62, 0.0) * toque
	_antebraco_dir.rotation = _antebraco + Vector3(0.12, 0.35, 0.0) * toque
	var clarao := smoothstep(0.6, 1.0, maxf(_toque, 0.0))
	var apagada := 0.0
	if de_volta:
		clarao = 0.0
		# Como a lente coberta: a luz some três vezes, no ritmo do sinal da ilha.
		apagada = 0.94 if _piscando >= 0.0 and IlhaTelescopio.aceso_em(_piscando - 0.7) else 0.0
	_tela.set_shader_parameter(&"apagada", apagada)
	_tela.set_shader_parameter(&"estatica", _estatica)
	_tela.set_shader_parameter(&"olhos", smoothstep(0.75, 1.0, _estatica))
	_tela.set_shader_parameter(&"clarao", clarao)
	var tremor := 0.8 + 0.2 * sin(_t * 19.0) * sin(_t * 7.0)
	_luz.light_energy = lerpf(0.9, 1.35 * tremor, _estatica) + 5.0 * clarao
	_luz.light_energy *= 1.0 - 0.85 * apagada
	_luz.light_color = Color(0.72, 0.84, 1.0).lerp(Color(0.4, 0.85, 1.0), _estatica)


## Uma palavra por rótulo, em linhas centradas, para cada uma sumir sozinha.
func _escrever() -> void:
	var fonte := Tema.fonte("texto_negrito")
	var titulo := _rotulo(TITULO, fonte, 58)
	titulo.position = Vector3(0, 0.08, 0)
	var linhas: Array[PackedStringArray] = [PackedStringArray()]
	var largura := 0.0
	var espaco := fonte.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANHO).x * PIXEL
	for p in TEXTO.split(" "):
		var l := fonte.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANHO).x * PIXEL
		if largura + l > MARGEM * 2.0:
			linhas.append(PackedStringArray())
			largura = 0.0
		linhas[-1].append(p)
		largura += l + espaco
	if de_volta:
		linhas.append(PackedStringArray())
		linhas.append(LINHA_NOVA.split(" "))
	for i in linhas.size():
		var x := -MARGEM
		if de_volta and i == linhas.size() - 1:
			# No meio da página, longe dos polegares.
			x = -fonte.get_string_size(LINHA_NOVA, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANHO).x * PIXEL * 0.5
		for p in linhas[i]:
			var l := fonte.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANHO).x * PIXEL
			var r := _rotulo(p, fonte, TAMANHO)
			r.position = Vector3(x + l * 0.5, TOPO - LINHA * i, 0)
			if de_volta and i == linhas.size() - 1:
				r.modulate = Color(TINTA_NOVA, 0.0)
				linha_nova.append(r)
			else:
				palavras.append(r)
			x += l + espaco


func _rotulo(texto: String, fonte: Font, tamanho: int) -> Label3D:
	var r := Label3D.new()
	r.text = texto
	r.font = fonte
	r.font_size = tamanho
	r.pixel_size = PIXEL
	r.modulate = TINTA
	r.outline_size = 0
	r.double_sided = false
	$Tablet/Palavras.add_child(r)
	return r


## Somem fora de ordem (sempre a mesma); a última da página fica.
func _apagar_palavras() -> void:
	var n := palavras.size()
	for i in n - 1:
		var vez := float((i * 7 + 3) % (n - 1)) / float(n - 1)
		palavras[i].modulate.a = 1.0 - smoothstep(vez * 0.85, vez * 0.85 + 0.15, _sumindo)


func _tocar_som(caminho: String) -> AudioStreamPlayer:
	if not Som.ativo or not ResourceLoader.exists(caminho):
		return null
	var a := AudioStreamPlayer.new()
	a.stream = load(caminho) as AudioStream
	a.bus = Som.BUS_AMBIENTE
	add_child(a)
	a.play()
	return a
