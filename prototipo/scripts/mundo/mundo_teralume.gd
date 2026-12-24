class_name MundoTeralume
extends Regiao
## O mundo de Teralume (design/conteudo/mundo-de-teralume.md): um mapa contínuo com a Clareira da Rede no centro,
## o Bosque em volta e uma região por facção nos quatro lados, no lugar da Região cinza como destino da Saída do
## Salão. Estende a Regiao (contrato configurar/ao_sair, scan, provocação, criaturas) com:
## - 5 Nós (NoTeralume em Cenario/Nos): perto de um, Interagir volta ao Salão e grava o Nó em ultimo_no; a chegada
##   (Spawns/<id>) é montada na frente de cada Nó;
## - relevo, cenário e clima por região (TerrenoTeralume, CenarioTeralume, ClimaTeralume);
## - navegação pré-assada (CAMINHO_NAVEGACAO; assar este mapa na carga passaria do limite de 3 s);
## - só as criaturas perto do Explorador pensam (AgendadorIA.referencia);
## - HUD: faixa com o nome da região ao entrar numa nova e bússola com os Nós e a criatura marcada;
## - tempo e clima (tempo-e-clima.md): liga o RelogioMundo do Jogo enquanto o mundo está aberto, injeta-o nas
##   criaturas (auge) e no clima visual, e o Nó oferece "Voltar ao Salão", "Descansar" e "Cancelar" (EscolhaNo);
## - ganchos do som: grupo `mundo_superficie` com superficie_em(), sinal regiao_mudou e Nós no grupo `no_portal`.

## O jogador passou a estar em outra região (a de maior peso no ponto dele; também na chegada).
signal regiao_mudou(bioma: BiomaDados)
## O jogador descansou num Nó: o período já virou (os climas foram sorteados de novo).
signal descansou(periodo: StringName)

## Grupo da raiz do mundo para quem precisa de superficie_em() (passos do som).
const GRUPO_SUPERFICIE: StringName = &"mundo_superficie"
const GRAMA: StringName = &"grama"
const PEDRA: StringName = &"pedra"
const AREIA: StringName = &"areia"
const AGUA: StringName = &"agua"
const CENA_ESCOLHA := preload("res://cenas/ui/escolha_no.tscn")

## Malha de navegação pré-assada por ferramentas/mundo_gerar_terreno.tscn.
const CAMINHO_NAVEGACAO := "res://cenas/mundo/teralume_navegacao.res"
## Camadas de navegação da região: 1 = chão, 2 = voo (as voadoras seguem a mesma malha, pairando).
const CAMADAS_NAVEGACAO := 3
## Peso que a região nova precisa ter para o HUD anunciar a troca (evita piscar na linha entre duas).
const PESO_ANUNCIO := 0.62

## false: não carrega a navegação salva (a ferramenta que assa a navegação usa).
@export var assar_ao_carregar := true
## Abaixo do chão por mais disto (m), o Explorador volta ao último Nó (rede de segurança).
@export var queda_maxima := 6.0
## Tabela de aparições da cena (ia-de-criatura.md, regra 2a; plano de regiões, E2). Com ela, cada Marker3D em
## "Aparicoes" sorteia a espécie pelo período e clima de agora; os filhos de cada marcador são os pontos de rotina.
## Sem tabela, valem só as criaturas fixas da cena (como no mundo único de Teralume).
@export var aparicoes: TabelaAparicoes

## Nós do mundo por id (central, cinzas, mares, rocha, dunas).
var nos: Dictionary = {}
## Nó ao alcance do Explorador (null se nenhum).
var no_perto: NoTeralume
## Região mostrada agora no HUD.
var regiao_atual: StringName = &""

@onready var terreno: TerrenoTeralume = $Cenario/Terreno
@onready var clima: ClimaTeralume = $Clima

