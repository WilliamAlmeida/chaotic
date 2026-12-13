class_name AjustesTravessia
extends Resource
## Ecos e travessia no mundo (design/gdd/travessia-e-bloqueios.md e poderes-assinatura.md, regras 14–18 e
## "alcance_movimento"). Os alcances dos efeitos são de Habilidades inatas; a Travessia não pode desenhar obstáculos
## que exijam mais (regra 10). Carregado pelo caminho, sem entrar no catálogo: AjustesTravessia.padrao().

const CAMINHO := "res://dados/ajustes/travessia.tres"

static var _cache: AjustesTravessia


## Os ajustes do jogo (res://dados/ajustes/travessia.tres); sem o arquivo, os valores padrão do GDD.
static func padrao() -> AjustesTravessia:
	if _cache == null:
		_cache = load(CAMINHO) as AjustesTravessia if ResourceLoader.exists(CAMINHO) else null
		if _cache == null:
			_cache = AjustesTravessia.new()
	return _cache


@export_group("Ecos (poderes-assinatura.md, regras 14–18)")
## Ecos equipados no scanner, no máximo (regra 14).
@export_range(1, 5) var max_ecos := 3
## Velocidade do jogo com a roda de ecos aberta (câmera lenta; 1 = normal).
@export_range(0.05, 1.0) var roda_escala_tempo := 0.3
## Alcance do eco (m, A3): o efeito acontece no ponto da mira até aqui; mais longe, no limite.
@export_range(6.0, 18.0) var alcance_eco := 12.0
## Recarga fixa do eco no mundo (s, regra 18; sem Mente).
@export_range(1.0, 6.0) var recarga_eco := 3.0
## Segurar Eco ou Trocar eco por mais que isto (s) abre a roda de ecos em vez de usar/trocar.
@export_range(0.15, 1.0) var segurar_para_trocar := 0.35
## Raio (m) em volta do ponto do eco em que um bloqueio recebe o efeito de terreno.
@export_range(0.5, 5.0) var raio_efeito := 2.5
## Usar um eco revela o explorador escondido por este tempo (s; percepcao-e-furtividade.md, regra 3).
@export_range(0.0, 3.0) var tempo_revelado := 1.0

@export_group("Estímulo do eco (provocacao-e-estimulos.md, regra 2)")
## Intensidade e raio do estímulo `elemento` emitido no ponto do eco.
@export_range(0.0, 1.0) var intensidade_estimulo := 0.8
@export var raio_estimulo := 12.0

@export_group("Pistas (travessia-e-bloqueios.md, regra 6)")
## Distância (m) até onde mirar um bloqueio mostra o ícone do efeito que o abre.
@export_range(5.0, 30.0) var alcance_icone := 15.0
## Tempo (s) em que o ícone do efeito certo fica na tela depois de um eco que não serve (Edge Cases).
@export_range(0.5, 5.0) var tempo_icone_certo := 2.0

@export_group("Efeitos de movimento (poderes-assinatura.md, regra 6)")
## investir: distância percorrida (m) e o maior vão que cruza na validação (m): o avanço, do chão, cruza uns 6 m;
## 5,5 deixa folga, e o pulo correndo (3,8 m) fica bem abaixo.
@export var investir_distancia := 6.0
@export var investir_vao := 5.5
## investir: velocidade do avanço (m/s; a distância define a duração).
@export var investir_velocidade := 16.0
## saltar_alto: a borda mais alta que alcança (m); no alto, quanto tempo paira (s) e o avanço (m/s) para pousar em cima.
@export var saltar_alto_altura := 4.0
@export var saltar_alto_avanco := 4.0
@export var saltar_alto_pairar := 0.25
## planar: queda máxima (m/s) enquanto plana; dura até tocar o chão ou este tempo (s).
@export var planar_queda := 2.2
@export var planar_duracao := 6.0
## ponte: comprimento máximo (m) e duração (s) da passarela.
@export var ponte_comprimento := 8.0
@export var ponte_duracao := 8.0
@export var ponte_largura := 1.6

@export_group("Efeitos de terreno (poderes-assinatura.md, regra 5)")
## erguer: altura (m) e duração (s) do pilar.
@export var pilar_altura := 2.0
@export var pilar_duracao := 8.0
@export var pilar_raio := 0.8
## soprar: tempo (s) em que a névoa fica aberta (A3).
@export var nevoa_aberta := 30.0

@export_group("Validação de alcance (travessia-e-bloqueios.md, alcance_travessia)")
## O que o explorador sobe sem eco (m). O GDD de movimento fala em escalada de 1,8 m; o protótipo ainda não tem
## escalada, então vale o pulo (AjustesExploracao.altura_pulo = 1,2 m).
@export var escalada_sem_eco := 1.2
