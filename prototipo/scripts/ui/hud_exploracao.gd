class_name HudExploracao
extends Control
## Feedback do scan e da provocação NO MUNDO (playtest do Marco A, 2026-11-21: "não dá para saber quando ele vai
## usar"; hud-exploracao.md). Camada 2D sobre a cena, que só reage a sinais (Scan, Criatura) e projeta a posição das
## criaturas pela câmera: textos flutuantes ("MARCADA!", "fora da tela: não contou"),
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
## Chaves e travessia (travessia-e-bloqueios.md, regras 12 e UI Requirements; direção B de 2026-12-20): no canto
## inferior direito só a chave ativa (ícone, verbo, "usar" e "trocar"), com a recarga de 3 s; sobre o bloqueio mirado
## (até 15 m) o nome e o verbo da chave que o abre, verde se aprendida e branco se não; ao aprender, "Nova chave: X".
## Auge (tempo-e-clima.md, regra 10): sem dica escrita (pedido de 2026-12-20); a aura dourada e as três estrelas
## douradas da etiqueta da criatura marcada bastam (o estado é mostrado em estrelas: RegrasEstadoCarta).

## Cores do guia de interface (design/ux/guia-de-interface.md): Vida, Ouro claro, Texto suave e Alerta.
const VERDE := Color("#1ee891")
## Ícone de corrida (gerado; branco com alfa, pintado na cor do estado).
const ICONE_CORRER: Texture2D = preload("res://ui/hud_exploracao/correr.png")
const AMARELO := Color("#ffd24d")
const CINZA := Color(0.86, 0.88, 0.92)
const VERMELHO := Color("#ff6a7a")
## Raio das estrelas da HUD (aviso de carta repetida e etiqueta da criatura marcada no auge).
const RAIO_ESTRELA_AVISO := 11.0
const RAIO_ESTRELA_ETIQUETA := 8.0
## Quanto (px) a reação da criatura ao te ver nasce acima do ícone "!" da percepção, para não ficar por baixo dele.
const ACIMA_DO_ICONE := 46.0
## Dica mostrada uma vez por sessão quando a primeira criatura no auge aparece na tela.


## Escala dos textos flutuantes e avisos (o HUD limpo fala baixo: 0,6 dos tamanhos originais).
@export var escala_textos := 0.6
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
## A etiqueta da criatura marcada está à esquerda do anel (com tolerância para não ficar pulando).
var _etiqueta_esquerda := false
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
## Pop dos ícones ?/! (juice): criatura -> [ícone atual, segundos desde que ele apareceu].
var _icones: Dictionary = {}
## Bússola: [{"id", "nome", "no": Node3D, "tipo": &"no" | &"passagem", "legenda"}] (vazio = sem bússola).
var _alvos_bussola: Array[Dictionary] = []
## Faixa da região: texto, subtítulo, cor e tempo desde o anúncio.
var _regiao_nome := ""
var _regiao_sub := ""
var _regiao_cor := Color.WHITE
var _regiao_t := 99.0

## Bússola: largura (px), altura (px), topo (px) e o campo de visão que ela cobre (graus de cada lado).
@export var largura_bussola := 640.0
@export var altura_bussola := 34.0
@export var topo_bussola := 12.0
@export var campo_bussola := 100.0
## Faixa da região: segundos aparecendo, inteira e sumindo (~3 s no total), e a distância (px) entre a bússola e
## o alto dela (no topo da tela, sem cobrir o Explorador nem o visor de mira no centro).
@export var faixa_entrada := 0.3
@export var faixa_inteira := 2.0
@export var faixa_saida := 0.7
@export var faixa_afastamento := 45.0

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

## Chaves do scanner e os bloqueios (null = sem chaves nesta Região).
var _ecos: Ecos
var _travessia: Travessia
## Bloqueio que recebeu um eco que não serve e quanto tempo o efeito certo ainda fica na tela.
var _certo: Bloqueio
var _certo_t := 0.0
## Glifos da chave: usar e trocar, embaixo do círculo. Seguem a opacidade da chave.
var _glifo_usar: GlifoBotao
var _glifo_trocar: GlifoBotao
## Dicas embaixo da tela ao mirar um bloqueio (padrão DicaInteracao: tag colada ao verbo): "[usar] Queimar" quando a
## chave ativa abre o bloqueio, "[trocar] Trocar para Queimar" quando a chave certa foi aprendida mas não está ativa.
var _dica_usar: DicaInteracao
var _dica_trocar: DicaInteracao
## Opacidade atual da chave ativa (sobe ao trocar/usar/mirar um bloqueio; desce para fantasma).
var _alfa_ecos := 0.0
## Segundos até a marca se perder por distância (-1 = sem contagem).
var _perda_restante := -1.0
## Segundos restantes dos detalhes dos ecos na tela e quanto eles ficam depois de trocar ou usar (s).
var _detalhe_ecos_t := 0.0
@export var tempo_detalhe_ecos := 4.0
## Nome do elemento no texto do eco ("ECO DE FOGO").
## Níveis de foco do HUD (design/ux/hud-regiao-conceitos.md, direção F + H): nítido só no que está em uso; contexto
## translúcido; o que não está em uso, fantasma.
const ALFA_FOCO := 1.0
const ALFA_CONTEXTO := 0.55
const ALFA_FANTASMA := 0.2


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
	scan.perda_marca_mudou.connect(func(r: float) -> void: _perda_restante = r)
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
	if _glifo_usar == null:
		_montar_glifos_ecos()
		ecos.ativo_mudou.connect(func(_i: int) -> void: _detalhe_ecos_t = tempo_detalhe_ecos)
		ecos.ecos_mudaram.connect(func() -> void: _detalhe_ecos_t = tempo_detalhe_ecos)
		_detalhe_ecos_t = tempo_detalhe_ecos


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


## A postura só aparece quando muda o risco: agachado, escondido ou correndo. Parado e andando, o canto fica livre.
func postura_visivel() -> bool:
	if _explorador == null:
		return false
	return _explorador.agachado or _explorador.escondido() or _explorador.ritmo == RegrasMovimento.Ritmo.CORRER \
			or _explorador.ritmo == RegrasMovimento.Ritmo.AGACHADO