var _ultimo_no_usado: StringName = &"central"
## Relógio do mundo (o do Jogo; os testes podem trocar antes de entrar na árvore).
var relogio: RelogioMundo
## Companheiro Lume (null em headless).
var ouvinte_lume: OuvinteCompanheiro
## Acampamentos dos rivais desta cena e a conversa com eles (plano de finalização v1, H1).
var rivais: RivaisNaRegiao
## Cenas de câmera deste mundo (chegada e encontros).
var cenas: OuvinteCenas
## Criatura que esqueceu de novo (null = nenhuma agora).
var recaida: RecaidaBosque
## Histórias das criaturas do Bosque (null = nenhuma nesta cena).
var historia_craguil: HistoriaCraguil
var historia_fumarel: HistoriaFumarel
var historia_velamar: HistoriaVelamar
## A da criatura principal desta região, fora do Bosque.
var historia_regiao: HistoriaRegional
var historias: Array[HistoriaCriatura] = []
var _escolha: EscolhaNo
var _no_escolha: NoTeralume
var _fade: ColorRect


func _ready() -> void:
	add_to_group(GRUPO_SUPERFICIE)
	if relogio == null:
		relogio = Jogo.relogio
	for no: Node in $Cenario/Nos.get_children():
		var n := no as NoTeralume
		if n != null:
			nos[n.id_no] = n
	clima.geografia = terreno.geografia
	_povoar_aparicoes()
	_por_criatura_da_historia()
	_assentar_no_chao()
	_montar_chegadas()
	super._ready()
	# O portal do Nó é obstáculo (como no Salão), não terreno: a câmera não encolhe atrás dele.
	for id: StringName in nos:
		for corpo: Node in (nos[id] as Node).find_children("*", "StaticBody3D", true, false):
			(corpo as StaticBody3D).collision_layer = Camadas.OBSTACULOS
	agendador.referencia = explorador
	agendador.atualizar_conjunto()
	clima.alvo = explorador
	clima.relogio = relogio
	var enfeites := get_node_or_null(^"Cenario/Enfeites") as CenarioTeralume
	if enfeites != null:
		clima.materiais_marco = enfeites.materiais_marco
	clima.ajustar_agora()
	hud_exploracao.ligar_tempo(relogio, regiao_do_explorador)
	_atualizar_regiao(true)
	rivais = RivaisNaRegiao.criar(self)
	if relogio != null:
		relogio.retomar()


func _exit_tree() -> void:
	if relogio != null:
		relogio.pausar()


func _unhandled_input(event: InputEvent) -> void:
	if provocacao.mirando():
		return
	if perto_saida and Entrada.em(Entrada.Contexto.EXPLORACAO) and event.is_action_pressed(&"expl_interagir"):
		get_viewport().set_input_as_handled()
		abrir_escolha_no()


## Abre a escolha do Nó ao alcance: Voltar ao Salão, Descansar até o próximo período ou Cancelar. O relógio para
## enquanto ela está aberta (contexto Interface). Devolve a camada (null sem Nó por perto).
func abrir_escolha_no() -> EscolhaNo:
	if no_perto == null or is_instance_valid(_escolha):
		return null
	_no_escolha = no_perto
	if Fluxo.cena() == self:
		_escolha = Fluxo.abrir_camada(CENA_ESCOLHA) as EscolhaNo
	else:
		# Sem a moldura do Fluxo (ferramentas e testes): a camada fica no HUD do mundo.
		_escolha = CENA_ESCOLHA.instantiate() as EscolhaNo
		$HUD.add_child(_escolha)
		Entrada.definir_contexto(Entrada.Contexto.INTERFACE)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var reg := regiao_do_explorador()
	var b := Dados.regiao(reg)
	var periodo := relogio.periodo() if relogio else RegrasTempo.DIA
	_escolha.mostrar(_no_escolha.nome, b.nome if b else String(reg), periodo,
			relogio.clima(reg) if relogio else RegrasTempo.LIMPO, RegrasTempo.proximo_periodo(periodo),
			relogio.previsao(reg) if relogio else {}, reg)
	_escolha.escolhido.connect(_ao_escolher)
	return _escolha


## Camada da escolha do Nó aberta agora (ou null).
func escolha_aberta() -> EscolhaNo:
	return _escolha if is_instance_valid(_escolha) else null


## Descansa no Nó (regra 4): fade curto, o relógio salta para o início do próximo período e sorteia os climas; a luz
## já aparece a do período novo quando o fade abre (sem os 30 s de transição, que mentiriam sobre o estado).
func descansar() -> void:
	if relogio == null:
		return
	var aj := Dados.ajustes(&"tempo") as AjustesTempo
	var meio: float = aj.fade_descanso if aj else 0.3
	_montar_fade()
	var tw := create_tween()
	tw.tween_property(_fade, ^"color:a", 1.0, meio)
	tw.tween_callback(func() -> void:
		relogio.descansar()
		clima.ajustar_agora()
		descansou.emit(relogio.periodo()))
	tw.tween_property(_fade, ^"color:a", 0.0, meio)


