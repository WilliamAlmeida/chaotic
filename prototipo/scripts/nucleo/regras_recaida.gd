class_name RegrasRecaida
extends RefCounted
## A recaída (design/conteudo/historia-completa.md, seção 5): entre a luz da Andarilha e a do Vigia, uma criatura do
## Bosque que o jogador já leu volta a esquecer quem é. O Vigia só aceita lutar depois que ela é lida de novo. Regras
## puras; quem mexe no mundo é a RecaidaBosque.

## Marca no save (EstadoJogo.cenas_vistas) de que ela já foi lida de novo.
const VISTA: StringName = &"recaida"
## Rival que abre a recaída ao ser vencido e o que a encerra (quem o venceu antes dela existir não volta atrás).
const DEPOIS_DE: StringName = &"andarilha"
const ANTES_DE: StringName = &"vigia"
## Espécies com uma criatura no Bosque, na ordem de preferência.
const ESPECIES: Array[StringName] = [&"craguil", &"velamar", &"fumarel"]


## true enquanto a criatura está perdida.
static func pendente(vistas: Array[StringName], vencidos: Array[StringName]) -> bool:
	return vencidos.has(DEPOIS_DE) and not vencidos.has(ANTES_DE) and not vistas.has(VISTA)


static func pendente_estado(estado: EstadoJogo) -> bool:
	return estado != null and pendente(estado.cenas_vistas, estado.npcs_vencidos)


## Espécie que recai: a primeira da lista que já foi lida; sem nenhuma, a primeira (ler uma já resolve).
static func especie(scans: Array[ScanDados]) -> StringName:
	for id in ESPECIES:
		if scans.any(func(s: ScanDados) -> bool: return s != null and s.especie_id == id):
			return id
	return ESPECIES[0]


## Nome do nó dela na cena de Teralume.
static func no(especie_id: StringName) -> String:
	return "Bosque_" + String(especie_id).capitalize()