## Os detalhes dos ecos (nome, usos e glifos) aparecem ao trocar ou usar um eco e ao mirar um bloqueio; fora disso
## ficam só as bolhas.
func detalhes_ecos_visiveis() -> bool:
	return _ecos != null and (_detalhe_ecos_t > 0.0 or is_instance_valid(_ecos.alvo))


## Aviso da derrota (antes da troca de cena).
func mostrar_derrota() -> void:
	mostrar_aviso("SEM FÔLEGO", VERMELHO, 64, Vector2(0.5, 0.4), 2.0)
	mostrar_aviso("de volta ao último Portal", CINZA, 30, Vector2(0.5, 0.47), 2.0)
	_piscar(VERMELHO)


## Liga a bússola do topo aos Nós e às passagens do mundo: [{"id": StringName, "nome": String, "no": Node3D, "tipo":
## &"no" (padrão) | &"passagem", "legenda": String (a região a que leva, ao lado da distância; vazia = só a distância)}].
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
## &"passagem" | &"marcada" | &"cardeal", "distancia": float, "legenda": String}]. Os que estão fora do campo da bússola não entram.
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
		_item_bussola(r, String(a["nome"]), atan2(d.x, -d.z) - rumo, StringName(a.get("tipo", &"no")),
				Vector2(d.x, d.z).length(), String(a.get("legenda", "")))
	var m: Criatura = criatura_marcada()
	if m != null and m.is_inside_tree():
		var dm: Vector3 = m.global_position - olho
		_item_bussola(r, "MARCADA", atan2(dm.x, -dm.z) - rumo, &"marcada", Vector2(dm.x, dm.z).length())
	return r


func _item_bussola(lista: Array[Dictionary], rotulo: String, angulo: float, tipo: StringName, distancia: float,
		legenda := "") -> void:
	var a: float = rad_to_deg(wrapf(angulo, -PI, PI))
	if absf(a) > campo_bussola:
		return
	lista.append({"rotulo": rotulo, "x": a / campo_bussola * largura_bussola * 0.5, "tipo": tipo, "distancia": distancia,
		"legenda": legenda})


## Textos visíveis agora (testes e ferramentas de captura).
func textos_visiveis() -> PackedStringArray:
	var r := PackedStringArray()
	for e: Dictionary in _textos:
		if not e.has("estados"):
			r.append(String(e["texto"]))
	return r


## Estados da espécie que o aviso de carta repetida mostra como "já tem" (testes); vazio sem esse aviso.
func estados_no_aviso() -> Array:
	for e: Dictionary in _textos:
		if e.has("estados"):
			return e["estados"]
	return []


## Criatura com o contorno de marcada (null se nenhuma).
func criatura_marcada() -> Criatura:
	return _marcada if is_instance_valid(_marcada) else null


## true enquanto o indicador "vai usar um poder" está sobre a criatura.
func avisando_poder(c: Criatura) -> bool:
	return _preparando.has(c)


## Texto flutuante sobre uma criatura (sobe e some). Os textos anteriores da mesma criatura sobem para dar lugar.
## `acima` (px) faz o texto nascer mais alto (ex.: acima do ícone "!" da percepção).
func mostrar_texto(texto: String, cor: Color, tamanho: int, c: Criatura, acima := 0.0) -> void:
	# Os anteriores sobem deslizando até o lugar novo (desvio_alvo), não de uma vez.
	for e: Dictionary in _textos:
		if not bool(e["fixo"]) and e["criatura"] == c:
			e["desvio_alvo"] = float(e.get("desvio_alvo", e["desvio"])) + float(tamanho) + 10.0
	var pos: Vector3 = c.global_position if is_instance_valid(c) and c.is_inside_tree() else Vector3.ZERO
	_textos.append({"texto": texto, "cor": cor, "tam": tamanho, "criatura": c, "pos": pos, "fixo": false,
			"tela": Vector2.ZERO, "t": 0.0, "dur": duracao_texto, "desvio": acima})


## Os três estados da espécie em estrelas, presos num ponto da tela (carta repetida): cheias = o jogador já tem a
## carta nesse estado; só contorno = falta escanear nesse estado.
func _aviso_estados(especie_id: StringName, tela: Vector2, duracao: float) -> void:
	var scans: Array[ScanDados] = []
	if Jogo.estado != null:
		scans = Jogo.estado.colecao.scans
	_textos.append({"texto": "", "cor": Tema.TEXTO, "tam": 30, "criatura": null, "pos": Vector3.ZERO, "fixo": true,
			"tela": tela, "t": 0.0, "dur": duracao, "desvio": 0.0,
			"estados": RegrasEstadoCarta.estados_da_especie(scans, especie_id)})


## Aviso preso num ponto da tela (fração da largura e da altura), para o momento da carta nova.
func mostrar_aviso(texto: String, cor: Color, tamanho: int, tela: Vector2, duracao: float) -> void:
	_textos.append({"texto": texto, "cor": cor, "tam": tamanho, "criatura": null, "pos": Vector3.ZERO,
			"fixo": true, "tela": tela, "t": 0.0, "dur": duracao, "desvio": 0.0})


func _process(delta: float) -> void:
	_relogio += delta
	_regiao_t += delta
	_dano_t += delta
	_certo_t = maxf(0.0, _certo_t - delta)
	_atualizar_icones(delta)
	_detalhe_ecos_t = maxf(0.0, _detalhe_ecos_t - delta)
	if _ecos != null:
		var alvo_alfa: float = ALFA_FOCO if detalhes_ecos_visiveis() else ALFA_FANTASMA
		if _ecos.chaves().is_empty():
			alvo_alfa = 0.0
		_alfa_ecos = move_toward(_alfa_ecos, alvo_alfa, delta * 3.0)
	for i: int in range(_textos.size() - 1, -1, -1):
		var e: Dictionary = _textos[i]
		e["t"] = float(e["t"]) + delta
		if e.has("desvio_alvo"):
			e["desvio"] = lerpf(float(e["desvio"]), float(e["desvio_alvo"]), 1.0 - exp(-14.0 * delta))
		if float(e["t"]) >= float(e["dur"]):
			_textos.remove_at(i)
	for c: Variant in _preparando.keys():
		var resto: float = float(_preparando[c]) - delta
		if resto <= 0.0 or not is_instance_valid(c):
			_preparando.erase(c)
		else:
			_preparando[c] = resto
	_atualizar_dica_bloqueio()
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
	# O aviso do registro é fala do Lume (OuvinteCompanheiro, gatilho "registro"; pedido de 2026-12-20), não texto
	# flutuante: aqui fica só o flash e o bip.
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
	# A raiz (Regiao) registra a carta no mesmo sinal; o aviso espera para saber se ela era repetida.
	_avisar_conclusao.call_deferred(s)


