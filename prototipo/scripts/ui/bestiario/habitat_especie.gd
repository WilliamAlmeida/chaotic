class_name HabitatEspecie
extends FundoCriatura
## Fundo 3D do Bestiário: a espécie em foco, em pé na arena da região onde ela vive. Não escaneada: só a silhueta dela,
## num lugar quase sem cor. Andar depressa pela grade não carrega cada espécie do caminho: espera o foco parar por
## ESPERA.

## Cenário que representa cada região (dados/locais).
const LOCAL_DA_REGIAO := {
	&"bosque": "bosque_sussurrante", &"cinzas": "caldeira_rubra", &"mares": "terraco_mares", &"rocha": "pedreira_viva",
	&"dunas": "dunas_vidro",
}
const LOCAL_PADRAO := "patio_primeiro_eco"
const ESPERA := 0.14

var _entrada: EntradaBestiario
var _falta := 0.0


func _ready() -> void:
	super()
	set_process(false)


## Pede a espécie da entrada; ela aparece quando o foco para nela.
func mostrar(e: EntradaBestiario) -> void:
	_falta = 0.0 if _entrada == null else ESPERA
	_entrada = e
	ligar()
	set_process(true)


func parar() -> void:
	set_process(false)
	super()


## Espécie pedida por último e se ela aparece só em silhueta (testes): {"especie": id, "silhueta": bool, "local": id}.
func pedido() -> Dictionary:
	if _entrada == null:
		return {}
	return {"especie": _entrada.id, "silhueta": not _entrada.escaneada, "local": local_da_entrada(_entrada)}


## Cenário (dados/locais) onde a espécie aparece: o da região dela.
static func local_da_entrada(e: EntradaBestiario) -> String:
	return LOCAL_DA_REGIAO.get(e.regiao_pista, LOCAL_PADRAO)


func _process(delta: float) -> void:
	_falta -= delta
	if _falta > 0.0:
		return
	set_process(false)
	mostrar_em(load("res://dados/locais/%s.tres" % local_da_entrada(_entrada)) as LocalDados, _entrada.especie,
			not _entrada.escaneada)
