class_name Atributos
extends RefCounted
## Atributos do lutador e derivados (design/gdd/atributos-e-estado.md §3 e §4 Formulas).
## Funções estáticas e puras: os valores vêm de AjustesCombate por parâmetro (ADR-0003) e os atributos
## vêm da carta escaneada (ScanDados), nunca da espécie.


## Fator do estado da carta: ferida / normal / auge (A3).
static func fator_estado(estado: StringName, aj: AjustesCombate) -> float:
	match estado:
		&"ferida":
			return aj.fator_ferida
		&"auge":
			return aj.fator_auge
	return aj.fator_normal


## Atributo da espécie com o fator do estado; sem teto de 100 (D16).
static func com_estado(valor_especie: float, estado: StringName, aj: AjustesCombate) -> float:
	return valor_especie * fator_estado(estado, aj)


## Atributos do lutador no início da luta: atributo da carta + bônus do equipamento (sem teto).
static func do_lutador(scan: ScanDados, equipamento: EquipamentoDados = null) -> Dictionary[String, float]:
	var r: Dictionary[String, float] = {}
	for chave: String in Regras.ATRIBUTOS:
		r[chave] = scan.atributo(chave) if scan else 0.0
	if equipamento:
		for chave: String in equipamento.bonus_atributos:
			if r.has(chave):
				r[chave] += float(equipamento.bonus_atributos[chave])
	return r


## Velocidade de movimento (m/s), sem o multiplicador das passivas. Mínimo = base (atributo negativo).
static func velocidade(agi: float, aj: AjustesCombate) -> float:
	return maxf(aj.velocidade_base, aj.velocidade_base + agi * aj.velocidade_por_agilidade)


## Recarga da esquiva (s), sem o multiplicador das passivas.
static func recarga_esquiva(agi: float, aj: AjustesCombate) -> float:
	return maxf(aj.esquiva_min, aj.esquiva_base - agi * aj.esquiva_por_agilidade)


## Recarga do golpe básico (s).
static func recarga_basico(agi: float, aj: AjustesCombate) -> float:
	return maxf(aj.basico_recarga_min, aj.basico_recarga_base - agi * aj.basico_recarga_por_agilidade)


## Dano do golpe básico (sem teto).
static func dano_basico(forca: float, aj: AjustesCombate) -> float:
	return aj.dano_basico_base + forca * aj.dano_basico_por_forca


## Fração do empurrão que o lutador recebe.
static func fator_empurrao(forca: float, aj: AjustesCombate) -> float:
	return clampf(1.0 - forca * aj.empurrao_por_forca, aj.empurrao_min, 1.0)


## Multiplicador de recarga das cartas e assinaturas.
static func mult_recarga(mente: float, aj: AjustesCombate) -> float:
	return maxf(aj.recarga_min, 1.0 - mente * aj.recarga_por_mente)


## Recarga base de uma carta pelo custo (s), antes do multiplicador de Mente.
static func recarga_carta_base(custo: int, aj: AjustesCombate) -> float:
	return aj.carta_recarga_base + custo * aj.carta_recarga_por_custo


## Recarga de uma carta (s).
static func recarga_carta(custo: int, mente: float, aj: AjustesCombate) -> float:
	return recarga_carta_base(custo, aj) * mult_recarga(mente, aj)


## Força do Cântico (VS, A4).
static func forca_cantico(mente: float, mesma_faccao: bool, aj: AjustesCombate) -> float:
	var m: float = aj.cantico_base + mente / aj.cantico_divisor
	return m * aj.cantico_bonus_faccao if mesma_faccao else m


## Chance de crítico por golpe (0 com Ânimo 0 ou negativo).
static func chance_critico(animo: float, aj: AjustesCombate) -> float:
	return maxf(0.0, animo * aj.critico_por_animo)


## Resistência a atordoamento (fração da duração cortada).
static func resistencia_atordoar(animo: float, aj: AjustesCombate) -> float:
	return clampf(animo * aj.atordoar_por_animo, 0.0, aj.atordoar_max)


## Todos os derivados da tabela de Formulas para a carta (e o equipamento, se houver).
static func derivados(scan: ScanDados, aj: AjustesCombate, equipamento: EquipamentoDados = null) -> Dictionary[StringName, float]:
	var a: Dictionary[String, float] = do_lutador(scan, equipamento)
	var d: Dictionary[StringName, float] = {}
	d[&"velocidade"] = velocidade(a["agilidade"], aj)
	d[&"recarga_esquiva"] = recarga_esquiva(a["agilidade"], aj)
	d[&"recarga_basico"] = recarga_basico(a["agilidade"], aj)
	d[&"dano_basico"] = dano_basico(a["forca"], aj)
	d[&"fator_empurrao"] = fator_empurrao(a["forca"], aj)
	d[&"mult_recarga"] = mult_recarga(a["mente"], aj)
	d[&"forca_cantico"] = forca_cantico(a["mente"], false, aj)
	d[&"chance_critico"] = chance_critico(a["animo"], aj)
	d[&"resistencia_atordoar"] = resistencia_atordoar(a["animo"], aj)
	return d