func _avisar_conclusao(s: ScanDados) -> void:
	var especie: MonstroDados = Dados.monstro(s.especie_id)
	var nome: String = especie.nome if especie != null else String(s.especie_id)
	if Jogo.ultimo_repetido == s:
		mostrar_aviso("VOCÊ JÁ TEM ESTA CARTA: %s" % nome, Tema.TEXTO, 52, Vector2(0.5, 0.36), 4.0)
		mostrar_aviso("Escaneie em outro estado para uma carta diferente.", Tema.TEXTO_SUAVE, 30, Vector2(0.5, 0.43),
			4.0)
		_aviso_estados(s.especie_id, Vector2(0.5, 0.48), 4.0)
		_bip(1.0)
		return
	var melhor: bool = Jogo.estado != null and Pasta.versao_melhor(Jogo.estado.colecao, s)
	mostrar_aviso(("VERSÃO MELHOR: %s" if melhor else "CARTA NOVA: %s") % nome, Tema.OURO_CLARO, 60,
		Vector2(0.5, 0.36), 4.0)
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
			# Reação curta em cima da criatura, só a intenção (playtest de 2026-12-19: a frase longa no topo, no meio
			# da reação, ninguém lia). O "!" sobre a cabeça já diz que ela te viu.
			# A intenção (seguir, fugir, atacar) é fala do Lume (OuvinteCompanheiro.gatilho_intencao; pedido de
			# 2026-12-20): aqui fica só o "!" e o bip.
			_bip(0.7)
		RegrasPercepcao.PROCURANDO:
			mostrar_texto("perdeu você de vista...", AMARELO, 30, c)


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
	_flash.color = Color(cor, 0.2 * Preferencias.intensidade_efeitos())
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
	_desenhar_portal()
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


## Período e clima no canto superior direito, translúcidos e sem caixa: o ícone do período tem o anel do tempo até a
## virada (tempo-e-clima.md, UI Requirements: anel, não números); uma linha fina que some para a esquerda embaixo.
func _desenhar_tempo() -> void:
	var a: float = ALFA_CONTEXTO
	var y: float = margem_canto + 6.0
	var periodo: StringName = _relogio_mundo.call(&"periodo")
	var clima: StringName = _clima_agora()
	var c_clima := Vector2(size.x - margem_canto - 20.0, y)
	var c_per := c_clima - Vector2(54.0, 0.0)
	var fracao: float = _relogio_mundo.call(&"fracao_periodo")
	draw_arc(c_per, 19.0, 0.0, TAU, 32, Color(Tema.OURO, 0.2 * a), 2.5, true)
	draw_arc(c_per, 19.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - fracao), 32, Color(Tema.OURO, 0.9 * a), 2.5, true)
	IconesTempo.periodo(self, c_per, 11.0, periodo)
	IconesTempo.clima(self, c_clima, 12.0, clima)
	_linha_fade(Vector2(c_clima.x + 20.0, y + 30.0), 220.0, -1.0, Color(Tema.OURO, 0.6 * a))


## Caixa das peças do HUD (guia de interface: carvão translúcido, contorno escuro, borda de ouro escuro, cantos
## chanfrados).
func _caixa_hud(borda := ConstrutorTema.OURO_ESCURO) -> StyleBoxFlat:
	return ConstrutorTema.caixa(Color(ConstrutorTema.CARVAO, 0.82), borda, 2, ConstrutorTema.CANTO_CHIP + 4,
			Color(ConstrutorTema.CONTORNO, 0.9), 2)


func _texto_lateral(texto: String, p: Vector2, tamanho: int, cor: Color) -> void:
	draw_string_outline(_fonte, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 6, Color(0, 0, 0, 0.8 * cor.a))
	draw_string(_fonte, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)


## Bússola no topo, sem caixa: uma linha fina que some nas pontas, marcas, letras, os Nós (losango ciano) e as passagens
## para outras regiões (arco dourado, embaixo da linha: elas ficam bem nos pontos cardeais). Só o mais perto do centro
## ganha a legenda: a região a que leva e a distância.
func _desenhar_bussola() -> void:
	var a: float = 0.75
	var cx: float = size.x * 0.5
	var y: float = topo_bussola + altura_bussola * 0.5
	var meia: float = largura_bussola * 0.5
	_linha_fade(Vector2(cx, y + 12.0), meia, -1.0, Color(Tema.OURO, 0.7 * a))
	_linha_fade(Vector2(cx, y + 12.0), meia, 1.0, Color(Tema.OURO, 0.7 * a))
	var frente: Vector3 = -_olho.global_basis.z
	var rumo: float = rad_to_deg(atan2(frente.x, -frente.z))
	var g: float = ceilf((rumo - campo_bussola) / 15.0) * 15.0
	while g <= rumo + campo_bussola:
		var x: float = cx + (g - rumo) / campo_bussola * meia
		var k: float = 1.0 - smoothstep(0.6, 1.0, absf(x - cx) / meia)
		var alto: float = 9.0 if int(roundf(g)) % 45 == 0 else 5.0
		draw_line(Vector2(x, y + 10.0 - alto), Vector2(x, y + 10.0), Color(Tema.TEXTO, 0.5 * a * k), 1.5)
		g += 15.0
	_losango(Vector2(cx, y + 12.0), 6.0, Color(Tema.OURO, a))
	var itens := itens_bussola()
	var rotulado: Dictionary = {}
	for it: Dictionary in itens:
		if (it["tipo"] == &"no" or it["tipo"] == &"passagem") and absf(float(it["x"])) < meia * 0.3 \
				and (rotulado.is_empty() or absf(float(it["x"])) < absf(float(rotulado["x"]))):
			rotulado = it
	for it: Dictionary in itens:
		var x: float = cx + float(it["x"])
		var tipo: StringName = it["tipo"]
		var k: float = 1.0 - smoothstep(0.6, 1.0, absf(float(it["x"])) / meia)
		if tipo == &"cardeal":
			var cor: Color = Tema.OURO_CLARO if String(it["rotulo"]) == "N" else Tema.TEXTO
			_texto_centro(String(it["rotulo"]), Vector2(x, y + 2.0), 24, Color(cor, a * k), 6)
		elif tipo == &"no":
			_losango(Vector2(x, y - 4.0), 7.0, Color(ConstrutorTema.CIANO, (a + 0.25) * k))
			if it == rotulado:
				_texto_centro(_texto_legenda(it), Vector2(x, y + 36.0), 18, Color(0.7, 0.93, 1.0, (a + 0.2) * k), 5)
		elif tipo == &"passagem":
			_arco_passagem(Vector2(x, y + 32.0), Color(Tema.OURO_CLARO, (a + 0.25) * k))
			if it == rotulado:
				_texto_centro(_texto_legenda(it), Vector2(x, y + 53.0), 18, Color(Tema.OURO_CLARO, (a + 0.2) * k), 5)
		else:
			draw_circle(Vector2(x, y - 4.0), 6.0, Color(VERDE, a * k))


