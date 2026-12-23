class_name RegrasCena
extends RefCounted
## Regras puras das cenas de câmera (design/conteudo/historia-e-cenas.md): quando uma cena toca, onde a lente fica em
## cada instante de um plano e o arquivo da voz no idioma do jogo. Sem nó nem autoload.

const IDIOMA_PADRAO := "pt"
const PASTA_VOZES := "res://audio/vozes/"
## Quanto o plano ainda dura depois que a voz acaba (s).
const RESPIRO := 0.45
## Cenas do Salão: a do jogo novo, a da primeira carta e, com o id do rival, a da luz que ele acende no Núcleo.
const PROLOGO: StringName = &"prologo"
const DESPERTAR: StringName = &"despertar"
const PREFIXO_LUZ := "luz_"
## Continuação da luz do Vigia, vista pela luneta.
const VIRADA: StringName = &"virada"
## Conversa da Campeã no Salão, antes da última luta da escada.
const ULTIMA_LUTA: StringName = &"ultima_luta"
## O final, depois da luz da Campeã: o nome do mundo e a sétima luz, o sinal na luneta, as falas dos Guardiões e a volta
## ao quarto (com os créditos).
const AETHERIS: StringName = &"aetheris"
const SINAL: StringName = &"sinal"
const GUARDIOES: StringName = &"guardioes"
const QUARTO_FINAL: StringName = &"quarto_final"
const FINAL: Array[StringName] = [AETHERIS, SINAL, GUARDIOES, QUARTO_FINAL]
## Conversa da Campeã na primeira revanche depois do final.
const REVANCHE: StringName = &"revanche"
## Cenas que tocam uma atrás da outra: pular uma não pula a seguinte.
const SEGUINTE := {&"luz_vigia": VIRADA, &"luz_campeao": AETHERIS, AETHERIS: SINAL, SINAL: GUARDIOES,
	GUARDIOES: QUARTO_FINAL}


## true = a cena toca agora: existe, tem planos, ainda não foi vista neste save e há tela.
static func deve_tocar(cena: CenaDados, vistas: Array[StringName], sem_tela: bool) -> bool:
	return cena != null and not cena.planos.is_empty() and not sem_tela and not vistas.has(cena.id)


## Id da cena da luz do rival `npc_id`.
static func luz(npc_id: String) -> StringName:
	return StringName(PREFIXO_LUZ + npc_id)


## Cena que a chegada ao Salão pede (&"" = nenhuma). `vencidos` na ordem da escada. O despertar só vale para quem viu o
## prólogo: num save de antes das cenas, o Núcleo já está acordado.
static func cena_do_salao(vistas: Array[StringName], tem_carta: bool, vencidos: Array[StringName]) -> StringName:
	if not tem_carta and vencidos.is_empty():
		return &"" if vistas.has(PROLOGO) else PROLOGO
	if tem_carta and vistas.has(PROLOGO) and not vistas.has(DESPERTAR):
		return DESPERTAR
	for id in vencidos:
		if not vistas.has(luz(id)):
			return luz(id)
	# Quem já tinha vencido a Campeã antes de o final existir vê o final na próxima volta ao Salão.
	if vencidos.has(&"campeao"):
		for id in FINAL:
			if not vistas.has(id):
				return id
	return &""


## O final da história já foi visto inteiro.
static func acabou(vistas: Array[StringName]) -> bool:
	return vistas.has(QUARTO_FINAL)


## Cena que emenda na `id` (&"" = nenhuma).
static func seguinte(id: StringName, vistas: Array[StringName]) -> StringName:
	var s: StringName = SEGUINTE.get(id, &"")
	return &"" if vistas.has(s) else s


## Cena da conversa que o rival tem no Salão antes de lutar (&"" = nenhuma): o Novato, que não tem acampamento, se
## apresenta; a Campeã conta contra o que ela defende o título. Quem já o venceu não vê.
static func antes_da_luta(npc: NpcDados, vencidos: Array[StringName], vistas: Array[StringName] = []) -> StringName:
	if npc == null:
		return &""
	if vencidos.has(StringName(npc.id)):
		return REVANCHE if npc.id == "campeao" and acabou(vistas) else &""
	if npc.id == "campeao":
		return ULTIMA_LUTA
	return StringName("encontro_%s" % npc.id) if npc.acampamento == null else &""


## A Duelista e a Andarilha estão brigadas: da luz da Andarilha até a Campeã (a última da escada) ser vencida.
static func brigadas(vistas: Array[StringName], vencidos: Array[StringName]) -> bool:
	return vistas.has(luz("andarilha")) and not vencidos.has(&"campeao")


## O Mestre e a Campeã conversam: o jogador achou a acusação das Encostas e a resposta da Costa.
static func fizeram_as_pazes(vistas: Array[StringName]) -> bool:
	return vistas.has(&"lembranca_mares") and vistas.has(&"lembranca_cinzas")


## Duração (s) do plano com uma voz de `segundos_voz` (0 = sem voz).
static func duracao(plano: PlanoDados, segundos_voz: float) -> float:
	return maxf(plano.duracao, segundos_voz + RESPIRO if segundos_voz > 0.0 else 0.0)


## Movimento suave de 0 a 1 (sai e chega devagar).
static func suave(u: float) -> float:
	var x := clampf(u, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


## Transformação da lente na fração `u` do plano. `base` = pé do alvo; `rumo` = giro (rad) para onde o alvo olha
## (rotation.y de quem tem a frente em -Z); os do fim valem para planos com alvo_fim.
static func enquadrar(plano: PlanoDados, u: float, base: Vector3, rumo: float, base_fim: Vector3,
		rumo_fim: float) -> Transform3D:
	var e := suave(u)
	var pivo := base.lerp(base_fim, e)
	var giro := lerp_angle(rumo, rumo_fim, e) + deg_to_rad(lerpf(plano.angulo.x, plano.angulo.y, e))
	var frente := Vector3(-sin(giro), 0.0, -cos(giro))
	var lente := pivo + frente * lerpf(plano.distancia.x, plano.distancia.y, e) \
		+ Vector3.UP * lerpf(plano.altura.x, plano.altura.y, e)
	var visto := pivo + Vector3.UP * lerpf(plano.olhar.x, plano.olhar.y, e)
	if lente.distance_squared_to(visto) < 0.0001:
		lente += frente * 0.1
	var direcao := (visto - lente).normalized()
	var direita := direcao.cross(Vector3.UP).normalized()
	visto += direita * lerpf(plano.lateral.x, plano.lateral.y, e)
	return Transform3D(Basis.IDENTITY, lente).looking_at(visto, Vector3.UP)


## Quanto a lente já se fundiu com a câmera do jogo (0 a 1) na fração `u` do plano.
static func fusao(plano: PlanoDados, u: float) -> float:
	if plano.devolver <= 0.0:
		return 0.0
	return smoothstep(1.0 - plano.devolver, 1.0, clampf(u, 0.0, 1.0))


## Arquivo da voz `id` no `idioma` ("pt_BR" → pasta "pt"); sem gravação nesse idioma, cai no português. "" = não há.
static func caminho_voz(id: StringName, idioma: String) -> String:
	if id == &"":
		return ""
	for pasta: String in [idioma.get_slice("_", 0), IDIOMA_PADRAO]:
		var caminho := "%s%s/%s.ogg" % [PASTA_VOZES, pasta, id]
		if ResourceLoader.exists(caminho):
			return caminho
	return ""
