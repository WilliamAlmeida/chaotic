class_name RegrasTravessia
extends RefCounted
## Regras puras da Travessia (design/gdd/travessia-e-bloqueios.md, regras 1–6, Formulas e Edge Cases). Funções
## estáticas: os números chegam por parâmetro (AjustesTravessia, BloqueioDados).

## Resultado de um efeito aplicado a um bloqueio.
const ABRIU: StringName = &"abriu"
## Alternativa cara: contou um uso, ainda não abriu (espinheiro com quebrar, 1 de 2).
const PARCIAL: StringName = &"parcial"
## O efeito serve, mas é de travessia: o bloqueio continua lá e o explorador passa (borda, vão, água).
const ATRAVESSA: StringName = &"atravessa"
const NAO_SERVE: StringName = &"nao_serve"
const JA_ABERTO: StringName = &"ja_aberto"

const NENHUM: StringName = &"nenhum"
## Efeitos de terreno: um por chave (travessia-e-bloqueios.md, regra 1; revisão de 2026-12-20, sem efeitos de
## movimento nem erguer). Os ids internos ficam; o jogador vê o verbo da chave (RegrasChaves.VERBO).
const TERRENO: Array[StringName] = [&"incendiar", &"quebrar", &"encharcar", &"soprar"]
## Nome curto de cada efeito para a HUD (o verbo da chave).
const NOMES := {&"incendiar": "Queimar", &"quebrar": "Quebrar", &"encharcar": "Molhar", &"soprar": "Soprar"}


## Aplica `efeito` num bloqueio que já recebeu `usos_alt` usos da alternativa. Devolve {"resultado", "usos"}: o
## principal abre com 1 uso (mesmo depois de usos da alternativa, Edge Cases); a alternativa conta usos até
## usos_alternativa. Bloqueios que não abrem (abre = false) devolvem ATRAVESSA para os efeitos que servem.
static func aplicar(dados: BloqueioDados, efeito: StringName, usos_alt: int) -> Dictionary:
	if dados == null or efeito == &"" or efeito == NENHUM:
		return {"resultado": NAO_SERVE, "usos": usos_alt}
	var principal := efeito == dados.efeito_principal
	var alternativo := dados.efeito_alternativo != &"" and efeito == dados.efeito_alternativo
	if not principal and not alternativo:
		return {"resultado": NAO_SERVE, "usos": usos_alt}
	if not dados.abre:
		return {"resultado": ATRAVESSA, "usos": usos_alt}
	if principal:
		return {"resultado": ABRIU, "usos": usos_alt}
	var usos := usos_alt + 1
	if usos >= dados.usos_alternativa:
		return {"resultado": ABRIU, "usos": usos}
	return {"resultado": PARCIAL, "usos": usos}


## true se algum dos efeitos serve para o bloqueio (ícone verde, regra 6).
static func algum_serve(dados: BloqueioDados, efeitos: Array[StringName]) -> bool:
	if dados == null:
		return false
	for e: StringName in efeitos:
		if dados.efeitos().has(e):
			return true
	return false


## Efeito de terreno que uma criatura aplica no mundo (regra 20): a chave do elemento principal da espécie dela.
static func efeito_da_especie(m: MonstroDados) -> StringName:
	return RegrasChaves.efeito(RegrasChaves.elemento_da_especie(m))


## O que se vence sem chave (m) na dimensão que a medida do bloqueio mede: altura = o que se sobe (escalada; o pulo
## no protótipo); largura = o vão que o pulo correndo cruza. Sem dimensão: 0.
static func alcance_sem_chave(dados: BloqueioDados, aj: AjustesTravessia) -> float:
	if dados == null:
		return 0.0
	match dados.medida:
		&"altura":
			return aj.escalada_sem_eco
		&"largura":
			return aj.vao_sem_chave
	return 0.0


## Validação do level design (alcance_travessia; regra 16, "nada se vence sem a chave"): a medida do obstáculo passa
## do que se vence sem chave. Bloqueio sem medida (espinheiro, rocha, névoa) é válido. O alcance da peça (a rampa ou a
## ponte chegar do outro lado) é geometria: confere-se na cena (testes de integração da Travessia).
static func bloqueio_valido(dados: BloqueioDados, medida: float, aj: AjustesTravessia) -> bool:
	if dados == null:
		return false
	if dados.medida == &"":
		return true
	return medida > alcance_sem_chave(dados, aj)


## Ponto do eco: o alvo da mira, preso ao alcance no plano (Edge Cases: além de 12 m, no limite).
static func ponto_do_eco(origem: Vector3, alvo: Vector3, alcance: float) -> Vector3:
	var plano := Vector2(alvo.x - origem.x, alvo.z - origem.z)
	var d := plano.length()
	if d <= alcance or d <= 0.0:
		return alvo
	var k := alcance / d
	return Vector3(origem.x + plano.x * k, alvo.y, origem.z + plano.y * k)


## Distância ao longo do raio da mira até o ponto mais perto de `centro`, se ele passa a até `raio` do centro;
## -1 se não passa (ou se o centro está atrás).
static func distancia_mira(origem: Vector3, direcao: Vector3, centro: Vector3, raio: float) -> float:
	var d := direcao.normalized()
	var t := (centro - origem).dot(d)
	if t <= 0.0:
		return -1.0
	if (origem + d * t).distance_to(centro) > raio:
		return -1.0
	return t
