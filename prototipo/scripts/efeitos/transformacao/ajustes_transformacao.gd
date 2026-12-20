class_name AjustesTransformacao
extends Resource
## Números da transformação na entrada da luta (plano de finalização v1, H6; só apresentação, não entra na lógica da
## luta). As fases são frações da duração (0 a 1), em ordem; RegrasTransformacao lê todas daqui.
## Dados: res://dados/ajustes/transformacao.tres (carregado por `padrao()`, fora do catálogo).

const CAMINHO := "res://dados/ajustes/transformacao.tres"

static var _cache: AjustesTransformacao

@export_group("Duração")
## Sequência completa no começo da luta (s): pessoa, varredura, grade, clarão, criatura.
@export var duracao_completa := 1.8
## Versão rápida (Sala de Treino; s): só a criatura montando e a varredura de revelação.
@export var duracao_rapida := 0.55
## Nos primeiros segundos o A ainda não pula (o A que confirmou a luta não pode pular sem querer).
@export var carencia_pular := 0.15

@export_group("Fases da sequência completa (fração)")
## Até aqui a pessoa fica parada (gesto do rival, scanner erguido do Explorador).
@export var fim_pose := 0.14
## A faixa de luz sobe dos pés à cabeça da pessoa e o corpo vira grade.
@export var fim_varredura_pessoa := 0.46
## A grade da pessoa se desfaz em pixels.
@export var fim_pixels_pessoa := 0.6
## Pico do clarão (a pessoa some aqui) e meia largura dele.
@export var pico_clarao := 0.6
@export var largura_clarao := 0.09
## A criatura se monta de pixels (grade inteira).
@export var fim_montagem := 0.7
## A faixa desce da cabeça aos pés e revela a criatura de verdade.
@export var fim_revelacao := 0.92
## Fração em que a câmera da abertura começa a voltar para a câmera da luta (a volta termina em 1).
@export var inicio_volta_camera := 0.58

@export_group("Fases da versão rápida (fração)")
@export var rapida_pico_clarao := 0.08
@export var rapida_fim_montagem := 0.3
@export var rapida_fim_revelacao := 0.85

@export_group("Visual")
## Tamanho do pixel da grade digital (m).
@export var tamanho_pixel := 0.07
## Largura da faixa de luz (m).
@export var largura_faixa := 0.14
## Cor da grade quando a criatura é cinzenta (pouca saturação).
@export var cor_neutra := Color(0.35, 0.9, 1.0)
## Brilho máximo da luz do clarão (OmniLight3D).
@export var energia_luz_clarao := 6.0

@export_group("Chegada pelo Portal")
## O Explorador se materializa ao chegar numa região pelo Portal (MaterializarChegada; pedido de 2026-12-20): mesma
## sequência da versão rápida (montagem de pixels e faixa revelando), com esta duração (s; 0 desliga).
@export var duracao_chegada := 1.2
## Azul digital do Portal (a grade da luta usa a cor da criatura; aqui é sempre esta).
@export var cor_chegada := Color(0.3, 0.7, 1.0)

@export_group("Câmera da abertura")
## Ângulo (graus) da câmera em volta da pessoa, contado a partir da frente dela.
@export var angulo_camera := 38.0
@export var distancia_camera := 3.6
@export var altura_camera := 1.35
@export var fov_camera := 50.0


## Ajustes do arquivo de dados (ou os padrões do script, se o arquivo faltar).
static func padrao() -> AjustesTransformacao:
	if _cache == null:
		_cache = load(CAMINHO) as AjustesTransformacao if ResourceLoader.exists(CAMINHO) else null
		if _cache == null:
			_cache = AjustesTransformacao.new()
	return _cache
