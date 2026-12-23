class_name PostoLeitores
extends Node3D
## O Posto dos Leitores no Bosque (cena posto_leitores.tscn, de ferramentas/gerar_posto.py; design/conteudo/roteiro-bosque.md):
## a casa do último Leitor, com a porta soterrada. Cuida do entulho, do que se lê lá dentro e de esconder o telhado e as
## paredes que ficariam entre a câmera e o jogador. Quem conta a história são a HistoriaCraguil e as FalasHistoria.

const CENA := "res://cenas/mundo/bosque/posto_leitores.tscn"
const ENTULHO := preload("res://dados/bloqueios/entulho_minerio.tres")
const BRASEIRO := preload("res://dados/bloqueios/braseiro_frio.tres")
## Lugar (x, z) e giro (graus) no mundo: entre a Clareira e o Vigia, fora da trilha, com a porta para quem vem.
const LUGAR := Vector2(-27.5, -4.2)
const GIRO := 18.0
## Onde nada é plantado: círculos (z no espaço da casa, raio) sobre o barranco, a sala e a varanda com a rampa.
const LIVRES: Array[Vector2] = [Vector2(-4.5, 3.0), Vector2(0.0, 4.1), Vector2(5.0, 4.0)]
## Medidas (m, no espaço da casa): meia largura, fundo, parede da frente e fim da varanda.
const MEIA_X := 3.5
const TRAS := -2.4
const FRENTE := 2.4
const VARANDA := 5.0
## Distância (m) para ler uma coisa e para o Lume reparar na casa.
const PERTO_LER := 1.9
const PERTO_CASA := 11.0
const PERTO_MESA := 2.2

## A tela de luz da lembrança, na parede de trás: centro, largura (m); onde o Leitor e o Lume ficam vendo.
const PAREDE := Vector3(0.7, 1.5, -2.1)
const LARGURA_LUZ := 3.7
const LUGAR_LEITOR := Vector3(-1.85, 0.05, 0.75)
const LUGAR_LUME := Vector3(-0.3, 1.5, 0.75)
## Marcas de bota do Vigia: (x, z) de cada passo, da rampa até a caneca azul.
const PEGADAS: Array[Vector2] = [Vector2(0.2, 4.7), Vector2(-0.1, 4.1), Vector2(0.2, 3.5), Vector2(-0.1, 2.9), Vector2(0.1, 2.2),
	Vector2(-0.3, 1.6), Vector2(-0.2, 1.0), Vector2(-0.95, 0.75), Vector2(-1.15, 0.2), Vector2(-0.95, -0.15)]
## O que se lê: [lugar (x, z), ação, título, texto].
const LEITURAS: Array[Array] = [
	[Vector2(0.15, -0.87), "Abrir o livro", "Ecos de Aetheris",
		"As páginas foram arrancadas. Sobrou a última folha, em branco."],
	[Vector2(-0.35, 0.15), "Ler o bilhete", "Bilhete sob a caneca vermelha",
		"\"Se a Costa não devolver o que levou de nós, não sento mais aqui.\""],
	[Vector2(1.25, 0.1), "Olhar a mesa", "A mesa do Posto",
		"Quatro canecas, uma de cada cor. A azul está virada para baixo. Na poeira, cinco marcas redondas, sem caneca nenhuma."],
	[Vector2(-0.35, 3.4), "Ler a placa", "Placa partida",
		"\"POSTO DOS LEITORES. Quem cuida:\" A metade com o nome não está aqui."],
]
const LIVRO := 0
const MESA := 2
## O que muda no que se lê depois da lembrança: {índice: texto}; o da mesa, só com a caneca desvirada.
const DEPOIS := {
	LIVRO: "As páginas foram arrancadas. Na última folha há uma palavra que não estava aí: \"Leitor\".",
	MESA: "A caneca azul está de pé. Alguém passou por aqui e a desvirou. Na poeira continuam as cinco marcas redondas.",
}
## Lembrança de outra região -> [o que o Leitor deixa na mesa, o nome disso no texto].
const ACHADOS := {&"mares": ["AchadoConcha", "uma concha"], &"cinzas": ["AchadoLamina", "uma lâmina"],
	&"dunas": ["AchadoVidro", "um vidro com luz"], &"rocha": ["AchadoLasca", "uma lasca de parede"]}
const REVER := "Ver a lembrança"

var entulho: Bloqueio
## Aberto = aceso.
var fogo: Bloqueio
var lente: LenteLeitura
var mundo: MundoTeralume
var falas: FalasHistoria
## Tocando agora (null = nenhuma).
var lembranca: Lembranca

var _pegadas: Node3D
var _dica: DicaInteracao
var _leitura := -1
var _tela: TelaLeitura

