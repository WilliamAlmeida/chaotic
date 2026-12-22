# Travessia e bloqueios

> **Status**: Designed (revisado em 2026-12-20: 4 chaves por elemento; aguardando `/design-review`) · **Protótipo**:
> ainda no modelo antigo (ecos por habilidade, 9 efeitos); a migração é a próxima implementação
> **Revisão cruzada**: resoluções de `gdd-cross-review-2026-11-15.md` aplicadas (códigos citados no texto).
> **Author**: William + Claude (`/design-system`)
> **Last Updated**: 2026-12-20
> **Last Verified**: 2026-12-20
> **Implements Pillar**: Kit Multiuso (escanear ensina a chave); O Lugar Luta Junto
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

> **Revisão de 2026-12-20 (pedido do William).** O modelo anterior tinha 9 efeitos (5 de terreno + investir,
> saltar alto, planar e ponte), 57 habilidades com uso no mundo, cada uma com 1 ou 2 efeitos, e 8 tipos de bloqueio,
> dos quais só 3 estavam colocados no mundo. O jogador precisava decorar qual habilidade fazia o quê ("Bote na
> Fumaça: Quebrar · Saltar alto"). Decisões: **4 chaves, uma por elemento**, aprendidas ao escanear **qualquer**
> criatura daquele elemento; **sem efeitos de movimento** (eles apareciam "do nada", sem ligação com a criatura); poucos
> bloqueios, e os que sobram viram peças de **puzzle**. O que saiu está em "Removido nesta revisão", no fim.

## Summary

As regiões têm **bloqueios**: obstáculos que só uma das **4 chaves** abre — **Queimar**, **Quebrar**, **Soprar** e
**Molhar**. Cada chave é aprendida uma vez, ao concluir o scan da primeira criatura do elemento dela (Brasa, Pedra,
Tempestade, Maré). Com poucas chaves, os obstáculos viram puzzles curtos em vez de uma lista de efeitos para decorar.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Movimento do explorador, Habilidades inatas, Scan por observação`

## Overview

Travessia é o que faz o scan abrir o mundo. Escanear a primeira criatura de um elemento ensina ao scanner a **chave**
daquele elemento, para sempre: não importa qual criatura nem qual habilidade. O jogador mira um bloqueio e usa a chave
ativa; se for a certa, o caminho abre. São só 4 chaves, então cada uma é fácil de lembrar e o level design pode
combinar duas delas em puzzles. Os bloqueios são marcados em dourado e, ao mirar, mostram o verbo que os abre. O que é
aberto fica aberto (exceto a névoa). Este sistema define as chaves, o catálogo de bloqueios e peças de puzzle, a
persistência e as regras de desenho que impedem o jogador de ficar preso. A disposição concreta nas regiões é trabalho
de level design.

## Player Fantasy

"Agora eu sei fazer isso." Escanear a primeira criatura de fogo é ganhar o fogo: o jogador olha para um espinheiro
seco e já sabe a resposta. As chaves são poucas e claras como as ferramentas de um explorador; o desafio não é
lembrar qual habilidade serve, é **perceber** como o lugar se resolve (queimar a corda para o tronco cair, encher o
poço para a plataforma subir).

## Detailed Design

### Core Rules

**As chaves**

1. São 4, uma por elemento. Lista fechada:

   | Chave | Elemento | Aprende com | O que faz no mundo |
   |---|---|---|---|
   | **Queimar** | Brasa | 1º scan concluído de qualquer criatura de Brasa | põe fogo no que é seco (espinheiro, cipó, corda, capim) |
   | **Quebrar** | Pedra | 1º scan concluído de qualquer criatura de Pedra | quebra o que está rachado (rocha, muro velho, pilastra) |
   | **Soprar** | Tempestade | 1º scan concluído de qualquer criatura de Tempestade | empurra ar: abre névoa, gira cata-vento, espalha fogo e folhas |
   | **Molhar** | Maré | 1º scan concluído de qualquer criatura de Maré | joga água: enche poço, apaga fogo, faz brotar trepadeira |

2. **Aprender.** Ao concluir um scan, se o elemento principal da espécie ainda não tem chave, a chave é aprendida e o
   HUD anuncia ("Nova chave: Queimar"). Scans seguintes do mesmo elemento não mudam nada. A chave aprendida **nunca
   sai** e não ocupa vaga: não há equipar nem limite de 3.
3. **Usar e trocar.** LB / Q usa a **chave ativa** no ponto da mira (visor a 40% da altura, `camera-terceira-pessoa.md`;
   A2), com **alcance de 12 m** e recarga de **3 s** (os mesmos números do eco antigo). RB / roda do mouse passa para a
   próxima chave aprendida; no teclado, 1–4 escolhem direto. Sem chave aprendida, nada acontece e um som curto de "sem
   chave" toca.
4. **Sem movimento.** Nenhuma chave desloca o explorador. Subir, atravessar e descer se resolvem com o movimento normal
   (`movimento-do-explorador.md`) e com o que as chaves fazem no **cenário** (rampa de pilastra quebrada, plataforma
   que boia, tronco que cai).
5. **Sem dano.** A chave não fere criaturas (o motivo é o do eco antigo: nada de enfraquecer uma criatura para um scan
   barato).
6. **Estímulo** (A3): usar uma chave emite **um** estímulo do tipo **elemento**, com origem no **ponto da chave**; é
   provocação forte a até ~3 m de uma criatura. Abrir um bloqueio não emite um segundo estímulo. A dona do contrato é
   `provocacao-e-estimulos.md`.
7. **Chave errada**: a chave acontece mesmo assim (recarga de 3 s), nada abre e o bloqueio mostra o verbo certo por
   2 s.

**Bloqueios** (fecham passagens; uma chave cada, sem alternativa)

8. | Bloqueio | Chave | Resultado | Persistência |
   |---|---|---|---|
   | Espinheiro seco | Queimar | queima; passagem livre (o capim em volta pega fogo, R13) | permanente |
   | Rocha rachada | Quebrar | explode; passagem livre | permanente |
   | Névoa densa | Soprar | abre por 30 s | temporária |
   | Corrente de vento | Soprar | o vento para de vez; a porta fica livre | permanente |

   **Sem alternativas** (antes, o espinheiro aceitava quebrar ×2): uma chave por bloqueio deixa a pergunta "o que abre
   isto?" com uma resposta só.

**Peças de puzzle** (não fecham nada sozinhas: mudam o cenário para o explorador alcançar um lugar)

9. | Peça | Chave | O que acontece | Persistência |
   |---|---|---|---|
   | Pilastra rachada | Quebrar | tomba e vira **rampa** até uma borda, ou **ponte** sobre um vão | permanente |
   | Tronco preso por corda | Queimar | a corda queima e o tronco cai sobre o vão, virando ponte | permanente |
   | Poço seco | Molhar | enche; a **plataforma** ao lado dele sobe até a borda. Vazia por 6 s, desce; Molhar de novo a ergue (playtest de 2026-12-22: quem caía não voltava) | temporária |
   | Cata-vento | Soprar | gira e aciona um mecanismo ligado a ele (comporta, elevador de cesto) | permanente |
   | Fogo no caminho (braseiro, lava rasa apagável) | Molhar | apaga; o chão fica passável | permanente |
   | Trepadeira seca | Molhar | brota e vira escada até uma borda | permanente |

   **No protótipo (2026-12-20)** existem a pilastra, o tronco e o poço; cata-vento, braseiro e trepadeira são as
   próximas peças, quando um puzzle pedir.
10. **Combos** (um ou dois por região, nunca no caminho obrigatório do MVP):
    - **Vapor**: Molhar sobre um braseiro aceso solta uma coluna de vapor por 6 s que ergue o explorador até 5 m.
    - **Fogo espalhado**: Soprar sobre um fogo aceso o empurra 6 m na direção do sopro; queima o que for seco nesse
      caminho (vários espinheiros de uma vez, uma corda fora de alcance).

**Persistência e pistas**

11. **Persistência** (decisão de 2026-11-15, mantida): o que abre de vez fica assim para sempre (salvo em
    `EstadoJogo.bloqueios_abertos` com id único no mundo, na hora em que abre). A névoa (30 s), o vapor (6 s) e a
    plataforma do poço (6 s vazia) são temporários. O capim queimado em volta e as armadilhas naturais de uso único voltam quando a região recarrega (R13,
    A3).
12. **Pistas**: todo bloqueio e toda peça tem a **marca dourada** de acionável e um visual que diz o material (seco,
    rachado, vazio, emperrado). Mirando (até 15 m), aparece o **verbo** que serve ("Queimar"); verde se a chave já foi
    aprendida, branco se ainda não. Se a chave ativa não é a certa mas foi aprendida, o HUD mostra qual trocar.

**Regras de desenho** (para o level design; evitam travar o jogador)

13. **Caminho obrigatório resolvível**: todo bloqueio ou peça no caminho principal pede uma chave cujo elemento tem
    criatura escaneável **antes** dele, na mesma região ou numa anterior.
14. **Sem beco sem saída**: nenhuma peça de mão única (rampa que só desce, tronco que só cai para um lado) leva a uma
    área sem saída com as chaves que o jogador já pode ter.
15. **Opcional = recompensa**: bloqueios e peças fora do caminho principal levam a segredos; podem pedir chaves de
    regiões posteriores (revisitar).
16. **Nada se vence sem a chave** (regra 10a antiga, mantida): bloqueio de passagem fica numa abertura fechada por cima
    (arco, verga ou pedra entalada até o topo dos paredões); paredões ≥ 5,5 m; vãos que pedem peça ≥ 5 m (o pulo
    correndo cruza ~4,5 m); bordas que pedem peça ≥ 1,8 m acima do que se sobe sem nada (1,2 m no protótipo).
17. **Puzzle curto**: no máximo **2 passos** por puzzle no caminho principal (ex.: queimar a corda e atravessar o
    tronco); combos e 3+ passos só em segredos.
18. **Progressão por região**: cada região de facção tem criaturas do seu elemento; a chave dela abre o caminho da
    região seguinte. O Bosque (Terra de todos) mistura elementos e ensina a primeira chave.
19. **MVP**: a Grota Velha tem **1 bloqueio obrigatório** (espinheiro seco, Queimar) e **2 opcionais** (Rocha do Atalho,
    Quebrar; Pilastra do Mirante, Quebrar — tomba e vira rampa até o mirante).

**Criaturas e bloqueios**

20. Criaturas selvagens usam habilidades no mundo (`ia-de-criatura.md`): a habilidade de uma criatura aplica a chave
    do **elemento dela** num raio igual ao da habilidade (mínimo 1 m). Uma criatura de Brasa pode queimar um
    espinheiro sozinha; o resultado vale igual e persiste. Isso também ensina o que a chave faz. Abrir assim **não
    emite estímulo** (A5).

### States and Transitions

| Elemento | Estados | Transições |
|---|---|---|
| Chave | Não aprendida → Aprendida | 1º scan concluído do elemento |
| Bloqueio ou peça permanente | Fechado → Aberto | chave certa aplicada (pelo explorador ou por uma criatura) |
| Névoa | Densa → Aberta (30 s) → Densa | Soprar; fim dos 30 s |
| Vapor (combo) | — → Subindo (6 s) → — | Molhar em braseiro aceso; fim dos 6 s |

### Interactions with Other Systems

| Sistema | Direção | Dados |
|---|---|---|
| Scan por observação | Scan → Travessia | elemento principal da espécie escaneada (aprende a chave) |
| Habilidades inatas | ↔ Travessia | a habilidade de uma criatura selvagem aplica a chave do elemento dela no mundo (regra 20) |
| Movimento do explorador | ↔ Travessia | pulo/escalada, quedas, capim em chamas (10 de Fôlego/s, R13); o vapor ergue o explorador |
| Câmera | → Travessia | mira (visor a 40% da altura, A2) |
| Provocação | Travessia → Provocação | 1 estímulo `elemento` por uso de chave, no ponto da chave (A3) |
| IA de criatura | → Travessia | criaturas abrem bloqueios com a chave do elemento delas (regra 20) |
| Percepção e furtividade | ← Travessia | capim em chamas ou queimado e névoa aberta não escondem (R13) |
| Fluxo de cenas / Save | ↔ Travessia | chaves aprendidas e bloqueios abertos |
| Progressão de regiões (Alpha) | Travessia → Progressão | regiões alcançáveis com cada conjunto de chaves |
| HUD de exploração | Travessia → HUD | chave ativa (verbo e ícone), verbo do bloqueio mirado (verde/branco), aviso de chave nova |

## Formulas

The **alcance_travessia** rule is defined as:

`peca_valida = medida_do_obstaculo ≤ alcance_da_peca` e `medida_do_obstaculo > alcance_sem_chave`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| alcance_da_peca | float (m) | rampa de pilastra 2–5 (altura); ponte de pilastra ou tronco 4–8 (vão); plataforma do poço 2–4 (altura); vapor 5 (altura) | data file (peça) | o que a peça resolve |
| medida_do_obstaculo | float (m) | — | data file (cenário) | largura do vão, altura da borda |
| alcance_sem_chave | float (m) | borda 1,8 (1,2 no protótipo); vão 4,5 | `movimento-do-explorador.md` | o que se vence sem chave (regra 16) |

**Output Range:** verdadeiro/falso por peça — checagem de dados para o level design.
**Example:** borda de 3,5 m com pilastra de 4 m: válida (3,5 ≤ 4 e 3,5 > 1,8). Borda de 1,5 m: inválida (se sobe sem
chave, a peça sobra).

> **Lente de sistemas (lean):** a regra de alcance garante contra travamento por medida; as regras 13 e 18 garantem
> por progressão. Recarga (3 s), alcance (12 m), névoa (30 s) e vapor (6 s) são os únicos números.

## Edge Cases

- **If o jogador concluir o scan de uma criatura de um elemento que já tem chave**: nada muda; sem aviso.
- **If a espécie escaneada tiver dois elementos**: vale o **principal** (`elemento_principal`). O secundário não ensina.
- **If o jogador usar a chave errada num bloqueio**: a chave acontece (recarga de 3 s), nada abre e o verbo certo
  aparece por 2 s.
- **If o jogador mirar um bloqueio cuja chave ainda não aprendeu**: o verbo aparece em branco; usar qualquer chave nele
  não abre nada.
- **If uma criatura queimar o espinheiro antes do jogador**: o caminho abre e persiste (regra 20).
- **If o jogador sair da região com a névoa aberta**: ao voltar, está densa de novo.
- **If o vapor acabar com o explorador no ar**: ele cai; dano de queda só acima de 5 m (o vapor ergue até 5 m: sem dano).
- **If um bloqueio for aberto e o jogador for derrotado em seguida**: continua aberto (salvo na hora em que abre).
- **If a chave usada não alcançar o alvo (> 12 m)**: o efeito acontece no limite do alcance; nada abre.
- **If o explorador queimar um espinheiro com capim em volta**: o capim pega fogo, tira 10 de Fôlego/s de quem está
  dentro e não esconde (R13).
- **If chover sobre um fogo aceso**: apaga em 5 s (A3); o que já abriu continua aberto.
- **If a pilastra tombar com o explorador no caminho**: ela para antes de encostar nele (sem dano, sem prender).
- **If o tronco ou a pilastra já tiverem caído e o jogador voltar à região**: continuam caídos (permanente).

## Dependencies

- **Depende de**: Movimento do explorador (dura), Scan por observação (dura: o scan concluído ensina a chave),
  Habilidades inatas (elemento da criatura; criaturas selvagens aplicam a chave do elemento).
- **Dependem deste**: Progressão de regiões (Alpha, dura), Onboarding (VS: o primeiro bloqueio ensina a chave).
  **Usa este**: HUD de exploração.
- **Usa**: Câmera (mira), Provocação (estímulo, A3), IA de criatura (R13), Fluxo/Save (persistência).
- **Bidirecionalidade** (A1): `poderes-assinatura.md`, `scan-por-observacao.md` e `movimento-do-explorador.md` citam a
  Travessia; `hud-exploracao.md` a lista como fonte da chave ativa e do verbo do bloqueio.

## Tuning Knobs

| Knob | Valor | Faixa segura | O que muda |
|---|---|---|---|
| alcance_chave | 12 m | 8–15 | de quão longe se resolve um bloqueio |
| recarga_chave | 3 s | 1–5 | ritmo de tentativa e erro nos puzzles |
| duracao_nevoa | 30 s | 15–60 | tempo para atravessar a névoa aberta |
| duracao_vapor | 6 s | 4–10 | janela do combo de vapor |
| altura_vapor | 5 m | 3–6 | bordas que o vapor alcança |
| distancia_fogo_soprado | 6 m | 4–10 | alcance do combo de fogo espalhado |

## Visual/Audio Requirements

> `art-director` não consultado — Lean mode. Revisar manualmente antes da produção.

- Cada bloqueio e peça é legível de longe pelo **material** (seco e marrom, rachado com brilho nas fendas, vazio,
  emperrado) e pela **marca dourada**.
- Abrir tem um momento forte (fogo se espalhando, rocha explodindo, água subindo, pilastra tombando) e som próprio.
- A chave no mundo sai com o visual do elemento (projeção "fantasmagórica" do scanner): chama, estilhaço de pedra,
  rajada, jato d'água.
- Ícones das 4 chaves: chama, martelo, vento, gota. Os mesmos no HUD e sobre o bloqueio.

## Game Feel

- Abrir deve dar **"agora eu posso"**: o efeito responde em menos de 0,5 s e o caminho fica claramente livre.
- O verbo verde ao mirar transforma o bloqueio numa pergunta respondível.
- Aprender uma chave é um momento: anúncio curto no HUD ("Nova chave: Queimar") com o ícone, uma vez por elemento.

## UI Requirements

- **HUD (direção B, aprovada em 2026-12-20)**: no canto inferior direito, **só a chave ativa**: círculo com o ícone
  do elemento e o verbo ao lado ("Queimar"); embaixo, "Q usar" e "rodinha trocar" (glifos do dispositivo). Sem os
  pontinhos das outras chaves, sem formato de carta, sem nome de habilidade.
- Verbo sobre o bloqueio mirado (verde/branco) e, se a chave ativa não serve mas outra aprendida serve, "troque para
  Queimar".
- Anúncio de chave nova ao concluir o scan.

> **📌 UX Flag — Travessia e bloqueios**: atualizar `design/ux/hud-regiao-conceitos.md` (direção F + H) com a direção B
> antes de implementar.

## Cross-References

| Documento | O que referencia |
|---|---|
| `design/gdd/poderes-assinatura.md` | Elemento das habilidades; criatura selvagem aplica a chave do elemento; fim dos ecos por habilidade |
| `design/gdd/scan-por-observacao.md` | Scan concluído ensina a chave do elemento principal |
| `design/gdd/movimento-do-explorador.md` | Pulo/escalada, quedas, capim em chamas; fim do planar |
| `design/gdd/fluxo-de-cenas.md` | Persistência de caminhos abertos |
| `design/gdd/provocacao-e-estimulos.md` | Estímulo da chave (A3); armadilhas de uso único (A3) |
| `design/gdd/ia-de-criatura.md` | Criaturas aplicam a chave do elemento no mundo (R13) |
| `design/gdd/percepcao-e-furtividade.md` | Capim em chamas ou queimado e névoa aberta não escondem (R13) |
| `design/gdd/camera-terceira-pessoa.md` | Visor a 40% da altura (A2) |
| `design/conteudo/mundo-de-teralume.md` | Segredos e bloqueios colocados (precisam migrar para as 4 chaves) |
| `design/gdd/gdd-cross-review-2026-11-15.md` | Resoluções R13, A1, A2, A3, A5 |

## Acceptance Criteria

> 1–9 e 12–13 automatizáveis; 10–11 playtest.

1. **GIVEN** nenhuma chave aprendida, **WHEN** o jogador conclui o scan de uma criatura de Brasa, **THEN** aprende
   Queimar e o HUD anuncia "Nova chave: Queimar".
2. **GIVEN** Queimar aprendida, **WHEN** conclui o scan de outra criatura de Brasa, **THEN** nada muda e nada é anunciado.
3. **GIVEN** um espinheiro seco, **WHEN** o explorador usa Queimar mirando nele a até 12 m, **THEN** ele queima e a
   passagem abre.
4. **GIVEN** uma rocha rachada, **WHEN** o explorador usa Queimar nela, **THEN** nada abre e o verbo "Quebrar" aparece
   por 2 s.
5. **GIVEN** uma pilastra rachada ao pé de uma borda de 3,5 m, **WHEN** o explorador usa Quebrar nela, **THEN** ela
   tomba como rampa e o explorador sobe andando.
6. **GIVEN** um poço seco, **WHEN** o explorador usa Molhar nele, **THEN** a plataforma sobe até a borda e espera enquanto há alguém nela; vazia por 6 s, desce, e outro Molhar a ergue de novo.
7. **GIVEN** um espinheiro queimado, **WHEN** o jogador vai ao Salão e volta, **THEN** continua queimado.
8. **GIVEN** o jogador mirando um bloqueio, **WHEN** a chave dele foi aprendida, **THEN** o verbo aparece verde; senão,
   branco.
9. **GIVEN** os dados de uma região, **WHEN** a validação de alcance roda, **THEN** toda peça resolve sua medida e
   nenhuma sobra (a medida passa do que se vence sem chave).
10. **GIVEN** um jogador novo na Grota, **WHEN** chega ao espinheiro obrigatório, **THEN** uma criatura de Brasa já está
    escaneável antes dele.
11. **(puzzle) GIVEN** um jogador que nunca viu o tronco preso por corda, **WHEN** tem Queimar, **THEN** resolve o vão em
    até 1 min sem dica escrita.
12. **(A3) GIVEN** um espinheiro, **WHEN** o explorador o abre com Queimar, **THEN** sai exatamente 1 estímulo
    `elemento`, com origem no ponto da chave.
13. **(16) GIVEN** um bloqueio de passagem fechado, **WHEN** o explorador tenta passar só pulando e correndo,
    **THEN** não passa.

## Removido nesta revisão (2026-12-20)

| O que saiu | Por quê | O que ocupa o lugar |
|---|---|---|
| Ecos por habilidade (até 3 equipados, roda de ecos) | o jogador decorava habilidade × efeito | 4 chaves por elemento, todas sempre disponíveis |
| Efeitos de movimento: investir, saltar alto, planar, ponte | apareciam "do nada", sem ligação clara com a criatura | peças de puzzle no cenário (rampa, tronco, plataforma, vapor) |
| Erguer (pilar) | quinto efeito de terreno, sobreposto a Quebrar no elemento Pedra | pilastra rachada (Quebrar) |
| Encharcar e Incendiar (nomes) | — | Molhar e Queimar (verbos mais diretos) |
| Borda alta, vão e água funda como bloqueios de eco | dependiam dos efeitos de movimento | viram medidas que peças resolvem (regra 9) |
| Alternativas (espinheiro com quebrar ×2) | duas respostas para a mesma pergunta | uma chave por bloqueio |
| "Só do chão firme" e alturas do salto alto | não há mais salto alto nem investida | regra 16 (nada se vence sem a chave) |

## Open Questions

| Pergunta | Dono | Resolver até |
|---|---|---|
| ~~O Bosque ensina qual chave primeiro?~~ **Decidido com o William, 2026-12-20**: as duas. O Fumarel (Brasa) e o Craguil (Pedra) vivem antes da Grota; o jogador pode aprender Queimar e Quebrar em qualquer ordem, e o espinheiro obrigatório pede Queimar | — | — |
| ~~Habilidades da Rede ensinam chave?~~ **Decidido com o William, 2026-12-20**: não. Só o scan concluído de uma criatura ensina | — | — |
| Segredos de `mundo-de-teralume.md` que usavam saltar alto, investir e ponte: redesenhar cada um como peça | level design | Vertical Slice |
| Ferramenta de validação de alcance (script no editor) | tools-programmer | Vertical Slice |
| Bloqueios que se refazem podem voltar como variante de região? | William | Alpha |
| ~~Onde fica o bloqueio obrigatório num mundo aberto?~~ **Decidido, 2026-12-12**: Grota Velha (Bosque, centro (−26, 28)), anel de paredões de 5,5 m com duas bocas; o Mirante passa a ser uma pilastra rachada (regra 19) | — | — |
| ~~Como a malha de navegação sabe que o bloqueio abriu?~~ **Decidido, 2026-12-12**: `NavigationLink3D` por bloqueio, ligado quando ele abre | — | — |
| ~~Persistência: por região ou global?~~ **Decidido, 2026-12-12**: `EstadoJogo.bloqueios_abertos`, id único no mundo, gravado na hora | — | — |
