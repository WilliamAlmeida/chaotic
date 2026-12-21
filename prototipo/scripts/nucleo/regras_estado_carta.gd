class_name RegrasEstadoCarta
extends RefCounted
## Estado da carta de criatura mostrado como estrelas (pedido de 2026-12-20, opções 1, 2, 3 e 6): Ferida = 1,
## Normal = 2, No Auge = 3, de um máximo de 3. Regra pura: só apresentação, não muda nenhuma regra de jogo. Quem
## desenha é DesenhoEstrelas (e o Control EstrelasEstado).

## Estrelas acesas de cada estado; estado desconhecido conta como normal.
const ESTRELAS := {&"ferida": 1, &"normal": 2, &"auge": 3}
## Total de estrelas da escala (as que faltam aparecem apagadas).
const MAXIMO := 3
## Nome do estado na tooltip das estrelas.
const NOMES := {&"ferida": "Ferida", &"normal": "Normal", &"auge": "No Auge"}
## Ordem dos estados, da menor para a maior quantidade de estrelas.
const ORDEM: Array[StringName] = [&"ferida", &"normal", &"auge"]


## Quantas estrelas acesas o estado tem (1 a 3).
static func estrelas(estado: StringName) -> int:
	return int(ESTRELAS.get(estado, ESTRELAS[&"normal"]))


## Nome do estado para a tooltip ("No Auge", "Normal", "Ferida").
static func nome(estado: StringName) -> String:
	return str(NOMES.get(estado, NOMES[&"normal"]))


## Estados (na ORDEM) em que o jogador já tem carta da espécie.
static func estados_da_especie(scans: Array[ScanDados], especie_id: StringName) -> Array[StringName]:
	var tem: Array[StringName] = []
	for estado: StringName in ORDEM:
		for s: ScanDados in scans:
			if s != null and s.especie_id == especie_id and s.estado == estado:
				tem.append(estado)
				break
	return tem
