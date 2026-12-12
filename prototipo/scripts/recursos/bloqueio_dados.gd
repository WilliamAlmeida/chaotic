class_name BloqueioDados
extends Resource
## Um tipo do catálogo de bloqueios (design/gdd/travessia-e-bloqueios.md, regra 1). Um .tres por tipo em
## res://dados/bloqueios/ (id = nome do arquivo). Os bloqueios do cenário (Bloqueio) apontam para um destes.

## Nome mostrado ao jogador.
@export var nome := ""
## Efeito que abre (ou atravessa) o bloqueio com 1 uso: um uso de terreno (&"incendiar", &"quebrar", &"encharcar",
## &"erguer", &"soprar") ou de movimento (&"investir", &"saltar_alto", &"planar", &"ponte").
@export var efeito_principal: StringName = &""
## Efeito alternativo (regra 2); &"" = sem alternativa.
@export var efeito_alternativo: StringName = &""
## Usos do efeito alternativo para abrir (custo_alternativa, n_alt: 1–3; espinheiro com quebrar = 2).
@export_range(1, 3) var usos_alternativa := 1
## true: o efeito ABRE o bloqueio (espinheiro, rocha, poço, névoa, vento). false: o bloqueio é só atravessado por um
## efeito de movimento ou por algo criado (borda alta, vão, água funda): ele continua lá (regra 4).
@export var abre := true
## true: aberto fica aberto para sempre e é gravado (regra 5). false: volta a fechar depois de duracao_aberto.
@export var permanente := true
## Tempo aberto (s) de um bloqueio temporário (névoa: 30 s, A3). 0 = não fecha sozinho.
@export var duracao_aberto := 0.0
## O que a medida do obstáculo (Bloqueio.medida) mede, para a validação de alcance: &"altura" (borda), &"largura"
## (vão, água) ou &"" (não tem medida que limite o efeito).
@export var medida: StringName = &""

var id: StringName:
	get:
		return StringName(resource_path.get_file().get_basename())


## Efeitos que servem para este bloqueio (o principal primeiro).
func efeitos() -> Array[StringName]:
	var r: Array[StringName] = []
	if efeito_principal != &"":
		r.append(efeito_principal)
	if efeito_alternativo != &"":
		r.append(efeito_alternativo)
	return r
