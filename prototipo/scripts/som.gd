extends Node
## Autoload "Som": efeitos, música e volumes (ADR-0011). Toca por id da tabela AjustesSom
## (res://dados/ajustes/som.tres), com vozes reaproveitadas, limite de vozes, intervalo mínimo por id e variação
## leve de tom e volume. O som nunca mexe no jogo: ele ouve sinais e grupos de fora (botões, camadas do Fluxo,
## SomLuta, SomMundo) e usa um RandomNumberGenerator próprio, nunca o Sorteio dos domínios (ADR-0005).
##
## API: tocar(id, posicao), iniciar_laco/parar_laco/ajustar_laco, trocar_musica, abafar_musica,
## definir_volume/volume, id_lancamento/id_impacto/tocar_lancamento/tocar_impacto (poderes).

const CAMINHO_AJUSTES := "res://dados/ajustes/som.tres"
const CAMINHO_CFG := "user://som.cfg"
const BUS_MASTER: StringName = &"Master"
const BUS_MUSICA: StringName = &"Musica"
const BUS_EFEITOS: StringName = &"Efeitos"
const BUS_INTERFACE: StringName = &"Interface"
## Ambiente do mundo (clima, noite, mar): filho de Efeitos, segue o volume dele.
const BUS_AMBIENTE: StringName = &"Ambiente"
## Barramentos que o jogador regula em Opções (além do geral).
const BARRAMENTOS_AJUSTAVEIS: Array[StringName] = [BUS_MUSICA, BUS_EFEITOS, BUS_INTERFACE]
## Barramentos que ficam gravados em som.cfg: o volume geral (Master) e os ajustáveis.
const BARRAMENTOS_GRAVADOS: Array[StringName] = [BUS_MASTER, BUS_MUSICA, BUS_EFEITOS, BUS_INTERFACE]
const ELEMENTOS_SOM: Array[String] = ["brasa", "mare", "pedra", "tempestade"]
const ARQUETIPOS_SOM: Array[String] = ["projetil", "area", "investida", "salto"]
## Botões que acabaram de entrar não fazem som de foco por este tempo (ms): evita o "tic" ao abrir cada tela.
const SILENCIO_FOCO_MS := 250

## Falso nas simulações (--autoteste, --simular): nada é carregado nem tocado.
var ativo := true
var ajustes: AjustesSom
## Onde os volumes ficam gravados (os testes trocam).
var caminho_cfg := CAMINHO_CFG

var _rng := RandomNumberGenerator.new()
var _vozes: Array[AudioStreamPlayer] = []
var _vozes_prio: Array[int] = []
var _vozes_inicio: Array[int] = []
var _vozes3d: Array[AudioStreamPlayer3D] = []
var _vozes3d_prio: Array[int] = []
var _vozes3d_inicio: Array[int] = []
var _ultimo_toque: Dictionary = {}
var _ultimo_arquivo: Dictionary = {}
var _cache: Dictionary = {}
var _lacos: Dictionary = {}
var _tween_laco: Dictionary = {}
## Camadas de ambiente: id -> AudioStreamPlayer (persistentes), id -> ligado (bool), id -> Tween.
var _amb_pl: Dictionary = {}
var _amb_on: Dictionary = {}
var _amb_tw: Dictionary = {}

var _musica: Array[AudioStreamPlayer] = []
var _musica_ativa := 0
var _musica_id: StringName = &""
var _tween_musica: Tween
var _tween_abafo: Tween
var _abafada := false
var _filtro_abafo: AudioEffectLowPassFilter

var _camada_interface: Node
var _som_mundo: Node
var _tipo_anterior: StringName = &""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg == "--autoteste" or arg.begins_with("--simular"):
			ativo = false
	ajustes = load(CAMINHO_AJUSTES) as AjustesSom
	if ajustes == null:
		push_error("Som: tabela '%s' não carregou; o jogo fica mudo." % CAMINHO_AJUSTES)
		ativo = false
		return
	_rng.seed = ajustes.semente
	_garantir_barramentos()
	_carregar_volumes()
	if not ativo:
		return
	_criar_vozes()
	get_tree().node_added.connect(_ao_no_adicionado)
	Fluxo.cena_trocada.connect(_ao_cena_trocada)
	Fluxo.pausa_mudou.connect(_ao_pausa_mudou)
	Fluxo.luta_terminou.connect(_ao_luta_terminou)
	Jogo.scan_registrado.connect(_ao_scan_registrado)
	_ligar_camada.call_deferred()


