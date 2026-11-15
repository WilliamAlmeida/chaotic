# Game Concept: Ecos de Aetheris

*Created: 2026-11-15*
*Status: Draft*

> Origem: brainstorm de 2026-11-15 sobre `docs/conceito-jogo-3d.md`, `docs/design-teralume.md`,
> `docs/pesquisa-chaotic.md`, o protótipo em `prototipo/` e as respostas do usuário. Os documentos
> de `docs/` continuam como referência: o mundo de Teralume, as facções, o elenco de monstros e o
> balanceamento estão em `docs/design-teralume.md`.

---

## Elevator Pitch

> É um jogo de ação 3D em que você explora as regiões de Teralume **escaneando** criaturas, itens e
> lugares sem precisar lutar. Cada scan vira uma carta que guarda o **momento** em que foi feito.
> Depois, na Rede dos Ecos, você **vira** aquele monstro, com aquele equipamento, naquele local, e
> luta usando o que descobriu.

---

## Core Identity

| Aspect | Detail |
| ---- | ---- |
| **Genre** | Ação 3D + exploração/coleção (cartas como loadout) |
| **Platform** | PC (teclado/mouse e controle Xbox via USB); **mobile** depois do MVP (toque já validado no protótipo do scan) |
| **Target Audience** | Explorers e Achievers de ação mid-core (ver Target Player Profile) |
| **Player Count** | Single-player (PvE contra IA; PvP fica para depois) |
| **Session Length** | 30–90 min (uma região + um circuito da Rede) |
| **Monetization** | Nenhuma definida ainda (meta do projeto: hobby) |
| **Estimated Scope** | Medium (~9 meses, solo, profissional) |
| **Comparable Titles** | *Pokémon Legends: Arceus*, *Monster Hunter*, *Kingdom Hearts: Re:Chain of Memories*. Números de mercado: não pesquisados |

---

## Core Fantasy

Você é o explorador que **lê** o mundo. Você observa uma criatura até entender cada poder dela,
escolhe o momento certo para registrá-la (ferida, normal ou no auge) e depois entra na arena
**sendo** ela. O que você carrega na luta não foi comprado nem sorteado: foi descoberto por você,
num lugar e numa hora específicos. Cada carta da sua pasta tem uma história.

---

## Unique Hook

É como *Pokémon Legends: Arceus* (observar e registrar criaturas) **e também** **o scan é uma foto do
momento**: a carta sai com os atributos e os traços que a criatura tinha no instante da leitura. Se
você escaneia uma criatura enfraquecida, ganha uma carta fraca. Se escaneia uma criatura no auge, no
período e no clima favoritos dela (por exemplo, de noite e na chuva), ganha uma carta mais forte, com o risco de estar perto dela nesse estado. Depois
você luta com exatamente aquela versão.

---

## Player Experience Analysis (MDA Framework)

### Target Aesthetics (What the player FEELS)

| Aesthetic | Priority | How We Deliver It |
| ---- | ---- | ---- |
| **Discovery** | 1 | Observar criaturas para completar o scan; variantes por hora/clima/estado; ressonâncias escondidas; caminhos abertos por poderes |
| **Challenge** | 2 | Duelos na Rede com leitura de aviso e uso do terreno; escanear no auge sem ser pego |
| **Expression** | 3 | Montar a pasta (monstro + poder + item + local) e buscar ressonâncias próprias |
| **Fantasy** | 4 | Virar a criatura que você escaneou, dentro da Rede dos Ecos |
| **Sensation** | 5 | Cel shading anime, impacto dos golpes, efeitos por elemento |
| **Narrative** | 6 | Lore de Teralume, facções e a ameaça do Coro do Horizonte Partido |
| **Fellowship** | N/A | Rivais de IA na Rede; sem social na primeira versão |
| **Submission** | N/A | Não é um jogo de relaxar |

### Key Dynamics (Emergent player behaviors)
- O jogador **volta** a criaturas já escaneadas para buscar uma versão melhor (no auge, noturna, na chuva).
- O jogador **provoca** criaturas (aciona armadilhas, muda o terreno) para fazê-las usar um poder que ainda falta no scan.
- O jogador **experimenta combinações** de monstro + poder + item + local até achar ressonâncias.
- Na Rede, o jogador **usa o local** como arma: ring-out no penhasco, armadilhas, cobertura e esconderijos.
- O jogador **conhece o oponente** porque já estudou aquela criatura no mundo.

