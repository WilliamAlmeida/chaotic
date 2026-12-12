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
## Percepção e risco (percepcao-e-furtividade.md e hud-exploracao.md, regra 1): o ícone ?/! sobre cada criatura
## Desconfiada / Alerta a até 30 m (o "?" amarelo enche como um anel; o "!" é vermelho), setas na borda para as que
## estão fora da tela (até 4, as mais perto), a barra de Fôlego embaixo (só abaixo de 100), a postura/ruído no canto
## inferior esquerdo (agachado / andando / correndo + "escondido") e a dica "Ela te viu!" ao entrar em Alerta.
## Ecos e travessia (hud-exploracao.md, regra 1; travessia-e-bloqueios.md, regra 6; versão simples, a interface toda
## será revista): no canto inferior direito o eco ativo grande e os outros menores, com a recarga de 3 s e as teclas;
## sobre o bloqueio mirado (até 15 m) a marca dourada e o ícone do(s) efeito(s) que o abrem, verde se um eco
## equipado serve e branco se nenhum serve; depois de um eco que não serve, o efeito certo por 2 s.
## Auge (tempo-e-clima.md, regra 10): na 1ª vez na sessão em que uma criatura no auge (com a aura dourada) aparece na
## tela, a dica DICA_AUGE explica o brilho.

const VERDE := Color(0.4, 1.0, 0.55)
const AMARELO := Color(1.0, 0.86, 0.3)
const CINZA := Color(0.86, 0.88, 0.92)
const VERMELHO := Color(1.0, 0.52, 0.42)
## Dica mostrada uma vez por sessão quando a primeira criatura no auge aparece na tela.
const DICA_AUGE := "Brilho dourado = criatura no auge: o scan sai mais forte"

## true depois que a dica do auge apareceu (vale para a sessão inteira, entre Regiões e telas).
static var _dica_auge_dada := false

## Duração de um texto flutuante (s) e quanto ele sobe (px).
@export var duracao_texto := 1.8
@export var subida_texto := 80.0
## Margem da borda da tela para a seta e os textos de criatura fora da tela (px).
@export var margem_borda := 90.0
## Altura usada para o contorno da criatura (m, vezes a escala da espécie).
@export var altura_criatura := 2.3
## Dica do auge: até que distância da câmera (m) a criatura no auge conta como "vista", quanto tempo a dica fica (s) e
## de quanto em quanto tempo (s) a tela é conferida.
@export var alcance_dica_auge := 60.0
@export var duracao_dica_auge := 5.0
@export var intervalo_dica_auge := 0.25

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
var _criaturas: Array[Criatura] = []
var _dica_auge_t := 0.0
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

## Percepção: explorador (postura, Fôlego), criaturas com sentidos e os ajustes (alcance do ícone, setas).
var _explorador: Explorador
var _sentidos: Array[Criatura] = []
var _aj_percepcao: AjustesPercepcao
var _dano_t := 99.0
## Barra de Fôlego: largura e altura (px) e distância da borda de baixo (px).
@export var largura_folego := 360.0
@export var altura_folego := 14.0
@export var base_folego := 64.0
## Margem dos elementos de canto (px; hud-exploracao.md: 32) e quanto a postura sobe para não cobrir a ajuda de
## controles do canto inferior esquerdo (px).
@export var margem_canto := 32.0
@export var subida_postura := 64.0

## Relógio do mundo (período, clima e tempo até a virada) e a função que diz a região atual; null = sem tempo.
var _relogio_mundo: Object
var _regiao_agora: Callable = Callable()

## Ecos do scanner e os bloqueios (null = sem ecos nesta Região).
var _ecos: Ecos
var _travessia: Travessia
## Bloqueio que recebeu um eco que não serve e quanto tempo o efeito certo ainda fica na tela.
var _certo: Bloqueio
var _certo_t := 0.0
## Raio (px) do eco ativo e dos outros dois no canto inferior direito.
@export var raio_eco := 40.0
@export var raio_eco_menor := 24.0
## Nome do elemento no texto do eco ("ECO DE FOGO").
const NOMES_ELEMENTO := {&"brasa": "FOGO", &"mare": "ÁGUA", &"pedra": "PEDRA", &"tempestade": "VENTO"}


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
	_criaturas = criaturas.duplicate()
	for c: Criatura in criaturas:
		c.estimulo_recebido.connect(_ao_estimulo)
		c.preparando_poder.connect(_ao_preparar)
		c.poder_anunciado.connect(_ao_anunciar)


