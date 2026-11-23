# Glossário oficial — Ecos de Aetheris

*Criado: 2026-11-23. Fonte da verdade para os nomes que o jogador vê e para o texto dos documentos de design.*

> **Regra.** Docs de design e todo texto mostrado ao jogador usam a coluna **Termo**. Os **nomes internos do
> código** (classes, variáveis, arquivos, pastas, caminhos `res://`) **não** foram renomeados nesta troca: a
> coluna *No código* diz como o conceito se chama lá. Identificadores entre crases nos docs (ex.: `PoderDados`,
> `round_max`) continuam como estão, porque apontam para o código.

## Termos renomeados em 2026-11-23

| Termo | Antes | O que é | No código |
|---|---|---|---|
| **Portal** (da Rede) | Nó / Nó da Rede | Ponto físico numa região que leva ao Salão da Rede. Ali o jogador salva, descansa e desafia NPCs. Plural: Portais | `NoTeralume`, `EscolhaNo` |
| **Santuário** | Central da Rede | Cenário padrão e neutro da Rede, que todo jogador tem desde o início: sem armadilhas, sem penhasco e sem traços (nunca dá bônus de traço). Usado quando o NPC não tem Cenário próprio | `central` |
| **Bestiário** | Ecodex | Registro de criaturas, habilidades, itens e cenários descobertos | `SalaBestiario` |
| **Criatura** / **carta de criatura** | Monstro / carta de monstro | Todo ser vivo do jogo, no mundo e na carta. A carta escaneada é a "carta de criatura". "Espécie" continua valendo para o tipo (ex.: a espécie Tigrana) | `MonstroDados`, `dados/monstros/`, `cenas/monstros/` |
| **Habilidade** | Poder | Qualquer ação especial de uma criatura (projétil, área, investida, salto…) | `PoderDados`, `ExecutorPoder`, `VisualPoder` |
| **Habilidade inata** | Poder-assinatura / assinatura | As 1–2 habilidades próprias de uma espécie (LT/L3) | `assinaturas`, `ChipAssinatura` |
| **Habilidades básicas** | Poderes da Rede | As 3 habilidades neutras do kit inicial (um projétil, uma área, uma investida) | itens do kit inicial em `Pasta` |
| **Cenário** / **carta de Cenário** | Local / carta de Local | A arena da luta. Sorteado entre a carta de Cenário do jogador e a do oponente. Plural: Cenários | `LocalDados`, `local_sorteado` |
| **Acervo** | Pasta (a coleção) | Tudo o que o jogador possui: cartas de criatura, habilidades, equipamentos, Cânticos e Cenários. Também é o nome da estação e da tela do Salão | `Pasta`, `TelaPasta`, `CatalogoPasta` |
| **Formação** | Pasta (a montagem) | A montagem escolhida para uma luta: 1 carta de criatura, equipamento, deck e carta de Cenário. "Formação inválida" = não pode lutar | `Montagem`, `ConfigPartida` |
| **Preparação** | Pré-luta | Tela antes da luta: escolher o oponente e conferir a Formação | `PreLuta`, `PRE_LUTA` |
| **Vida** | Energia | Pontos de vida da criatura na luta | `Energia`, `energia_max` |
| **Coragem** | Ânimo | Atributo: chance de crítico e resistência a atordoamento; define o Teste de Coragem | `animo` |
| **Teste de Coragem** (inspirada / abalada) | Teste de Ânimo | Rolagem no início da luta: *inspirada* ganha bônus, *abalada* sofre penalidade | `animo` (em `Atributos`) |
| **Duelo** (condição) | Desafio (condição) | Condição de carta que compara um atributo das duas criaturas | `CondicaoDados.tipo = "desafio"` |
| **Requisito** (condição) | Teste (condição) | Condição de carta que exige um mínimo da própria criatura | `CondicaoDados.tipo = "teste"` |
| **Brecha** (condição) | Falha (condição) | Condição de carta que exige um atributo baixo do alvo | `CondicaoDados.tipo = "falha"` |
| **Queda** | Ring-out | Sair da arena (cair do penhasco ou da borda): perde a rodada | `ring_out` |
| **Rodada** | Round | Cada parte de uma luta melhor de 3 | `round` |

> **Cuidado com o gênero.** Vários termos novos mudam de gênero: *a* criatura, *a* habilidade, *a* rodada,
> *o* Santuário, *o* Acervo. Ajuste artigos e adjetivos ("uma habilidade nova", "a rodada 2", "no Santuário").
>
> **Não confundir.** O botão/estação **Desafiar** (ir lutar) continua; só a *condição de carta* "Desafio" virou
> **Duelo**. "Teste" e "falha" no sentido comum (teste automatizado, falhar no Teste de Coragem) continuam.

## Termos mantidos

| Termo | O que é |
|---|---|
| **Teralume** | O mundo do jogo |
| **Ecos de Aetheris** | Título do jogo |
| **Rede** / **Rede dos Ecos** | A dimensão onde as lutas acontecem |
| **Salão** / **Salão da Rede** | Cena central atrás do Portal, com as estações Descansar, Acervo e Desafiar |
| **Região**, **Passagem** | Área explorável do mundo e a ligação entre duas regiões |
| **Scan** / **escanear** / **Scanner** / **Visor do scanner** | Registrar uma criatura observando as habilidades dela; a ferramenta e o HUD |
| **Deck** | As habilidades (de outras espécies) levadas para a luta, com orçamento de pontos |
| **Mão** | As 3 cartas do deck disponíveis na luta, com reposição |
| **Kit inicial** | O que todo jogador recebe no começo: o Santuário, as 3 habilidades básicas e os equipamentos iniciais |
| **Equipamento** | Item visível no modelo e revelado no início da luta |
| **Cântico** | Magia musical com cargas e mini-ritmo de 4 teclas (Vertical Slice) |
| **Ressonância** | Bônus de combinações temáticas da Formação (Vertical Slice) |
| **Traço** / **bônus de traço** | Marca de período, clima ou local gravada na carta no momento do scan |
| **Ferida / Normal / Auge** | Estado da criatura no momento do scan |
| **Calejada** | Traço da carta escaneada ferida: nunca fica abalada |
| **Eco** (no mundo) | Projeção de uma habilidade usada na exploração (até 3) |
| **Agilidade, Força, Mente** | Atributos (com Coragem) |
| **Explorador**, **Fôlego** | O personagem do jogador e a estamina dele |
| **Calma / Desconfiada / Alerta** | Estados de percepção da criatura |
| **Arisca / Territorial / Curiosa** | Temperamentos de criatura |
| **Provocação**, **estímulo**, **isca** | Como o explorador faz a criatura agir |
| **Escada de NPCs** (Novato, Duelista, Mestre), **Circuito**, **Revanche** | Progressão de lutas na Rede |
| **Cinzas, Marés, Rocha, Areia**, **Coro do Horizonte Partido**, **Convergência** | Facções, ameaça e final |

## Textos de ajuda dos atributos (tooltips)

| Atributo | Texto |
|---|---|
| **Agilidade** | Velocidade de movimento e recarga da esquiva. |
| **Força** | Dano físico, força do empurrão e resistência a golpes. |
| **Mente** | Recarga das habilidades e força dos Cânticos. |
| **Coragem** | Chance de crítico e resistência a atordoamento. No início da luta, decide se a criatura fica inspirada (bônus) ou abalada (penalidade). |
| **Vida** | Quanto dano a criatura aguenta antes de perder a rodada. |
