class_name OuvinteCompanheiro
extends Node
## Liga o companheiro (Lume) à exploração (narrativa-exploracao.md, "Peças"): escuta os sinais que a Região já
## emite (scan, percepção das criaturas, golpes, região, período e clima), traduz em gatilhos de fala e pede ao
## RitmoFalas se é hora de falar. Quando fala, o balão mostra o texto e o Lume pulsa. Não muda nada no mundo.
## Uso: OuvinteCompanheiro.criar(regiao, hud).

## Falou (para testes e, depois, para o som).
signal falou(gatilho: StringName, texto: String)

## Todos os gatilhos que este ouvinte usa (o catálogo precisa ter uma fala para cada um).
const GATILHOS: Array[StringName] = [&"chegada", &"regiao", &"especie_nova", &"auge", &"ferida", &"carta",
	&"carta_auge", &"estrelas", &"alerta", &"seguir", &"fugir", &"atacar", &"registro", &"golpeado", &"noite", &"amanhecer", &"clima"]
const CATALOGO := "res://dados/falas/lume.tres"
const CENA_BALAO := preload("res://cenas/ui/balao_companheiro.tscn")
const CENA_LUME := preload("res://cenas/mundo/companheiro.tscn")
## Segundos depois de entrar no mundo até a fala de chegada.
const ATRASO_CHEGADA := 1.5
## Segundos depois de uma carta nova até a explicação das estrelas do estado (fala de "uma vez"; precisa passar do
## intervalo mínimo entre falas do RitmoFalas, senão ela fica para a próxima carta).
const ATRASO_ESTRELAS := 9.0

## Liga o balão e o Lume também em headless (testes).
static var forcar := false

var ritmo: RitmoFalas
## true durante uma cena de câmera: as falas do mundo esperam (nem contam como ditas).
var mudo := false
var balao: BalaoCompanheiro
var lume: Companheiro
var regiao: Regiao

var _agora := 0.0
var _chegada := -1.0
var _estrelas := -1.0
var _voz: VozCena


## Cria o ouvinte como filho de `p_regiao`, o balão em `hud` e o Lume no mundo, e liga os sinais. Em headless (sem
## `forcar`), não cria nada e devolve null: o jogo em headless é teste ou simulação.
static func criar(p_regiao: Regiao, hud: Node) -> OuvinteCompanheiro:
	if not forcar and DisplayServer.get_name() == "headless":
		return null
	var o := OuvinteCompanheiro.new()
	o.name = "OuvinteCompanheiro"
	o.ritmo = RitmoFalas.new(load(CATALOGO) as CatalogoFalas)
	p_regiao.add_child(o)
	o.balao = CENA_BALAO.instantiate()
	hud.add_child(o.balao)
	o.lume = CENA_LUME.instantiate()
	p_regiao.add_child(o.lume)
	o.lume.seguir(p_regiao.explorador, p_regiao.camera.camera)
	o.ligar(p_regiao)
	return o


## Liga os sinais da Região (pode ser chamado de novo: não duplica).
func ligar(p_regiao: Regiao) -> void:
	regiao = p_regiao
	_conectar(regiao.scan.enquadramento_mudou, _ao_enquadrar)
	_conectar(regiao.scan.carta_concluida, _ao_concluir)
	_conectar(regiao.scan.poder_registrado, _ao_registrar)
	_conectar(regiao.explorador.golpeado, func(_dano: float, _origem: Vector3) -> void: dizer(&"golpeado"))
	for no in regiao.criaturas.get_children():
		var c := no as Criatura
		if c != null:
			_conectar(c.percepcao_mudou, _ao_perceber)
	if regiao.has_signal(&"regiao_mudou"):
		_conectar(Signal(regiao, &"regiao_mudou"), _ao_mudar_regiao)
	if Jogo.relogio != null:
		_conectar(Jogo.relogio.periodo_mudou, _ao_mudar_periodo)
		_conectar(Jogo.relogio.clima_mudou, _ao_mudar_clima)
	_chegada = _agora + ATRASO_CHEGADA


## Pede a fala do `gatilho`; se o ritmo deixar, mostra. Devolve o texto dito ("" = calado).
func dizer(gatilho: StringName, marcas: Dictionary = {}) -> String:
	if mudo:
		return ""
	var texto := ritmo.pedir(gatilho, _agora, marcas)
	if texto == "":
		return ""
	if balao != null:
		balao.mostrar(texto)
	if lume != null:
		lume.falar()
	falou.emit(gatilho, texto)
	return texto


## A cena de chegada já disse o que a fala de chegada diria.
func pular_chegada() -> void:
	_chegada = -1.0