## Liga a percepção: ícones ?/! e setas das criaturas, Fôlego e postura do explorador (a raiz da Região chama).
func ligar_percepcao(explorador: Explorador, criaturas: Array[Criatura], aj: AjustesPercepcao) -> void:
	_explorador = explorador
	_sentidos = criaturas.duplicate()
	_aj_percepcao = aj
	if not explorador.golpeado.is_connected(_ao_golpe):
		explorador.golpeado.connect(_ao_golpe)
	for c: Criatura in _sentidos:
		if not c.percepcao_mudou.is_connected(_ao_mudar_percepcao):
			c.percepcao_mudou.connect(_ao_mudar_percepcao)
			c.saiu_de_cena.connect(_ao_sair_de_cena)


## Liga os ecos (canto inferior direito) e os bloqueios (ícone ao mirar). A raiz da Região chama.
func ligar_ecos(ecos: Ecos, travessia: Travessia) -> void:
	_ecos = ecos
	_travessia = travessia
	if not ecos.eco_usado.is_connected(_ao_usar_eco):
		ecos.eco_usado.connect(_ao_usar_eco)
		ecos.efeito_certo.connect(_ao_efeito_certo)
		ecos.sem_eco.connect(_ao_sem_eco)
		ecos.em_recarga.connect(func() -> void: _bip(0.6))


## Cor do ícone do bloqueio mirado agora: VERDE se um eco equipado serve, CINZA (branco) se nenhum; transparente sem
## bloqueio mirado.
func cor_icone_bloqueio() -> Color:
	if _ecos == null or not is_instance_valid(_ecos.alvo):
		return Color.TRANSPARENT
	return VERDE if RegrasTravessia.algum_serve(_ecos.alvo.dados, _ecos.efeitos_equipados()) else Color.WHITE


## Bloqueio cujo efeito certo está na tela (null se nenhum).
func bloqueio_com_efeito_certo() -> Bloqueio:
	return _certo if _certo_t > 0.0 and is_instance_valid(_certo) else null


## Texto flutuante preso num ponto do mundo (sobe e some).
func mostrar_texto_em(texto: String, cor: Color, tamanho: int, pos: Vector3) -> void:
	_textos.append({"texto": texto, "cor": cor, "tam": tamanho, "criatura": null, "pos": pos, "fixo": false,
			"tela": Vector2.ZERO, "t": 0.0, "dur": duracao_texto, "desvio": 0.0})


## Ícone sobre a criatura agora: &"?" (Desconfiada / Procurando), &"!" (Alerta) ou &"" (Calma, fora de cena ou
## além de alcance_icone).
func icone_de(c: Criatura) -> StringName:
	if not is_instance_valid(c) or c.percepcao == null or c.fora_de_cena or _aj_percepcao == null:
		return &""
	if _explorador != null and c.global_position.distance_to(_explorador.global_position) > _aj_percepcao.alcance_icone:
		return &""
	match c.estado_percepcao():
		RegrasPercepcao.ALERTA:
			return &"!"
		RegrasPercepcao.DESCONFIADA, RegrasPercepcao.PROCURANDO:
			return &"?"
	return &""


## true se a barra de Fôlego aparece (só abaixo do máximo; hud-exploracao.md AC 1).
func barra_folego_visivel() -> bool:
	return _explorador != null and _explorador.folego != null and _explorador.folego.valor < _explorador.folego.ajustes.folego_max


## Texto da postura/ruído no canto ("AGACHADO · escondido", "CORRENDO"...).
func texto_postura() -> String:
	if _explorador == null:
		return ""
	var t := "PARADO"
	match _explorador.ritmo:
		RegrasMovimento.Ritmo.AGACHADO:
			t = "AGACHADO"
		RegrasMovimento.Ritmo.ANDAR:
			t = "ANDANDO"
		RegrasMovimento.Ritmo.CORRER:
			t = "CORRENDO"
		_:
			t = "AGACHADO" if _explorador.agachado else "PARADO"
	if _explorador.escondido():
		t += "  ·  escondido"
	return t