@onready var _restos: Node3D = $Restos
@onready var _telhado: Node3D = $Telhado
@onready var _chama: Node3D = $Fogo
@onready var _lente_posta: Node3D = $Moveis/Lente


## Áreas (x, z, raio) do mundo em que o cenário não planta nada.
static func areas() -> Array[Vector3]:
	var r: Array[Vector3] = []
	for c in LIVRES:
		var p := LUGAR + Vector2(sin(deg_to_rad(GIRO)), cos(deg_to_rad(GIRO))) * c.x
		r.append(Vector3(p.x, p.y, c.y))
	return r


## Põe a casa em `travessia`, com o piso acima do ponto mais alto do chão embaixo dela.
static func criar(travessia: TravessiaTeralume) -> PostoLeitores:
	var p := (load(CENA) as PackedScene).instantiate() as PostoLeitores
	p.name = "PostoLeitores"
	p.rotation.y = deg_to_rad(GIRO)
	var alto := -INF
	for x in [-MEIA_X, 0.0, MEIA_X]:
		for z in [TRAS, 0.0, FRENTE, VARANDA]:
			var q := p.basis * Vector3(x, 0, z)
			alto = maxf(alto, travessia.altura(LUGAR.x + q.x, LUGAR.y + q.z))
	p.position = Vector3(LUGAR.x, alto + 0.12, LUGAR.y)
	travessia.add_child(p)
	return p


func _ready() -> void:
	entulho = TravessiaTeralume.CENA_BLOQUEIO.instantiate() as Bloqueio
	entulho.name = "Entulho"
	entulho.dados = ENTULHO
	entulho.id_bloqueio = RegrasPosto.PORTA
	entulho.tamanho = Vector3(2.5, 2.3, 1.1)
	entulho.so_ecos = true
	entulho.position = Vector3(0, 0, FRENTE + 0.35)
	entulho.link_a = Vector3(0, 0, -1.7)
	entulho.link_b = Vector3(0, 0, 1.5)
	entulho.abriu.connect(func(_b: Bloqueio) -> void: _restos.visible = true)
	add_child(entulho)
	# Sem corpo nem desenho próprios: a bacia já está na cena, e o que muda é a labareda.
	fogo = TravessiaTeralume.CENA_BLOQUEIO.instantiate() as Bloqueio
	fogo.name = "Braseiro"
	fogo.dados = BRASEIRO
	fogo.id_bloqueio = RegrasPosto.FOGO
	fogo.tamanho = Vector3(0.9, 1.0, 0.9)
	fogo.solido = false
	fogo.so_ecos = true
	fogo.altura_marca = 1.9
	fogo.raio_mira = 1.0
	fogo.position = Vector3(2.35, 0, 3.7)
	fogo.abriu.connect(func(_b: Bloqueio) -> void: _chama.visible = true)
	fogo.efeito_recebido.connect(_ao_receber_efeito)
	add_child(fogo)


## Liga a casa ao mundo (dica, falas e leitura).
func ligar(p_mundo: MundoTeralume, p_falas: FalasHistoria) -> void:
	mundo = p_mundo
	falas = p_falas
	if _dica == null:
		_dica = DicaInteracao.criar(mundo.get_node(^"HUD"))
	lente = LenteLeitura.criar(mundo, falas)
	_lente_posta.visible = RegrasPosto.lente(Jogo.estado.cenas_vistas) == RegrasPosto.Lente.NO_SUPORTE
	_receber_visita()
	for regiao: StringName in ACHADOS:
		(get_node("Moveis/" + String(ACHADOS[regiao][0])) as Node3D).visible = Lembranca.vista(regiao)
	if mundo.relogio != null and not mundo.relogio.periodo_mudou.is_connected(_ao_virar_periodo):
		mundo.relogio.periodo_mudou.connect(_ao_virar_periodo)


func _ao_virar_periodo(_periodo: StringName) -> void:
	if not dentro(mundo.explorador.global_position):
		_receber_visita()


## Depois da lembrança, e sem o jogador ali, o Vigia passou pelo Posto: a caneca azul de pé e o rastro das botas.
func _receber_visita() -> void:
	if not Lembranca.vista(&"bosque") or visitado():
		return
	var caneca := $Moveis/Mesa_CanecaAzul as Node3D
	caneca.rotation.x = PI
	caneca.position.y += 0.17
	_pegadas = Node3D.new()
	_pegadas.name = "Pegadas"
	add_child(_pegadas)
	var sola := CylinderMesh.new()
	sola.top_radius = 0.075
	sola.bottom_radius = 0.075
	sola.height = 0.008
	sola.radial_segments = 12
	sola.material = VeioMinerio.material_liso(Color(0.13, 0.09, 0.06, 0.6))
	for i in PEGADAS.size():
		var p := PEGADAS[i]
		var d := PEGADAS[mini(i + 1, PEGADAS.size() - 1)] - PEGADAS[maxi(i - 1, 0)]
		var pe := Node3D.new()
		pe.position = Vector3(p.x, 0.012, p.y)
		pe.rotation.y = atan2(-d.x, -d.y)
		_pegadas.add_child(pe)
		for parte: Array in [[-0.06, Vector3(0.95, 1, 1.5)], [0.13, Vector3(0.8, 1, 0.8)]]:
			var m := MeshInstance3D.new()
			m.mesh = sola
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.position.z = parte[0]
			m.scale = parte[1]
			pe.add_child(m)


