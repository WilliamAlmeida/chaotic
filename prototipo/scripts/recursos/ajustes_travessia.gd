class_name AjustesTravessia
extends Resource
## Chaves e travessia no mundo (design/gdd/travessia-e-bloqueios.md, revisão de 2026-12-20: 4 chaves por elemento,
## sem efeitos de movimento). Carregado pelo caminho, sem entrar no catálogo: AjustesTravessia.padrao().

const CAMINHO := "res://dados/ajustes/travessia.tres"

static var _cache: AjustesTravessia


## Os ajustes do jogo (res://dados/ajustes/travessia.tres); sem o arquivo, os valores padrão do GDD.
static func padrao() -> AjustesTravessia:
	if _cache == null:
		_cache = load(CAMINHO) as AjustesTravessia if ResourceLoader.exists(CAMINHO) else null
		if _cache == null:
			_cache = AjustesTravessia.new()
	return _cache


@export_group("Chaves (travessia-e-bloqueios.md, regras 1–7)")
## Alcance do eco (m, A3): o efeito acontece no ponto da mira até aqui; mais longe, no limite.
@export_range(6.0, 18.0) var alcance_eco := 12.0
## Recarga fixa do eco no mundo (s, regra 18; sem Mente).
@export_range(1.0, 6.0) var recarga_eco := 3.0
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

@export_group("Efeitos de terreno (travessia-e-bloqueios.md, regras 8–9)")
## soprar: tempo (s) em que a névoa fica aberta (A3).
@export var nevoa_aberta := 30.0

@export_group("Validação de alcance (travessia-e-bloqueios.md, alcance_travessia)")
## O que o explorador sobe sem eco (m). O GDD de movimento fala em escalada de 1,8 m; o protótipo ainda não tem
## escalada, então vale o pulo (AjustesExploracao.altura_pulo = 1,2 m).
@export var escalada_sem_eco := 1.2
## O maior vão (m) que o pulo correndo cruza: um vão que pede peça (ponte de pilastra ou de tronco) é mais largo.
@export var vao_sem_chave := 4.5