## Aviso da derrota (antes da troca de cena).
func mostrar_derrota() -> void:
	mostrar_aviso("SEM FÔLEGO", VERMELHO, 64, Vector2(0.5, 0.4), 2.0)
	mostrar_aviso("de volta ao último Portal", CINZA, 30, Vector2(0.5, 0.47), 2.0)
	_piscar(VERMELHO)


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


## true se a dica do auge já apareceu nesta sessão.
static func dica_auge_dada() -> bool:
	return _dica_auge_dada


## Volta a dica do auge para "não mostrada" (testes e capturas).
static func zerar_dica_auge() -> void:
	_dica_auge_dada = false


## true se a criatura está no auge, em cena, na frente da câmera, dentro da tela e a até `alcance_dica_auge`.
func auge_na_tela(c: Criatura) -> bool:
	if _olho == null or not _olho.is_inside_tree() or not is_instance_valid(c) or not c.is_inside_tree():
		return false
	# A anciã conta como auge, mas a aura dela é prateada: a dica do brilho dourado não fala dela.
	if c.estado_atual != RegrasCriatura.AUGE or c.fora_de_cena or c.ancia:
		return false
	var p: Vector3 = c.global_position + Vector3.UP
	if _olho.global_position.distance_to(p) > alcance_dica_auge or _olho.is_position_behind(p):
		return false
	return _olho.get_viewport().get_visible_rect().has_point(_olho.unproject_position(p))


## Mostra a dica do auge se ela ainda não saiu nesta sessão e alguma criatura no auge está na tela. true se mostrou.
func conferir_dica_auge() -> bool:
	if _dica_auge_dada:
		return false
	for c: Criatura in _criaturas:
		if auge_na_tela(c):
			_dica_auge_dada = true
			mostrar_aviso(DICA_AUGE, Tema.OURO_CLARO, 30, Vector2(0.5, 0.3), duracao_dica_auge)
			return true
	return false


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
	_dano_t += delta
	_certo_t = maxf(0.0, _certo_t - delta)
	_dica_auge_t -= delta
	if not _dica_auge_dada and _dica_auge_t <= 0.0:
		_dica_auge_t = intervalo_dica_auge
		conferir_dica_auge()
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


func _ao_mudar_percepcao(c: Criatura, estado: StringName) -> void:
	match estado:
		RegrasPercepcao.ALERTA:
			mostrar_texto("te viu!", VERMELHO, 40, c)
			mostrar_aviso(_dica_alerta(c), VERMELHO, 30, Vector2(0.5, 0.2), 2.4)
			_bip(0.7)
		RegrasPercepcao.PROCURANDO:
			mostrar_texto("perdeu você de vista...", AMARELO, 30, c)


## Dica de contexto ao ser notado (hud-exploracao.md, regra 1: "Ela te viu! ..."), pelo temperamento.
func _dica_alerta(c: Criatura) -> String:
	var t := RegrasCriatura.temperamento_efetivo(c.especie.temperamento if c.especie else &"", c.ferida)
	match t:
		RegrasCriatura.ARISCA:
			return "Ela te viu! Vai fugir: o que já registrou dela se perde se ela sumir"
		RegrasCriatura.TERRITORIAL:
			return "Ela te viu! Vai atacar: corra (Shift) ou saia de vista por 4 s"
	return "Ela te viu! Vai te seguir de longe: não chegue a menos de 3 m"


func _ao_sair_de_cena(c: Criatura) -> void:
	mostrar_texto("fugiu!", AMARELO, 36, c)


func _ao_golpe(dano: float, _origem: Vector3) -> void:
	_dano_t = 0.0
	_piscar(VERMELHO)
	if _explorador != null:
		_textos.append({"texto": "-%d" % int(roundf(dano)), "cor": VERMELHO, "tam": 40, "criatura": null,
				"pos": _explorador.global_position + Vector3.UP * 2.0, "fixo": false, "tela": Vector2.ZERO,
				"t": 0.0, "dur": 1.0, "desvio": 0.0})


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
	_desenhar_percepcao()
	for e: Dictionary in _textos:
		_desenhar_texto(e)
	if _explorador != null:
		_desenhar_folego()
		_desenhar_postura()
	if _ecos != null:
		_desenhar_bloqueio()
		_desenhar_ecos()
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