### Core Mechanics (Systems we build)
1. **Scan por observação**: cada poder visto avança o scan; a carta copia o estado do momento (ferida / normal / auge, mais traços de hora, clima e local). Ser notado obriga a fugir ou se esconder.
2. **Kit multiuso**: cada monstro tem 1–2 poderes-assinatura, e cada poder e cada item têm uso de combate, de terreno e de movimento.
3. **Locais vivos**: armadilhas acionáveis, cavernas (escuro, eco, teto que desaba), penhascos (ring-out) e estados que mudam (maré, chuva, noite).
4. **Duelo na Rede**: ação 3D, melhor de 3, básico e esquiva fluidos, cartas e poderes com aviso e compromisso. A mão de cartas e as condições de Desafio, Teste e Falha vêm do protótipo.
5. **Pasta e ressonância**: monstro + poder + item + local; combinações temáticas ativam bônus visíveis antes da luta.

---

## Player Motivation Profile

### Primary Psychological Needs Served

| Need | How This Game Satisfies It | Strength |
| ---- | ---- | ---- |
| **Autonomy** | O jogador escolhe o que escanear, quando, em que estado, e como montar a pasta | Core |
| **Competence** | Ler criaturas no mundo e oponentes na Rede; dominar o terreno; achar ressonâncias | Core |
| **Relatedness** | Rivais duelistas recorrentes na Rede; facções de Teralume | Supporting |

### Player Type Appeal (Bartle Taxonomy)

- [x] **Explorers**: observar, entender sistemas, descobrir variantes e ressonâncias. É o público principal.
- [x] **Achievers**: completar o Ecodex, conseguir a versão no auge, vencer os circuitos.
- [ ] **Socializers**: não atendido na primeira versão.
- [ ] **Killers/Competitors**: parcialmente, via circuitos e chefes; PvP fica para depois.

### Flow State Design

- **Onboarding curve**: os primeiros 10 minutos ensinam o scan numa criatura calma (normal, previsível), depois o primeiro poder multiuso abrindo um caminho, e só então a primeira luta na Rede usando aquela carta.
- **Difficulty scaling**: as criaturas no auge ficam mais agressivas e percebem você mais rápido; os circuitos da Rede trazem oponentes com pastas melhores e chefes que mudam regras.
- **Feedback clarity**: a barra do scan mostra cada poder registrado e o estado atual da criatura; o aviso dos golpes grandes é sempre visível; ressonâncias ativas aparecem antes da luta.
- **Recovery from failure**: ser notado não mata, apenas obriga a fugir ou se esconder e tentar de novo; perder na Rede devolve você ao Nó para ajustar a pasta.

---

## Core Loop

### Moment-to-Moment (30 seconds)
- **No mundo**: aproximar-se sem ser notado, observar, provocar (jogar uma pedra, acionar uma armadilha, mudar o terreno) e ver a criatura usar um poder. A barra do scan avança.
- **Na Rede**: ler o aviso de um golpe grande, esquivar, punir com o básico encadeado e usar o terreno (empurrar até o penhasco, acionar o gêiser).

### Short-Term (5-15 minutes)
- **No mundo**: completar o scan de uma criatura no estado em que ela está, ou registrar um local, e usar o poder recém-escaneado para abrir um caminho novo.
- **Na Rede**: uma luta em melhor de 3; o local muda de estado a cada round; ajustar a mão entre os rounds.
- O "só mais um": "se eu voltar de noite, consigo uma versão melhor".

### Session-Level (30-120 minutes)
Entrar numa região, fazer de 2 a 4 scans (uma criatura nova, uma versão melhor, um local), descobrir uma ressonância e chegar a um **Nó da Rede** para um circuito de lutas. A sessão termina num nó: salvar ali, e o próximo circuito convida a voltar.

### Long-Term Progression
- **Ecodex**: registros de criaturas, poderes, itens e locais.
- **Pasta**: versões melhores vindas de scans melhores, e ressonâncias descobertas.
- **Circuitos da Rede**: de 4 a 6 arenas por região, com chefes que mudam regras.
- **Fim**: a Convergência; numa expansão, a invasão do Coro do Horizonte Partido (`docs/design-teralume.md`).
- Sem XP nem nível de monstro: o poder vem do scan e da combinação.

