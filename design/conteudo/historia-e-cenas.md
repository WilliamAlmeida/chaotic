# História e cenas de câmera

> Rascunho de conteúdo (2026-12-22), a pedido do William. A base da história foi
> decidida (ver "Decisões"). **Etapas 1, 2 e 3 feitas** (chegadas, encontros, abertura, prólogo,
> despertar e luzes do Núcleo), à espera do teste do William; o resto ainda é proposta. A lore de fundo continua em `docs/design-teralume.md`; o Leitor e o Lume, em
> `narrativa-exploracao.md`. As regras do sistema de cenas só viram GDD depois do protótipo.

## Como a história estava antes das cenas

| Parte | Situação no jogo |
|---|---|
| Quem é o jogador (o Leitor) e por que escaneia | O motivo só aparece em falas soltas do Lume; a palavra "Leitor" não está em nenhum texto do jogo |
| Começo | Novo jogo abre o Salão e o guia de controles, sem apresentação |
| Escada dos 6 rivais | Tem encontro na região, conversa e falas de vitória e derrota |
| Ligação entre escanear e lutar | Não existe: o Lume fala em salvar a Rede, a escada fala em título |
| Final | Fecha só o título ("Campeão da Rede"); a Rede que esquecia não é mais citada |
| Coro do Horizonte Partido (a ameaça) | Só no papel |
| Falas de primeira vez do Lume | Repetem a cada sessão: o save não guarda o que já foi dito |

Pontas a acertar: a lore põe o Clã das Cinzas no oeste e o mapa põe as Encostas no norte (**vale o mapa**); e
ninguém diz o que o Lume é.

## A ligação entre escanear e lutar (decidida)

**Escanear lê o Eco; vencer com ele na Rede grava de vez.** Cada degrau da escada vencido acende uma das 6 luzes do
Núcleo, no centro do Salão. Assim, a escada passa a ser o jeito de consertar a Rede, e o progresso fica visível no
lugar por onde o jogador sempre passa.

A virada: os registros não estão se apagando de velhos. **Alguém do outro lado está levando.** A pista já está no
jogo, na fala do Mestre das Marés: "Ninguém lembra da minha última derrota. Nem eu." Quem o venceu foi apagado.

## Linha do tempo da história

As regiões podem ser visitadas em qualquer ordem. Por isso a história principal anda pela **escada**, e as cenas de
região não dependem umas das outras.

| Ato | Momento do jogo | O que o jogador descobre |
|---|---|---|
| **Prólogo** | Novo jogo, no Salão | O Núcleo está quase apagado. O Lume acorda e chama você de Leitor |
| **1. A Rede esquece** | Primeira chegada a uma região | O mundo ainda está vivo; quem esqueceu foi a Rede |
| | Primeira carta, de volta ao Salão | O Núcleo desperta e os portões do Salão abrem |
| | Vence o Novato (degrau 1) | Primeira luz: vencer com um Eco grava o registro de vez |
| **2. Os que guardam** | Duelista da Pedreira (2, Colmeia) | A Colmeia perdeu registros recentes, não só os antigos |
| | Andarilha das Dunas (3, Dunas) | Ela viu uma arena aparecer onde nunca houve uma |
| | Vigia do Santuário (4, Bosque) | **Virada:** alguém está levando os registros |
| **3. O que falta** | Mestre das Marés (5, Costa) | A derrota de que ninguém lembra foi contra alguém apagado |
| | Campeã da Rede (6, Cinzas) | Ela segura o título para o Núcleo não ficar sem defesa |
| **Final** | Vence a Campeã | As 6 luzes acendem. Surge uma sétima, que ninguém gravou |
| **Depois** | Jogo livre | O gancho do Coro fica aberto para uma continuação |

O Lume é um **registro incompleto**, e não sabe de qual criatura (decidido). Isso dá motivo para ele acompanhar você e
abre uma revelação para a continuação.

## Os três tamanhos de cena

