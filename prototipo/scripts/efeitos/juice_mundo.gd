class_name JuiceMundo
extends Node
## Game feel do mundo e da furtividade (etapa 3 do juice; números em AjustesJuice). Só apresentação (ADR-0005): lê o
## Explorador, a Provocação e o SomMundo, não muda nada no jogo. A Região cria este nó junto com o JuiceScan.
## - passos e pouso: poeira da superfície (grama, pedra, areia, água) nos pés, mais forte correndo e em quedas maiores;
## - pedra: lasquinhas no impacto e a cada quique em parede (o "tic" do quique é do SomMundo) e faíscas amarelas
##   quando acerta uma criatura;
## - Fôlego baixo: abaixo de folego_limiar, a tela perde a cor e escurece nas bordas (filtro numa camada abaixo do
##   HUD, que continua colorido) e o explorador respira ofegante, mais rápido quanto menor o Fôlego.
## O pop dos ícones ?/! fica no HudExploracao, que os desenha.

## Cor da poeira e malha das partículas por superfície (SomMundo.superficie()).
const POEIRA := {
	"grama": {"cor": Color(0.45, 0.62, 0.3, 1.0), "malha": &"lasca", "tamanho": 0.11},
	"pedra": {"cor": Color(0.72, 0.7, 0.66, 0.85), "malha": &"fumaca", "tamanho": 0.16},
	"areia": {"cor": Color(0.88, 0.78, 0.56, 0.9), "malha": &"fumaca", "tamanho": 0.22},
	"agua": {"cor": Color(0.8, 0.93, 1.0, 0.9), "malha": &"gota", "tamanho": 0.07},
}
const P := preload("res://scripts/efeitos/pecas_efeito.gd")
const CODIGO_FILTRO := "shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float dessaturar = 0.0;
uniform float escurecer = 0.0;
void fragment() {
	vec3 c = texture(tela, SCREEN_UV).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(l), dessaturar);
	vec2 d = (UV - vec2(0.5)) * vec2(1.25, 1.0);
	c *= 1.0 - escurecer * smoothstep(0.25, 0.8, length(d));
	COLOR = vec4(c, 1.0);
}"

var ajustes: AjustesJuice
var explorador: Explorador
var provocacao: Provocacao
## Mede o tempo pelo relógio do sistema (RelogioReal); false = pelo delta (testes).
var usar_relogio_real := true

var _relogio := RelogioReal.new()
var _som_mundo: SomMundo
var _camada: CanvasLayer
var _filtro: ColorRect
var _mat_filtro: ShaderMaterial
var _respiracao: AudioStreamPlayer
var _proxima_respiracao := 0.0
var _perigo := 0.0


func _ready() -> void:
	if ajustes == null:
		ajustes = AjustesJuice.padrao()
	# Camada abaixo do HUD (layer 1): o filtro pega só o mundo, e a barra de Fôlego continua vermelha.
	_camada = CanvasLayer.new()
	_camada.name = "FiltroFolego"
	_camada.layer = 0
	add_child(_camada)
	_filtro = ColorRect.new()
	_filtro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = CODIGO_FILTRO
	_mat_filtro = ShaderMaterial.new()
	_mat_filtro.shader = sh
	_filtro.material = _mat_filtro
	_filtro.visible = false
	_camada.add_child(_filtro)
	_filtro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_respiracao = AudioStreamPlayer.new()
	_respiracao.name = "Respiracao"
	_respiracao.stream = criar_som_respiracao()
	_respiracao.volume_db = ajustes.respiracao_volume_db
	_respiracao.bus = &"Efeitos" if AudioServer.get_bus_index(&"Efeitos") != -1 else &"Master"
	add_child(_respiracao)


## Liga ao Explorador e à Provocação da Região (a raiz chama em _configurar_scan).
func ligar(p_explorador: Explorador, p_provocacao: Provocacao) -> void:
	explorador = p_explorador
	provocacao = p_provocacao
	if provocacao != null and not provocacao.pedra_quicou.is_connected(_ao_quique):
		provocacao.pedra_quicou.connect(_ao_quique)
		provocacao.pedra_caiu.connect(_ao_pedra_caiu)


## Quanto o filtro do Fôlego está aplicado agora (0 a 1; testes e capturas).
func perigo_folego() -> float:
	return _perigo


func _process(delta: float) -> void:
	var real := _relogio.passo() if usar_relogio_real else delta
	_ligar_som_mundo()
	if explorador == null or not is_instance_valid(explorador) or explorador.folego == null:
		return
	var alvo := perigo_do_folego(explorador.folego.fracao(), ajustes)
	_perigo = move_toward(_perigo, alvo, real * 2.0)
	_filtro.visible = _perigo > 0.001
	_mat_filtro.set_shader_parameter(&"dessaturar", _perigo * ajustes.folego_dessaturar)
	_mat_filtro.set_shader_parameter(&"escurecer", _perigo * ajustes.folego_escurecer)
	if alvo > 0.0:
		_proxima_respiracao -= real
		if _proxima_respiracao <= 0.0:
			_respiracao.play()
			_proxima_respiracao = lerpf(ajustes.respiracao_intervalo_max, ajustes.respiracao_intervalo_min, alvo)
	else:
		_proxima_respiracao = 0.0


## 0 com o Fôlego no limiar ou acima; 1 com o Fôlego em zero.
static func perigo_do_folego(fracao: float, aj: AjustesJuice) -> float:
	if aj.folego_limiar <= 0.0:
		return 0.0
	return 1.0 - clampf(fracao / aj.folego_limiar, 0.0, 1.0)


