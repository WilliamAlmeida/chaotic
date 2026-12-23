class_name AcampamentoDados
extends Resource
## Acampamento de um rival numa região do mundo (plano de finalização v1, H1): onde ele fica (região e ponto do chão
## na cena dela), para onde olha, os objetos com a cara dele e as falas da conversa. O jogador conversa com ele lá e,
## daí em diante, o rival fica conhecido (EscadaNpcs.conhecido): só então pode ser desafiado no Salão.
## Ligado ao rival por NpcDados.acampamento; rival sem acampamento (o 1º da escada) já é conhecido desde o início.

## Região do mundo (bioma: bosque, cinzas, mares, rocha, dunas; RegrasViagem.REGIOES).
@export var regiao: StringName = &"bosque"
## Preposição antes do nome da região nas pistas ("na" Colmeia de Rocha, "no" Mar de Dunas, "nas" Encostas...).
@export var preposicao := "no"
## Ponto (x, z) do chão na cena da região onde o rival fica (a altura vem do chão na hora). Escolhido fora de
## líquido, estrutura e colisão do cenário (ferramentas/sondar_acampamentos.tscn).
@export var posicao := Vector2.ZERO
## Ponto (x, z) para onde o rival olha quando ninguém está perto (em geral, o caminho de quem chega).
@export var olhar_para := Vector2.ZERO
## Objetos com a cara do rival, montados pelo ConstrutorAcampamento (ex.: &"estandarte", &"luneta").
@export var objetos: Array[StringName] = []
## Falas da conversa, em ordem (2 a 4; uma ou duas linhas cada).
@export_multiline var falas: PackedStringArray = []
## Conversa nova, depois que o jogador já o conhece e viu todas as cenas de `marcas_depois`: a cena traz as falas, as vozes e a câmera.
@export var marcas_depois: Array[StringName] = []
@export var cena_depois: StringName = &""
## Distância (m, no plano) do rival em que o jogador pode conversar.
@export_range(1.5, 6.0) var raio_conversa := 3.2


## Falas da conversa nova, ou vazio se ainda vale a de sempre. `conhecido` = o jogador já conversou com ele.
func falas_novas(conhecido: bool, vistas: Array[StringName]) -> PackedStringArray:
	var r := PackedStringArray()
	if conhecido and cena_depois != &"" and marcas_depois.all(func(m: StringName) -> bool: return vistas.has(m)):
		for p in CenaDados.do_id(cena_depois).planos:
			r.append(p.fala.texto)
	return r


## Id da cena onde o acampamento fica (a da região: Bosque e Rocha ficam na cena de Teralume).
func cena() -> StringName:
	var chegada: Array = RegrasViagem.CHEGADAS.get(regiao, [&"teralume"])
	return StringName(chegada[0])


## Nome da região ("Colmeia de Rocha"; o id se a região não existe nos dados).
func nome_regiao() -> String:
	var b := Dados.regiao(regiao)
	return b.nome if b != null else String(regiao)


## Onde o rival fica, com a preposição ("na Colmeia de Rocha").
func onde() -> String:
	return "%s %s" % [preposicao, nome_regiao()]


## Pista de onde achar o rival ("Procure na Colmeia de Rocha").
func pista() -> String:
	return "Procure %s" % onde()