### Retention Hooks
- **Curiosity**: variantes ainda não vistas (de noite, na chuva, no auge), regiões fechadas por poderes que você não tem.
- **Investment**: a pasta pessoal, com cartas que têm história.
- **Social**: rivais recorrentes na Rede (IA).
- **Mastery**: circuitos e chefes; escanear no auge sem ser pego.

---

## Game Pillars

### Pillar 1: Momento Capturado
O que você escaneia e **quando** define a carta: ela copia o estado da criatura (ferida, normal, auge) e os traços do momento (hora, clima, local).

*Design test*: entre uma carta fixa e uma variante com traço do momento, escolhemos a **variante**.

### Pillar 2: Kit Multiuso
Todo poder e todo item têm uso em combate, em terreno e em movimento.

*Design test*: entre um poder novo só de dano e um com uso de terreno, escolhemos o **de terreno**.

*Exceções do MVP* (revisão cruzada, A8): os 3 poderes da Rede e os equipamentos do kit inicial podem ser só de combate; o equipamento multiuso entra no Vertical Slice.

### Pillar 3: O Lugar Luta Junto
Armadilhas, cavernas, penhascos e estados do local são armas e riscos para os dois lados.

*Design test*: entre uma arena limpa e uma com elementos acionáveis, escolhemos a **com elementos**.

### Pillar 4: Leitura no Grande, Fluidez no Pequeno
Os golpes grandes (cartas e poderes-assinatura) avisam e têm compromisso; o básico e a esquiva são rápidos e encadeiam.

*Design test*: entre um efeito espetacular que esconde o aviso e um legível, escolhemos o **legível**.

### Pillar 5: Combinação Vence Força
Uma pasta bem combinada (ressonâncias) supera cartas fortes sem relação entre si.

*Design test*: entre aumentar o número de uma carta e criar uma ressonância, escolhemos a **ressonância**.

*No MVP* (A8): a Ressonância é Vertical Slice, então este pilar só é testado lá. No MVP vale o teto de **+10%** para o bônus de traço somado ao Teste de Ânimo (R8 de `gdd-cross-review-2026-11-15.md`).

> Tensão intencional: o *Momento Capturado* incentiva cartas "no auge", e o *Combinação Vence Força*
> impede que o auge sozinho decida tudo. O bônus de auge tem teto pequeno (ordem de +10%) e aparece
> mais como **traço** do que como número bruto.

### Anti-Pillars (What This Game Is NOT)

- **NOT nível de monstro por XP**: o poder vem do scan e da combinação, não do tempo gasto. Comprometeria o *Momento Capturado*.
- **NOT combate obrigatório para escanear**: explorar é observar e provocar. Comprometeria a fantasia do explorador.
- **NOT mundo aberto contínuo**: só regiões compactas e interligadas, porque o prazo de meses não comporta. Comprometeria *O Lugar Luta Junto*, porque cada lugar precisa ser bem feito.
- **NOT pacotes aleatórios / gacha**: cartas vêm de scans, não de compra. Comprometeria o *Momento Capturado*.
- **NOT PvP online na primeira versão**: primeiro PvE contra IA; o custo de rede comprometeria o escopo.

---

## Design Details Carried From the Original Concept

Detalhes de `docs/conceito-jogo-3d.md` que continuam valendo:

- **Monstro**: Agilidade (velocidade e recarga da esquiva), Força (dano físico, empurrão, resistência), Mente (recarga, força dos Cânticos), Ânimo (crítico, resistência a atordoamento), Energia (vida), elementos, cargas de Cântico e passiva própria.
- **Poderes e cartas de Ataque**: deck com orçamento de pontos e mão de 3 com reposição; arquétipos (projétil, área, investida, salto) com aviso no chão; condições de **Desafio** (compara atributos), **Teste** (mínimo do próprio monstro) e **Falha** (atributo baixo do alvo), com o ícone ATIVA na mão. Os poderes-assinatura do Kit Multiuso convivem com essas cartas; o equilíbrio entre os dois fica para o GDD de combate.
- **Equipamento**: visível no modelo e oculto até a luta começar; agora com um uso passivo e um ativo de ambiente.
- **Cântico**: magia musical com cargas limitadas e um mini-ritmo de 4 teclas, interrompido por dano.
- **Local**: define a arena, a iniciativa, o bônus elemental e os perigos; agora também os estados (maré, chuva, noite) e o ring-out.
- **Ideias que ficam para depois do Vertical Slice**: tabuleiro tático 3×3 / expedição, scan parcial em degraus (25/50/75/100%), circuitos com chefes que mudam regras, a quinta facção.

