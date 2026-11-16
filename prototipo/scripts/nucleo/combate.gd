class_name Combate
extends RefCounted
## Regras de dano da luta (design/gdd/combate-na-rede.md, Formulas; ADR-0003 e ADR-0005).
## calcular_dano, impulso_empurrao e vence_a_por_tempo são puras: Ajustes e gerador por parâmetro.
## aplicar_ataque monta o contexto a partir dos lutadores e aplica o resultado nos nós.


## Σ (bonus_elemento[e] + modificador_local[e]) para cada elemento do poder que o atacante possui.
static func elemental(ataque: PoderDados, elementos: Array[String], local: LocalDados) -> float:
	var total := 0.0
	for el: String in ataque.bonus_elemento:
		if not elementos.has(el):
			continue
		total += ataque.bonus_elemento[el]
		if local:
			total += local.modificadores.get(el, 0)
	return total


## dano_golpe = absorver_escudo(max(1, passiva_recebido(critico(passiva_causado(
##     dano_base + elemental × f_clima × mult_elemental_passiva + dano_extra_condicao)))))
## O crítico usa o gerador dado (null = sem crítico).
static func calcular_dano(ctx: ContextoDano, rng: RandomNumberGenerator) -> ResultadoDano:
	var aj: AjustesCombate = ctx.ajustes if ctx.ajustes else AjustesCombate.new()
	var x: float = ctx.dano_base + ctx.elemental * ctx.f_clima * ctx.mult_elemental_passiva + ctx.dano_extra_condicao
	if ctx.passiva_causado.is_valid():
		x = ctx.passiva_causado.call(x)
	var r := ResultadoDano.new()
	r.critico = rng != null and ctx.chance_critico > 0.0 and Sorteio.chance(ctx.chance_critico, rng)
	if r.critico:
		x *= aj.mult_critico
	if ctx.passiva_recebido.is_valid():
		x = ctx.passiva_recebido.call(x)
	r.dano = maxf(aj.dano_minimo, x)
	r.absorvido = minf(maxf(ctx.escudo, 0.0), r.dano)
	r.na_energia = r.dano - r.absorvido
	return r


## impulso = (base + efeito_valor × escala) × clamp(1 − Força_alvo × k; min; 1) × mult_passiva (m/s).
static func impulso_empurrao(efeito_valor: float, forca_alvo: float, mult_passiva: float, aj: AjustesCombate) -> float:
	return (aj.empurrao_base + efeito_valor * aj.escala_empurrao) * Atributos.fator_empurrao(forca_alvo, aj) * mult_passiva


## Desempate único do fim por tempo (R15): fração de Energia, dano no round, dano na luta e, por último,
## o sorteio com o gerador da luta. true = vence o lado A.
static func vence_a_por_tempo(fracao_a: float, fracao_b: float, round_a: float, round_b: float,
		luta_a: float, luta_b: float, rng: RandomNumberGenerator) -> bool:
	if not is_equal_approx(fracao_a, fracao_b):
		return fracao_a > fracao_b
	if not is_equal_approx(round_a, round_b):
		return round_a > round_b
	if not is_equal_approx(luta_a, luta_b):
		return luta_a > luta_b
	return Sorteio.chance(0.5, rng)


## Desempate único (R15) a partir dos placares dos dois lados. true = vence o lado A.
static func desempatar(a: PlacarLutador, b: PlacarLutador, rng: RandomNumberGenerator) -> bool:
	return vence_a_por_tempo(a.fracao_energia, b.fracao_energia, a.dano_round, b.dano_round,
		a.dano_luta, b.dano_luta, rng)


static func aplicar_ataque(ataque: PoderDados, atacante: Lutador, alvo: Lutador, local: LocalDados) -> void:
	if not is_instance_valid(atacante) or not is_instance_valid(alvo) or not alvo.vivo():
		return
	if alvo.invulneravel():
		alvo.mostrar_texto("Esquivou!", Color(0.85, 0.85, 0.85))
		return

	var aj: AjustesCombate = atacante.ajustes
	var ctx := ContextoDano.new()
	ctx.ajustes = aj
	ctx.dano_base = ataque.dano_base
	ctx.elemental = elemental(ataque, atacante.elementos, local)
	ctx.mult_elemental_passiva = atacante.mult_elemental(ataque)
	var cond := ataque.condicao
	var efeito := ""
	var valor_efeito := 0.0
	if cond and (atacante.condicao_garantida(ataque) or cond.avaliar(atacante, alvo)):
		efeito = cond.efeito
		valor_efeito = cond.efeito_valor
		atacante.mostrar_texto(str(CondicaoDados.NOMES.get(cond.tipo, "")) + "!", Color(0.5, 1.0, 0.5), 44)
		if efeito == "dano_extra":
			ctx.dano_extra_condicao = valor_efeito
	ctx.chance_critico = atacante.chance_critico()
	ctx.escudo = alvo.escudo
	ctx.passiva_causado = atacante.modificar_dano_causado.bind(ataque)
	ctx.passiva_recebido = alvo.passiva_dano_recebido.bind(ataque)

	var res := calcular_dano(ctx, atacante.rng_combate)
	var final := alvo.absorver_escudo(res.dano)
	alvo.receber_dano(final, atacante)
	atacante.registrar_acerto(ataque, final)
	if final > 0.0:
		if res.critico:
			alvo.mostrar_texto("CRÍTICO %d" % roundi(final), Color(1.0, 0.35, 0.3), 80)
		else:
			alvo.mostrar_texto("%d" % roundi(final), Color(1.0, 0.95, 0.9))

	var dir := alvo.global_position - atacante.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.ZERO
	# O empurrão base e o do efeito "empurrar" saem num impulso só (fórmula impulso_empurrao).
	var valor_empurrar := valor_efeito if efeito == "empurrar" else 0.0
	alvo.empurrar(dir * (aj.empurrao_base + valor_empurrar * aj.escala_empurrao))

	match efeito:
		"atordoar":
			alvo.atordoar(valor_efeito)
		"cura":
			atacante.curar(valor_efeito)
		"roubar_carga":
			if alvo.cantico.cargas > 0:
				alvo.cantico.cargas -= 1
				alvo.mostrar_texto("-1 carga", Color(0.8, 0.5, 1.0))