| Tamanho | Duração | Uso | Quantas |
|---|---|---|---|
| **Apresentação** | 3 a 6 s; chegada a região, até 15 s com narração | A câmera mostra o lugar e volta. Sem conversa | 15 |
| **Encontro** | 8 a 25 s, no ritmo do jogador | Rosto do rival, plano dos dois, falas na caixa que já existe | 6 |
| **História** | 20 a 45 s | Vários planos, falas do Lume, música própria | 4 |

**Apresentações (15):** chegada a cada região (5), primeira criatura do jogo (1), prêmio de cada segredo (5) e luz do
Núcleo nos degraus 1, 2, 3 e 5 (4).

**Encontros (6):** o Novato no Salão e os outros cinco no acampamento de cada um.

**História (4):** prólogo, despertar do Núcleo, revelação do Vigia (degrau 4) e final (degrau 6).

**Espécie nova não ganha corte de câmera.** São 15, e o jogador costuma estar escondido: tirar o controle ali quebra
a furtividade. Fica uma faixa com o nome da espécie, sem parar o jogo.

## Regras das cenas

1. Toca **uma vez por save**.
2. **Sempre dá para pular**: A passa a fala; segurar B pula a cena inteira. Pular tem o mesmo resultado de assistir.
3. Durante a cena, nenhuma criatura percebe nem acerta o jogador, e o relógio do mundo para. As criaturas seguem
   se mexendo, para o lugar parecer vivo.
4. A cena começa e termina na câmera do jogador, sem salto.
5. Faixas pretas em cima e embaixo; o HUD some.
6. Nunca duas cenas seguidas: se duas dispararem juntas, a de história vem primeiro e a outra espera a próxima chance.
7. Sem vibração do controle.
8. Não roda em simulação nem nos testes sem tela, como a transformação da luta.

## Sistema: peças pequenas (como ficou no protótipo)

| Peça | Arquivo | Faz só isto |
|---|---|---|
| Cena, plano e fala (dados) | `scripts/recursos/{cena,plano,fala_cena}_dados.gd` + `dados/cenas/<id>.tres` | A lista de planos, com texto e voz |
| `RegrasCena` | `scripts/cenas/regras_cena.gd` | Se a cena toca, onde a lente fica e qual voz usar. Testável |
| `DiretorCena` | `scripts/cenas/diretor_cena.gd` | Passa os planos, protege o jogador e devolve a câmera sem salto |
| `FaixaCena` | `scripts/cenas/faixa_cena.gd` | Faixas pretas, legenda e o "Segure para pular" |
| `VozCena` | `scripts/cenas/voz_cena.gd` | Toca a voz e diz o volume dela (o Lume acompanha com os olhos) |
| `OuvinteCenas` | `scripts/cenas/ouvinte_cenas.gd` | Escuta o mundo e pede a cena certa |
| `EncontroSalao` | `scripts/cenas/encontro_salao.gd` | O mesmo dentro do Salão: a apresentação do Novato e a conversa da Campeã antes da última luta |
| `CenasSalao` | `scripts/cenas/cenas_salao.gd` | Prólogo, despertar e luzes na chegada ao Salão, e o Lume de lá |
| `AberturaQuarto` e `Quarto` | `scripts/abertura/` | O quarto num mundo 3D à parte, a página, a estática e o clarão. Cena gerada por `gerar_quarto.py` |
| `NucleoRede` | `scripts/salao/nucleo_rede.gd` | Dorme, acorda e acende as seis luzes. Não sabe de história |
| `CenaAParte` | `scripts/cenas/cena_a_parte.gd` | Cena num mundo 3D próprio, por cima do Salão. É a base da `AberturaQuarto` e da `CenaLuneta` (a virada) |
| `IlhaNaRede` | `scripts/cenas/ilha_na_rede.gd` | Ilha de uma região no projetor da Arena, com o nome que perde e recupera letras (o final usa a volta) |
| `RegrasEsquecimento` | `scripts/nucleo/regras_esquecimento.gd` | Quando e como o nome da Costa perde letras; as telas pedem o nome a `Jogo.nome_da_regiao` |
| `CenaSinal` e `RespostaSinal` | `scripts/cenas/` | O sinal no final. A resposta (cobrir a lente) serve também à luneta de sempre, no jogo livre |
| `VisitaGuardioes` | `scripts/cenas/visita_guardioes.gd` | Os seis no Observatório, em meia-lua |
| `QuartoFinal` e `TelaCreditos` | `scripts/abertura/`, `scripts/cenas/` | A volta ao quarto (o mesmo `Quarto`, com `de_volta`) e os créditos |
| `AnelAetheris` | `scripts/salao/anel_aetheris.gd` | Riscos do piso do Núcleo que viram letras |
| `RecaidaBosque` | `scripts/mundo/recaida_bosque.gd` | A criatura que esquece de novo entre a 3ª e a 4ª luz. A regra é a `RegrasRecaida` |
| `PalcoCena`, `PalcoMundo`, `PalcoSalao` e `PalcoAParte` | `scripts/cenas/palco_{cena,mundo,salao,a_parte}.gd` | O que o diretor precisa do lugar (Leitor, câmera, chão, HUD, Lume, criaturas) |