# ---------------------------------------------------------------------
# Efeitos
# ---------------------------------------------------------------------

## Entrada da tabela (null se o id não existir).
func entrada(id: StringName) -> EntradaSom:
	return ajustes.entrada(id) if ajustes != null else null


## true se o id existe na tabela.
func tem(id: StringName) -> bool:
	return entrada(id) != null


## Toca o efeito `id`. posicao: Vector3 opcional (som 3D); tom_extra em semitons e volume_extra_db somam à variação.
## Devolve false se o id não existe (só avisa), se o intervalo mínimo ainda não passou ou se as vozes acabaram.
func tocar(id: StringName, posicao: Variant = null, tom_extra := 0.0, volume_extra_db := 0.0) -> bool:
	if not ativo:
		return false
	var e := entrada(id)
	if e == null:
		push_warning("Som: id '%s' não existe na tabela." % id)
		return false
	if e.laco:
		return iniciar_laco(id) != null
	var agora := Time.get_ticks_msec()
	var ultimo: int = _ultimo_toque.get(id, -1000000)
	if e.intervalo_min > 0.0 and agora - ultimo < int(e.intervalo_min * 1000.0):
		return false
	var stream := _escolher_stream(e)
	if stream == null:
		return false
	var semitons := tom_extra + _rng.randf_range(-e.variacao_tom, e.variacao_tom)
	var vol := e.volume_db + volume_extra_db + _rng.randf_range(-e.variacao_volume_db, e.variacao_volume_db)
	var escala := pow(2.0, semitons / 12.0)
	if posicao is Vector3:
		var i := _pegar_voz(_vozes3d_prio, _vozes3d_inicio, _ocupada_3d, e.prioridade)
		if i < 0:
			return false
		var v := _vozes3d[i]
		v.stop()
		v.stream = stream
		v.bus = _bus_ou_master(e.barramento)
		v.volume_db = vol
		v.pitch_scale = escala
		v.global_position = posicao
		_vozes3d_prio[i] = e.prioridade
		_vozes3d_inicio[i] = agora
		v.play()
	else:
		var i := _pegar_voz(_vozes_prio, _vozes_inicio, _ocupada_2d, e.prioridade)
		if i < 0:
			return false
		var v := _vozes[i]
		v.stop()
		v.stream = stream
		v.bus = _bus_ou_master(e.barramento)
		v.volume_db = vol
		v.pitch_scale = escala
		_vozes_prio[i] = e.prioridade
		_vozes_inicio[i] = agora
		v.play()
	_ultimo_toque[id] = agora
	return true


## Vozes de efeito tocando agora (2D + 3D).
func vozes_ocupadas() -> int:
	var n := 0
	for v in _vozes:
		if v.playing:
			n += 1
	for v in _vozes3d:
		if v.playing:
			n += 1
	return n


## Corta todos os efeitos em andamento (não mexe na música nem nos laços).
func silenciar_efeitos() -> void:
	for v in _vozes:
		v.stop()
	for v in _vozes3d:
		v.stop()


## Limite de vozes simultâneas (2D + 3D).
func limite_vozes() -> int:
	return _vozes.size() + _vozes3d.size()


## Começa um som em laço (scan, portal) e devolve o tocador; se já toca, devolve o mesmo sem reiniciar.
func iniciar_laco(id: StringName, volume_extra_db := 0.0) -> AudioStreamPlayer:
	if not ativo:
		return null
	var e := entrada(id)
	if e == null:
		push_warning("Som: id '%s' não existe na tabela." % id)
		return null
	var p: AudioStreamPlayer = _lacos.get(id)
	if p != null and p.playing and not _tween_laco.has(id):
		p.volume_db = e.volume_db + volume_extra_db
		return p
	if p == null:
		p = AudioStreamPlayer.new()
		p.name = "Laco_%s" % id
		add_child(p)
		_lacos[id] = p
	if _tween_laco.has(id):
		(_tween_laco[id] as Tween).kill()
		_tween_laco.erase(id)
	var stream := _carregar(e.arquivos[0], true)
	if stream == null:
		return null
	p.stream = stream
	p.bus = _bus_ou_master(e.barramento)
	p.volume_db = e.volume_db + volume_extra_db
	p.pitch_scale = 1.0
	p.play()
	return p


