class_name Combate
extends RefCounted
## Regras de dano herdadas do card game:
##   dano = base + bônus de cada elemento que o atacante possui (+ bônus do Local)
##   Condições (Desafio/Teste/Falha) ficam em CondicaoDados.

const EMPURRAO_BASE := 3.0
## O "valor" de empurrar nas cartas é uma força de 1 a 10; vira impulso em m/s.
const ESCALA_EMPURRAO := 3.0


static func dano_elemental(ataque: AtaqueDados, atacante: Lutador, local: LocalDados) -> float:
	var total := 0.0
	for el in ataque.bonus_elemento:
		if not atacante.elementos.has(el):
			continue
		total += ataque.bonus_elemento[el]
		if local:
			total += local.modificadores.get(el, 0)
	return total


static func aplicar_ataque(ataque: AtaqueDados, atacante: Lutador, alvo: Lutador, local: LocalDados) -> void:
	if not is_instance_valid(atacante) or not is_instance_valid(alvo) or not alvo.vivo():
		return
	if alvo.invulneravel():
		alvo.mostrar_texto("Esquivou!", Color(0.85, 0.85, 0.85))
		return

	var dano := ataque.dano_base + dano_elemental(ataque, atacante, local) * atacante.mult_elemental(ataque)
	var cond := ataque.condicao
	var efeito := ""
	var valor_efeito := 0.0
	if cond and (atacante.condicao_garantida(ataque) or cond.avaliar(atacante, alvo)):
		efeito = cond.efeito
		valor_efeito = cond.efeito_valor
		atacante.mostrar_texto(str(CondicaoDados.NOMES.get(cond.tipo, "")) + "!", Color(0.5, 1.0, 0.5), 44)
		if efeito == "dano_extra":
			dano += valor_efeito

	dano = atacante.modificar_dano_causado(dano, ataque)
	var critico := atacante.rolar_critico()
	if critico:
		dano *= 1.5
	var final := alvo.modificar_dano_recebido(dano, ataque)
	alvo.receber_dano(final, atacante)
	atacante.registrar_acerto(ataque)
	if final > 0.0:
		if critico:
			alvo.mostrar_texto("CRÍTICO %d" % roundi(final), Color(1.0, 0.35, 0.3), 80)
		else:
			alvo.mostrar_texto("%d" % roundi(final), Color(1.0, 0.95, 0.9))

	var dir := alvo.global_position - atacante.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.ZERO
	alvo.empurrar(dir * EMPURRAO_BASE)

	match efeito:
		"atordoar":
			alvo.atordoar(valor_efeito)
		"empurrar":
			alvo.empurrar(dir * valor_efeito * ESCALA_EMPURRAO)
		"cura":
			atacante.curar(valor_efeito)
		"roubar_carga":
			if alvo.cantico.cargas > 0:
				alvo.cantico.cargas -= 1
				alvo.mostrar_texto("-1 carga", Color(0.8, 0.5, 1.0))
