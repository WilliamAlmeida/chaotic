class_name AjustesJuice
extends Resource
## Game feel ("juice"): números só de apresentação (tremor, pausa de impacto, FOV, flash, tweens). Nada daqui entra
## na lógica do jogo (ADR-0005). Carregado pelo caminho, como o AjustesPercepcao: AjustesJuice.padrao().
## Etapa 1: scan e carta obtida (production/qa/evidence/juice-scan-*). Etapa 2: combate (juice-luta-*). Etapa 3: mundo
## e furtividade (juice-mundo-*). Etapa 4: interface e cartas (juice-interface-*).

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

@export_group("Luta: tremor e FOV")
## Quanto do tremor vai na direção do golpe (0 = tremor igual para todo lado; 1 = só na direção do golpe).
@export_range(0.0, 1.0) var tremor_direcional := 0.7
## Soco de FOV no acerto crítico e no golpe normal (graus; abre e volta em fov_soco_volta_luta).
@export var fov_soco_critico := 4.0
@export var fov_soco_normal := 0.0
@export var fov_soco_volta_luta := 0.3

@export_group("Luta: squash & stretch")
## Golpe: estica na preparação (antecipação) e achata ao soltar. Frações da altura (0,1 = 10%); a largura compensa
## para manter o volume.
@export_range(0.0, 0.4) var esticar_preparo := 0.1
@export_range(0.0, 0.4) var achatar_golpe := 0.14
## Segundos do achatamento depois da preparação, e a preparação mínima quando o golpe não tem uma (s).
@export var achatar_golpe_duracao := 0.18
@export var preparo_minimo := 0.08
## Pouso: achata conforme a velocidade de queda, de pouso_vel_min (nada) até pouso_vel_max (achatar_pouso inteiro).
@export_range(0.0, 0.5) var achatar_pouso := 0.24
@export var pouso_duracao := 0.22
@export var pouso_vel_min := 4.0
@export var pouso_vel_max := 14.0

@export_group("Luta: Energia baixa")
## Abaixo desta fração da Energia do jogador o coração bate (o mesmo limite do aviso vermelho do HUD).
@export_range(0.0, 1.0) var coracao_limiar := 0.3
## Intervalo entre batidas (s) no limiar e com a Energia quase zerada: o coração acelera.
@export var coracao_intervalo_max := 1.0
@export var coracao_intervalo_min := 0.55
## Volume da batida (dB).
@export var coracao_volume_db := -6.0

@export_group("Luta: fim de round")
## Congelamento no KO ou na queda, antes da câmera lenta (s reais e a escala do tempo durante ele).
@export var congelar_fim_round := 0.12
@export var congelar_escala := 0.01
## Flash da tela quando o round termina (qualquer motivo): opacidade, quanto fica inteiro (s) e quanto leva para
## sumir (s).
@export_range(0.0, 1.0) var flash_fim_round := 0.6
@export var flash_fim_round_segura := 0.08
@export var flash_fim_round_duracao := 0.4

@export_group("Mundo: ícones de percepção")
## O "?" e o "!" sobre a criatura surgem com um pop: começam em pop_icone_inicial do tamanho e crescem passando um
## pouco do fim, em pop_icone_duracao segundos.
@export var pop_icone_duracao := 0.28
@export_range(0.0, 1.0) var pop_icone_inicial := 0.2

@export_group("Mundo: passos e pouso")
## Partículas de poeira a cada passo (andando) e o multiplicador correndo.
@export var poeira_passo := 6
@export var poeira_correndo := 1.6
## Pouso: partículas por metro/segundo de queda (acima da queda mínima do som) e o teto.
@export var poeira_pouso_por_queda := 3.0
@export var poeira_pouso_max := 30

@export_group("Mundo: pedra")
## Quique da pedra: o "tic" é o som do impacto mais agudo (semitons) e mais baixo (dB).
@export var tic_tom := 7.0
@export var tic_volume_db := -9.0

@export_group("Mundo: Fôlego baixo")
## Abaixo desta fração do Fôlego, a tela perde cor e escurece nas bordas, e o explorador respira ofegante.
@export_range(0.0, 1.0) var folego_limiar := 0.35
## Com o Fôlego em zero: quanto da cor some (0 a 1) e quanto as bordas escurecem.
@export_range(0.0, 1.0) var folego_dessaturar := 0.85
@export_range(0.0, 1.0) var folego_escurecer := 0.4
## Intervalo entre respirações (s) no limiar e com o Fôlego quase zerado, e o volume (dB).
@export var respiracao_intervalo_max := 2.2
@export var respiracao_intervalo_min := 1.2
@export var respiracao_volume_db := -12.0

@export_group("Interface: cartas")
## Carta interativa em destaque (mouse em cima ou foco do controle): sobe (px), inclina (graus) e cresce (fração).
@export var carta_subir := 14.0
@export var carta_inclinar := 2.5
@export_range(0.0, 0.2) var carta_crescer := 0.05
## Velocidade com que a carta entra e sai do destaque (1/s).
@export var carta_k := 14.0
## Clique: a carta afunda (fração da escala) e volta em clique_duracao segundos.
@export_range(0.0, 0.3) var clique_afundar := 0.08
@export var clique_duracao := 0.16

@export_group("Interface: barras")
## Rastro de dano da barra de Energia: espera (s) antes de descer, velocidade (fração da barra por segundo) e quanto
## tempo (s) a parte perdida fica branca logo depois do golpe.
@export var rastro_espera := 0.45
@export var rastro_velocidade := 0.6
@export var rastro_flash := 0.25
## Os números da Energia contam até o valor real em vez de saltar (1/s; maior = mais rápido).
@export var numero_k := 10.0