## Legenda do alvo da bússola: "Mar de Dunas · 80 m" ou só a distância.
func _texto_legenda(it: Dictionary) -> String:
	var metros := "%d m" % int(float(it["distancia"]))
	return metros if String(it["legenda"]) == "" else "%s · %s" % [it["legenda"], metros]


## Ícone da passagem na bússola: um arco (porta) com a base em `base`.
func _arco_passagem(base: Vector2, cor: Color) -> void:
	var pontos := PackedVector2Array([base + Vector2(-6.0, 0.0)])
	for i: int in 9:
		var ang := PI + PI * float(i) / 8.0
		pontos.append(base + Vector2(cos(ang) * 6.0, -7.0 + sin(ang) * 6.0))
	pontos.append(base + Vector2(6.0, 0.0))
	draw_polyline(pontos, Color(ConstrutorTema.CONTORNO, 0.8 * cor.a), 5.0, true)
	draw_polyline(pontos, cor, 2.5, true)


## Marcador do Portal (o Nó mais perto) flutuando sobre ele no mundo, com a distância (direção H: a informação fica
## onde ela está). Some quando o Explorador está a menos de 25 m (o Portal já está à vista).
func _desenhar_portal() -> void:
	if _alvos_bussola.is_empty() or _explorador == null:
		return
	var melhor := Vector2.ZERO
	var dist := INF
	for alvo: Dictionary in _alvos_bussola:
		var no: Node3D = alvo["no"]
		if not is_instance_valid(no) or alvo.get("tipo", &"no") != &"no":
			continue
		var d: float = no.global_position.distance_to(_explorador.global_position)
		var p3: Vector3 = no.global_position + Vector3.UP * 3.5
		if d < 25.0 or d >= dist or _olho.is_position_behind(p3):
			continue
		var q: Vector2 = _olho.unproject_position(p3)
		if q.x < 30.0 or q.x > size.x - 30.0 or q.y > size.y - 30.0:
			continue
		dist = d
		melhor = q
	if dist == INF:
		return
	var p := Vector2(melhor.x, maxf(melhor.y, topo_bussola + altura_bussola + 56.0))
	var a: float = 0.85
	draw_circle(p, 19.0, Color(ConstrutorTema.CIANO, 0.12 * a))
	_losango(p, 13.0, Color(ConstrutorTema.AZUL_NOITE, 0.6 * a))
	_losango_contorno(p, 13.0, Color(ConstrutorTema.CIANO, a), 2.5)
	_losango(p, 5.5, Color(ConstrutorTema.CIANO, a))
	_texto_lateral("%d m" % int(dist), p + Vector2(22.0, 7.0), 20, Color(0.8, 0.95, 1.0, a))


## Ondas no chão em volta do Explorador para o ruído (direção H): somem parado, fracas agachado, grandes correndo;
## verdes quando ele está escondido no capim.
## Linha fina que nasce forte em `de` e some ao longo de `comprimento` (lado: 1 = para a direita, -1 = esquerda).
func _linha_fade(de: Vector2, comprimento: float, lado: float, cor: Color) -> void:
	var passos := 12
	for i: int in passos:
		var a0: float = float(i) / float(passos)
		var a1: float = float(i + 1) / float(passos)
		draw_line(de + Vector2(lado * comprimento * a0, 0.0), de + Vector2(lado * comprimento * a1, 0.0),
				Color(cor, cor.a * (1.0 - a0)), 1.5, true)


func _losango(c: Vector2, r: float, cor: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), cor)


func _losango_contorno(c: Vector2, r: float, cor: Color, largura: float) -> void:
	draw_polyline(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0),
			c + Vector2(0, -r)]), cor, largura, true)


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
	var y: float = topo_bussola + altura_bussola + faixa_afastamento + 38.0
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


func _texto_centro(texto: String, pos: Vector2, tamanho: int, cor: Color, contorno := 10) -> void:
	var largura: float = _fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	var x: float = clampf(pos.x - largura * 0.5, 10.0, maxf(10.0, size.x - largura - 10.0))
	var p := Vector2(x, pos.y)
	draw_string_outline(_fonte, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, contorno, Color(0, 0, 0, 0.9 * cor.a))
	draw_string(_fonte, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, cor)


