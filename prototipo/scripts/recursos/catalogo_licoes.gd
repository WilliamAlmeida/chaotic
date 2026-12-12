class_name CatalogoLicoes
extends Resource
## Lista de lições do tutorial (dados/licoes/licoes.tres).

const CAMINHO := "res://dados/licoes/licoes.tres"

@export var licoes: Array[LicaoDados] = []


## Catálogo padrão do jogo.
static func padrao() -> CatalogoLicoes:
	return load(CAMINHO) as CatalogoLicoes