**Primeira chegada quase sempre é a pé.** Só o Bosque começa pelo Portal: as outras regiões viram destino dele depois do
1º scan lá. A cena toca pelo Portal, pela passagem e, na Colmeia (mesmo mapa do Bosque), ao entrar andando. A pé, ela
espera um momento calmo: no chão, sem mirar nem escanear, e sem criatura desconfiada.

**A lente desvia de paredes.** Se uma pedra ou árvore ficaria entre ela e o alvo, ela chega mais perto.

**Um plano só, em vez de quatro tipos.** Cada plano diz o alvo (`marco`, `jogador`, `rival`, `lume`, `dupla`) e de quanto
a quanto vão ângulo, distância e altura. Sobrevoo, aproximação, volta e dupla são combinações disso.

**Encontros seguem a conversa.** Cada fala da caixa que já existia troca o plano; quem manda no ritmo é o jogador.

**Cena nova sem código:** criar `dados/cenas/chegada_<região>.tres` ou `encontro_<rival>.tres`. O jogo acha pelo nome.

**Save:** `cenas_vistas` no `EstadoJogo` (versão 5). Quem já conhecia um rival ou já tinha cartas não revê essas cenas;
as luzes dos rivais já vencidos aparecem acesas.

## O Lume: modelo e voz

- **Conceito** (Gemini, 2026-12-22): `docs/gui-conceito/lume/`. Escolhido o **A**, que não lembra nenhuma espécie do jogo;
  a raposa (B) entregaria o Fumarel e a ave (C), a Aerisca.
- **Modelo:** `ConstrutorLume` (malhas) e `FiguraLume` (rosto e animação). Casca de cristal quebrada de um lado, uma orelha
  inteira e outra só em arame, estilhaços e anel partido. Cinco expressões: neutro, falando, feliz, preocupado e dormindo.
- **Voz (escolhida pelo William, 2026-12-22):** neutra e leve, do Fish Audio, para não dizer de que criatura ele veio. Mixagem: 2,5 semitons acima, mais ar, uma
  sombra uma oitava acima e uma cauda curta e clara.
- **Vozes dos rivais** (Deepgram, uma para cada): Novato = Mateus, Duelista = Marcia, Andarilha = Bianca (abafada pelo lenço),
  Vigia = Miguel, Mestre = Renato, Campeã = Marta. O tom e o eco do lugar de cada um estão em `MIXAGEM`, no `gerar_vozes.py`.
- **Mixagem no jogo:** barramento "Voz", dentro de Efeitos. Enquanto alguém fala, a música e o ambiente baixam sozinhos.
- **Ferramenta:** `prototipo/ferramentas/gerar_vozes.py` (gravar, mixar e conferir por transcrição).

### Pendências de voz

- [ ] **Inglês (pedido do William para a versão final):** gravar as mesmas falas em inglês. Os ids não mudam: preencher
  `FALAS["en"]` no `gerar_vozes.py`; o jogo já procura `audio/vozes/<idioma>/` e cai no português. As legendas também
  precisam de tradução, e também a página do tablet (`Quarto.TEXTO`). O Lume pode manter a mesma voz; os seis rivais precisam de vozes inglesas parecidas.
