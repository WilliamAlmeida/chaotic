class_name JuiceLuta
extends CanvasLayer
## Game feel da luta que não cabe na câmera (etapa 2 do juice; números em AjustesJuice). Só apresentação (ADR-0005):
## lê a Batalha e o jogador, não muda nada na luta. A Batalha cria este nó fora da simulação, junto com o SomLuta.
## - Energia baixa: abaixo de coracao_limiar, um coração bate (som procedural "tum-tum") e acelera conforme a Energia
##   cai; o aviso vermelho do HUD pulsa no ritmo dele (Hud.batida_perigo).
## - Fim de round (qualquer motivo): um flash branco na tela. O congelamento do KO e da queda fica na Batalha.

## Atraso da 2ª batida ("dub") depois da 1ª ("tum"), em segundos.
const ATRASO_DUB := 0.18
## Quanto a batida some por segundo (1/s).
const QUEDA_BATIDA := 12.0

var batalha: Batalha
var ajustes: AjustesJuice
## Mede o tempo pelo relógio do sistema (RelogioReal), imune à pausa de impacto; false = pelo delta (testes).
var usar_relogio_real := true
var _relogio := RelogioReal.new()

var _flash: ColorRect
var _som: AudioStreamPlayer
var _proxima := 0.0
var _desde := 99.0
var _batendo := false


func _ready() -> void:
	layer = 20
	if ajustes == null:
		ajustes = AjustesJuice.padrao()
	_flash = ColorRect.new()
	_flash.name = "Flash"
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(1, 1, 1, 0)
	add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_som = AudioStreamPlayer.new()
	_som.name = "Coracao"
	_som.stream = criar_som_coracao()
	_som.volume_db = ajustes.coracao_volume_db
	_som.bus = &"Efeitos" if AudioServer.get_bus_index(&"Efeitos") != -1 else &"Master"
	add_child(_som)
	if batalha != null and not batalha.round_terminou.is_connected(_ao_fim_round):
		batalha.round_terminou.connect(_ao_fim_round)


## O coração está batendo agora (testes e capturas).
func batendo() -> bool:
	return _batendo


func _process(delta: float) -> void:
	if batalha == null or batalha.jogador == null:
		return
	var real := _relogio.passo() if usar_relogio_real else delta
	var j := batalha.jogador
	var fracao := j.energia / maxf(j.energia_max, 0.01)
	_batendo = batalha.em_andamento and j.vivo() and fracao < ajustes.coracao_limiar
	_desde += real
	if _batendo:
		_proxima -= real
		if _proxima <= 0.0:
			_desde = 0.0
			_som.play()
			_proxima = intervalo_coracao(fracao, ajustes)
	else:
		# Ao entrar no perigo, a primeira batida é imediata.
		_proxima = 0.0
	if batalha.hud != null:
		batalha.hud.batida_perigo = intensidade_batida(_desde) if _batendo else -1.0


func _ao_fim_round(_numero: int, _vencedor: int, _motivo: StringName) -> void:
	piscar(ajustes.flash_fim_round, ajustes.flash_fim_round_duracao, ajustes.flash_fim_round_segura)


## Flash branco da tela: fica inteiro por `segura` s e some em `duracao` (tempo real, mesmo durante o congelamento).
func piscar(opacidade: float, duracao: float, segura := 0.0) -> void:
	opacidade *= Preferencias.intensidade_efeitos()
	if opacidade <= 0.0:
		return
	_flash.color = Color(1, 1, 1, opacidade)
	var tw := _flash.create_tween().set_ignore_time_scale(true)
	if segura > 0.0:
		tw.tween_interval(segura)
	tw.tween_property(_flash, "color:a", 0.0, duracao).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## Segundos entre batidas: coracao_intervalo_max no limiar, caindo até coracao_intervalo_min com a Energia em zero.
static func intervalo_coracao(fracao: float, aj: AjustesJuice) -> float:
	var perigo := 1.0 - clampf(fracao / maxf(aj.coracao_limiar, 0.001), 0.0, 1.0)
	return lerpf(aj.coracao_intervalo_max, aj.coracao_intervalo_min, perigo)


## Força do pulso (0 a 1) `desde` segundos depois da batida: o "tum" forte e o "dub" mais fraco logo depois.
static func intensidade_batida(desde: float) -> float:
	var tum := exp(-maxf(desde, 0.0) * QUEDA_BATIDA)
	var dub := 0.7 * exp(-(desde - ATRASO_DUB) * QUEDA_BATIDA) if desde >= ATRASO_DUB else 0.0
	return clampf(maxf(tum, dub), 0.0, 1.0)


## Batida do coração gerada no código (sem arquivo): dois baques graves, o 2º mais fraco.
static func criar_som_coracao() -> AudioStreamWAV:
	var taxa := 22050
	var total := int(taxa * 0.42)
	var dados := PackedByteArray()
	dados.resize(total * 2)
	for i: int in total:
		var t := float(i) / taxa
		var v := _baque(t, 62.0, 1.0) + _baque(t - ATRASO_DUB, 54.0, 0.7)
		dados.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 26000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = taxa
	w.data = dados
	return w


static func _baque(t: float, freq: float, volume: float) -> float:
	if t < 0.0 or t > 0.16:
		return 0.0
	var ataque := clampf(t / 0.008, 0.0, 1.0)
	# O tom cai um pouco durante o baque (soa mais "fofo", como um peito).
	return sin(TAU * freq * t * (1.0 - t * 1.5)) * exp(-t * 28.0) * ataque * volume
