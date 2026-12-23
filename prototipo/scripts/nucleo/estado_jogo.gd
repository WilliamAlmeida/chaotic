class_name EstadoJogo
extends Resource
## Estado persistente entre cenas. Só dados: nunca Node, Callable, Signal ou PackedScene.
## Leitura livre; a escrita passa só pelos métodos da autoload Jogo (ADR-0002).

@export var semente_mundo: int = 0
@export var colecao: Colecao = Colecao.new()
@export var montagens: Array[Montagem] = []
@export var regioes: Dictionary[StringName, EstadoRegiao] = {}
@export var npcs_vencidos: Array[StringName] = []
## Último Nó usado; o jogo novo já registra o Nó inicial (R10).
@export var ultimo_no: StringName = &""
## Cartas novas cujo painel espera o Salão (R12).
@export var cartas_novas_pendentes: Array[ScanDados] = []

@export_group("Tempo e clima")
## Período atual do mundo (tempo-e-clima.md; o RelogioMundo escreve).
@export var periodo: StringName = &"dia"
## Segundos de exploração já passados no período atual.
@export var tempo_no_periodo: float = 0.0
## Quantas viradas de período já houve (o sorteio de cada virada é derivado deste número, ADR-0005).
@export var viradas: int = 0
## Clima atual de cada região: {id da região: id do clima}.
@export var climas: Dictionary[StringName, StringName] = {}
## Climas dos últimos períodos de cada região, o mais recente no fim (regra 7): {id: Array[StringName]}.
@export var historico_climas: Dictionary = {}

@export_group("Escada da Rede")
## Adversário escolhido no Desafiar (id do NpcDados; &"" = o próximo da escada). O progresso da escada em si
## é npcs_vencidos (ia-de-duelista.md, regra 12: vencer um NPC destrava o seguinte).
@export var adversario_escolhido: StringName = &""
## Rivais que o jogador já encontrou e com quem conversou no acampamento deles numa região (plano de finalização v1,
## H1). Só o conhecido pode ser desafiado (EscadaNpcs.conhecido); o 1º da escada e os vencidos contam como conhecidos
## mesmo fora daqui. Save v2 não tem o campo: a migração 2 -> 3 copia os vencidos para cá.
@export var npcs_conhecidos: Array[StringName] = []
## A tela "Campeão da Rede" já apareceu (ela aparece uma vez só, depois da 1ª vitória sobre o último degrau;
## RegrasFinal.deve_mostrar). Save v1 não tem o campo: carrega como false (Salvamento, migração 1 -> 2).
@export var final_visto: bool = false


@export_group("Cenas de câmera")
## Ids das cenas já vistas neste save (CenaDados.id): cada uma toca uma vez só. Save v3 não tem o campo: a migração
## 3 -> 4 marca as dos lugares e rivais que o jogador já conhecia.
@export var cenas_vistas: Array[StringName] = []
## Virada do relógio (`viradas`) em que uma criatura do Bosque mudou o Posto pela última vez (RegrasPosto.vez_livre);
## -1 = nunca.
@export var posto_virada_em: int = -1
## Último momento da vida de todo dia no Bosque (RegrasMomentos): o mesmo não se repete no período seguinte.
@export var ultimo_momento: StringName = &""


@export_group("Estatísticas")
## Tempo de jogo (s) somado pela autoload Jogo a cada quadro fora da Pausa (a tela inicial não conta: o estado dela é
## trocado no Novo jogo e no Continuar). Save v1 não tem o campo: começa em 0.
@export var tempo_jogo: float = 0.0


@export_group("Viagem")
## Regiões liberadas como destino direto ao sair do Salão: o 1º scan concluído nelas (fluxo-de-cenas.md, regra 5a).
## A inicial e a de origem não precisam estar aqui (RegrasViagem.destinos).
@export var destinos_liberados: Array[StringName] = []
## Regiões em que o jogador já entrou: a bússola mostra o nome delas e "???" nas outras (RegrasOrientacao). Save sem
## o campo: deduzido ao carregar (Jogo._sanear).
@export var regioes_visitadas: Array[StringName] = []


@export_group("Travessia")
## Bloqueios permanentes já abertos (espinheiro queimado, rocha quebrada, poço cheio, vento parado), pelo id único no
## mundo (travessia-e-bloqueios.md, regra 5). Os temporários nunca entram aqui.
@export var bloqueios_abertos: Array[StringName] = []
## Anciãs já escaneadas (nome do nó da criatura no mundo): não renascem (segredos de Teralume).
@export var ancias_escaneadas: Array[StringName] = []