## Para o laço com uma descida rápida de volume.
func parar_laco(id: StringName, fade := 0.15) -> void:
	var p: AudioStreamPlayer = _lacos.get(id)
	if p == null or not p.playing:
		return
	if _tween_laco.has(id):
		return
	if fade <= 0.0:
		p.stop()
		return
	var tw := create_tween()
	_tween_laco[id] = tw
	tw.tween_property(p, "volume_db", -60.0, fade)
	tw.finished.connect(func() -> void:
		p.stop()
		_tween_laco.erase(id))


## Muda tom e volume extra de um laço em andamento (ex.: o scan sobe de tom enquanto marca).
func ajustar_laco(id: StringName, escala_tom := 1.0, volume_extra_db := 0.0) -> void:
	var p: AudioStreamPlayer = _lacos.get(id)
	var e := entrada(id)
	if p == null or e == null or not p.playing or _tween_laco.has(id):
		return
	p.pitch_scale = escala_tom
	p.volume_db = e.volume_db + volume_extra_db


## true se o laço está tocando.
func laco_tocando(id: StringName) -> bool:
	var p: AudioStreamPlayer = _lacos.get(id)
	return p != null and p.playing


## Define as camadas de ambiente que devem soar (ids de laço da tabela); as outras saem com descida suave.
func definir_ambiente(ids: Array[StringName], transicao := 2.5) -> void:
	if not ativo:
		return
	for id: StringName in _amb_on.keys():
		if _amb_on[id] and not ids.has(id):
			_amb_mudar(id, false, transicao)
	for id in ids:
		if not _amb_on.get(id, false):
			_amb_mudar(id, true, transicao)


## Camadas de ambiente ligadas agora.
func ambiente_ativo() -> Array[StringName]:
	var r: Array[StringName] = []
	for id: StringName in _amb_on:
		if _amb_on[id]:
			r.append(id)
	return r


func _amb_mudar(id: StringName, ligar: bool, transicao: float) -> void:
	var e := entrada(id)
	if e == null or e.arquivos.is_empty():
		if ligar:
			push_warning("Som: ambiente '%s' não existe na tabela." % id)
		return
	var p: AudioStreamPlayer = _amb_pl.get(id)
	if p == null:
		p = AudioStreamPlayer.new()
		p.name = "Ambiente_%s" % id
		add_child(p)
		_amb_pl[id] = p
	if _amb_tw.has(id):
		(_amb_tw[id] as Tween).kill()
		_amb_tw.erase(id)
	_amb_on[id] = ligar
	if ligar:
		if not p.playing:
			var stream := _carregar(e.arquivos[0], true)
			if stream == null:
				return
			p.stream = stream
			p.bus = _bus_ou_master(e.barramento)
			p.volume_db = -60.0 if transicao > 0.0 else e.volume_db
			p.play()
		if transicao <= 0.0:
			p.volume_db = e.volume_db
			return
		var tw := create_tween()
		_amb_tw[id] = tw
		tw.tween_property(p, "volume_db", e.volume_db, transicao)
		tw.finished.connect(func() -> void: _amb_tw.erase(id))
	else:
		if transicao <= 0.0:
			p.stop()
			return
		var tw := create_tween()
		_amb_tw[id] = tw
		tw.tween_property(p, "volume_db", -60.0, transicao)
		tw.tween_callback(p.stop)
		tw.finished.connect(func() -> void: _amb_tw.erase(id))


## Cria (sem adicionar à árvore nem tocar) um tocador 3D em laço do id; quem chamar põe na árvore, posiciona e dá play.
## Serve para sons fixos no mundo, como o portal de cada Nó.
func novo_laco_3d(id: StringName) -> AudioStreamPlayer3D:
	var e := entrada(id)
	if not ativo or e == null or e.arquivos.is_empty():
		return null
	var stream := _carregar(e.arquivos[0], true)
	if stream == null:
		return null
	var v := AudioStreamPlayer3D.new()
	v.stream = stream
	v.bus = _bus_ou_master(e.barramento)
	v.volume_db = e.volume_db
	v.unit_size = ajustes.unidade_3d * 0.7
	v.max_distance = ajustes.distancia_max_3d * 0.7
	return v


