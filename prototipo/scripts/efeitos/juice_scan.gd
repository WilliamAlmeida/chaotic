class_name JuiceScan
extends Control
## Game feel do scan (etapa 1 do juice; números em AjustesJuice). Camada 2D sobre o HUD da Região que só lê os sinais
## do Scan, como o EfeitoScanner (ADR-0005: apresentação, não muda nada no jogo):
## - marcando: a lente fecha (CameraOrbita.fov_extra) e uma vinheta escurece as bordas conforme a barra enche;
## - marcada: a vinheta fica leve enquanto se espera os poderes;
## - marcar e registrar um poder: um soco curto de FOV;
## - carta concluída: pausa de impacto, flash, soco de FOV e a carta nasce na criatura, gira até o meio da tela, para
##   um instante (com o selo "+ MELHOR" se for uma versão melhor da espécie) e voa para o Acervo no canto. Carta
##   repetida: só um flash e uma pausa fracos, sem carta.
## A pausa de impacto mexe em Engine.time_scale e é desligada em headless (os testes aceleram o relógio).

const CENA_CARTA := preload("res://cenas/ui/carta.tscn")
const OURO := Color("#ffd27a")
const CODIGO_VINHETA := "shader_type canvas_item;
uniform float forca = 0.0;
uniform vec4 cor : source_color = vec4(0.0, 0.05, 0.08, 1.0);
void fragment() {
	vec2 d = (UV - vec2(0.5)) * vec2(1.25, 1.0);
	float a = smoothstep(0.22, 0.75, length(d)) * forca;
	COLOR = vec4(cor.rgb, a);
}"

var ajustes: AjustesJuice
## Mede o tempo pelo relógio do sistema (RelogioReal), imune à pausa de impacto; false = pelo delta (testes).
var usar_relogio_real := true
var _relogio := RelogioReal.new()
var scan: Scan
var camera: CameraOrbita

var _vinheta: ColorRect
var _mat_vinheta: ShaderMaterial
var _flash: ColorRect
var _forca_vinheta := 0.0
var _fechar := 0.0
var _soco := 0.0
var _soco_taxa := 0.0
var _pausa_id := 0
var _em_pausa := false
## Cartas voando agora (testes e capturas).
var _cartas: Array[CartaVisual] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ajustes == null:
		ajustes = AjustesJuice.padrao()
	_vinheta = ColorRect.new()
	_vinheta.name = "Vinheta"
	_vinheta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = CODIGO_VINHETA
	_mat_vinheta = ShaderMaterial.new()
	_mat_vinheta.shader = sh
	_vinheta.material = _mat_vinheta
	add_child(_vinheta)
	_vinheta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash = ColorRect.new()
	_flash.name = "Flash"
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 1, 1, 0)
	add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tree_exiting.connect(_restaurar)


## Liga ao Scan e à câmera (a Região chama em _configurar_scan).
func ligar(p_scan: Scan, p_camera: CameraOrbita) -> void:
	scan = p_scan
	camera = p_camera
	if not scan.criatura_marcada.is_connected(_ao_marcar):
		scan.criatura_marcada.connect(_ao_marcar)
		scan.poder_registrado.connect(_ao_registrar)
		scan.carta_concluida.connect(_ao_concluir)


## Força atual da vinheta (0 a 1; testes e capturas).
func forca_vinheta() -> float:
	return _forca_vinheta


## Cartas que estão voando agora.
func cartas_voando() -> Array[CartaVisual]:
	_cartas = _cartas.filter(func(c: CartaVisual) -> bool: return is_instance_valid(c))
	return _cartas


