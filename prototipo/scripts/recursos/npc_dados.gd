class_name NpcDados
extends Resource
## Oponente da Rede: pasta fixa, um Local e um nível na escada.

@export var nome := ""
## Artigo do nome nos textos ("Vença o Novato da Rede").
@export_enum("o", "a") var artigo := "o"
@export var aparencia := ""
## Nível mostrado na escada e no Resultado (EscadaNpcs.NIVEIS). "campeao" = o último degrau (o final do jogo).
@export_enum("novato", "duelista", "mestre", "campeao") var nivel := "novato"
## Como luta e, depois da primeira frase, o que ajuda contra ele (só essa parte vai para a DicaRevanche).
@export var estilo := ""
## Posição na escada (1 = primeiro).
@export var posicao_escada := 1
## Carta escaneada autorada no estado do nível.
@export var monstro: ScanDados
@export var equipamento: EquipamentoDados
@export var deck: Array[PoderDados] = []
## null = Central da Rede.
@export var local: LocalDados
## Cântico da Formação (ia-de-duelista.md, regra 12). Só entra na luta no Vertical Slice (A4); no MVP é só dado.
@export var cantico: CanticoDados
## Acampamento numa região do mundo (plano de finalização v1, H1): o jogador conversa com o rival lá antes de poder
## desafiá-lo. null = sem acampamento (o 1º da escada, que já está no Salão desde o início).
@export var acampamento: AcampamentoDados

@export_group("Falas")
## Fala curta na Pré-luta (faixa do oponente) e na escada do Salão.
@export_multiline var fala_apresentacao := ""
## O que o NPC diz quando vence o jogador (tela de Resultado, derrota do jogador).
@export_multiline var fala_vitoria := ""
## O que o NPC diz quando perde (tela de Resultado, vitória do jogador).
@export_multiline var fala_derrota := ""

@export_group("Comportamento da IA")
## Quantas assinaturas do monstro o NPC usa (0 a 2). A escada cresce: Novato 0, Duelista 1, Mestre 2
## (bestiario.md, "Escada de NPCs"). Origem: decisão de conteúdo de 2026-11-22, para o Novato não ficar
## mais forte quando as espécies ganharam assinaturas.
@export_range(0, 2) var assinaturas_max := 2
## Chance de a IA desperdiçar uma decisão de ataque (erro de propósito, ia-de-duelista.md).
## Origem: o GDD não dá o número; 0,3 no Novato é estimativa do protótipo (story luta-com-carta/002).
@export_range(0.0, 1.0) var taxa_erro := 0.0
## Intervalo de pensar (s). Origem: ia-de-duelista.md, tabela dos níveis (Novato 1,0–1,8 s).
@export var pensar_min := 0.6
@export var pensar_max := 1.3
## Multiplica o tempo de aviso dos golpes deste NPC (2,0 = avisos em dobro; playtest do Marco A).
@export_range(0.5, 4.0) var mult_preparo := 1.0
## Multiplica a chance de a IA esquivar (0,3 = esquiva pouco).
@export_range(0.0, 2.0) var mult_esquiva := 1.0
## Perfil de dificuldade (leitura de aviso, contra-ataque, teto da esquiva, pesos da nota, terreno;
## ia-de-duelista.md, regra 13). null = PerfilIA padrão (a IA de antes dos perfis).
@export var perfil: PerfilIA

var id: String:
	get:
		return resource_path.get_file().get_basename()