## Criatura marcada (direção F + H): anel fino em volta dela e uma etiqueta em forma de
## carta presa por uma linha, com o nome e um losango por habilidade (cheio = registrada); embaixo, os favoritos (ou
## as três estrelas do auge) e a contagem de perda da marca. Fora da tela: seta na borda.
func _desenhar_marcada() -> void:
	var escala: float = _marcada.especie.escala if _marcada.especie != null else 1.0
	var altura: float = altura_criatura * escala
	var base3: Vector3 = _marcada.global_position
	var pr: Dictionary = _projetar(base3 + Vector3.UP * altura * 0.45)
	var pos: Vector2 = pr["pos"]
	var vai_usar: bool = _preparando.has(_marcada)
	var cor: Color = Tema.OURO
	if vai_usar and fmod(_relogio * 6.0, 1.0) < 0.5:
		cor = AMARELO
	if bool(pr["fora"]):
		var dir: Vector2 = pr["dir"]
		var perp := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([pos + dir * 26.0, pos - dir * 12.0 + perp * 19.0,
				pos - dir * 12.0 - perp * 19.0]), cor)
		var aviso: String = "VAI USAR HABILIDADE: VIRE!" if vai_usar else String(_marcada.especie.nome if _marcada.especie else "")
		_texto_centro(aviso, pos - dir * 56.0 + Vector2(0, 8), 22, cor, 6)
		return
	var topo: Vector2 = _olho.unproject_position(base3 + Vector3.UP * altura)
	var pe: Vector2 = _olho.unproject_position(base3)
	var raio: float = clampf(absf(pe.y - topo.y) * 0.72, 40.0, 170.0)
	draw_arc(pos, raio, 0.0, TAU, 56, Color(cor, 0.85), 2.5, true)
	# Sem arco ciano de progresso (pedido de 2026-12-20): os losangos da etiqueta já mostram as habilidades
	# registradas.
	# Etiqueta-carta à direita, presa por uma linha que sai do anel.
	var ancora: Vector2 = pos + Vector2(cos(-0.35), sin(-0.35)) * raio
	var largura_tag: float = 220.0
	var tag := Rect2(ancora + Vector2(46.0, -36.0), Vector2(largura_tag, 68.0))
	# Troca de lado com tolerância: vai para a esquerda quando não cabe à direita e só volta quando sobra folga
	# (antes, perto da borda, ela pulava de um lado para o outro).
	if _etiqueta_esquerda and tag.end.x < size.x - 90.0:
		_etiqueta_esquerda = false
	elif not _etiqueta_esquerda and tag.end.x > size.x - 10.0:
		_etiqueta_esquerda = true
	if _etiqueta_esquerda:
		tag.position.x = pos.x - raio - 46.0 - largura_tag
		ancora = pos + Vector2(-cos(-0.35), sin(-0.35)) * raio
	var meio_tag := Vector2(tag.position.x if tag.position.x > pos.x else tag.end.x, tag.get_center().y)
	draw_line(ancora, meio_tag, Color(cor, 0.85), 2.0, true)
	draw_circle(ancora, 4.5, Color(cor, 0.9))
	var caixa := ConstrutorTema.caixa(Color(ConstrutorTema.AZUL_NOITE, 0.82), Color(ConstrutorTema.CIANO, 0.85), 2,
			ConstrutorTema.CANTO_CHIP + 3, Color(ConstrutorTema.CIANO, 0.18), 4)
	draw_style_box(caixa, tag)
	var nome: String = _marcada.especie.nome if _marcada.especie != null else ""
	_texto_lateral(Tema.reticencias(_fonte, nome, 22, largura_tag - 32.0), tag.position + Vector2(16.0, 28.0), 22,
			Tema.TEXTO)
	for i: int in _total:
		var c := tag.position + Vector2(25.0 + i * 28.0, 49.0)
		if i < _registrados:
			_losango(c, 8.0, Tema.OURO)
		else:
			_losango_contorno(c, 7.0, Color(Tema.TEXTO, 0.7), 2.0)
	_desenhar_favoritos(Vector2(tag.end.x - 14.0, tag.position.y + 49.0))
	if _perda_restante >= 0.0:
		_texto_lateral("longe: some em %d s" % ceili(_perda_restante), Vector2(tag.position.x + 6.0, tag.end.y + 22.0), 18,
				VERMELHO)


## Favoritos da marcada no canto direito da etiqueta: um ponto por favorito (verde = vale agora, cinza = falta);
## três estrelas douradas (no auge) quando os dois valem.
func _desenhar_favoritos(direita: Vector2) -> void:
	var favs := favoritos_marcada()
	if favs.is_empty():
		return
	if _marcada != null and _marcada.estado_atual == RegrasCriatura.AUGE:
		var l := DesenhoEstrelas.largura(RAIO_ESTRELA_ETIQUETA)
		DesenhoEstrelas.desenhar(self, Vector2(direita.x - l, direita.y), RegrasCriatura.AUGE, RAIO_ESTRELA_ETIQUETA)
		return
	for i: int in favs.size():
		var vale: bool = favs[favs.size() - 1 - i]["vale"]
		draw_circle(direita - Vector2(i * 16.0, 0.0), 5.0, VERDE if vale else Color(1, 1, 1, 0.3))


func _desenhar_aviso_poder(c: Criatura) -> void:
	var escala: float = c.especie.escala if c.especie != null else 1.0
	var pr: Dictionary = _projetar(c.global_position + Vector3.UP * (altura_criatura * escala + 1.3))
	if bool(pr["fora"]):
		return
	var pos: Vector2 = pr["pos"]
	var pulso: float = 1.0 + 0.18 * sin(_relogio * 20.0)
	draw_arc(pos, 24.0 * pulso, 0.0, TAU, 32, Color(AMARELO, 0.9), 4.0, true)
	for i: int in 3:
		var ang: float = -PI * 0.5 + (float(i) - 1.0) * 0.6
		draw_line(pos + Vector2(cos(ang), sin(ang)) * 30.0 * pulso, pos + Vector2(cos(ang), sin(ang)) * 39.0 * pulso,
				AMARELO, 3.5, true)
	_texto_centro("!", pos + Vector2(0, 13), int(36.0 * pulso), AMARELO, 8)


## Pop dos ícones (juice, AjustesJuice): quando o ícone de uma criatura muda para ? ou !, o relógio dele volta a
## zero; o "?" ganha um bip suave (o "!" já tem o seu, com o aviso "te viu!").
func _atualizar_icones(delta: float) -> void:
	for c: Variant in _icones.keys():
		if not is_instance_valid(c):
			_icones.erase(c)
	for c: Criatura in _sentidos:
		if not is_instance_valid(c):
			continue
		var icone := icone_de(c)
		var antes: Array = _icones.get(c, [&"", 99.0])
		if icone != antes[0]:
			_icones[c] = [icone, 0.0]
			if icone == &"?" and antes[0] == &"":
				_bip(1.45)
		else:
			_icones[c] = [icone, float(antes[1]) + delta]