## O Vigia já passou por aqui?
func visitado() -> bool:
	return _pegadas != null


func aberto() -> bool:
	return entulho.aberto


func aceso() -> bool:
	return fogo.aberto


func acender(atraso := 0.0) -> void:
	fogo.abrir(false)
	if atraso > 0.0:
		_chama.visible = false
		get_tree().create_timer(atraso, false).timeout.connect(func() -> void:
			if is_inside_tree():
				_chama.visible = aceso()
				Som.tocar(&"impacto_projetil_brasa", braseiro(), 0.0, -6.0))


## Molhar apaga o braseiro; o Fumarel o acende de novo quando puder.
func _ao_receber_efeito(_b: Bloqueio, efeito: StringName, _resultado: StringName) -> void:
	if efeito == &"encharcar" and aceso():
		fogo.fechar()
		_chama.visible = false
		Jogo.estado.bloqueios_abertos.erase(RegrasPosto.FOGO)


func braseiro() -> Vector3:
	return to_global(Vector3(2.35, 0.9, 3.7))


func junto_do_braseiro() -> Vector3:
	return to_global(Vector3(1.1, 0, 3.9))


## Onde o Fumarel se deita: ao lado da porta, deixando a passagem.
func guarda() -> Vector3:
	return to_global(Vector3(-1.7, 0, 4.0))


## Pontos no mundo: o entulho, onde se para na frente dele e a palha.
func porta() -> Vector3:
	return to_global(Vector3(0, 0.6, FRENTE + 0.35))


func frente_da_porta() -> Vector3:
	return to_global(Vector3(0, 0, 4.35))


## Logo depois da porta: por aqui se entra e se sai, sem esbarrar nos bancos.
func sala() -> Vector3:
	return to_global(Vector3(-0.6, 0, 1.4))


func palha() -> Vector3:
	return to_global(Vector3(-2.1, 0.05, -1.05))


## O ponto `p` (mundo) está dentro da sala? E embaixo do telhado?
func dentro(p: Vector3) -> bool:
	var l := to_local(p)
	return absf(l.x) < MEIA_X and l.z > TRAS and l.z < FRENTE and absf(l.y) < 3.0


func _sob_o_telhado(p: Vector3) -> bool:
	var l := to_local(p)
	return absf(l.x) < MEIA_X + 0.6 and l.z > TRAS and l.z < VARANDA and absf(l.y) < 3.0


func _process(_delta: float) -> void:
	if mundo == null:
		return
	_abrir_vista()
	var p := mundo.explorador.global_position
	if dentro(p):
		falas.dizer(&"dentro")
		_por_a_lente(p)
		if not Lembranca.vista(&"bosque") and pode_lembrar() and p.distance_to(_lente_posta.global_position) <= PERTO_MESA \
				and not OuvinteCenas.sem_tela_em(mundo) and mundo.cenas != null and mundo.cenas.momento_calmo():
			lembrar()
	elif not aberto() and p.distance_to(porta()) <= PERTO_CASA:
		falas.dizer(&"porta")
	var nova := _perto_de_ler(p)
	if nova == _leitura:
		return
	_leitura = nova
	if nova >= 0:
		_dica.mostrar(acao(nova))
	else:
		_dica.esconder()


## Com a lente na mão, chegar perto da mesa a põe no suporte.
func _por_a_lente(p: Vector3) -> void:
	if RegrasPosto.lente(Jogo.estado.cenas_vistas) != RegrasPosto.Lente.COM_O_LEITOR \
			or p.distance_to(_lente_posta.global_position) > PERTO_MESA:
		return
	Jogo.marcar_cena_vista(RegrasPosto.LENTE_POSTA)
	_lente_posta.visible = true
	Som.tocar(&"scan_concluido", _lente_posta.global_position)
	if Fluxo.cena() == mundo:
		Fluxo.autosalvar(&"cena")
	# A lembrança só aparece à noite, com o fogo atravessando a lente.
	if mundo.relogio.periodo() != RegrasTempo.NOITE or not aceso():
		falas.dizer(&"falta_luz", true)