---

## Inspiration and References

| Reference | What We Take From It | What We Do Differently | Why It Matters |
| ---- | ---- | ---- | ---- |
| *Chaotic* (desenho) | Cartas como loadout; virar a criatura na arena; local sorteado; equipamento revelado; scan | Nomes, facções, arte e textos próprios; o scan copia o momento | É a fantasia de origem; só a estrutura de ideias é aproveitada |
| *Pokémon Legends: Arceus* | Observar e se aproximar de criaturas sem ser notado | Registrar é estudar os poderes, e a carta herda o estado do momento | Valida a exploração centrada em criaturas |
| *Monster Hunter* | Estudar o comportamento de uma fera, golpes com aviso e compromisso | Não é preciso derrotar a criatura no mundo; a luta acontece na Rede | Valida a leitura de golpes grandes como prazer |
| *Kingdom Hearts: Re:Chain of Memories* | Golpes vindos de um deck em ação 3D | Deck montado com scans e ressonâncias, terreno acionável | Valida o núcleo "deck na ação" |

**Non-game inspirations**: desenhos de ação japoneses com cel shading; documentários de vida selvagem (observar antes de agir).

---

## Target Player Profile

| Attribute | Detail |
| ---- | ---- |
| **Age range** | 16–35 |
| **Gaming experience** | Mid-core |
| **Time availability** | Sessões de 30–90 min |
| **Platform preference** | PC, com teclado/mouse ou controle |
| **Current games they play** | *Pokémon Legends*, *Monster Hunter*, jogos de ação com anime |
| **What they're looking for** | Coleção com sentido (cada carta tem história) e ação com estratégia de preparo |
| **What would turn them away** | Grind de XP, gacha, exploração obrigatoriamente violenta, lutas sem leitura |

---

## Technical Considerations

| Consideration | Assessment |
| ---- | ---- |
| **Recommended Engine** | Godot 4.7 com GDScript (definido no `/setup-engine`; o protótipo já está nele) |
| **Key Technical Challenges** | IA de criatura no mundo com poderes legíveis; câmera e navegação 3D em cavernas e penhascos; estados de local que mudam na luta; equilíbrio das variantes de scan |
| **Art Style** | 3D estilizado: cel shading anime com contorno |
| **Art Pipeline Complexity** | High: modelos 3D próprios com rig (esqueletos compartilhados para reduzir o custo) |
| **Audio Needs** | Moderate (Cânticos musicais pedem atenção especial) |
| **Networking** | None (PvP fica para depois) |
| **Content Volume** | Visão completa: 4 regiões, ~24 criaturas, ~12 locais escaneáveis, 4 circuitos com chefes, 8–12 h de jogo |
| **Procedural Systems** | Nenhum no núcleo; variantes de scan derivadas de estado/hora/clima |

---

## Visual Identity Anchor

**Direção: "Anime legível".** Regra em uma linha: **silhueta e cor de facção antes do detalhe**.

- **Aviso sempre visível**: todo golpe grande tem um aviso no chão ou no corpo que o efeito nunca cobre. *Teste*: se um efeito esconde o aviso, o efeito diminui.
- **O acionável é dourado**: armadilha, borda, pilar quebrável e objeto de provocação recebem a marca em ouro `#e8b75a`. *Teste*: se o jogador não percebe que algo é acionável, ele ganha a marca.
- **Silhueta por esqueleto**: monstros do mesmo esqueleto (bípede, quadrúpede, voador, serpente) se diferenciam pela silhueta das peças, não pela textura. *Teste*: em silhueta preta, dá para dizer qual monstro é.

**Filosofia de cor**: cada facção tem principal, escura e clara (Cinzas `#d9452b`, Marés `#2f7fe0`, Rocha `#a8743c`, Areia `#e7b928`); os neutros (carvão `#0f1620`, painel `#1e2936`, pergaminho `#f2e7d6`) seguram a interface. Fonte: `docs/gui-conceito.md`.

---

## Risks and Open Questions