## Superfície sob a posição (para os passos do som): &"grama", &"pedra", &"areia" ou &"agua". Água rasa do lago, das
## poças e da Costa é &"agua"; fora d'água vale a região de maior peso no ponto (o recife e o cânion são pedra).
func superficie_em(posicao: Vector3) -> StringName:
	return terreno.geografia.superficie_em(posicao.x, posicao.z, altura_chao(posicao.x, posicao.z))


func _ao_escolher(acao: StringName) -> void:
	var camada := _escolha
	_escolha = null
	if Fluxo.cena() == self and camada.get_parent() != $HUD:
		Fluxo.fechar_camada(camada)
	else:
		camada.queue_free()
		Entrada.definir_contexto(Entrada.Contexto.EXPLORACAO)
	if acao != EscolhaNo.SALAO:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	match acao:
		EscolhaNo.SALAO:
			no_perto = _no_escolha
			voltar_ao_salao()
		EscolhaNo.DESCANSAR:
			descansar()


func _montar_fade() -> void:
	if _fade != null:
		return
	var camada := CanvasLayer.new()
	camada.layer = 50
	add_child(camada)
	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.02, 0.05, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _physics_process(_delta: float) -> void:
	var perto: NoTeralume = null
	if Entrada.em(Entrada.Contexto.EXPLORACAO):
		var p := explorador.global_position
		var menor := raio_saida
		for id: StringName in nos:
			var n: NoTeralume = nos[id]
			var d := Vector2(n.global_position.x - p.x, n.global_position.z - p.z).length()
			if d <= menor:
				menor = d
				perto = n
	if perto != no_perto:
		if no_perto != null:
			no_perto.definir_ativo(false)
		no_perto = perto
		if no_perto != null:
			no_perto.definir_ativo(true)
		perto_saida = no_perto != null
		_atualizar_aviso()
	_conferir_queda()
	_atualizar_regiao(false)


## Volta ao Salão pelo Nó ao alcance (ou o central) e grava esse Nó como o último usado.
func voltar_ao_salao() -> void:
	var id: StringName = no_perto.id_no if no_perto != null else _no_padrao()
	Jogo.registrar_no(id)
	Fluxo.ir_para_salao()


## Chamado pelo Fluxo depois do add_child: chega pelo Nó do contexto (o último usado).
func configurar(ctx: Dictionary) -> void:
	var no := StringName(ctx.get("no", SPAWN_PADRAO))
	if cenas == null:
		cenas = OuvinteCenas.criar(self)
	cenas.preparar_chegada(no)
	super.configurar(ctx)
	_ultimo_no_usado = no if nos.has(no) else _no_padrao()
	clima.ajustar_agora()
	_atualizar_regiao(true)
	# Companheiro (protótipo de narrativa-exploracao.md): depois da região inicial, para a 1ª fala ser a de chegada.
	if ouvinte_lume == null:
		ouvinte_lume = OuvinteCompanheiro.criar(self, $HUD)
	else:
		ouvinte_lume.ligar(self)
	if recaida == null:
		recaida = RecaidaBosque.criar(self)
		atualizar_bussola()
		PrimeiraLeitura.criar(self)
		FalaDasColunas.criar(self)
		_contar_bosque()
		_contar_regiao()
	if cenas.com_chegada():
		cenas.tocar_chegada()


## A história do Bosque: o Posto dos Leitores e as criaturas dele.
func _contar_bosque() -> void:
	var posto := (travessia as TravessiaTeralume).posto if travessia is TravessiaTeralume else null
	if posto == null:
		return
	var falas := FalasHistoria.criar(self)
	posto.ligar(self, falas)
	historia_craguil = HistoriaCraguil.criar(self, posto, falas)
	historia_fumarel = HistoriaFumarel.criar(self, posto, falas)
	historia_velamar = HistoriaVelamar.criar(self, posto, falas)
	for h: HistoriaCriatura in [historia_craguil, historia_fumarel, historia_velamar]:
		if h != null:
			historias.append(h)
	VidaBosque.criar(self, posto)