## O fogo atravessa a lente e desenha na parede: só à noite, com a porta aberta, o braseiro aceso e a lente no suporte.
func pode_lembrar() -> bool:
	return aberto() and aceso() and mundo.relogio != null and mundo.relogio.periodo() == RegrasTempo.NOITE \
		and RegrasPosto.lente(Jogo.estado.cenas_vistas) == RegrasPosto.Lente.NO_SUPORTE


## Toca a lembrança do último Leitor do Posto.
func lembrar() -> Lembranca:
	if is_instance_valid(lembranca):
		return lembranca
	var parede := to_global(PAREDE)
	var e := mundo.explorador
	var pe := to_global(LUGAR_LEITOR)
	var rumo := OuvinteCenas.rumo(pe, parede)
	e.teleportar(Transform3D(Basis(Vector3.UP, rumo), pe))
	mundo.camera.iniciar_exploracao(e, rumo)
	if mundo.ouvinte_lume != null:
		mundo.ouvinte_lume.lume.ir_ao_palco(to_global(LUGAR_LUME), parede, true)
	var lente_em := _lente_posta.global_position
	var de_frente := atan2(-global_basis.z.x, -global_basis.z.z)
	lembranca = Lembranca.tocar(mundo, &"bosque", FigurasBosque.new(), global_transform * Transform3D(Basis.IDENTITY, PAREDE),
		LARGURA_LUZ, {&"lente": func() -> Array: return [lente_em, de_frente]})
	return lembranca


## Some com o que está entre a câmera e o jogador: o telhado, e cada parede vista por fora.
func _abrir_vista() -> void:
	if is_instance_valid(lembranca):
		for no: Node3D in [_telhado, $ParedeTras, $ParedeFrente, $ParedeEsq, $ParedeDir]:
			no.visible = true
		return
	var p := mundo.explorador.global_position
	var c := to_local(mundo.camera.camera.global_position)
	var sala := dentro(p)
	_telhado.visible = not _sob_o_telhado(p) or (c.y < 2.3 and not sala)
	($ParedeTras as Node3D).visible = not (sala and c.z < TRAS + 0.2)
	($ParedeFrente as Node3D).visible = not (sala and c.z > FRENTE - 0.2)
	($ParedeEsq as Node3D).visible = not (sala and c.x < -MEIA_X + 0.2)
	($ParedeDir as Node3D).visible = not (sala and c.x > MEIA_X - 0.2)


func _perto_de_ler(p: Vector3) -> int:
	if not Entrada.em(Entrada.Contexto.EXPLORACAO) or is_instance_valid(_tela):
		return -1
	var l := to_local(p)
	if absf(l.y) > 1.5:
		return -1
	var melhor := -1
	var menor := PERTO_LER
	for i in LEITURAS.size():
		var lugar: Vector2 = LEITURAS[i][0]
		# De fora não se alcança a mesa, e de dentro não se lê a placa.
		if (lugar.y > FRENTE) == dentro(p):
			continue
		var d := Vector2(l.x, l.z).distance_to(lugar)
		if d < menor:
			menor = d
			melhor = i
	return melhor


func _unhandled_input(event: InputEvent) -> void:
	if _leitura < 0 or not event.is_action_pressed(&"expl_interagir") or not Entrada.em(Entrada.Contexto.EXPLORACAO):
		return
	get_viewport().set_input_as_handled()
	ler(_leitura)


## O que o botão faz na leitura `i`: à noite, com a lente e o fogo, a mesa mostra a lembrança de novo.
func acao(i: int) -> String:
	return REVER if i == MESA and Lembranca.vista(&"bosque") and pode_lembrar() else LEITURAS[i][1]


## Texto da leitura `i`, com o que mudou depois da lembrança.
func texto(i: int) -> String:
	var t: String = DEPOIS[i] if DEPOIS.has(i) and Lembranca.vista(&"bosque") and (i != MESA or visitado()) else LEITURAS[i][3]
	var coisas := PackedStringArray()
	for regiao: StringName in ACHADOS:
		if i == MESA and Lembranca.vista(regiao):
			coisas.append(ACHADOS[regiao][1])
	if coisas.is_empty():
		return t
	return "%s\n\nVocê deixou aqui %s." % [t, " e ".join([", ".join(coisas.slice(0, -1)), coisas[-1]]) if coisas.size() > 1 else coisas[0]]


## Abre a leitura `i` (null = no lugar dela, tocou a lembrança).
func ler(i: int) -> TelaLeitura:
	if acao(i) == REVER:
		lembrar()
		return null
	_tela = TelaLeitura.abrir(mundo.get_node(^"HUD"), LEITURAS[i][2], texto(i))
	return _tela