### Design Risks
- O scan por observação pode ficar lento: esperar a criatura usar um poder vira espera em vez de jogo. A provocação precisa acelerar isso.
- O bônus de auge pode dominar a pasta se o teto for alto.
- A exploração sem combate pode parecer vazia se as criaturas não reagirem de forma interessante.

### Technical Risks
- IA de criatura com comportamentos legíveis e estados (ferida, normal, auge) para cada espécie.
- Câmera em terceira pessoa em cavernas e perto de penhascos.
- Arte: só a Tigrana tem rig hoje; cada criatura nova custa modelo, rig e animações.

### Market Risks
- Público de "coleção + ação" com nicho próprio (não pesquisado).
- Semelhança de estrutura com *Chaotic*, que voltou ao mercado em 2026 (fonte: `docs/conceito-jogo-3d.md`); nomes, arte e textos precisam continuar próprios.

### Scope Risks
- Exploração mais combate num prazo de meses: a exploração é a parte mais cara.
- Cada região nova exige criaturas, locais escaneáveis e um circuito.

### Open Questions
- Quanto tempo leva um scan completo para ser divertido, e não espera? Responder no MVP medindo o tempo por criatura.
- ~~Poderes-assinatura e cartas de Ataque: coexistem?~~ Resolvido em `poderes-assinatura.md`: o deck é feito de poderes de outras espécies.
- O ring-out encerra o round ou só causa dano alto? Testar no MVP (o GDD de Combate encerra o round; vigiar no `/balance-check`).
- ~~Como a hora e o clima avançam no mundo?~~ Resolvido em `tempo-e-clima.md` (ciclo de 24 min, descanso no Nó, clima por região).

---

## MVP Definition

**Core hypothesis**: escanear uma criatura sem lutar, num momento escolhido, e depois lutar com aquela carta exata é divertido, e a variação do momento cria decisões reais.

**Required for MVP**:
1. Uma região pequena (bosque com caverna e penhasco) e um Nó da Rede.
2. Três criaturas selvagens com 1–2 poderes-assinatura legíveis e estados (ferida / normal / auge) influenciados por hora e clima.
3. Scan por observação: cada poder visto avança o scan, a carta copia o estado do momento e ser notado obriga a fugir ou se esconder.
4. Um poder multiuso que abre um caminho na região.
5. Uma luta na Rede com a pasta escaneada, melhor de 3, numa arena reaproveitada do protótipo com armadilha acionável e ring-out. O Local é sorteado entre a carta do jogador e a do NPC, e os NPCs trazem a arena viva (R7, R9).
6. Uma escada de 3 NPCs (Novato, Duelista, Mestre); vencer cada um pela 1ª vez dá a carta de Local dele e libera o próximo (R9).

**Explicitly NOT in MVP** (defer to later):
- Tabuleiro 3×3 / expedição
- Ecodex completo, scan parcial em degraus
- Chefes, circuitos e a quinta facção
- Cântico e Ressonância (Vertical Slice; A4)
- PvP

### Scope Tiers (if budget/time shrinks)

| Tier | Content | Features | Timeline |
| ---- | ---- | ---- | ---- |
| **MVP** | 1 região pequena, 3 criaturas, 1 Nó, 1 arena | Scan por observação + luta com a carta | ~6 semanas |
| **Vertical Slice** | 1 região completa (6 criaturas, 3 locais escaneáveis), 1 circuito com chefe | Núcleo + Ecodex + ressonâncias | ~12 semanas |
| **Alpha** | 4 regiões (uma por facção), placeholders | Todos os sistemas, brutos | ~6 meses |
| **Full Vision** | 4 regiões polidas, 4 circuitos, Convergência | Tudo polido | ~9 meses |

Se o tempo acabar, o jogo sai como **Vertical Slice ampliado**: 2 regiões e 2 circuitos.

---

## Next Steps

- [ ] `/design-review design/gdd/game-concept.md`: validar o conceito
- [ ] `/map-systems`: decompor em sistemas (scan, exploração, criaturas, combate, pasta/ressonância, locais, Rede)
- [ ] `/prototype` do scan por observação (a mecânica não comprovada), antes dos GDDs
- [ ] `/design-system` para cada sistema, usando o que o protótipo ensinar
- [ ] `/create-architecture` e `/architecture-decision` para as decisões críticas
- [ ] `/vertical-slice` antes de entrar em Produção
- [ ] `/playtest-report` para validar o loop
