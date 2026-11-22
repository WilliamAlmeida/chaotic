class_name ConfigLutador
extends Resource
## As cartas de um lutador: monstro, equipamento, Cântico e o deck de ataques.
## Os atributos da luta vêm da carta escaneada (`scan`), nunca da espécie (ADR-0003;
## atributos-e-estado.md §3.1). `monstro` continua a espécie para modelo, passiva e elementos.

@export var monstro: MonstroDados
## Carta escaneada usada (cópia): fonte dos atributos e da Energia na luta.
@export var scan: ScanDados
@export var equipamento: EquipamentoDados
@export var cantico: CanticoDados
@export var deck: Array[PoderDados] = []
## Assinaturas no lugar das da espécie (Sala de Treino); vazio = MonstroDados.poderes_assinatura.
@export var assinaturas: Array[PoderDados] = []


## Carta "normal" com os atributos da espécie (loadouts do protótipo e das simulações, que não têm scan).
static func scan_da_especie(m: MonstroDados) -> ScanDados:
	var s := ScanDados.new()
	if m == null:
		return s
	s.especie_id = StringName(m.id)
	s.estado = &"normal"
	for chave: String in Regras.ATRIBUTOS:
		s.set(chave, int(m.atributo(chave)))
	s.energia = m.energia
	return s


## Garante a carta escaneada antes da luta.
func garantir_scan() -> void:
	if scan == null:
		scan = scan_da_especie(monstro)


## Atributos da luta: atributo da carta + bônus do equipamento.
func atributos_luta() -> Dictionary[String, float]:
	garantir_scan()
	return Atributos.do_lutador(scan, equipamento)


## Energia máxima da carta (a da espécie só se a carta não a tiver).
func energia_luta() -> float:
	garantir_scan()
	if scan.energia > 0:
		return float(scan.energia)
	return float(monstro.energia) if monstro else 100.0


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