# ---------------------------------------------------------------------
# Poderes
# ---------------------------------------------------------------------

## Id do som de lançamento do poder: lancar_<arquetipo>_<elemento>; "golpe_basico" para o golpe básico.
static func id_lancamento(poder: PoderDados) -> StringName:
	if poder == null or poder.arquetipo == "basico":
		return &"golpe_basico"
	return StringName("lancar_%s_%s" % [poder.arquetipo, _elemento_de(poder)])


## Id do som de impacto do poder: impacto_<arquetipo>_<elemento>; vazio para o golpe básico (usa leve/pesado).
static func id_impacto(poder: PoderDados) -> StringName:
	if poder == null or poder.arquetipo == "basico":
		return &""
	return StringName("impacto_%s_%s" % [poder.arquetipo, _elemento_de(poder)])


## Desvio de tom fixo (em semitons, ± ajustes.desvio_tom_poder) derivado do id do poder: o mesmo poder soa igual
## em toda execução e dois poderes de mesmo arquétipo e elemento soam um pouco diferentes.
static func desvio_tom_poder(poder_id: String, maximo := 1.5) -> float:
	var h := 7
	for i in poder_id.length():
		h = (h * 31 + poder_id.unicode_at(i)) % 1000003
	return (float(h % 2001) / 1000.0 - 1.0) * maximo


## Toca o lançamento do poder (posicao: Vector3 opcional).
func tocar_lancamento(poder: PoderDados, posicao: Variant = null) -> bool:
	var desvio := desvio_tom_poder(poder.id, ajustes.desvio_tom_poder) if poder != null and ajustes != null else 0.0
	return tocar(id_lancamento(poder), posicao, desvio)


## Toca o impacto do poder; o golpe básico fica a cargo de quem chama (leve/pesado).
func tocar_impacto(poder: PoderDados, posicao: Variant = null, volume_extra_db := 0.0) -> bool:
	var id := id_impacto(poder)
	if id == &"":
		return false
	var desvio := desvio_tom_poder(poder.id, ajustes.desvio_tom_poder) if ajustes != null else 0.0
	return tocar(id, posicao, desvio, volume_extra_db)


static func _elemento_de(poder: PoderDados) -> String:
	var el := poder.elemento_principal()
	return el if el in ELEMENTOS_SOM else "neutro"


# ---------------------------------------------------------------------
# Música
# ---------------------------------------------------------------------

## Troca a música com transição suave (cruzamento). O mesmo id já tocando não reinicia. transicao < 0 usa o padrão.
func trocar_musica(id: StringName, transicao := -1.0) -> void:
	if not ativo:
		return
	if id == _musica_id and _musica[_musica_ativa].playing:
		return
	var e := entrada(id)
	if e == null:
		push_warning("Som: música '%s' não existe na tabela." % id)
		return
	var stream := _carregar(e.arquivos[0], e.laco)
	if stream == null:
		return
	var t := ajustes.transicao_musica if transicao < 0.0 else transicao
	if _tween_musica != null:
		_tween_musica.kill()
		_tween_musica = null
	var anterior := _musica[_musica_ativa]
	var novo := _musica[1 - _musica_ativa]
	novo.stop()  # resto de uma transição anterior interrompida: nunca fica tocador órfão
	novo.stream = stream
	novo.bus = BUS_MUSICA
	novo.volume_db = -60.0 if t > 0.0 else e.volume_db
	novo.play()
	_musica_ativa = 1 - _musica_ativa
	_musica_id = id
	if t <= 0.0:
		anterior.stop()
		return
	_tween_musica = create_tween().set_parallel(true)
	_tween_musica.tween_property(novo, "volume_db", e.volume_db, t)
	if anterior.playing:
		_tween_musica.tween_property(anterior, "volume_db", -60.0, t)
		_tween_musica.chain().tween_callback(anterior.stop)


## Para a música (descida suave).
func parar_musica(transicao := 0.8) -> void:
	if _musica.is_empty():
		return
	if _tween_musica != null:
		_tween_musica.kill()
		_tween_musica = null
	_musica_id = &""
	if transicao <= 0.0:
		for p in _musica:
			p.stop()
		return
	_tween_musica = create_tween().set_parallel(true)
	for p in _musica:
		if p.playing:
			_tween_musica.tween_property(p, "volume_db", -60.0, transicao)
	_tween_musica.chain().tween_callback(func() -> void:
		for p in _musica:
			p.stop())