## O SomMundo é criado pelo autoload Som a cada troca de cena, às vezes depois da Região: liga quando aparecer.
func _ligar_som_mundo() -> void:
	if is_instance_valid(_som_mundo) and not _som_mundo.is_queued_for_deletion():
		return
	var sm := Som.get_node_or_null(^"SomMundo") as SomMundo
	if sm == null or sm.is_queued_for_deletion() or sm.explorador != explorador:
		return
	_som_mundo = sm
	sm.passo_tocado.connect(_ao_passo)
	sm.aterrissou.connect(_ao_aterrissar)


func _ao_passo(pos: Vector3, superficie: String, correndo: bool) -> void:
	var qtd := int(round(ajustes.poeira_passo * (ajustes.poeira_correndo if correndo else 1.0)))
	levantar_poeira(pos, superficie, qtd, 1.4 if correndo else 1.0)


func _ao_aterrissar(pos: Vector3, queda: float, superficie: String) -> void:
	var qtd := mini(ajustes.poeira_pouso_max, int(queda * ajustes.poeira_pouso_por_queda))
	levantar_poeira(pos, superficie, qtd, 1.0 + queda * 0.12, true)


## Poeira da superfície em `pos` (os pés). pouso = sai em anel, para os lados.
func levantar_poeira(pos: Vector3, superficie: String, quantidade: int, forca := 1.0, pouso := false) -> void:
	if quantidade <= 0 or explorador == null or not explorador.is_inside_tree():
		return
	var pai := explorador.get_parent()
	var e: Dictionary = POEIRA.get(superficie, POEIRA["grama"])
	var cor: Color = e["cor"]
	var o := {"quantidade": quantidade, "cor": cor, "cor_fim": Color(cor, 0.0), "malha": e["malha"],
		"tamanho": float(e["tamanho"]) * (1.3 if pouso else 1.0), "vida": 0.55 if pouso else 0.4,
		"vel_min": 0.6 * forca, "vel_max": 1.8 * forca, "direcao": Vector3.UP, "abertura": 75.0,
		"gravidade": Vector3(0, -6.0 if superficie == "agua" else -1.5, 0), "amortecer": 2.5}
	if pouso:
		o["forma"] = "anel"
		o["raio_forma"] = 0.35
		o["radial"] = 4.0
		o["abertura"] = 30.0
	P.particulas(P.raiz(pai, pos, 1.0, "Poeira"), pos + Vector3.UP * 0.05, o)


func _ao_quique(ponto: Vector3) -> void:
	_lascas(ponto)


func _lascas(ponto: Vector3) -> void:
	if explorador == null or not explorador.is_inside_tree():
		return
	P.particulas(P.raiz(explorador.get_parent(), ponto, 0.6, "TicPedra"), ponto, {"quantidade": 5,
		"cor": Color(0.85, 0.82, 0.76), "malha": &"seixo", "tamanho": 0.035, "vida": 0.3, "vel_min": 1.5,
		"vel_max": 3.0, "gravidade": Vector3(0, -9.8, 0)})


func _ao_pedra_caiu(ponto: Vector3, atingida: Criatura) -> void:
	if explorador == null or not explorador.is_inside_tree():
		return
	if atingida == null:
		_lascas(ponto)
		return
	# Acertou a criatura: um estalo amarelo, para o jogador saber que pegou nela (e não no chão do lado).
	P.particulas(P.raiz(explorador.get_parent(), ponto, 0.6, "TicCriatura"), ponto, {"quantidade": 12,
		"cor": Color(1.0, 0.86, 0.35), "cor_fim": Color(1.0, 0.6, 0.2), "malha": &"fagulha", "tamanho": 0.06,
		"vida": 0.3, "vel_min": 3.0, "vel_max": 6.0, "gravidade": Vector3.ZERO, "amortecer": 6.0})


## Respiração ofegante gerada no código (sem arquivo): um sopro de ruído filtrado que sobe (puxar o ar) e outro que
## desce (soltar). Gerador com semente fixa: o mesmo som sempre.
static func criar_som_respiracao() -> AudioStreamWAV:
	var taxa := 22050
	var duracao := 0.95
	var total := int(taxa * duracao)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var dados := PackedByteArray()
	dados.resize(total * 2)
	var baixo := 0.0
	var muito_baixo := 0.0
	for i: int in total:
		var t := float(i) / taxa
		var r := rng.randf_range(-1.0, 1.0)
		# Dois filtros passa-baixa em série: um "chiado" de ar, sem estalo agudo.
		baixo += (r - baixo) * 0.22
		muito_baixo += (baixo - muito_baixo) * 0.35
		var env := _envelope_respiracao(t)
		dados.encode_s16(i * 2, int(clampf(muito_baixo * env * 3.2, -1.0, 1.0) * 24000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = taxa
	w.data = dados
	return w


## Volume da respiração no instante t: puxa o ar (0 a 0,4 s, subindo), pausa curta e solta (0,45 a 0,95 s, caindo).
static func _envelope_respiracao(t: float) -> float:
	if t < 0.4:
		return sin(t / 0.4 * PI) * 0.7
	if t < 0.45:
		return 0.0
	var s := (t - 0.45) / 0.5
	return sin(minf(s, 1.0) * PI) * (1.0 - s * 0.4)
