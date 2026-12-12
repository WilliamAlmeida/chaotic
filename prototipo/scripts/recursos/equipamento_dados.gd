class_name EquipamentoDados
extends Resource
## Carta de Equipamento (equipamento-multiuso.md): o uso passivo (bônus de atributos e um elemento extra) e o
## uso ativo de ambiente (G / RT na luta), que mexe na arena ou no movimento, com aviso e recarga.
## O equipamento não aparece no corpo da criatura: fica na HUD e no aviso de revelação.

## Tipos de ativo de ambiente (equipamento-multiuso.md, regra 4). "" = sem ativo.
const TIPOS_ATIVO: PackedStringArray = ["fenda", "poca", "parede", "nuvem", "apagar", "impulso", "rajada"]

@export var nome := ""
@export_multiline var descricao := ""
## Cena do modelo (res://cenas/equipamentos/<id>.tscn). Só arte da carta: não vai no corpo da criatura.
@export var cena: PackedScene
## Ícone da carta (espada, escudo ou amuleto).
@export_enum("espada", "escudo", "amuleto") var modelo := "espada"
## Encaixe antigo do modelo no corpo (não usado na luta; mantido para a arte da carta).
@export_enum("mao_dir", "mao_esq", "peito") var encaixe := "mao_dir"
@export var cor := Color("#cccccc")

@export_group("Passivo")
## Somado aos atributos da carta escaneada na luta (ADR-0003).
@export var bonus_atributos: Dictionary[String, int] = {}
## Elemento extra do lutador (vale para o bônus elemental das cartas).
@export var elemento := ""

@export_group("Ativo de ambiente")
## Nome curto mostrado na HUD e no texto da luta.
@export var ativo_nome := ""
## Uma frase para o jogador (HUD e Acervo).
@export_multiline var ativo_descricao := ""
## Efeito (equipamento-multiuso.md, regra 4): fenda, poca, parede, nuvem, apagar, impulso ou rajada.
## Texto livre (não enum) para aceitar "" = sem ativo; o teste de dados confere contra TIPOS_ATIVO.
@export var ativo_tipo := ""
## Recarga depois de usar (s). Começa pronta em cada round.
@export_range(0.0, 60.0, 0.5) var ativo_recarga := 12.0
## Aviso no chão antes do efeito sair (s). 0 = imediato (só o impulso, que é movimento).
@export_range(0.0, 3.0, 0.05) var ativo_preparo := 0.5
## Fenda e rajada: comprimento da faixa; poça: alcance do lançamento; parede: distância à frente;
## apagar: distância máxima até a beirada do perigo (m).
@export_range(0.0, 20.0, 0.1) var ativo_alcance := 0.0
## Poça e nuvem: raio da área; fenda e rajada: meia-largura da faixa; parede: meia-largura da parede (m).
@export_range(0.0, 6.0, 0.05) var ativo_raio := 0.0
## Quanto dura o que o ativo deixa na arena: poça, nuvem, parede ou perigo apagado (s).
@export_range(0.0, 30.0, 0.5) var ativo_duracao := 0.0
## Impulso (m/s) do empurrão (fenda, rajada) ou do próprio lutador (impulso).
@export_range(0.0, 40.0, 0.5) var ativo_forca := 0.0
## Fenda: dano a cada obstáculo dentro da faixa (só cenário, nunca no lutador).
@export_range(0.0, 400.0, 1.0) var ativo_dano_cenario := 0.0
## Poça e nuvem: tipo do perigo criado (lava, agua, mato, nevoa); usa as regras de perigo da arena.
@export var ativo_perigo := ""
## Parede: altura dos blocos (m).
@export_range(0.0, 6.0, 0.1) var ativo_altura := 0.0

var id: String:
	get:
		return resource_path.get_file().get_basename()


## true se a carta tem um ativo de ambiente.
func tem_ativo() -> bool:
	return ativo_tipo != ""