## Escala do ícone da criatura agora (1 = parado; menor e passando de 1 logo que aparece).
func escala_icone(c: Criatura) -> float:
	var aj := AjustesJuice.padrao()
	var t: float = float((_icones.get(c, [&"", 99.0]) as Array)[1])
	var k := clampf(t / maxf(aj.pop_icone_duracao, 0.01), 0.0, 1.0)
	return lerpf(aj.pop_icone_inicial, 1.0, JuiceScan.ease_back(k))


## Percepção (direção F + H): sobre cada criatura Desconfiada um "?" dourado com o anel do medidor; em Alerta um "!"
## vermelho com traços; fora da tela, um pulso na borda do lado dela (vermelho no Alerta), até max_setas.
func _desenhar_percepcao() -> void:
	var fora: Array[Dictionary] = []
	for c: Criatura in _sentidos:
		var icone := icone_de(c)
		if icone == &"" or not c.is_inside_tree():
			continue
		var escala: float = c.especie.escala if c.especie != null else 1.0
		var pr: Dictionary = _projetar(c.global_position + Vector3.UP * (altura_criatura * escala + 0.9))
		var alerta := icone == &"!"
		var cor: Color = ConstrutorTema.ALERTA if alerta else AMARELO
		if bool(pr["fora"]):
			var d: float = c.global_position.distance_to(_explorador.global_position) if _explorador else 0.0
			fora.append({"dir": pr["dir"], "cor": cor, "d": d})
			continue
		var pos: Vector2 = pr["pos"]
		var e := escala_icone(c)
		if alerta:
			for i: int in 3:
				var ang: float = -PI * 0.5 + (float(i) - 1.0) * 0.55
				draw_line(pos + Vector2(cos(ang), sin(ang)) * 24.0 * e, pos + Vector2(cos(ang), sin(ang)) * 34.0 * e,
						cor, 3.5, true)
			_texto_centro("!", pos + Vector2(0, 14) * e, maxi(1, int(40 * e)), cor, 8)
		else:
			var f: float = c.percepcao.medidor.fracao()
			draw_arc(pos, 22.0 * e, PI, TAU, 24, Color(cor, 0.25), 4.0, true)
			draw_arc(pos, 22.0 * e, PI, PI + PI * f, 24, cor, 4.0, true)
			_texto_centro("?", pos + Vector2(0, 12) * e, maxi(1, int(34 * e)), cor, 8)
	fora.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
	var n_setas: int = _aj_percepcao.max_setas if _aj_percepcao else 4
	var centro: Vector2 = size * 0.5
	var raios: Vector2 = size * 0.5 - Vector2(6.0, 6.0)
	var pulso: float = 0.6 + 0.4 * sin(_relogio * 6.0)
	for i: int in mini(fora.size(), n_setas):
		var it: Dictionary = fora[i]
		var dir: Vector2 = it["dir"]
		var cor: Color = it["cor"]
		var ang0: float = dir.angle()
		for camada: int in 3:
			var pontos := PackedVector2Array()
			var recuo: float = float(camada) * 7.0
			for j: int in 17:
				var ang: float = ang0 + (float(j) / 16.0 - 0.5) * 0.7
				pontos.append(centro + Vector2(cos(ang) * (raios.x - recuo), sin(ang) * (raios.y - recuo)))
			draw_polyline(pontos, Color(cor, (0.5 - 0.15 * camada) * pulso), 9.0 - camada * 2.5, true)


## Fôlego (direção H): arco fino ao lado do Explorador, só abaixo do máximo; verde que passa a vermelho; treme logo
## depois de um golpe.
func _desenhar_folego() -> void:
	if not barra_folego_visivel():
		return
	var f: float = _explorador.folego.fracao()
	var p3: Vector3 = _explorador.global_position + Vector3.UP * 1.0
	if _olho.is_position_behind(p3):
		return
	var c: Vector2 = _olho.unproject_position(p3) + Vector2(58.0, -14.0)
	if _dano_t < 0.3:
		c.x += sin(_relogio * 90.0) * 4.0
	var r := 34.0
	var ini := -0.95
	var fim := 0.95
	draw_arc(c, r, ini, fim, 24, Color(ConstrutorTema.CONTORNO, 0.6), 10.0, true)
	var cor := VERDE.lerp(AMARELO, clampf(1.0 - f * 1.4, 0.0, 1.0))
	if f < 0.3:
		cor = AMARELO.lerp(ConstrutorTema.ALERTA, clampf(1.0 - f / 0.3, 0.0, 1.0))
	draw_arc(c, r, fim - (fim - ini) * f, fim, 24, cor, 5.5, true)


## Furtividade no canto inferior esquerdo (pedido de 2026-12-20: a versão solta, sem caixa, parecia inacabada):
## um chip escuro do HUD com o ícone da postura (corrida, folha de escondido ou o Explorador agachado), a palavra
## e o medidor de ruído em três barras que sobem como uma onda de som (verde, amarelo, vermelho). O chip abraça o
## conteúdo, sem vão entre o ícone e as barras. Só aparece agachado, escondido ou correndo.
func _desenhar_postura() -> void:
	if not postura_visivel():
		return
	var escondido: bool = _explorador.escondido()
	var correndo: bool = not escondido and _explorador.ritmo == RegrasMovimento.Ritmo.CORRER
	var texto := "escondido" if escondido else ("correndo" if correndo else "agachado")
	var nivel := RegrasMovimento.nivel_ruido(_explorador.ritmo, _explorador.ajustes)
	var barras := 0
	if nivel > 0.0:
		barras = 1 if nivel < 0.3 else (2 if nivel < 0.8 else 3)
	var tam := 22
	var largura_txt: float = _fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var icone := 30.0
	var alto := 48.0
	var largura: float = 14.0 + icone + 10.0 + largura_txt + 16.0 + 3.0 * 7.0 + 2.0 * 4.0 + 14.0
	var caixa := Rect2(Vector2(margem_canto, size.y - margem_canto - alto), Vector2(largura, alto))
	var cor_borda: Color = VERDE if escondido else (ConstrutorTema.ALERTA if barras == 3 else ConstrutorTema.OURO_ESCURO)
	draw_style_box(_caixa_hud(cor_borda), caixa)
	var meio_y: float = caixa.get_center().y
	var c_icone := Vector2(caixa.position.x + 14.0 + icone * 0.5, meio_y)
	var cor_icone: Color = VERDE if escondido else (ConstrutorTema.ALERTA if correndo else Tema.TEXTO)
	if correndo:
		draw_texture_rect(ICONE_CORRER, Rect2(c_icone - Vector2.ONE * icone * 0.5, Vector2.ONE * icone), false, cor_icone)
	elif escondido:
		var f := c_icone
		draw_colored_polygon(PackedVector2Array([f + Vector2(-10, 9), f + Vector2(-6, -6), f + Vector2(10, -12),
				f + Vector2(6, 4)]), cor_icone)
		draw_line(f + Vector2(-12, 12), f + Vector2(7, -9), Color(ConstrutorTema.CONTORNO, 0.8), 2.0, true)
	else:
		_icone_agachado(c_icone, cor_icone)
	var x_txt: float = c_icone.x + icone * 0.5 + 10.0
	_texto_lateral(texto, Vector2(x_txt, meio_y + tam * 0.36), tam, Color(cor_icone if escondido else Tema.TEXTO, 0.95))
	var cores: Array[Color] = [VERDE, AMARELO, ConstrutorTema.ALERTA]
	var x_barra: float = x_txt + largura_txt + 16.0
	for i: int in 3:
		var h: float = 10.0 + i * 6.0
		var r := Rect2(Vector2(x_barra + i * 11.0, meio_y + 11.0 - h), Vector2(7.0, h))
		var acesa := i < barras
		var cor: Color = cores[barras - 1] if acesa else Color(1, 1, 1, 0.18)
		draw_style_box(ConstrutorTema.caixa(cor, cor, 0, 2), r)