## A história da região: o lugar e a criatura principal dele.
func _contar_regiao() -> void:
	var lugar := (travessia as TravessiaTeralume).lugar if travessia is TravessiaTeralume else null
	if lugar == null:
		return
	var falas := get_node_or_null(^"FalasHistoria") as FalasHistoria
	if falas == null:
		falas = FalasHistoria.criar(self)
	lugar.ligar(self, falas)
	historia_regiao = HistoriaRegional.criar(self, lugar, falas)
	if historia_regiao != null:
		historias.append(historia_regiao)
	RelacoesCriaturas.criar(self, lugar.regiao, falas)
	if lugar.regiao == &"dunas":
		MiragemCaravana.criar(self, falas)


## Com cena de câmera na chegada, tudo o que espera a chegada espera a cena (OuvinteCenas).
func sinal_chegada() -> Signal:
	return cenas.chegada_terminada if cenas != null and cenas.com_chegada() else super.sinal_chegada()


func sinal_materializar() -> Signal:
	return cenas.leitor_aparece if cenas != null and cenas.com_chegada() else super.sinal_materializar()


## Mostra de novo a faixa com o nome da região (a cena de chegada escondia o HUD quando ela passou).
func anunciar_regiao_atual() -> void:
	var b := Dados.regiao(regiao_atual)
	if b != null:
		_anunciar(b)


## Nó de volta quando o contexto não traz um Nó desta cena (chegada por passagem): o central ou o único da cena.
func _no_padrao() -> StringName:
	if nos.has(Jogo.NO_INICIAL) or nos.is_empty():
		return Jogo.NO_INICIAL
	return nos.keys()[0]


## Altura do chão no ponto (a mesma da malha e da colisão).
func altura_chao(x: float, z: float) -> float:
	return terreno.grade.altura_em(x, z)


func _assentar_chegada(t: Transform3D) -> Transform3D:
	t.origin.y = altura_chao(t.origin.x, t.origin.z) + 0.05
	return t


## Relógio injetado nas criaturas (auge pelo período e clima da região delas).
func _relogio_das_criaturas() -> Object:
	if relogio == null:
		relogio = Jogo.relogio
	return relogio


## A criatura usa o clima da região onde nasceu.
func _regiao_clima_de(c: Criatura) -> StringName:
	return terreno.geografia.regiao_em(c.global_position.x, c.global_position.z)["id"]


## Região onde o Explorador está (a de maior peso no ponto).
func regiao_do_explorador() -> StringName:
	var p := explorador.global_position
	return terreno.geografia.regiao_em(p.x, p.z)["id"]


## Carrega a navegação pré-assada (camadas chão + voo). Sem o recurso salvo, assa agora (lento; com aviso).
func _assar_navegacao() -> void:
	var nav := get_node_or_null(^"Navegacao") as NavigationRegion3D
	if nav == null:
		return
	nav.navigation_layers = CAMADAS_NAVEGACAO
	if not assar_ao_carregar:
		return
	# O arquivo vem da geografia da cena (plano de regiões, E1); para Teralume é o mesmo CAMINHO_NAVEGACAO.
	var caminho := terreno.geografia.caminho_navegacao() if terreno != null and terreno.geografia != null \
			else CAMINHO_NAVEGACAO
	var salva: NavigationMesh = load(caminho) as NavigationMesh if ResourceLoader.exists(caminho) else null
	if salva != null and salva.get_polygon_count() > 0:
		nav.navigation_mesh = salva
		return
	push_warning("MundoTeralume: navegação pré-assada ausente; assando agora (rode ferramentas/mundo_gerar_terreno).")
	super._assar_navegacao()