## Fala com voz gravada, no balão, fora do ritmo das outras (o fim de uma cena de câmera).
func dizer_com_voz(fala: FalaCenaDados) -> void:
	if balao != null:
		balao.mostrar(fala.texto)
	if lume != null:
		lume.falar()
	if _voz == null:
		_voz = VozCena.new()
		add_child(_voz)
	_voz.falar(fala)
	falou.emit(&"cena", fala.texto)


func _process(delta: float) -> void:
	if _voz != null and lume != null and not mudo:
		lume.falar_com_voz(_voz.playing, _voz.energia())
	_agora += delta
	if _chegada >= 0.0 and _agora >= _chegada:
		_chegada = -1.0
		dizer(&"chegada")
	if _estrelas >= 0.0 and _agora >= _estrelas:
		_estrelas = -1.0
		dizer(&"estrelas")


func _conectar(sinal: Signal, metodo: Callable) -> void:
	if not sinal.is_connected(metodo):
		sinal.connect(metodo)


func _ao_enquadrar(c: Criatura) -> void:
	if c == null or c.especie == null:
		return
	if not OuvinteCompanheiro.especie_no_acervo(StringName(c.especie.id)):
		dizer(&"especie_nova", {"especie": c.especie.nome})
	elif c.estado_momento() == RegrasCriatura.AUGE:
		dizer(&"auge", {"especie": c.especie.nome})
	elif c.estado_momento() == RegrasCriatura.FERIDA:
		dizer(&"ferida", {"especie": c.especie.nome})


func _ao_concluir(scan: ScanDados) -> void:
	var m := Dados.monstro(scan.especie_id)
	var nome := m.nome if m != null else "a criatura"
	dizer(&"carta_auge" if scan.estado == RegrasCriatura.AUGE else &"carta", {"especie": nome})
	# Depois da carta, uma vez: o que as estrelas do estado querem dizer (a carta acabou de mostrá-las).
	_estrelas = _agora + ATRASO_ESTRELAS


## Uma habilidade da criatura marcada foi registrada: o Lume avisa (no lugar do texto flutuante "REGISTRADO: ...";
## pedido de 2026-12-20). A fala é urgente no catálogo, então passa pelo intervalo mínimo entre falas.
func _ao_registrar(poder: PoderDados, _registrados: int, _total: int) -> void:
	if poder != null:
		dizer(&"registro", {"poder": poder.nome})


## Criatura te viu: o Lume diz a intenção dela (seguir, fugir ou atacar), no lugar dos textos flutuantes "vai te
## seguir", "vai fugir!" e "vai atacar!" (pedido de 2026-12-20). Não é toda vez: cada fala tem intervalo próprio no
## catálogo (60 s) e não fura o ritmo das outras, para não ficar repetitivo; sem a fala, o "!" sobre a criatura
## basta.
func _ao_perceber(c: Criatura, estado: StringName) -> void:
	if estado != RegrasPercepcao.ALERTA:
		return
	dizer(OuvinteCompanheiro.gatilho_intencao(c))


## Gatilho da fala de quando a criatura te vê, pelo temperamento efetivo: &"fugir" (arisca), &"atacar"
## (territorial) ou &"seguir" (o resto). Sem criatura: &"alerta".
static func gatilho_intencao(c: Criatura) -> StringName:
	if c == null or c.especie == null:
		return &"alerta"
	match RegrasCriatura.temperamento_efetivo(c.especie.temperamento, c.ferida):
		RegrasCriatura.ARISCA:
			return &"fugir"
		RegrasCriatura.TERRITORIAL:
			return &"atacar"
	return &"seguir"


func _ao_mudar_regiao(bioma: BiomaDados) -> void:
	if bioma != null:
		dizer(&"regiao", {"regiao": bioma.nome})


func _ao_mudar_periodo(periodo: StringName) -> void:
	if periodo == &"noite" or periodo == &"amanhecer":
		dizer(periodo)


func _ao_mudar_clima(id_regiao: StringName, clima: StringName) -> void:
	if clima == &"limpo":
		return
	if regiao.has_method(&"regiao_do_explorador") and regiao.call(&"regiao_do_explorador") != id_regiao:
		return
	dizer(&"clima", {"clima": BiomaDados.NOMES_CLIMA.get(clima, String(clima))})


## O Acervo já tem alguma carta da espécie.
static func especie_no_acervo(especie_id: StringName) -> bool:
	if Jogo.estado == null:
		return false
	for s: ScanDados in Jogo.estado.colecao.scans:
		if s.especie_id == especie_id:
			return true
	return false