## Silhueta simples do Explorador agachado: cabeça, tronco curvado e pernas dobradas.
func _icone_agachado(c: Vector2, cor: Color) -> void:
	draw_circle(c + Vector2(3.0, -9.0), 4.5, cor)
	draw_polyline(PackedVector2Array([c + Vector2(1.0, -3.5), c + Vector2(-4.0, 3.0)]), cor, 4.0, true)
	draw_polyline(PackedVector2Array([c + Vector2(-4.0, 3.0), c + Vector2(4.0, 6.0), c + Vector2(2.0, 13.0)]), cor,
			3.5, true)
	draw_polyline(PackedVector2Array([c + Vector2(-4.0, 3.0), c + Vector2(-7.0, 13.0)]), cor, 3.5, true)
	draw_polyline(PackedVector2Array([c + Vector2(0.0, -2.0), c + Vector2(6.0, 2.0)]), cor, 3.0, true)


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
	if e.has("estados"):
		_desenhar_estados(e["estados"], pos, alfa)
		return
	_texto_centro(String(e["texto"]), pos, int(float(e["tam"]) * escala_textos), Color(cor, alfa), 6)


## Fileira dos três estados (1, 2 e 3 estrelas) centrada em `centro`: o estado que o jogador já tem em cheio, o que
## falta só no contorno.
func _desenhar_estados(tem: Array, centro: Vector2, alfa: float) -> void:
	var raio := RAIO_ESTRELA_AVISO
	var vao := raio * 2.2
	var total := -vao
	for estado: StringName in RegrasEstadoCarta.ORDEM:
		total += DesenhoEstrelas.largura(raio, RegrasEstadoCarta.estrelas(estado)) + vao
	var x := centro.x - total * 0.5
	for estado: StringName in RegrasEstadoCarta.ORDEM:
		var n := RegrasEstadoCarta.estrelas(estado)
		DesenhoEstrelas.fileira(self, Vector2(x, centro.y - raio * 0.6), n, raio,
				Color(DesenhoEstrelas.cor(estado), alfa), tem.has(estado))
		x += DesenhoEstrelas.largura(raio, n) + vao


# --- Ecos e bloqueios -------------------------------------------------------------------------------------------

func _ao_usar_eco(poder: PoderDados, ponto: Vector3, resultado: StringName) -> void:
	_detalhe_ecos_t = tempo_detalhe_ecos
	var el := StringName(poder.elemento_principal())
	var cor: Color = Ecos.CORES.get(el, CINZA)
	mostrar_texto_em(RegrasChaves.verbo(el).to_upper(), cor, 30, ponto + Vector3.UP * 1.2)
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
	mostrar_aviso("Sem chave: escaneie uma criatura para aprender a do elemento dela", CINZA, 26, Vector2(0.5, 0.78), 1.6)
	_bip(0.5)


## Chave nova (travessia-e-bloqueios.md, Game Feel): "Nova chave: Queimar" no meio da tela, na cor do elemento.
func anunciar_chave(elemento: StringName) -> void:
	var cor: Color = Ecos.CORES.get(elemento, Tema.OURO_CLARO)
	mostrar_aviso("Nova chave: %s" % RegrasChaves.verbo(elemento), cor, 40, Vector2(0.5, 0.62), 3.0)
	_detalhe_ecos_t = tempo_detalhe_ecos
	_bip(1.4)


## Sobre o bloqueio mirado (ou o que acabou de receber uma chave que não serve): o nome, a marca dourada e o verbo da
## chave que o abre (regra 12): verde se a chave já foi aprendida, branco se ainda não. O que apertar (usar ou trocar)
## fica na dica embaixo da tela (_atualizar_dica_bloqueio), não sobre o bloqueio.
func _desenhar_bloqueio() -> void:
	var b := _bloqueio_em_foco()
	if b == null:
		return
	var p3: Vector3 = b.global_position + Vector3.UP * (b.altura_marca + 0.9)
	if _olho.is_position_behind(p3):
		return
	var p: Vector2 = _olho.unproject_position(p3)
	var efeito: StringName = b.dados.efeito_principal
	var aprendida := _ecos.efeitos_equipados().has(efeito)
	var cor: Color = VERDE if aprendida else Color.WHITE
	var r := 26.0
	draw_circle(p, r + 4.0, Color(Tema.CARVAO, 0.82))
	draw_arc(p, r + 4.0, 0.0, TAU, 32, Bloqueio.COR_OURO, 3.0, true)
	IconesTravessia.desenhar(self, p, r * 0.62, efeito, cor)
	_texto_centro(RegrasChaves.verbo_do_efeito(efeito), p + Vector2(0, r + 26.0), 20, cor)
	_texto_centro(b.dados.nome, Vector2(p.x, p.y - r - 14.0), 20, Bloqueio.COR_OURO)