## Id da música em curso (vazio se nenhuma).
func musica_atual() -> StringName:
	return _musica_id


## Quantos tocadores de música estão tocando (no máximo 2, durante a transição).
func musica_tocando() -> int:
	var n := 0
	for p in _musica:
		if p.playing:
			n += 1
	return n


## Abafa a música (filtro passa-baixa no barramento Musica), usado na Pausa.
func abafar_musica(abafar: bool) -> void:
	_abafada = abafar
	if _filtro_abafo == null:
		return
	if _tween_abafo != null:
		_tween_abafo.kill()
	var alvo := ajustes.abafo_hz if abafar else 20500.0
	_tween_abafo = create_tween()
	_tween_abafo.tween_property(_filtro_abafo, "cutoff_hz", alvo, ajustes.abafo_tempo)


## true com a música abafada.
func musica_abafada() -> bool:
	return _abafada


# ---------------------------------------------------------------------
# Volumes (barramentos) e arquivo do jogador
# ---------------------------------------------------------------------

## Volume linear (0 a 1) do barramento.
func volume(barramento: StringName) -> float:
	var i := AudioServer.get_bus_index(barramento)
	if i < 0 or AudioServer.is_bus_mute(i):
		return 0.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(i)), 0.0, 1.0)


## Define o volume linear (0 a 1) do barramento na hora; salvar grava user://som.cfg.
func definir_volume(barramento: StringName, linear: float, salvar := true) -> void:
	var i := AudioServer.get_bus_index(barramento)
	if i < 0:
		return
	var v := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))
	if salvar:
		salvar_volumes()


## Volume geral (barramento Master), 0 a 1: vale sobre música, efeitos e interface.
func volume_geral() -> float:
	return volume(BUS_MASTER)


## Define o volume geral (0 a 1); salvar grava user://som.cfg.
func definir_volume_geral(linear: float, salvar := true) -> void:
	definir_volume(BUS_MASTER, linear, salvar)


## Grava o volume geral e os dos barramentos ajustáveis em user://som.cfg.
func salvar_volumes() -> void:
	var cfg := ConfigFile.new()
	cfg.load(caminho_cfg)
	for b in BARRAMENTOS_GRAVADOS:
		cfg.set_value("volumes", String(b).to_lower(), volume(b))
	var erro := cfg.save(caminho_cfg)
	if erro != OK:
		push_warning("Som: não gravou '%s' (erro %d)." % [caminho_cfg, erro])


func _carregar_volumes() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(caminho_cfg) != OK:
		return
	for b in BARRAMENTOS_GRAVADOS:
		var v: float = float(cfg.get_value("volumes", String(b).to_lower(), 1.0))
		definir_volume(b, v, false)


# ---------------------------------------------------------------------
# Interno: vozes, streams, barramentos
# ---------------------------------------------------------------------

func _garantir_barramentos() -> void:
	for nome in BARRAMENTOS_AJUSTAVEIS:
		if AudioServer.get_bus_index(nome) == -1:
			var i := AudioServer.bus_count
			AudioServer.add_bus(i)
			AudioServer.set_bus_name(i, nome)
			AudioServer.set_bus_send(i, BUS_MASTER)
	if AudioServer.get_bus_index(BUS_AMBIENTE) == -1:
		var ia := AudioServer.bus_count
		AudioServer.add_bus(ia)
		AudioServer.set_bus_name(ia, BUS_AMBIENTE)
		AudioServer.set_bus_send(ia, BUS_EFEITOS)
	var im := AudioServer.get_bus_index(BUS_MUSICA)
	for k in AudioServer.get_bus_effect_count(im):
		var fx := AudioServer.get_bus_effect(im, k)
		if fx is AudioEffectLowPassFilter:
			_filtro_abafo = fx
			break
	if _filtro_abafo == null:
		_filtro_abafo = AudioEffectLowPassFilter.new()
		_filtro_abafo.cutoff_hz = 20500.0
		AudioServer.add_bus_effect(im, _filtro_abafo)


