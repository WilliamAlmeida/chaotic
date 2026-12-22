class_name RegrasCena
extends RefCounted
## Regras puras das cenas de câmera (design/conteudo/historia-e-cenas.md): quando uma cena toca, onde a lente fica em
## cada instante de um plano e o arquivo da voz no idioma do jogo. Sem nó nem autoload.

const IDIOMA_PADRAO := "pt"
const PASTA_VOZES := "res://audio/vozes/"
## Quanto o plano ainda dura depois que a voz acaba (s).
const RESPIRO := 0.45


## true = a cena toca agora: existe, tem planos, ainda não foi vista neste save e há tela.
static func deve_tocar(cena: CenaDados, vistas: Array[StringName], sem_tela: bool) -> bool:
	return cena != null and not cena.planos.is_empty() and not sem_tela and not vistas.has(cena.id)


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
