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
	&"carta_auge", &"alerta", &"golpeado", &"noite", &"amanhecer", &"clima"]
const CATALOGO := "res://dados/falas/lume.tres"
const CENA_BALAO := preload("res://cenas/ui/balao_companheiro.tscn")
const CENA_LUME := preload("res://cenas/mundo/companheiro.tscn")
## Segundos depois de entrar no mundo até a fala de chegada.
const ATRASO_CHEGADA := 1.5

## Liga o balão e o Lume também em headless (testes).
static var forcar := false

var ritmo: RitmoFalas
var balao: BalaoCompanheiro
var lume: Companheiro
var regiao: Regiao

var _agora := 0.0
var _chegada := -1.0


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
	var texto := ritmo.pedir(gatilho, _agora, marcas)
	if texto == "":
		return ""
	if balao != null:
		balao.mostrar(texto)
	if lume != null:
		lume.falar()
	falou.emit(gatilho, texto)
	return texto


func _process(delta: float) -> void:
	_agora += delta
	if _chegada >= 0.0 and _agora >= _chegada:
		_chegada = -1.0
		dizer(&"chegada")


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


func _ao_perceber(_c: Criatura, estado: StringName) -> void:
	if estado == RegrasPercepcao.ALERTA:
		dizer(&"alerta")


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