## Ícones ?/! sobre as criaturas na tela e setas na borda para as de fora (até max_setas, as mais perto).
func _desenhar_percepcao() -> void:
	var fora: Array[Dictionary] = []
	for c: Criatura in _sentidos:
		var icone := icone_de(c)
		if icone == &"" or not c.is_inside_tree():
			continue
		var escala: float = c.especie.escala if c.especie != null else 1.0
		var pr: Dictionary = _projetar(c.global_position + Vector3.UP * (altura_criatura * escala + 0.9))
		var alerta := icone == &"!"
		var cor: Color = Color(1.0, 0.3, 0.22) if alerta else AMARELO
		if bool(pr["fora"]):
			var d: float = c.global_position.distance_to(_explorador.global_position) if _explorador else 0.0
			fora.append({"pos": pr["pos"], "dir": pr["dir"], "cor": cor, "icone": icone, "d": d})
			continue
		var pos: Vector2 = pr["pos"]
		var r := 22.0
		draw_circle(pos, r, Color(0.06, 0.05, 0.04, 0.82))
		if alerta:
			draw_arc(pos, r, 0.0, TAU, 32, cor, 4.0, true)
		else:
			draw_arc(pos, r, 0.0, TAU, 32, Color(cor, 0.25), 4.0, true)
			var f: float = c.percepcao.medidor.fracao()
			draw_arc(pos, r, -PI * 0.5, -PI * 0.5 + TAU * f, 32, cor, 4.0, true)
		_texto_centro(String(icone), pos + Vector2(0, 12), 34, cor)
	fora.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
	var n_setas: int = _aj_percepcao.max_setas if _aj_percepcao else 4
	for i: int in mini(fora.size(), n_setas):
		var it: Dictionary = fora[i]
		var pos: Vector2 = it["pos"]
		var dir: Vector2 = it["dir"]
		var perp := Vector2(-dir.y, dir.x)
		var cor: Color = it["cor"]
		var seta := PackedVector2Array([pos + dir * 30.0, pos - dir * 14.0 + perp * 22.0, pos - dir * 14.0 - perp * 22.0])
		draw_colored_polygon(seta, cor)
		seta.append(seta[0])
		draw_polyline(seta, Color(0, 0, 0, 0.8), 2.0, true)
		draw_circle(pos - dir * 44.0, 20.0, Color(0.06, 0.05, 0.04, 0.82))
		draw_arc(pos - dir * 44.0, 20.0, 0.0, TAU, 24, cor, 3.0, true)
		_texto_centro(String(it["icone"]), pos - dir * 44.0 + Vector2(0, 11), 30, cor)


## Barra de Fôlego no centro de baixo (só abaixo do máximo); treme um pouco logo depois de um golpe.
func _desenhar_folego() -> void:
	if not barra_folego_visivel():
		return
	var f: float = _explorador.folego.fracao()
	var tremor := Vector2.ZERO
	if _dano_t < 0.3:
		tremor = Vector2(sin(_relogio * 90.0) * 4.0, 0.0)
	var r := Rect2(size.x * 0.5 - largura_folego * 0.5, size.y - base_folego, largura_folego, altura_folego)
	r.position += tremor
	draw_rect(r.grow(3.0), Color(Tema.CARVAO, 0.85))
	var cor := VERDE.lerp(Color(1.0, 0.3, 0.22), clampf(1.0 - f * 1.6, 0.0, 1.0))
	draw_rect(Rect2(r.position, Vector2(r.size.x * f, r.size.y)), cor)
	_texto_centro("FÔLEGO  %d" % int(ceilf(_explorador.folego.valor)), Vector2(size.x * 0.5, r.position.y - 8.0) + tremor,
			20, Tema.TEXTO)


## Postura e ruído no canto inferior esquerdo: o texto e três barrinhas do nível de ruído do ritmo.
func _desenhar_postura() -> void:
	var texto := texto_postura()
	var base := Vector2(margem_canto, size.y - margem_canto - subida_postura)
	var largura: float = _fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_style_box(Tema.caixa(Color(Tema.CARVAO, 0.7), Color(Tema.OURO, 0.4), 1, 6),
			Rect2(base + Vector2(-10.0, -34.0), Vector2(largura + 66.0, 44.0)))
	var nivel := RegrasMovimento.nivel_ruido(_explorador.ritmo, _explorador.ajustes)
	var barras := 0
	if nivel > 0.0:
		barras = 1 if nivel < 0.3 else (2 if nivel < 0.8 else 3)
	for i: int in 3:
		var h := 8.0 + 7.0 * i
		var cor: Color = Color(1.0, 0.3, 0.22) if barras == 3 else AMARELO
		var acesa := i < barras
		draw_rect(Rect2(base + Vector2(i * 12.0, -h), Vector2(8.0, h)), cor if acesa else Color(1, 1, 1, 0.18))
	var cor_t: Color = VERDE if _explorador.escondido() else Tema.TEXTO
	_texto_lateral(texto, base + Vector2(46.0, -4.0), 22, cor_t)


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


