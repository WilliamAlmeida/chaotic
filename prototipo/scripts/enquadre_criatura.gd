class_name EnquadreCriatura
extends RefCounted
## Mede uma criatura ao longo de um clipe e diz a que distância uma câmera precisa ficar para ela caber numa parte da
## tela. Usado pelos palcos que mostram a criatura grande (PalcoResultado, LadoConfronto).

## Os ossos ficam dentro do corpo: quanto a medida cresce para contar pele, chifres e fumaça.
const FOLGA_CORPO := 1.25
const DISTANCIA_MIN := 3.0

## Centro da criatura no mundo.
var centro := Vector3.ZERO
## Largura e altura (m) vistas da câmera.
var tamanho := Vector2.ONE
## Quanto (m) o corpo avança do ponto em que ela pisa na direção da câmera.
var a_frente := 0.0


## Mede `modelo` (na árvore, já virado) visto por uma câmera na direção `direcao` (da criatura para a câmera). Sem
## esqueleto, vale a caixa das malhas.
static func medir(modelo: ModeloMonstro, direcao: Vector3, clipe: StringName) -> EnquadreCriatura:
	var e := EnquadreCriatura.new()
	var pontos := modelo.pontos_do_clipe(clipe)
	var caixa := HubCriatura.caixa_das_malhas(modelo, modelo)
	if pontos.is_empty():
		for i in 8:
			pontos.append(caixa.get_endpoint(i))
	var lado := Vector3.UP.cross(direcao)
	var origem := modelo.global_position
	var menor := Vector2.INF
	var maior := -Vector2.INF
	for p in pontos:
		var relativo := modelo.global_transform * p - origem
		var q := Vector2(relativo.dot(lado), relativo.y)
		e.a_frente = maxf(e.a_frente, relativo.dot(direcao))
		menor = menor.min(q)
		maior = maior.max(q)
	var folga := (maior - menor) * (FOLGA_CORPO - 1.0) * 0.5
	menor -= folga
	maior += folga
	# Cascos e chifres altos passam muito dos ossos: vale também o topo das malhas em pé.
	maior.y = maxf(maior.y, (modelo.global_transform * caixa.end).y - origem.y)
	var meio := (menor + maior) * 0.5
	e.centro = origem + lado * meio.x + Vector3.UP * meio.y
	e.tamanho = maior - menor
	return e


## Distância da câmera (campo vertical `fov`, em graus) para a criatura ocupar no máximo a fração `fracao` (largura,
## altura) de uma tela de proporção `aspecto`. Conta a partir da parte do corpo mais perto da lente, que cresce mais.
func distancia(fov: float, fracao: Vector2, aspecto: float) -> float:
	var tangente := 2.0 * tan(deg_to_rad(fov * 0.5))
	return maxf(DISTANCIA_MIN, maxf(tamanho.y / (fracao.y * tangente),
			tamanho.x / (fracao.x * tangente * aspecto))) + a_frente