- [ ] **Licença antes de vender:** o modelo gratuito do Fish é para teste e protótipo. Pôr crédito na API, conferir os
  direitos da voz e regravar. Vale também para os sons em `audio/fontes_fish/`.

### Ponto mais delicado: a fila da chegada

Hoje a primeira chegada a uma região já junta materialização, nome da região, guia de controles e fala do Lume. O
Salão tem fila parecida: final, guia ou carta nova. A cena entra **antes** de tudo isso, e o resto espera ela
acabar. Na região é o `Regiao.sinal_chegada`; no Salão, o `CenasSalao.chegada_terminada`.

## Falas novas dos encontros (etapa 2)

Cada rival ganhou uma pista da história, e o Lume comenta depois. Nenhuma depende da ordem em que o jogador os encontra.

| Rival | Pista nova | Lume, depois |
|---|---|---|
| Novato | Ele guarda a primeira luz; vencê-lo com um Eco a acende e grava o Eco de vez | (abre a Pré-luta) |
| Duelista | As lutas desta temporada já sumiram da Rede | "Registros novos, sumindo... Isso não é velhice, Leitor." |
| Andarilha | Viu uma arena onde só havia areia | "Uma arena que ninguém construiu... Não gosto disso." |
| Mestre | O Lume também perdeu alguma coisa | "Se ninguém lembra de quem venceu... para onde essa pessoa foi?" |
| Campeã | Sem ela, o Núcleo fica sem defesa | "Defesa contra o quê? Ela não quis dizer." |

O Novato fala com quem ainda não o venceu, antes da primeira luta.

## O começo e o Núcleo (etapa 3)

| Cena | Quando | O que conta |
|---|---|---|
| `abertura` (cerca de 30 s) | Jogo novo, antes de tudo | Alguém lê num tablet, as palavras somem, a tela chia e pergunta "Tem... alguém... lendo?" |
| `prologo` (cerca de 40 s) | Jogo novo, no Salão | A Rede guardava todos os Ecos e está esquecendo. O Lume acorda, chama você de Leitor e mostra o portão de saída |
| `despertar` (cerca de 20 s) | Volta com a 1ª carta | O Núcleo acorda, os portões acendem e o Lume explica as seis luzes |
| `luz_<rival>` (cerca de 5 s) | Volta de cada vitória nova da escada | A luz daquele degrau acende, na cor do lugar do rival. As da Duelista e da Andarilha seguem para a Arena (perto de 30 s cada): uma acusa a outra, e as duas ficam de costas até a Campeã ser vencida |
| `luz_vigia` + `virada` (perto de 45 s) | Volta da vitória sobre o Vigia | Ele leva o jogador à luneta grande: fios de luz vão de Teralume às ilhas, e o Lume entende que eram nove povos |
| `luz_mestre` (perto de 30 s) | Volta da vitória sobre o Mestre | Ele trava no nome da própria terra; a ilha da Costa perde a cor e as letras no projetor da Arena. Dali até a sexta luz, a Rede mostra "Costa das Mar__" |
| `ultima_luta` (conversa) | Primeiro desafio à Campeã no Salão | Ela conta que viu cinco luzes apagarem e pergunta se o jogador vem |
| `luz_campeao` + `aetheris` (perto de 30 s) | Volta da vitória sobre a Campeã | A Costa volta inteira; os riscos do piso viram "Aetheris"; nasce a sétima luz |
| `sinal` (perto de 30 s, mais o tempo do jogador) | Em seguida, na luneta | A ilha partida pisca três vezes; **o jogador cobre a lente três vezes**, e a ilha acende |
| `guardioes` (perto de 35 s) | Em seguida, no Observatório | Uma fala de cada Guardião |
| `quarto_final` (perto de 25 s) + créditos | Em seguida | 3:07, a história inteira, uma linha nova, a tela se apaga três vezes |
| `revanche` (conversa) | Primeiro desafio à Campeã depois do final | "Agora é só pela luta." |

