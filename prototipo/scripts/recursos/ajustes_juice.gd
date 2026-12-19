class_name AjustesJuice
extends Resource
## Game feel ("juice"): números só de apresentação (tremor, pausa de impacto, FOV, flash, tweens). Nada daqui entra
## na lógica do jogo (ADR-0005). Carregado pelo caminho, como o AjustesPercepcao: AjustesJuice.padrao().
## Etapa 1: scan e carta obtida (production/qa/evidence/juice-scan-*). As próximas etapas (combate, mundo, interface)
## ganham grupos próprios aqui.

const CAMINHO := "res://dados/ajustes/juice.tres"

static var _cache: AjustesJuice


## Os ajustes do jogo (res://dados/ajustes/juice.tres); sem o arquivo, os valores padrão abaixo.
static func padrao() -> AjustesJuice:
	if _cache == null:
		_cache = load(CAMINHO) as AjustesJuice if ResourceLoader.exists(CAMINHO) else null
		if _cache == null:
			_cache = AjustesJuice.new()
	return _cache


@export_group("Scan: marcando")
## Quanto o FOV fecha (graus) com a barra de marcação cheia: a lente "foca" na criatura.
@export_range(0.0, 15.0) var fov_fechar_marcando := 7.0
## Opacidade máxima da vinheta (bordas escuras) com a barra cheia.
@export_range(0.0, 1.0) var vinheta_marcando := 0.7
## Opacidade da vinheta enquanto a criatura está marcada (esperando os poderes).
@export_range(0.0, 1.0) var vinheta_marcada := 0.25
## Velocidade com que a vinheta e o FOV seguem o alvo (1/s).
@export var k_suavizar := 10.0

@export_group("Scan: marcar e registrar")
## Soco de FOV ao marcar e a cada poder registrado (graus; abre e volta).
@export var fov_soco_marcar := 3.0
@export var fov_soco_registrar := 2.0
## Segundos que o soco leva para voltar.
@export var fov_soco_volta := 0.35

@export_group("Scan: carta concluída")
## Pausa de impacto ao concluir (s reais) e a escala do tempo durante ela. Repetida = mais fraca.
@export var hitstop_concluir := 0.16
@export var hitstop_escala := 0.08
## Flash branco da tela ao concluir: opacidade e duração (s). Repetida usa flash_repetida.
@export_range(0.0, 1.0) var flash_concluir := 0.55
@export_range(0.0, 1.0) var flash_repetida := 0.15
@export var flash_duracao := 0.45
## Soco de FOV ao concluir (graus, abre e volta).
@export var fov_soco_concluir := 6.0

@export_group("Scan: carta voando")
## A carta nasce na criatura, cresce até o centro da tela e voa para o Acervo (canto inferior esquerdo).
## Altura da carta no centro (fração da altura da tela).
@export_range(0.1, 0.6) var carta_altura := 0.34
## Segundos: crescer até o centro, parada no centro, voo até o canto.
@export var carta_entrar := 0.45
@export var carta_parar := 0.9
@export var carta_voar := 0.5
## Voltas da carta ao entrar (giro em Y simulado pela largura).
@export var carta_voltas := 1.0
## Onde a carta para (fração da tela): abaixo dos avisos "CARTA NOVA" do HUD (que ficam em 36% e 44% da altura).
@export var carta_centro := Vector2(0.5, 0.66)
## Onde a carta some (fração da tela): o "Acervo" no canto inferior esquerdo.
@export var carta_destino := Vector2(0.06, 0.92)

@export_group("Revelação da carta (painel)")
## Segundos para a carta entrar girando e para os números contarem de 0 até o valor.
@export var revelar_entrar := 0.5
@export var revelar_contar := 0.7
## Escala inicial da carta ao entrar (cresce até 1 com overshoot).
@export_range(0.1, 1.0) var revelar_escala_inicial := 0.4
