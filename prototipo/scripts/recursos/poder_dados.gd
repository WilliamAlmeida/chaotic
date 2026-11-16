class_name PoderDados
extends Resource
## Carta de Poder (golpe). O arquétipo define como o golpe acontece na arena.

const ARQUETIPOS := {"projetil": "Projétil", "area": "Área", "investida": "Investida", "salto": "Salto", "basico": "Golpe"}

@export var nome := ""
## Pontos do orçamento do deck (20 no total).
@export_range(0, 5) var custo := 1
@export_enum("projetil", "area", "investida", "salto", "basico") var arquetipo := "projetil"
@export var dano_base := 5.0
## Dano extra por elemento, se o monstro tiver o elemento.
@export var bonus_elemento: Dictionary[String, int] = {}
## Projétil: m/s. Investida: m/s (0 usa 20). Área e Salto: não usado.
@export var velocidade := 0.0
## Projétil: raio da esfera. Área e Salto: o raio do golpe é tamanho x 2,2.
@export var tamanho := 0.0
@export var condicao: CondicaoDados
## Id da espécie dona (assinatura) ou &"rede" (carta comum).
@export var origem: StringName = &"rede"
## Recarga base em segundos (0 = recarga padrão do deck).
@export var recarga_base := 0.0
## Efeito deixado no terreno (Marco B); null por padrão.
@export var efeito_terreno: EfeitoTerreno
@export var alcance_terreno := 0.0
@export var raio_terreno := 0.0
## Efeito de movimento (&"nenhum" por padrão; Marco B).
@export var efeito_movimento: StringName = &"nenhum"

var id: String:
	get:
		return resource_path.get_file().get_basename()


## Raio de golpes de Área/Salto.
func raio() -> float:
	if tamanho > 0.0:
		return tamanho * 2.2
	return 4.5 if arquetipo == "area" else 3.5


## Velocidade da Investida (m/s). A investida dura Lutador.DURACAO_INVESTIDA segundos.
func velocidade_investida() -> float:
	return velocidade if velocidade > 0.0 else 20.0


## Elemento principal ("" se o ataque não tiver bônus elemental).
func elemento_principal() -> String:
	for el in bonus_elemento:
		return el
	return ""


static func basico(dano: float) -> PoderDados:
	var atk := PoderDados.new()
	atk.nome = "Golpe"
	atk.arquetipo = "basico"
	atk.dano_base = dano
	return atk