- **Como o Leitor chegou:** a Rede só lembra do que é lido, e por isso chama quem ainda está lendo. O jogo **não responde**
  se foi sonho ou se a pessoa foi puxada (William, 2026-12-23).
- **Pistas de sonho:** o sono antes do toque; no quarto, um boneco de orelha quebrada parecido com o Lume e a jaqueta, a
  mochila e o lenço do explorador. **Pista de que foi real:** as palavras somem antes de os olhos fecharem.
- **Volta ao quarto:** o relógio ainda marca 3:07, a história está inteira de novo, com uma linha que não estava lá, e a tela se apaga três vezes.
- **Exceção à regra 6:** a abertura emenda no prólogo por um clarão. Pular uma não pula a outra. O mesmo vale para a luz do Vigia, que emenda na virada.
- **O estado antes da cena:** enquanto a cena espera, o Núcleo e os portões ficam como estavam. Quem pula vê o resultado.
- **Save antigo com cartas** não vê o prólogo nem o despertar: o Núcleo já aparece acordado.
- **O Lume agora também acompanha o jogador no Salão.**
- **A cena de luz termina em corte** (exceção à regra 4): a câmera do jogo está na Arena, longe do Núcleo.
- **O final é uma sequência de cinco cenas** (`RegrasCena.SEGUINTE`). Pular uma não pula as outras, e nada conta como visto antes dos créditos:
  quem sai no meio vê o final de novo.
- **Plano que espera o jogador:** `PlanoDados.esperar`. O A não passa o plano; ele avisa quem escuta (`DiretorCena.confirmou`).

## O mundo precisa de motivo

Pedido do William em 2026-12-23: as regiões não podem parecer um zoológico, os segredos precisam contar algo e o conflito
não pode aparecer só na etapa 4. A história inteira, do início ao fim, está em `historia-completa.md`; o modelo de região é o
Bosque, em `roteiro-bosque.md`. **A história foi aprovada em 2026-12-23**: onde este documento
disser outra coisa, vale ela.

## Ordem de construção

| Etapa | Entrega | O que o playtest responde |
|---|---|---|
| **1. Protótipo** (feito, falta jogar) | Chegada ao Bosque e encontro com o Vigia (mesma região), com as peças mínimas e o save | O ritmo está bom? Dá vontade de pular? |
| **2. Regiões e rivais** (feito, falta jogar) | As outras 4 chegadas e os outros 5 encontros | Cada lugar e cada rival tem cara própria? |
| **3. Começo e Núcleo** (feito, falta jogar) | Prólogo, despertar do Núcleo e as luzes da escada | Quem joga pela primeira vez entende quem é e o que faz? |
| **4. Virada e final** | Revelação do Vigia, final novo e falas revistas dos rivais | A história fecha? |
| **5. Acabamento** | Primeira criatura, segredos, sons e um lugar para rever cenas | Falta ou sobra cena? |

Cada etapa só começa depois de o William jogar e aprovar a anterior. Nenhuma pede modelo 3D novo: usam as regiões,
os rivais, as criaturas e o Núcleo que já existem.

## Decisões

| Pergunta | Decisão |
|---|---|
| A escada passa a consertar a Rede? | **Sim** (William, 2026-12-22) |
| O Coro aparece nesta versão? | **Só como sinal no final**; criatura e luta ficam para uma continuação (William, 2026-12-22) |
| O que é o Lume? | **Um registro incompleto**, que não sabe de qual criatura veio (William, 2026-12-22) |
| "Rivais" ou outro nome? | **Guardiões**: cada um guarda uma das seis luzes do Núcleo e testa o Leitor antes de entregá-la. Vale para todo texto do jogo; no código, os nomes internos continuam `rival` (William, 2026-12-23) |
| Como o Leitor chegou à Rede? | **Lendo num tablet, sem o jogo confirmar se foi sonho** (William, 2026-12-23) |
| Vozes? | **Sim, em português agora e em inglês na versão final**; o Lume narra (William, 2026-12-22) |
