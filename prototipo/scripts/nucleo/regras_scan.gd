class_name RegrasScan
extends RefCounted
## Regras puras do Scan por observação (design/gdd/scan-por-observacao.md, Formulas e Core Rules; story
## exploracao-e-scan/003). Funções estáticas: os números vêm de AjustesScan (e o fator do estado de AjustesCombate,
## dono atributos-e-estado.md) por parâmetro; nada aqui lê autoload, cena ou relógio (ADR-0002, ADR-0005).

## Resultado de avaliar um anúncio de poder.
const REGISTRADO: StringName = &"registrado"
const NAO_MARCADA: StringName = &"nao_marcada"
const FORA_DA_TELA: StringName = &"fora_da_tela"
const JA_REGISTRADO: StringName = &"ja_registrado"
## Traço da carta capturada ferida (R8, regra 10).
const CALEJADA: StringName = &"calejada"


## progresso_marcacao: enche em tempo_marcar enquanto `enchendo`; senão esvazia taxa_esvaziar por segundo (A2).
static func progresso_marcacao(progresso: float, delta: float, enchendo: bool, aj: AjustesScan) -> float:
	if enchendo:
		return clampf(progresso + delta / aj.tempo_marcar, 0.0, 1.0)
	return maxf(0.0, progresso - aj.taxa_esvaziar * delta)


## Marcar exige mirar E segurar Escanear (A2), a criatura até angulo_visor do eixo da mira, até alcance_marcar e
## com linha de visão (regra 2).
static func pode_marcar(mirando: bool, escaneando: bool, distancia: float, angulo_graus: float, linha_visao: bool,
		aj: AjustesScan, ancia := false) -> bool:
	return mirando and escaneando and linha_visao and distancia <= alcance_marcar(ancia, aj) \
			and angulo_graus <= aj.angulo_visor


## Alcance para marcar (m): o de sempre, ou o menor, alcance_marcar_ancia, para uma anciã.
static func alcance_marcar(ancia: bool, aj: AjustesScan) -> float:
	return minf(aj.alcance_marcar, aj.alcance_marcar_ancia) if ancia else aj.alcance_marcar


## Avalia um anúncio de poder (regra 6): conta se a criatura está marcada, na tela, até alcance_acompanhar e com
## linha de visão; não precisa mirar. O mesmo poder só conta uma vez.
static func avaliar_poder(marcada: bool, na_tela: bool, distancia: float, linha_visao: bool, ja_registrado: bool,
		aj: AjustesScan) -> StringName:
	if not marcada:
		return NAO_MARCADA
	if ja_registrado:
		return JA_REGISTRADO
	if not na_tela or not linha_visao or distancia > aj.alcance_acompanhar:
		return FORA_DA_TELA
	return REGISTRADO


## Tempo seguido além de distancia_perda_marca (regra 8); volta a 0 ao chegar perto.
static func tempo_longe(atual: float, distancia: float, delta: float, aj: AjustesScan) -> float:
	return atual + delta if distancia > aj.distancia_perda_marca else 0.0


static func perdeu_marca(tempo: float, aj: AjustesScan) -> bool:
	return tempo >= aj.tempo_perda_marca - 0.0001


## true quando todos os poderes-assinatura da espécie estão registrados (regra 10).
static func completo(registrados: Array[PoderDados], assinaturas: Array[PoderDados]) -> bool:
	if assinaturas.is_empty():
		return false
	for p in assinaturas:
		if not registrados.has(p):
			return false
	return true


## Carta exclusiva que um scan concluído rende (poderes-assinatura.md, regra 11a): só quando o jogador JÁ tinha
## todas as assinaturas da espécie antes deste scan (é um scan repetido); a primeira exclusiva que ele ainda não tem,
## na ordem de MonstroDados.cartas_exclusivas. Devolve &"" quando não rende nenhuma.
static func exclusiva_a_ganhar(especie: MonstroDados, registrados: Array[StringName]) -> StringName:
	if especie == null or especie.poderes_assinatura.is_empty():
		return &""
	for p in especie.poderes_assinatura:
		if not registrados.has(StringName(p.id)):
			return &""
	for p in especie.cartas_exclusivas:
		if not registrados.has(StringName(p.id)):
			return StringName(p.id)
	return &""


## atributo_capturado = min(atributo_max, round(atributo_especie × fator_estado)); a Energia não tem teto.
static func atributo_capturado(valor: int, fator: float, com_teto: bool, aj: AjustesScan) -> int:
	var v := int(round(float(valor) * fator))
	return clampi(v, aj.atributo_min, aj.atributo_max) if com_teto else maxi(0, v)


## Atributos da carta (chaves de Regras.ATRIBUTOS + "energia") com o fator do estado (0,7 / 1,0 / 1,1).
static func atributos_capturados(especie: MonstroDados, estado: StringName, aj: AjustesScan,
		aj_combate: AjustesCombate) -> Dictionary[String, int]:
	var f := Atributos.fator_estado(estado, aj_combate)
	var r: Dictionary[String, int] = {}
	for chave: String in Regras.ATRIBUTOS:
		r[chave] = atributo_capturado(int(especie.get(chave)), f, true, aj)
	r["energia"] = atributo_capturado(especie.energia, f, false, aj)
	return r


## Cria a ScanDados do instante da conclusão (regra 10). `tracos` são período, clima e Local (vazios no Marco A);
## a ferida acrescenta CALEJADA. A lista recebida não é alterada.
static func criar_scan(especie_id: StringName, especie: MonstroDados, estado: StringName, tracos: Array[StringName],
		aj: AjustesScan, aj_combate: AjustesCombate) -> ScanDados:
	var s := ScanDados.new()
	s.especie_id = especie_id
	s.estado = estado
	var at := atributos_capturados(especie, estado, aj, aj_combate)
	for chave: String in at:
		s.set(chave, at[chave])
	var t: Array[StringName] = tracos.duplicate()
	if estado == RegrasCriatura.FERIDA and not t.has(CALEJADA):
		t.append(CALEJADA)
	s.tracos = t
	s.nova = true
	return s


## assistencia_mira (Formulas): correção (yaw, pitch) em rad deste quadro, puxando a direção `dir` da mira para
## `para` (direção até a criatura): erro × min(1, k_assist × delta). Zero com a criatura fora de angulo_assist.
static func assistencia_mira(dir: Vector3, para: Vector3, delta: float, aj: AjustesScan) -> Vector2:
	if dir.length_squared() < 1e-8 or para.length_squared() < 1e-8:
		return Vector2.ZERO
	var d := dir.normalized()
	var p := para.normalized()
	if rad_to_deg(d.angle_to(p)) > aj.angulo_assist:
		return Vector2.ZERO
	var k := minf(1.0, aj.k_assist * delta)
	var erro_yaw := wrapf(atan2(-p.x, -p.z) - atan2(-d.x, -d.z), -PI, PI)
	var erro_pitch := asin(clampf(p.y, -1.0, 1.0)) - asin(clampf(d.y, -1.0, 1.0))
	return Vector2(erro_yaw * k, erro_pitch * k)