func _process(delta: float) -> void:
	var real := _relogio.passo() if usar_relogio_real else delta
	var alvo_fechar := 0.0
	var alvo_vinheta := 0.0
	if scan != null and scan.ajustes != null:
		match scan.estado_marcacao():
			Scan.MARCANDO:
				alvo_fechar = scan.progresso * ajustes.fov_fechar_marcando
				alvo_vinheta = scan.progresso * ajustes.vinheta_marcando
			Scan.MARCADA:
				alvo_vinheta = ajustes.vinheta_marcada
	var k := 1.0 - exp(-ajustes.k_suavizar * real)
	_fechar = lerpf(_fechar, alvo_fechar, k)
	_forca_vinheta = lerpf(_forca_vinheta, alvo_vinheta, k)
	_soco = move_toward(_soco, 0.0, _soco_taxa * real)
	if camera != null:
		camera.fov_extra = _soco - _fechar
	_mat_vinheta.set_shader_parameter(&"forca", _forca_vinheta)
	_vinheta.visible = _forca_vinheta > 0.002


## Abre o FOV em `graus` e volta em AjustesJuice.fov_soco_volta.
func socar(graus: float) -> void:
	graus *= Preferencias.intensidade_efeitos()
	if graus <= 0.0:
		return
	_soco = maxf(_soco, graus)
	_soco_taxa = _soco / maxf(ajustes.fov_soco_volta, 0.01)


## Flash da tela inteira, que some em AjustesJuice.flash_duracao (em tempo real).
func piscar(cor: Color, opacidade: float) -> void:
	opacidade *= Preferencias.intensidade_efeitos()
	if opacidade <= 0.0:
		return
	_flash.color = Color(cor, opacidade)
	var tw := _flash.create_tween().set_ignore_time_scale(true)
	tw.tween_property(_flash, "color:a", 0.0, ajustes.flash_duracao).set_ease(Tween.EASE_OUT)


## Pausa de impacto: o jogo roda em `escala` por `segundos` reais. Só se ninguém mais mexeu no relógio (time_scale 1)
## e fora de headless.
func pausar(segundos: float, escala: float) -> void:
	if segundos <= 0.0 or DisplayServer.get_name() == "headless":
		return
	if not _em_pausa and not is_equal_approx(Engine.time_scale, 1.0):
		return
	_pausa_id += 1
	var esta := _pausa_id
	_em_pausa = true
	Engine.time_scale = escala
	await get_tree().create_timer(segundos, true, false, true).timeout
	if esta == _pausa_id and _em_pausa:
		_em_pausa = false
		Engine.time_scale = 1.0


func _restaurar() -> void:
	if _em_pausa:
		_em_pausa = false
		Engine.time_scale = 1.0
	if camera != null and is_instance_valid(camera):
		camera.fov_extra = 0.0


func _ao_marcar(_c: Criatura, _total: int) -> void:
	socar(ajustes.fov_soco_marcar)


func _ao_registrar(_poder: PoderDados, _n: int, _total: int) -> void:
	socar(ajustes.fov_soco_registrar)


func _ao_concluir(s: ScanDados) -> void:
	# A Região registra a carta no mesmo sinal: espera o fim do quadro para saber se era repetida ou melhor.
	celebrar.call_deferred(s, _posicao_na_tela(scan.ultima_escaneada if scan != null else null))


## O momento da carta: pausa, flash, soco e (se não for repetida) a carta voando. Público para testes e capturas.
func celebrar(s: ScanDados, origem: Vector2) -> void:
	var repetida: bool = Jogo.ultimo_repetido == s
	var melhor: bool = not repetida and Jogo.estado != null and Pasta.versao_melhor(Jogo.estado.colecao, s)
	if repetida:
		piscar(Color.WHITE, ajustes.flash_repetida)
		socar(ajustes.fov_soco_concluir * 0.4)
		pausar(ajustes.hitstop_concluir * 0.4, ajustes.hitstop_escala)
		return
	piscar(OURO.lightened(0.5) if melhor else Color.WHITE, ajustes.flash_concluir)
	socar(ajustes.fov_soco_concluir)
	pausar(ajustes.hitstop_concluir, ajustes.hitstop_escala)
	voar_carta(s, origem, melhor)