func _criar_vozes() -> void:
	for i in ajustes.vozes_2d:
		var v := AudioStreamPlayer.new()
		v.name = "Voz%d" % i
		add_child(v)
		_vozes.append(v)
		_vozes_prio.append(0)
		_vozes_inicio.append(0)
	for i in ajustes.vozes_3d:
		var v := AudioStreamPlayer3D.new()
		v.name = "Voz3D%d" % i
		v.unit_size = ajustes.unidade_3d
		v.max_distance = ajustes.distancia_max_3d
		v.attenuation_filter_cutoff_hz = 12000.0
		add_child(v)
		_vozes3d.append(v)
		_vozes3d_prio.append(0)
		_vozes3d_inicio.append(0)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.name = "Musica%d" % i
		p.bus = BUS_MUSICA
		add_child(p)
		p.finished.connect(_ao_musica_acabou.bind(i))
		_musica.append(p)


func _ocupada_2d(i: int) -> bool:
	return _vozes[i].playing


func _ocupada_3d(i: int) -> bool:
	return _vozes3d[i].playing


## Índice de uma voz livre; sem voz livre, corta a mais antiga de prioridade menor; -1 se nada serve.
func _pegar_voz(prios: Array[int], inicios: Array[int], ocupada: Callable, prio: int) -> int:
	var corte := -1
	var mais_antiga := 1 << 60
	for i in prios.size():
		if not ocupada.call(i):
			return i
		if prios[i] < prio and inicios[i] < mais_antiga:
			mais_antiga = inicios[i]
			corte = i
	return corte


func _escolher_stream(e: EntradaSom) -> AudioStream:
	if e.arquivos.is_empty():
		return null
	var k := 0
	if e.arquivos.size() > 1:
		k = _rng.randi_range(0, e.arquivos.size() - 1)
		if k == _ultimo_arquivo.get(e.id, -1):
			k = (k + 1) % e.arquivos.size()
		_ultimo_arquivo[e.id] = k
	return _carregar(e.arquivos[k], false)


func _carregar(caminho: String, em_laco: bool) -> AudioStream:
	var chave := caminho + ("#laco" if em_laco else "")
	if _cache.has(chave):
		return _cache[chave]
	var s := load(caminho) as AudioStream
	if s == null:
		push_warning("Som: arquivo '%s' não carregou." % caminho)
		return null
	if em_laco:
		s = s.duplicate()
		if s is AudioStreamWAV:
			var w := s as AudioStreamWAV
			var amostras := w.data.size() / (2 if w.format == AudioStreamWAV.FORMAT_16_BITS else 1)
			if w.stereo:
				amostras /= 2
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = amostras
		elif s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
	_cache[chave] = s
	return s


func _bus_ou_master(nome: StringName) -> StringName:
	return nome if AudioServer.get_bus_index(nome) != -1 else BUS_MASTER


func _ao_musica_acabou(indice: int) -> void:
	# Vinheta sem laço terminou: libera o id para tocar de novo.
	if indice == _musica_ativa:
		_musica_id = &""


# ---------------------------------------------------------------------
# Ligações de fora: botões, camadas, Fluxo
# ---------------------------------------------------------------------

func _ao_no_adicionado(no: Node) -> void:
	if no.has_signal(&"carta_entrou") and no.has_signal(&"carta_saiu") and not no.has_meta(&"_som_deck"):
		no.set_meta(&"_som_deck", true)
		no.connect(&"carta_entrou", _ao_carta_entrou)
		no.connect(&"carta_saiu", _ao_carta_saiu)
	var botao := no as BaseButton
	if botao == null or botao.has_meta(&"_som_ligado"):
		return
	botao.set_meta(&"_som_ligado", Time.get_ticks_msec())
	botao.focus_entered.connect(_ao_foco_botao.bind(botao))
	botao.mouse_entered.connect(_ao_mouse_botao.bind(botao))
	botao.pressed.connect(_ao_botao_apertado.bind(botao))
	botao.gui_input.connect(_ao_gui_botao.bind(botao))


func _recem_criado(botao: BaseButton) -> bool:
	return Time.get_ticks_msec() - int(botao.get_meta(&"_som_ligado", 0)) < SILENCIO_FOCO_MS


func _ao_foco_botao(botao: BaseButton) -> void:
	if not _recem_criado(botao):
		tocar(&"ui_foco")


