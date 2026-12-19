extends Node
## Ponto de entrada (main.tscn): registra a moldura no Fluxo (ADR-0004) e, como cena principal, abre a tela
## inicial (salvar-e-carregar.md): Continuar carrega o save, Novo jogo começa do zero; os dois seguem para o Salão.
## Instanciada por ferramentas/testes como filha de outra cena (ou em --simular), vai direto ao Salão, sem ligar a
## gravação em disco, como antes.

const CENA_TELA_INICIAL := "res://cenas/ui/tela_inicial.tscn"

## Abre a tela inicial mesmo quando main.tscn não é a cena principal (ferramenta de captura, testes).
var forcar_tela_inicial := false
## Caminho do save; vazio = Salvamento.CAMINHO_PADRAO (testes e capturas usam outro).
var caminho_save := ""

@onready var _cena_atual: Node = %CenaAtual
@onready var _interface: CanvasLayer = %CamadaInterface
@onready var _pausa: CanvasLayer = %CamadaPausa
@onready var _transicao: CanvasLayer = %CamadaTransicao

var _tela: TelaInicial


func _ready() -> void:
	Fluxo.registrar_moldura(_cena_atual, _interface, _pausa, _transicao)
	var principal := get_tree().current_scene == self
	if principal:
		# Opções gravadas que dependem da janela (tela cheia); o volume o Som já aplicou e a câmera lê na hora.
		AplicarOpcoes.aplicar_ao_abrir()
		# O nome do projeto (e a pasta do save em user://) continua "Ecos de Aetheris (prototipo)" para o save antigo
		# seguir valendo; a janela mostra o nome do jogo.
		DisplayServer.window_set_title("Ecos de Aetheris")
	if Fluxo.em_simulacao() or not (principal or forcar_tela_inicial):
		Fluxo.iniciar()
		return
	_abrir_tela_inicial()


## Tela inicial aberta (ou null depois de escolher).
func tela_inicial() -> TelaInicial:
	return _tela if is_instance_valid(_tela) else null


func _abrir_tela_inicial() -> void:
	var s := Jogo.ativar_salvamento(caminho_save if caminho_save != "" else Salvamento.CAMINHO_PADRAO)
	var tem_save := false
	var aviso := ""
	if s.existe():
		tem_save = s.verificar() == Salvamento.Status.OK
		aviso = s.mensagem_jogador()
	Fluxo.atalhos_bloqueados = true
	_tela = Fluxo.abrir_camada(load(CENA_TELA_INICIAL) as PackedScene) as TelaInicial
	_tela.continuar_pedido.connect(_ao_continuar)
	_tela.novo_jogo_pedido.connect(_ao_novo_jogo)
	_tela.sair_pedido.connect(get_tree().quit)
	_tela.configurar(tem_save, _texto_info(s.salvo_em) if tem_save else "", aviso)


func _ao_continuar() -> void:
	if Jogo.carregar_jogo():
		_seguir()
		return
	# O save sumiu ou estragou depois da verificação: avisa e deixa só o Novo jogo.
	_tela.configurar(false, "", Jogo.salvamento.mensagem_jogador())


func _ao_novo_jogo() -> void:
	Jogo.comecar_jogo_novo()
	_seguir()


## Segue para o Salão; a chegada ao Salão salva (o Fluxo fecha a tela inicial na troca de cena).
func _seguir() -> void:
	Fluxo.atalhos_bloqueados = false
	_tela = null
	Fluxo.iniciar()


## "Salvo em 12/12/2026 14:03" a partir da data UTC gravada no save.
func _texto_info(salvo_em: String) -> String:
	if salvo_em == "":
		return ""
	var unix := Time.get_unix_time_from_datetime_string(salvo_em)
	var bias: int = Time.get_time_zone_from_system().get("bias", 0)
	var d := Time.get_datetime_dict_from_unix_time(unix + bias * 60)
	return "Salvo em %02d/%02d/%04d %02d:%02d" % [d["day"], d["month"], d["year"], d["hour"], d["minute"]]