## A carta nasce em `origem` (px), gira e cresce até o centro, para e voa para o Acervo.
func voar_carta(s: ScanDados, origem: Vector2, melhor: bool) -> CartaVisual:
	var m := Dados.monstro(s.especie_id)
	if m == null:
		return null
	var carta := CENA_CARTA.instantiate() as CartaVisual
	carta.name = "CartaScan"
	carta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(carta)
	carta.scan = s
	carta.definir("monstro", m)
	carta.size = CartaVisual.BASE_RETRATO
	carta.pivot_offset = carta.size * 0.5
	if melhor:
		carta.add_child(_selo_melhor(carta.size))
	_cartas.append(carta)
	var tela := get_viewport_rect().size
	var escala := ajustes.carta_altura * tela.y / carta.size.y
	var centro := Vector2(tela.x * ajustes.carta_centro.x, tela.y * ajustes.carta_centro.y)
	var destino := Vector2(tela.x * ajustes.carta_destino.x, tela.y * ajustes.carta_destino.y)
	_posicionar(0.0, carta, origem, centro, escala * 0.12, escala)
	var tw := carta.create_tween().set_ignore_time_scale(true)
	tw.tween_method(_posicionar.bind(carta, origem, centro, escala * 0.12, escala), 0.0, 1.0,
			ajustes.carta_entrar)
	tw.tween_callback(func() -> void:
		carta.pulsar()
		# O som de carta nova já toca quando ela entra na coleção (Som._ao_scan_registrado); a melhor ganha um acento.
		if melhor:
			Som.tocar(&"ui_carta_nova", null, 7.0, 2.0))
	tw.tween_interval(ajustes.carta_parar)
	tw.tween_property(carta, "position", destino - carta.pivot_offset, ajustes.carta_voar) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(carta, "scale", Vector2.ONE * escala * 0.15, ajustes.carta_voar) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(carta, "modulate:a", 0.4, ajustes.carta_voar)
	tw.tween_callback(carta.queue_free)
	return carta


## Entrada da carta no instante t (0 a 1): posição com ease-out, escala com overshoot e o giro (largura pelo cosseno).
func _posicionar(t: float, carta: CartaVisual, de: Vector2, ate: Vector2, esc_ini: float, esc_fim: float) -> void:
	if not is_instance_valid(carta):
		return
	var e := 1.0 - pow(1.0 - t, 3.0)
	var esc := lerpf(esc_ini, esc_fim, ease_back(t))
	var giro := maxf(absf(cos(t * ajustes.carta_voltas * TAU)), 0.04)
	carta.scale = Vector2(esc * giro, esc)
	carta.position = de.lerp(ate, e) - carta.pivot_offset


## Curva com overshoot (passa um pouco do fim e volta), a mesma do Tween.TRANS_BACK com EASE_OUT.
static func ease_back(t: float) -> float:
	const C1 := 1.70158
	const C3 := C1 + 1.0
	return 1.0 + C3 * pow(t - 1.0, 3.0) + C1 * pow(t - 1.0, 2.0)


func _selo_melhor(tamanho: Vector2) -> Label:
	var l := Label.new()
	l.name = "SeloMelhor"
	l.text = "+ MELHOR"
	var ls := LabelSettings.new()
	ls.font = Tema.fonte("titulo")
	ls.font_size = 44
	ls.font_color = OURO
	ls.outline_size = 12
	ls.outline_color = Color(0.12, 0.06, 0.0)
	l.label_settings = ls
	l.rotation = deg_to_rad(-8.0)
	l.position = Vector2(tamanho.x * 0.38, -34.0)
	return l


func _posicao_na_tela(c: Criatura) -> Vector2:
	var tela := get_viewport_rect().size
	if camera == null or not is_instance_valid(c) or not c.is_inside_tree():
		return tela * 0.5
	var olho := camera.camera
	var p := c.global_position + Vector3.UP * (c.especie.escala if c.especie != null else 1.0)
	if olho.is_position_behind(p):
		return tela * 0.5
	return olho.unproject_position(p)
