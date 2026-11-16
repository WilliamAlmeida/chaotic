class_name ConfigLutador
extends Resource
## As cartas de um lutador: monstro, equipamento, Cântico e o deck de ataques.

@export var monstro: MonstroDados
## Carta escaneada usada (cópia); `monstro` continua a espécie para o Lutador atual.
@export var scan: ScanDados
@export var equipamento: EquipamentoDados
@export var cantico: CanticoDados
@export var deck: Array[PoderDados] = []


func custo_deck() -> int:
	var custo := 0
	for atk in deck:
		custo += atk.custo
	return custo


## Elementos do monstro mais o do equipamento.
func elementos() -> Array[String]:
	var lista := monstro.elementos.duplicate()
	if equipamento and equipamento.elemento != "" and not lista.has(equipamento.elemento):
		lista.append(equipamento.elemento)
	return lista
