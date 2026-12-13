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
## Efeitos de terreno (poderes-assinatura.md, regra 5) e de movimento (regra 6): listas fechadas.
const TERRENO: Array[StringName] = [&"incendiar", &"quebrar", &"encharcar", &"erguer", &"soprar"]
const MOVIMENTO: Array[StringName] = [&"investir", &"saltar_alto", &"planar", &"ponte"]
## Nome curto de cada efeito para a HUD.
const NOMES := {&"incendiar": "Incendiar", &"quebrar": "Quebrar", &"encharcar": "Encharcar", &"erguer": "Erguer",
	&"soprar": "Soprar", &"investir": "Investir", &"saltar_alto": "Saltar alto", &"planar": "Planar",
	&"ponte": "Ponte"}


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


## Usos de travessia de uma habilidade: [uso_terreno, efeito_movimento] sem os &"nenhum".
static func efeitos_do_poder(p: PoderDados) -> Array[StringName]:
	var r: Array[StringName] = []
	if p == null:
		return r
	if p.uso_terreno != NENHUM and p.uso_terreno != &"":
		r.append(p.uso_terreno)
	if p.efeito_movimento != NENHUM and p.efeito_movimento != &"":
		r.append(p.efeito_movimento)
	return r


## true para os efeitos de movimento que só saem com os pés no chão firme (salto alto e avanço): usados no ar, eles
## somavam com o pulo e passavam por cima dos bloqueios (playtest de 2026-12-13; travessia-e-bloqueios.md, regra 4).
static func movimento_pede_chao(efeito: StringName) -> bool:
	return efeito == &"saltar_alto" or efeito == &"investir"


## Alcance de um efeito (m) para a medida do bloqueio (alcance_travessia): investir cruza investir_vao; saltar_alto
## sobe saltar_alto_altura; ponte cobre ponte_comprimento; erguer = pilar + o que se sobe sem eco. Outros: 0.
static func alcance_do_efeito(efeito: StringName, aj: AjustesTravessia) -> float:
	match efeito:
		&"investir":
			return aj.investir_vao
		&"saltar_alto":
			return aj.saltar_alto_altura
		&"ponte":
			return aj.ponte_comprimento
		&"erguer":
			return aj.pilar_altura + aj.escalada_sem_eco
	return 0.0


## bloqueio_valido para um efeito: medida_do_obstaculo ≤ alcance_do_efeito. Bloqueio sem medida: só o efeito servir.
static func alcanca(dados: BloqueioDados, efeito: StringName, medida: float, aj: AjustesTravessia) -> bool:
	if dados == null or not dados.efeitos().has(efeito):
		return false
	if dados.medida == &"":
		return true
	return medida <= alcance_do_efeito(efeito, aj) + 0.0001


## Validação de alcance do level design (AC 8): todo efeito que abre o bloqueio alcança a medida dele.
static func bloqueio_valido(dados: BloqueioDados, medida: float, aj: AjustesTravessia) -> bool:
	if dados == null:
		return false
	for e: StringName in dados.efeitos():
		if not alcanca(dados, e, medida, aj):
			return false
	return true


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
