class_name MonstroDados
extends Resource
## Carta de Monstro: atributos, Energia, elementos, passiva e a cena do modelo 3D.

@export var nome := ""
@export_multiline var descricao := ""
@export var faccao: FaccaoDados
## Cena com raiz ModeloMonstro (res://cenas/monstros/<id>.tscn).
@export var cena: PackedScene
@export var escala := 1.0
## Voa: paira acima do chão, ignora lava/água e sobe alto com Pular.
@export var voa := false
## Cores do monstro (efeitos como a imagem residual usam cor_detalhe).
@export var cor := Color("#888888")
@export var cor_detalhe := Color.WHITE

@export_group("Retrato de rosto")
## Ajuste fino do enquadramento do retrato de rosto (cartas, Acervo, Bestiário): multiplicam a distância e a altura
## da câmera e deslocam o foco para o lado (em múltiplos da escala; positivo = direita da imagem). 1, 1, 0 = sem ajuste.
## Serve para a espécie cuja cabeça sai cortada na borda; depois de mudar, rodar ferramentas/gerar_miniaturas.
@export var rosto_distancia := 1.0
@export var rosto_altura := 1.0
@export var rosto_lateral := 0.0
@export_group("")

@export_group("Atributos")
@export_range(0, 100) var agilidade := 50
@export_range(0, 100) var forca := 50
@export_range(0, 100) var mente := 50
@export_range(0, 100) var animo := 50
@export var energia := 250
@export var elementos: Array[String] = []
@export var cargas_cantico := 2

@export_group("Poderes e afinidades")
## 1 a 2 poderes de assinatura da espécie.
@export var poderes_assinatura: Array[PoderDados] = []
## Cartas exclusivas da espécie (PoderDados.exclusiva): vão no deck só desta espécie; ganhas uma por scan repetido.
@export var cartas_exclusivas: Array[PoderDados] = []
## 1 a 2 períodos do dia favoritos (&"dia", &"noite"...).
@export var periodos_favoritos: Array[StringName] = []
## 1 a 2 climas favoritos.
@export var climas_favoritos: Array[StringName] = []
## Temperamento da IA de criatura.
@export var temperamento: StringName = &""

@export_group("Passiva")
@export_enum("rastro_quente", "crosta_termica", "refrao_igneo", "corrente_lateral", "lastro_abissal",
	"memoria_das_ondas", "nucleo_pesado", "refracao_tatica", "impulso_de_lasca", "passo_sem_rastro",
	"corpo_de_duna", "duplo_horizonte", "vantagem_altura", "mergulho_igneo", "instinto_felino") var passiva := "rastro_quente"
@export var passiva_nome := ""
@export_multiline var passiva_descricao := ""

var id: String:
	get:
		return resource_path.get_file().get_basename()


func atributo(chave: String) -> float:
	return float(get(chave)) if chave in Regras.ATRIBUTOS else 0.0
