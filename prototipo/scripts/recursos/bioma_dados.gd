class_name BiomaDados
extends Resource
## Uma região do mundo de Teralume (design/conteudo/mundo-de-teralume.md): nome, facção, cores do chão, do céu,
## da névoa e da luz, o clima fixo da etapa 1, as partículas de ambiente e a tabela de pesos de clima por período
## (só os dados: o sorteio é da etapa 2, tempo-e-clima.md). Um .tres por região em res://dados/regioes/, registrado
## no catálogo; o id é o nome do arquivo. A geografia (onde cada região fica) é de MapaTeralume.

## Períodos do dia (tempo-e-clima.md, regra 1), na ordem do ciclo.
const PERIODOS: Array[StringName] = [&"amanhecer", &"dia", &"entardecer", &"noite"]
## Climas (tempo-e-clima.md, regra 5).
const CLIMAS: Array[StringName] = [&"limpo", &"chuva", &"nevoa", &"vento", &"calor"]
## Nome mostrado de cada clima.
const NOMES_CLIMA := {&"limpo": "céu limpo", &"chuva": "chuva fina", &"nevoa": "névoa", &"vento": "vento forte",
	&"calor": "calor"}

@export var nome := ""
## Facção da região; null no Bosque (região de visitantes).
@export var faccao: FaccaoDados
## Nó da Rede da região (id usado em Jogo.estado.ultimo_no).
@export var no_id: StringName = &""
## Nome do Nó mostrado no aviso e na bússola.
@export var nome_no := ""
## Cor da faixa do nome da região no HUD.
@export var cor_destaque := Color(0.9, 0.9, 0.9)
## Ilha da região na tela "Para onde?" (cenas/salao/ilhas/; ferramentas/gerar_ilhas_mapa.py).
@export var ilha: PackedScene

@export_group("Chão")
## Cor do chão baixo, do chão alto e das encostas íngremes (o terreno mistura as cores nas faixas de transição).
@export var cor_chao := Color(0.3, 0.45, 0.25)
@export var cor_chao_alto := Color(0.4, 0.55, 0.3)
@export var cor_encosta := Color(0.3, 0.3, 0.3)
## Altura (m) em que o chão já tem a cor alta.
@export var altura_cor_alta := 10.0
## Sombra colorida do cel shading na região.
@export var cor_sombra := Color(0.5, 0.47, 0.66)

@export_group("Céu e luz")
@export var ceu_topo := Color(0.2, 0.45, 0.75)
@export var ceu_horizonte := Color(0.75, 0.88, 0.95)
@export var ceu_chao := Color(0.3, 0.35, 0.3)
@export var luz_cor := Color(1, 0.96, 0.88)
@export var luz_energia := 1.1
@export var ambiente_cor := Color(0.65, 0.72, 0.8)
@export var ambiente_energia := 0.5

@export_group("Névoa")
@export var nevoa_cor := Color(0.75, 0.82, 0.85)
## Densidade da névoa exponencial (o marco a ~200 m precisa continuar visível: densidade ≤ 0,004).
@export var nevoa_densidade := 0.002
## Névoa de altura (baixa, rente ao chão): densidade e altura onde ela some.
@export var nevoa_altura_densidade := 0.0
@export var nevoa_altura := 0.0

@export_group("Clima")
## Clima usado sem relógio do mundo (ferramentas e a etapa 1); com o relógio vale o sorteio (tempo-e-clima.md).
@export var clima_fixo: StringName = &"limpo"
## Temas de ParticulasAmbiente que acompanham o jogador na região em qualquer clima (brasas, poeira, folhas...).
@export var particulas: PackedStringArray = []
## Quantidade de cada tema (mesma ordem; 0 = padrão do tema).
@export var quantidades: PackedInt32Array = []
## Cor de cada tema (mesma ordem; alfa 0 = padrão do tema).
@export var cores_particulas: PackedColorArray = []
## Temas de partícula que só aparecem com um clima: {clima: PackedStringArray de temas}. Origem: etapa 2.
@export var particulas_clima: Dictionary = {}
## Temas de partícula que só aparecem à noite (vaga-lumes no Bosque).
@export var particulas_noite: PackedStringArray = []
## Pesos do sorteio de clima por período (0 a 100, soma 100 por período): {periodo: {clima: peso}}.
## Origem: mundo-de-teralume.md, "Clima e hora do dia" (decisão de conteúdo de 2026-11-22).
@export var pesos_clima: Dictionary = {}

var id: StringName:
	get:
		return StringName(resource_path.get_file().get_basename())


## Pesos do período {clima: peso} com todos os climas (0 para os ausentes).
func pesos_do_periodo(periodo: StringName) -> Dictionary:
	var linha: Dictionary = pesos_clima.get(periodo, {})
	var r := {}
	for c: StringName in CLIMAS:
		r[c] = int(linha.get(c, 0))
	return r


## Nome mostrado do clima fixo.
func nome_clima() -> String:
	return String(NOMES_CLIMA.get(clima_fixo, String(clima_fixo)))
