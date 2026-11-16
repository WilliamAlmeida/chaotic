class_name RegrasPoder
extends RefCounted
## Regras numéricas puras dos poderes-assinatura (poderes-assinatura.md, Formulas; ADR-0009 §6).
## Todos os números vêm de AjustesPoderes.


## recarga_poder = recarga_base × mult_slot × max(0,4; 1 − mente × 0,004), ×0,8 no auge (só criatura).
## slot: 0 = 1ª assinatura, 1 = 2ª (×1,5). recarga_base 0 no PoderDados usa ajustes.recarga_base_padrao.
static func recarga(poder: PoderDados, slot: int, mente: float, auge: bool, ajustes: AjustesPoderes) -> float:
	var base: float = poder.recarga_base if poder.recarga_base > 0.0 else ajustes.recarga_base_padrao
	var mult_slot: float = ajustes.mult_slot_segunda if slot >= 1 else 1.0
	var fator_mente: float = maxf(ajustes.fator_mente_min, 1.0 - mente * ajustes.fator_mente_por_ponto)
	var r: float = base * mult_slot * fator_mente
	if auge:
		r *= ajustes.fator_recarga_auge
	return r