## Bloqueio mirado (ou o que acabou de receber a chave errada), ou null.
func _bloqueio_em_foco() -> Bloqueio:
	if _ecos == null:
		return null
	var b: Bloqueio = bloqueio_com_efeito_certo()
	if b == null:
		b = _ecos.alvo
	if not is_instance_valid(b) or not b.is_inside_tree() or b.dados == null:
		return null
	return b


## Dica embaixo da tela para o bloqueio em foco (pedido de 2026-12-20, no lugar do "troque com roda do mouse" sobre o
## bloqueio): "[usar] Queimar" se a chave ativa abre; "[trocar] Trocar para Queimar" se a certa foi aprendida mas
## não está ativa; nada se ainda não foi aprendida (o verbo branco sobre o bloqueio já diz qual falta). A tag troca
## sozinha entre teclado e controle (GlifoBotao).
func _atualizar_dica_bloqueio() -> void:
	if _dica_usar == null:
		return
	var b := _bloqueio_em_foco()
	var texto_usar := ""
	var texto_trocar := ""
	if b != null:
		var efeito: StringName = b.dados.efeito_principal
		var verbo := RegrasChaves.verbo_do_efeito(efeito)
		if RegrasChaves.efeito(_ecos.elemento_ativo()) == efeito:
			texto_usar = verbo
		elif _ecos.efeitos_equipados().has(efeito):
			texto_trocar = "Trocar para %s" % verbo
	_mostrar_dica(_dica_usar, texto_usar)
	_mostrar_dica(_dica_trocar, texto_trocar)


func _mostrar_dica(d: DicaInteracao, texto: String) -> void:
	if texto == "":
		d.esconder()
	elif d.texto() != texto:
		d.mostrar(texto)


## Texto da dica de bloqueio visível embaixo da tela ("" sem dica). Para testes.
func texto_dica_bloqueio() -> String:
	if _dica_usar == null:
		return ""
	return _dica_usar.texto() if _dica_usar.visible else _dica_trocar.texto()


## Chave ativa no canto inferior direito (direção B, aprovada em 2026-12-20; travessia-e-bloqueios.md, UI
## Requirements): um círculo com o ícone do elemento e o verbo ao lado; embaixo, o glifo de usar + "usar" e o de
## trocar + "trocar". Sem as outras chaves, sem cartas, sem nome de habilidade. A recarga escurece o círculo de cima
## para baixo. Fantasma até trocar, usar ou mirar um bloqueio.
func _desenhar_ecos() -> void:
	var el := _ecos.elemento_ativo()
	if el == &"" or _alfa_ecos <= 0.01:
		_mostrar_glifos_ecos(false)
		return
	var a: float = _alfa_ecos
	var raio := 34.0
	var c := Vector2(size.x - margem_canto - raio, size.y - margem_canto - 50.0 - raio)
	var cor_el: Color = Ecos.CORES.get(el, CINZA)
	draw_circle(c, raio, Color(ConstrutorTema.AZUL_NOITE, 0.88 * a))
	var f: float = _ecos.recarga_fracao()
	if f < 1.0:
		# Varredura da recarga: um setor escuro que diminui no sentido horário.
		var pts := PackedVector2Array([c])
		var ini := -PI * 0.5 + TAU * f
		for i: int in 33:
			var ang := lerpf(ini, -PI * 0.5 + TAU, float(i) / 32.0)
			pts.append(c + Vector2(cos(ang), sin(ang)) * raio)
		draw_colored_polygon(pts, Color(0, 0, 0, 0.55 * a))
	draw_arc(c, raio, 0.0, TAU, 48, Color(ConstrutorTema.CIANO, 0.95 * a), 3.0, true)
	IconesTravessia.desenhar(self, c, raio * 0.55, RegrasChaves.efeito(el), Color(cor_el, a))
	_texto_direita(RegrasChaves.verbo(el), Vector2(c.x - raio - 14.0, c.y + 9.0), 26, Color(Tema.TEXTO, a))
	_mostrar_glifos_ecos(true)
	var y_linha: float = c.y + raio + 12.0
	var tam_txt := 17
	var x: float = size.x - margem_canto
	var largura_trocar: float = _fonte.get_string_size("trocar", HORIZONTAL_ALIGNMENT_LEFT, -1, tam_txt).x
	x -= largura_trocar
	_texto_lateral("trocar", Vector2(x, y_linha + _glifo_trocar.size.y * 0.5 + 6.0), tam_txt, Color(Tema.TEXTO_SUAVE, a))
	x -= _glifo_trocar.size.x + 6.0
	_glifo_trocar.position = Vector2(x, y_linha)
	var largura_usar: float = _fonte.get_string_size("usar", HORIZONTAL_ALIGNMENT_LEFT, -1, tam_txt).x
	x -= 18.0 + largura_usar
	_texto_lateral("usar", Vector2(x, y_linha + _glifo_usar.size.y * 0.5 + 6.0), tam_txt, Color(Tema.TEXTO_SUAVE, a))
	x -= _glifo_usar.size.x + 6.0
	_glifo_usar.position = Vector2(x, y_linha)
	_glifo_usar.modulate.a = a
	_glifo_trocar.modulate.a = a


func _texto_direita(texto: String, p: Vector2, tamanho: int, cor: Color) -> void:
	var largura: float = _fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	_texto_lateral(texto, Vector2(p.x - largura, p.y), tamanho, cor)


## Glifos de usar e trocar a chave (guia de interface, regra 4: botão por glifo, não texto "[Q]").
func _montar_glifos_ecos() -> void:
	_glifo_usar = GlifoBotao.criar(&"expl_eco", 30.0)
	_glifo_trocar = GlifoBotao.criar(&"expl_eco_trocar", 30.0)
	for g: GlifoBotao in [_glifo_usar, _glifo_trocar]:
		g.visible = false
		add_child(g)
	_dica_usar = DicaInteracao.criar(self, &"expl_eco")
	_dica_usar.name = "DicaUsarChave"
	_dica_trocar = DicaInteracao.criar(self, &"expl_eco_trocar")
	_dica_trocar.name = "DicaTrocarChave"


func _mostrar_glifos_ecos(sim: bool) -> void:
	if _glifo_usar != null:
		_glifo_usar.visible = sim
		_glifo_trocar.visible = sim