## Cria as criaturas sorteadas pela tabela de aparições (antes do Regiao._ready, que as configura). A semente junta
## a do mundo, a região e a virada de período: dentro de um período a região é sempre igual; no próximo, muda.
func _povoar_aparicoes() -> void:
	var raiz := get_node_or_null(^"Aparicoes")
	if aparicoes == null or raiz == null:
		return
	var pontos: Array[StringName] = []
	for m: Node in raiz.get_children():
		if m is Marker3D:
			pontos.append(StringName(m.name))
	var periodo: StringName = relogio.periodo() if relogio != null else RegrasTempo.DIA
	var reg := terreno.geografia.regiao_em(0.0, 0.0)["id"] as StringName
	var clima_agora: StringName = relogio.clima(reg) if relogio != null else RegrasTempo.LIMPO
	var semente := hash("%d:%s:%d" % [Jogo.estado.semente_mundo if Jogo.estado else 0, id_regiao,
			Jogo.estado.viradas if Jogo.estado else 0])
	var sorteio := aparicoes.sortear(pontos, periodo, clima_agora, semente)
	var cena := load("res://cenas/mundo/criatura.tscn") as PackedScene
	for ponto: StringName in sorteio:
		var especie := Dados.monstro(sorteio[ponto])
		if especie == null:
			continue
		var marcador := raiz.get_node(NodePath(String(ponto))) as Marker3D
		var nome := "%s_%s" % [String(ponto), String(especie.id)]
		var c := cena.instantiate() as Criatura
		c.name = nome
		c.especie = especie
		c.position = Vector3(marcador.position.x, 0.0, marcador.position.z)
		criaturas.add_child(c)
		var grupo := Node3D.new()
		grupo.name = nome
		pontos_interesse.add_child(grupo)
		var k := 1
		for filho: Node in [marcador] + marcador.get_children():
			if filho is Marker3D:
				var mk := Marker3D.new()
				mk.name = "P%d" % k
				grupo.add_child(mk)
				mk.global_position = (filho as Marker3D).global_position
				k += 1


## A criatura principal da região está sempre no lugar dela, fora do sorteio (a da Colmeia já é da cena).
func _por_criatura_da_historia() -> void:
	var h: Array = HistoriaRegional.CRIATURAS.get(id_regiao, [])
	if h.is_empty() or criaturas.has_node(NodePath(String(h[1]))):
		return
	var c := (load("res://cenas/mundo/criatura.tscn") as PackedScene).instantiate() as Criatura
	c.name = h[1]
	c.especie = Dados.monstro(h[0])
	var grupo := Node3D.new()
	grupo.name = h[1]
	pontos_interesse.add_child(grupo)
	for p: Vector2 in h[2]:
		var mk := Marker3D.new()
		grupo.add_child(mk)
		mk.position = Vector3(p.x, 0, p.y)
	c.position = Vector3(h[2][0].x, 0.0, h[2][0].y)
	criaturas.add_child(c)


## Põe criaturas, pontos de interesse e Nós na altura do chão (a cena guarda só x e z). As voadoras ficam na
## altura de voo.
func _assentar_no_chao() -> void:
	var aj := Dados.ajustes(&"criatura") as AjustesCriatura
	for no: Node in $Criaturas.get_children():
		var c := no as Criatura
		if c == null:
			continue
		var y := _chao_ou_estrutura(c.position.x, c.position.z) + 0.05
		if c.especie != null and c.especie.voa:
			y += aj.altura_voo
		c.position.y = y
	for m: Node in pontos_interesse.find_children("*", "Marker3D", true, false):
		var mk := m as Marker3D
		mk.global_position.y = _chao_ou_estrutura(mk.global_position.x, mk.global_position.z)
	for id: StringName in nos:
		var n: NoTeralume = nos[id]
		n.global_position.y = altura_chao(n.global_position.x, n.global_position.z) - 0.05
	var placa := get_node_or_null(^"Cenario/PlacaRumos") as Node3D
	if placa != null:
		placa.global_position.y = altura_chao(placa.global_position.x, placa.global_position.z)
	for p: Node in find_children("*", "Passagem", true, false):
		var ps := p as Passagem
		ps.global_position.y = altura_chao(ps.global_position.x, ps.global_position.z) - 0.5


## Chão em (x, z), ou o topo de uma estrutura dos segredos que fica sobre ele (a ilhota).
func _chao_ou_estrutura(x: float, z: float) -> float:
	var topo := terreno.geografia.topo_estrutura(x, z, altura_chao)
	return altura_chao(x, z) if is_nan(topo) else topo


## Spawns/<id> na frente de cada Nó (e Spawns/Inicio = a chegada do Nó central).
func _montar_chegadas() -> void:
	for id: StringName in nos:
		var n: NoTeralume = nos[id]
		var t := n.transformacao_chegada()
		t.origin.y = altura_chao(t.origin.x, t.origin.z) + 0.05
		_marcador(String(id), t)
		# Spawn padrão: a chegada do Nó central (Teralume) ou, numa cena de região sem ele, a do Nó dela.
		if id == Jogo.NO_INICIAL or (not nos.has(Jogo.NO_INICIAL) and spawns.get_node_or_null(NodePath(String(SPAWN_PADRAO))) == null):
			_marcador(String(SPAWN_PADRAO), t)