# --- Ecos e bloqueios -------------------------------------------------------------------------------------------

func _ao_usar_eco(poder: PoderDados, ponto: Vector3, resultado: StringName) -> void:
	var el := StringName(poder.elemento_principal())
	var cor: Color = Ecos.CORES.get(el, CINZA)
	mostrar_texto_em("ECO DE %s" % NOMES_ELEMENTO.get(el, "ECO"), cor, 30, ponto + Vector3.UP * 1.2)
	match resultado:
		RegrasTravessia.ABRIU:
			mostrar_aviso("CAMINHO ABERTO!", VERDE, 44, Vector2(0.5, 0.3), 1.8)
			_piscar(Color(VERDE, 0.18))
			_bip(1.6)
		RegrasTravessia.PARCIAL:
			mostrar_texto_em("rachou... mais um", AMARELO, 28, ponto + Vector3.UP * 2.2)
		RegrasTravessia.NAO_SERVE:
			mostrar_texto_em("não serve aqui", VERMELHO, 28, ponto + Vector3.UP * 2.2)
			_bip(0.7)


func _ao_efeito_certo(b: Bloqueio) -> void:
	_certo = b
	_certo_t = _ecos.ajustes.tempo_icone_certo if _ecos.ajustes else 2.0


func _ao_sem_eco() -> void:
	mostrar_aviso("Sem eco: escaneie uma criatura para ganhar ecos", CINZA, 26, Vector2(0.5, 0.78), 1.6)
	_bip(0.5)


## Sobre o bloqueio mirado (ou o que acabou de receber um eco que não serve): a marca dourada e os ícones dos efeitos
## que o abrem, verdes se um eco equipado serve, brancos se não (regra 6).
func _desenhar_bloqueio() -> void:
	var b: Bloqueio = bloqueio_com_efeito_certo()
	var destaque := b != null
	if b == null:
		b = _ecos.alvo
	if not is_instance_valid(b) or not b.is_inside_tree() or b.dados == null:
		return
	var p3: Vector3 = b.global_position + Vector3.UP * (b.altura_marca + 0.9)
	if _olho.is_position_behind(p3):
		return
	var p: Vector2 = _olho.unproject_position(p3)
	var efeitos := b.efeitos()
	var serve := RegrasTravessia.algum_serve(b.dados, _ecos.efeitos_equipados())
	var cor: Color = VERDE if serve else Color.WHITE
	if destaque and not serve:
		cor = Color(1.0, 0.9, 0.5)
	var r := 26.0
	var nomes: Array[String] = []
	var passo := r * 2.0 + 14.0
	for i: int in efeitos.size():
		var nome: String = RegrasTravessia.NOMES.get(efeitos[i], String(efeitos[i]))
		if i > 0:
			nome = "ou " + nome
			if b.dados.usos_alternativa > 1 and efeitos[i] == b.dados.efeito_alternativo:
				nome += " ×%d" % b.dados.usos_alternativa
		nomes.append(nome)
		passo = maxf(passo, _fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 20.0)
	var x0 := p.x - passo * (efeitos.size() - 1) * 0.5
	for i: int in efeitos.size():
		var c := Vector2(x0 + passo * i, p.y)
		draw_circle(c, r + 4.0, Color(Tema.CARVAO, 0.82))
		draw_arc(c, r + 4.0, 0.0, TAU, 32, Bloqueio.COR_OURO, 3.0, true)
		IconesTravessia.desenhar(self, c, r * 0.62, efeitos[i], cor)
		_texto_centro(nomes[i], c + Vector2(0, r + 26.0), 18, cor)
	_texto_centro(b.dados.nome, Vector2(p.x, p.y - r - 14.0), 20, Bloqueio.COR_OURO)
	if destaque:
		_texto_centro("precisa de:", Vector2(p.x, p.y - r - 40.0), 20, Color(1.0, 0.9, 0.5))