func _ao_mouse_botao(botao: BaseButton) -> void:
	if not botao.disabled and not _recem_criado(botao):
		tocar(&"ui_foco")


func _ao_botao_apertado(botao: BaseButton) -> void:
	tocar(id_botao(botao))


func _ao_gui_botao(evento: InputEvent, botao: BaseButton) -> void:
	if not botao.disabled:
		return
	var clique := evento as InputEventMouseButton
	if clique != null and clique.pressed and clique.button_index == MOUSE_BUTTON_LEFT:
		tocar(&"ui_erro")
	elif clique == null and evento.is_action_pressed(&"ui_accept") and not evento.is_echo():
		# A (ou Enter) num botão desabilitado com o foco: o mesmo som de erro do clique.
		tocar(&"ui_erro")


## Som do botão apertado: LUTAR, voltar/fechar ou clique comum (por nome e texto).
static func id_botao(botao: BaseButton) -> StringName:
	var nome := String(botao.name).to_lower()
	var texto: String = botao.text.to_lower() if botao is Button else ""
	if nome == "lutar" or texto == "lutar":
		return &"ui_lutar"
	for chave in ["voltar", "fechar", "cancelar", "sair"]:
		if nome.contains(chave) or texto.contains(chave):
			return &"ui_voltar"
	return &"ui_clique"


func _ligar_camada() -> void:
	var camada := get_tree().root.find_child("CamadaInterface", true, false)
	if camada == null or camada == _camada_interface:
		return
	_camada_interface = camada
	camada.child_entered_tree.connect(_ao_camada_abriu)
	camada.child_exiting_tree.connect(_ao_camada_fechou)


func _ao_camada_abriu(_no: Node) -> void:
	if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
		tocar(&"ui_abrir")


func _ao_camada_fechou(_no: Node) -> void:
	if Fluxo.etapa == Fluxo.Etapa.OCIOSO:
		tocar(&"ui_fechar")


func _ao_pausa_mudou(pausado: bool) -> void:
	abafar_musica(pausado)
	tocar(&"ui_abrir" if pausado else &"ui_fechar")


func _ao_cena_trocada(tipo: StringName) -> void:
	_ligar_camada()
	if tipo == Fluxo.SALAO:
		var salao := Fluxo.cena() as Salao
		# Na abertura, quem chama a música é ela, quando acaba.
		if salao == null or salao.cenas == null or not salao.cenas.na_abertura():
			trocar_musica(&"musica_salao")
	elif tipo == Fluxo.REGIAO:
		trocar_musica(musica_do_mundo())
		if _tipo_anterior == Fluxo.SALAO:
			tocar(&"no_entrar")
	elif tipo == Fluxo.LUTA:
		trocar_musica(&"musica_luta")
	if is_instance_valid(_som_mundo):
		_som_mundo.queue_free()
		_som_mundo = null
	# O ambiente do mundo recomeça no SomMundo novo (cancela a descida se a camada continua).
	definir_ambiente([], 1.0)
	if tipo == Fluxo.SALAO or tipo == Fluxo.REGIAO:
		var sm := SomMundo.new()
		sm.name = "SomMundo"
		add_child(sm)
		sm.iniciar(Fluxo.cena(), tipo)
		_som_mundo = sm
	_tipo_anterior = tipo


## Música do mundo: a noturna quando a cena é o MundoTeralume e o relógio está na noite.
func musica_do_mundo() -> StringName:
	var relogio: Variant = Jogo.get(&"relogio")
	var cena := Fluxo.cena()
	if relogio != null and cena != null and cena.is_in_group(&"mundo_superficie") \
			and relogio.call(&"periodo") == &"noite":
		return &"musica_mundo_noite"
	return &"musica_mundo"


func _ao_luta_terminou(resultado: ResultadoLuta) -> void:
	if resultado == null or (resultado.config != null and resultado.config.simulacao):
		return
	trocar_musica(&"musica_vitoria" if resultado.vitoria_jogador else &"musica_derrota", 0.4)


func _ao_carta_entrou(_poder: PoderDados) -> void:
	tocar(&"ui_deck_entra")


func _ao_carta_saiu(_poder: PoderDados) -> void:
	tocar(&"ui_deck_sai")


func _ao_scan_registrado(_scan: ScanDados) -> void:
	tocar(&"ui_carta_nova")