func _marcador(nome: String, t: Transform3D) -> void:
	var m := spawns.get_node_or_null(NodePath(nome)) as Marker3D
	if m == null:
		m = Marker3D.new()
		m.name = nome
		spawns.add_child(m)
	m.global_transform = t


## Rede de segurança: se o Explorador cair abaixo do chão (fora da colisão), volta à chegada do último Nó.
func _conferir_queda() -> void:
	var p := explorador.global_position
	if p.y < altura_chao(p.x, p.z) - queda_maxima or p.y < -40.0:
		posicionar_explorador(_ultimo_no_usado)


## Anuncia no HUD a região nova quando ela passa a dominar o ponto do Explorador.
func _atualizar_regiao(forcar: bool) -> void:
	var p := explorador.global_position
	var info := terreno.geografia.regiao_em(p.x, p.z)
	var id: StringName = info["id"]
	if id == regiao_atual and not forcar:
		return
	if not forcar and float(info["peso"]) < PESO_ANUNCIO:
		return
	var mudou := id != regiao_atual
	regiao_atual = id
	var b := Dados.regiao(id)
	if b == null:
		return
	Jogo.visitar_regiao(id)
	atualizar_bussola()
	if mudou or forcar:
		regiao_mudou.emit(b)
	_anunciar(b)


## Refaz os alvos da bússola (região nova, criatura perdida que apareceu ou lembrou).
func atualizar_bussola() -> void:
	hud_exploracao.ligar_bussola(_alvos_bussola())


func _anunciar(b: BiomaDados) -> void:
	var sub := "Terra de todos"
	if b.faccao != null:
		sub = b.faccao.nome if b.faccao.nome != b.nome else "Território da facção"
	# Sem o clima no subtítulo (pedido de 2026-12-20): o ícone do canto superior direito já mostra o clima.
	hud_exploracao.anunciar_regiao(Jogo.nome_da_regiao(regiao_atual), sub, b.cor_destaque)


## Nó mais perto do Explorador (no plano): é para ele que o rastro de passos leva.
func portal_mais_perto() -> Node3D:
	var melhor: Node3D = null
	var menor := INF
	var p := explorador.global_position
	for id: StringName in nos:
		var n: Node3D = nos[id]
		var d := Vector2(n.global_position.x - p.x, n.global_position.z - p.z).length()
		if d < menor:
			menor = d
			melhor = n
	return melhor


## Alvos da bússola: os Nós e as passagens desta cena. As passagens e o Nó de outra região levam a legenda da região
## ("???" até o jogador entrar nela; RegrasOrientacao).
func _alvos_bussola() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for id: StringName in nos:
		var n: NoTeralume = nos[id]
		var regiao := RegrasViagem.regiao_do_no(id)
		var legenda := "" if regiao == regiao_atual else _legenda_regiao(regiao)
		r.append({"id": id, "nome": n.nome, "no": n, "tipo": &"no", "legenda": legenda})
	for p: Node in find_children("*", "Passagem", true, false):
		var ps := p as Passagem
		var legenda := _legenda_regiao(RegrasOrientacao.regiao_do_destino(ps.destino))
		r.append({"id": ps.id_passagem, "nome": legenda, "no": ps, "tipo": &"passagem", "legenda": legenda})
	if is_instance_valid(recaida) and recaida.criatura.perdida:
		r.append({"id": &"recaida", "nome": "Perdida", "no": recaida.criatura, "tipo": &"no", "legenda": "Perdida"})
	return r


func _legenda_regiao(id: StringName) -> String:
	var b := Dados.regiao(id)
	if b == null or Jogo.estado == null:
		return ""
	return RegrasOrientacao.nome_na_bussola(id, Jogo.nome_da_regiao(id), Jogo.estado.regioes_visitadas)


func _atualizar_aviso() -> void:
	var nome := no_perto.nome if no_perto != null else "Portal"
	_mostrar_aviso("Voltar ao Salão (%s)" % nome, perto_saida)