## Canto inferior direito: o eco ativo grande (ícone do terreno, nome, recarga) e os outros dois menores, com as
## teclas (hud-exploracao.md, regra 1).
func _desenhar_ecos() -> void:
	var lista := _ecos.equipados()
	var base := Vector2(size.x - margem_canto - raio_eco - 8.0, size.y - margem_canto - raio_eco - 64.0)
	var teclado := Entrada.dispositivo == Entrada.TECLADO_MOUSE
	if lista.is_empty():
		_texto_direita("ECOS: nenhum (escaneie uma criatura)", Vector2(size.x - margem_canto, base.y + raio_eco), 18,
				Color(Tema.TEXTO, 0.7))
		return
	var ativo := RegrasEcos.ativo_valido(_ecos.ativo, lista.size())
	var poder := lista[ativo]
	_bolha_eco(base, raio_eco, poder, true, _ecos.recarga_fracao(), "%d" % (ativo + 1))
	_texto_direita(poder.nome, Vector2(size.x - margem_canto, base.y + raio_eco + 26.0), 20, Tema.TEXTO)
	var usos: PackedStringArray = []
	for e: StringName in RegrasTravessia.efeitos_do_poder(poder):
		usos.append(RegrasTravessia.NOMES.get(e, String(e)))
	_texto_direita(" · ".join(usos), Vector2(size.x - margem_canto, base.y + raio_eco + 48.0), 17,
			Color(Tema.TEXTO, 0.75))
	var k := 0
	for i: int in lista.size():
		if i == ativo:
			continue
		var c := base + Vector2(-raio_eco - 22.0 - raio_eco_menor - k * (raio_eco_menor * 2.0 + 12.0), raio_eco * 0.35)
		_bolha_eco(c, raio_eco_menor, lista[i], false, 1.0, "%d" % (i + 1))
		k += 1
	var d := Entrada.dispositivo
	var dica := "[%s] usar  ·  [%s] trocar  ·  segure: todos" % [NomesBotoes.nome(&"expl_eco", d),
			NomesBotoes.nome(&"expl_eco_trocar", d)]
	if teclado:
		dica = "[%s] usar  ·  [roda] trocar  ·  1-3  ·  segure %s: todos" % [NomesBotoes.nome(&"expl_eco", d),
				NomesBotoes.nome(&"expl_eco", d)]
	_texto_direita(dica, Vector2(size.x - margem_canto, base.y - raio_eco - 14.0), 16, Color(Tema.TEXTO, 0.65))


func _bolha_eco(c: Vector2, r: float, poder: PoderDados, ativo: bool, fracao: float, tecla: String) -> void:
	var cor: Color = Ecos.CORES.get(StringName(poder.elemento_principal()), CINZA)
	draw_circle(c, r, Color(Tema.CARVAO, 0.85 if ativo else 0.7))
	draw_arc(c, r, 0.0, TAU, 40, Color(cor, 0.35), 3.0, true)
	if fracao < 1.0:
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * fracao, 40, cor, 4.0, true)
	else:
		draw_arc(c, r, 0.0, TAU, 40, cor if ativo else Color(cor, 0.7), 3.0, true)
	var efeitos := RegrasTravessia.efeitos_do_poder(poder)
	var principal: StringName = efeitos[0] if not efeitos.is_empty() else &""
	IconesTravessia.desenhar(self, c, r * 0.55, principal, cor if fracao >= 1.0 else Color(cor, 0.45))
	if efeitos.size() > 1:
		var m := c + Vector2(r * 0.72, -r * 0.72)
		draw_circle(m, r * 0.34, Color(Tema.CARVAO, 0.95))
		IconesTravessia.desenhar(self, m, r * 0.22, efeitos[1], Color.WHITE)
	_texto_centro(tecla, c + Vector2(-r * 0.78, r * 0.95), 14 if not ativo else 16, Color(Tema.TEXTO, 0.8))


func _texto_direita(texto: String, p: Vector2, tamanho: int, cor: Color) -> void:
	var largura: float = _fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	_texto_lateral(texto, Vector2(p.x - largura, p.y), tamanho, cor)
