# Travessia e bloqueios

> **Status**: Designed (aguardando `/design-review`) · **Implementado no protótipo (2026-12-12)**: catálogo, ecos, Grota Velha (MVP)
> **Revisão cruzada**: resoluções de `gdd-cross-review-2026-11-15.md` aplicadas (códigos citados no texto).
> **Author**: William + Claude (`/design-system`)
> **Last Updated**: 2026-11-15
> **Last Verified**: 2026-11-15
> **Implements Pillar**: Kit Multiuso (a habilidade escaneada é a chave); O Lugar Luta Junto
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

As regiões têm **bloqueios**, obstáculos que só um uso de terreno ou de movimento de um **eco** abre: espinheiro
seco (fogo), rocha rachada (quebrar), poço seco (água), borda alta (salto ou pilar), névoa (vento), vão (investida)
e água funda (ponte). Escanear uma criatura é o que dá ao jogador a chave para o próximo caminho.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: `Movimento do explorador, Habilidades inatas`

## Overview

Travessia é o que faz o scan abrir o mundo: o jogador escaneia uma criatura, registra as habilidades dela, equipa uma
delas como **eco** no scanner e usa o **uso de terreno ou de movimento** dessa habilidade para passar onde antes não
passava. Os bloqueios são marcados em dourado e, ao mirar, mostram o ícone do efeito que os abre; alguns aceitam
dois efeitos diferentes. O que é aberto fica aberto (exceto efeitos temporários, como a ponte). Este sistema define
o catálogo de bloqueios, as regras de abertura, a persistência e as regras de desenho que impedem o jogador de ficar
preso. A disposição concreta nas regiões é trabalho de level design.

## Detailed Design

### Core Rules

**Catálogo** (cada bloqueio é um elemento de cenário com tipo, tamanho e os efeitos que o abrem)

1. | Bloqueio | Abre com | Alternativa | Resultado | Persistência |
   |---|---|---|---|---|
   | Espinheiro seco | incendiar | quebrar (mais lento: 2 usos) | passagem livre; espinho queimado (o capim queimado em volta é vegetação e volta ao recarregar a região, R13) | permanente |
   | Rocha rachada | quebrar | — | passagem livre | permanente |
   | Poço seco | encharcar | — | o poço enche e vira plataforma flutuante (alcança uma borda) | permanente |
   | Borda alta (2–4 m) | saltar_alto | erguer (pilar de 2 m como degrau) | o explorador sobe | — (efeito no explorador / pilar temporário) |
   | Névoa densa / corrente de vento | soprar | — | a névoa abre por 30 s, ou o vento para | névoa: temporária (volta em 30 s); vento: permanente |
   | Vão (até 5,5 m) | investir | ponte | o explorador atravessa | — (efeito no explorador / ponte temporária) |
   | Água funda (até 8 m) | ponte | — | passarela por 8 s | temporária |

2. **Alternativas** (decisão de 2026-11-15): alguns bloqueios aceitam **dois** efeitos (tabela acima). A alternativa
   pode ser mais cara (ex.: quebrar espinheiro pede 2 usos).
3. **Abrir**: o explorador mira o bloqueio (visor no centro horizontal, a 40% da altura, `camera-terceira-pessoa.md`;
   A2) e usa o eco ativo (LB / Q; `poderes-assinatura.md`). O efeito acontece no ponto da mira dentro do alcance do
   eco (12 m, valor definido em `poderes-assinatura.md`; A3). Se o efeito não serve para aquele bloqueio, o eco
   acontece mesmo assim (recarga de 3 s), nada abre e o jogo mostra o ícone do efeito certo.
   - **Estímulo** (A3): abrir um bloqueio com um eco emite **só o estímulo do eco**: um único estímulo, do tipo
     **elemento**, com origem no **ponto do eco** (não no explorador). O bloqueio não emite um segundo estímulo. A dona
     do contrato de estímulos é `provocacao-e-estimulos.md`.
4. **Efeitos de movimento** (saltar_alto, investir, planar) agem **no explorador**: o eco é usado na direção da mira e
   desloca o explorador; não há "abrir" — o bloqueio continua lá e só é atravessado.
   - **Só do chão firme** (playtest de 2026-12-13): um eco de **saltar_alto** ou de **investir** só sai com os pés no
     chão, e não em cima de uma estrutura de eco (ponte ou pilar). No ar ou em cima de uma estrutura, o eco inteiro não
     sai (nem o uso de terreno), a recarga não começa e o jogo avisa "Este eco só sai com os pés no chão". Motivo:
     pular e usar o salto alto no ar somava as alturas (1,2 + 4,35 m) e passava por cima dos paredões; pular e avançar
     no ar alcançava a ilhota. Planar continua valendo no ar (é para isso que serve).
5. **Persistência** (decisão de 2026-11-15): espinheiro queimado, rocha quebrada, poço cheio e vento parado ficam
   assim para sempre (salvos com a região, `fluxo-de-cenas.md` regra 10). Ponte (8 s), pilar erguido (8 s) e névoa
   aberta (30 s, valor definido em `poderes-assinatura.md`; A3) são temporários. **Voltam quando a região é
   recarregada**: o capim queimado em volta de um bloqueio, que é vegetação e não bloqueio (R13), e as armadilhas
   naturais de uso único (A3, `provocacao-e-estimulos.md`). Só os caminhos abertos persistem.
6. **Pistas** (decisão de 2026-11-15): todo bloqueio tem a **marca dourada** de acionável. Mirando nele (até 15 m),
   aparece o **ícone do(s) efeito(s)** que o abrem; o ícone fica **verde** se um dos ecos equipados serve e **branco**
   se nenhum serve ainda.

**Regras de desenho** (para o level design; evitam travar o jogador)

7. **Caminho obrigatório resolvível**: todo bloqueio no caminho principal exige um efeito cuja criatura dona está
   **antes** dele, na mesma região ou numa anterior, e é escaneável naquele ponto.
8. **Sem beco sem saída**: nenhum bloqueio de mão única (ex.: descer por um vão sem volta) leva a uma área de onde
   não se volta sem um eco que o jogador ainda não pode ter. Toda área tem saída com os ecos exigidos para entrar.
9. **Opcional = recompensa**: bloqueios fora do caminho principal levam a segredos (cenário escaneável, criatura rara,
   item); podem exigir efeitos de criaturas de regiões posteriores (revisitar).
10. **Medidas**: obstáculos respeitam os alcances de `poderes-assinatura.md` (vão ≤ 5,5 m para investir, borda ≤ 4 m
    para saltar_alto, água ≤ 8 m para ponte, borda ≤ 1,2 m sem eco no protótipo). Nenhum bloqueio exige mais.
10a. **Alturas e vãos mínimos** (playtest de 2026-12-13: o salto alto passava por cima do espinheiro da Grota). O
    contrário da regra 10: nenhum bloqueio se vence **sem** o efeito dele.
    - **Bloqueio de passagem** (espinheiro, rocha, névoa, vento) fica numa abertura fechada por cima: um arco, verga ou
      pedra entalada vai da altura do bloqueio (3,2–3,6 m) até o topo dos paredões. O salto alto bate no arco.
    - **Paredões e muros** em volta de uma área fechada ficam ≥ 5,5 m acima do chão mais alto a até 4 m deles (salto
      alto: 4,35 m medidos; o avanço dele no alto é de ~3,4 m).
    - **Vão** que pede eco é mais largo que o pulo correndo com folga: ≥ 5 m (o pulo correndo cruza ~4,5 m contando o
      corpo).
    - **Água** que pede ponte: a margem de chegada fica ≥ 0,8 m mais alta que a de saída. O avanço é reto e para no
      degrau; da ponte se sobe pulando (1,2 m).
    - Verificado por simulação (`tests/integration/travessia/atalhos_teralume_test.gd`): o salto alto contra cada
      bloqueio de passagem termina do lado de fora.
11. **MVP**: o bosque tem **1 bloqueio obrigatório** (espinheiro seco, aberto pelo incendiar de uma criatura do MVP) e
    **2 opcionais** (game-concept, MVP item 4).

**Criaturas e bloqueios**

12. Criaturas selvagens também usam habilidades no mundo (`ia-de-criatura.md`): uma criatura de Brasa pode **queimar um
    espinheiro** sozinha. A habilidade de uma criatura selvagem **aplica o uso de terreno no mundo**, como na luta (R13). O
    resultado vale igual (o caminho abre e persiste). Isso é desejado: observar a criatura também ensina o que a habilidade
    faz. Abrir assim **não emite estímulo**: habilidades de criaturas não são estímulos para outras criaturas no MVP (A5).

### States and Transitions

| Bloqueio | Estados | Transições |
|---|---|---|
| Permanente (espinheiro, rocha, poço, vento) | Fechado → Aberto | efeito certo aplicado (ou 2 usos da alternativa cara) |
| Névoa | Densa → Aberta (30 s) → Densa | soprar; fim dos 30 s |
| Temporário criado (ponte, pilar) | Ausente → Presente (8 s) → Ausente | eco usado; fim dos 8 s |

### Interactions with Other Systems

| Sistema | Direção | Dados |
|---|---|---|
| Habilidades inatas | → Travessia | efeito de terreno/movimento do eco, ponto da mira, alcance |
| Movimento do explorador | ↔ Travessia | escalada ≤ 1,8 m, água funda, quedas; os efeitos de movimento deslocam o explorador; capim em chamas tira 10 de Fôlego/s (R13) |
| Câmera | → Travessia | mira (visor a 40% da altura, A2) para mostrar o ícone do bloqueio |
| Provocação | Travessia → Provocação | abrir com um eco emite só o estímulo do eco: 1, tipo elemento, no ponto do eco (A3); criatura que abre não emite (A5) |
| IA de criatura | → Travessia | criaturas também podem abrir bloqueios com suas habilidades (uso de terreno no mundo, R13) |
| Percepção e furtividade | ← Travessia | capim em chamas ou queimado e névoa aberta não escondem (R13) |
| Fluxo de cenas / Save | ↔ Travessia | estado permanente dos bloqueios por região |
| Progressão de regiões (Alpha) | Travessia → Progressão | quais regiões são alcançáveis com quais ecos |
| HUD de exploração | Travessia → HUD | ícone do efeito (verde/branco) ao mirar |

## Formulas

The **alcance_travessia** rule is defined as:

`bloqueio_valido = medida_do_obstaculo ≤ alcance_do_efeito` para cada efeito que o abre

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| alcance_do_efeito | float (m) | investir 5,5; saltar_alto 4; ponte 8; erguer 2 (altura) | data file (`poderes-assinatura.md`) | o que cada efeito alcança |
| medida_do_obstaculo | float (m) | — | data file (cenário) | largura do vão, altura da borda, largura da água |
| escalada_sem_eco | float (m) | 1,8 (GDD); 1,2 no protótipo, que ainda não tem escalada e usa o pulo | data file (`movimento-do-explorador.md`) | o que se sobe sem eco |

**Output Range:** verdadeiro/falso por bloqueio — uma checagem de dados (ferramenta de validação do level design).
**Example:** borda de 3,5 m: saltar_alto (4) serve; erguer (pilar 2 m + escalada 1,8 = 3,8 m) também serve; sem eco, não.

---

The **custo_alternativa** rule is defined as:

`usos_necessarios = 1 para o efeito principal; n_alt para a alternativa`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| n_alt | int | 1–3 | data file (bloqueio) | usos do efeito alternativo (espinheiro com quebrar: 2) |

**Output Range:** com recarga de eco de 3 s, uma alternativa de 2 usos custa ~3 s a mais.
**Example:** espinheiro com quebrar → 2 usos, ~3 s.

> **Lente de sistemas (lean, Section D):** limites conferidos. A regra de alcance é a garantia contra travamento por
> medida; a regra 7 é a garantia por progressão. Nenhum laço numérico.

## Edge Cases

- **If o jogador usar o eco errado num bloqueio**: o eco acontece (recarga de 3 s), nada abre e o ícone do efeito
  certo aparece por 2 s.
- **If a ponte sumir com o explorador em cima**: ele cai na água funda e volta à borda mais próxima, sem dano
  (`movimento-do-explorador.md`).
- **If o pilar erguido sumir com o explorador em cima**: ele cai; dano de queda só acima de 5 m (pilar tem 2 m: sem dano).
- **If uma criatura queimar o espinheiro antes do jogador**: o caminho abre e persiste normalmente (regra 12).
- **If o jogador sair da região com a névoa aberta**: ao voltar, a névoa está densa de novo (temporária).
- **If um bloqueio permanente for aberto e o jogador for derrotado em seguida**: continua aberto (persistência por
  região não depende de chegar a um Portal; é salva ao descarregar a região).
- **If o eco usado não alcançar o bloqueio (> 12 m)**: o efeito acontece no limite do alcance; o bloqueio não abre.
- **If o explorador incendiar um espinheiro com capim em volta**: o capim pega fogo. Capim em chamas é perigo do
  ambiente e tira **10 de Fôlego por segundo** de quem está dentro; em chamas ou queimado, **não esconde** (R13;
  `movimento-do-explorador.md`, `percepcao-e-furtividade.md`).
- **If a região for recarregada depois de um incêndio**: o espinheiro continua aberto (é bloqueio, persiste); o capim
  queimado em volta voltou (é vegetação, R13).
- **If uma armadilha natural de uso único já tiver disparado**: volta quando a região é recarregada (A3).
- **If o explorador abrir um bloqueio com um eco**: sai um só estímulo, o do eco (tipo elemento, no ponto do eco); o
  bloqueio não emite outro (A3).
- **If a névoa estiver aberta por um eco e o explorador estiver dentro dela**: a névoa aberta não esconde (R13).
- **If um bloqueio aceitar dois efeitos e o jogador usar um de cada** (ex.: 1 quebrar + 1 incendiar no espinheiro):
  o incendiar abre (efeito principal), independente do quebrar anterior.

## Dependencies

- **Depende de**: Movimento do explorador (dura), Habilidades inatas (dura).
- **Dependem deste**: Progressão de regiões (Alpha, dura), Onboarding (VS: o primeiro bloqueio ensina o eco).
  **Usa este**: HUD de exploração (ícones; A1).
- **Usa**: Câmera (mira no visor), Provocação (contrato de estímulo do eco, A3), IA de criatura (criaturas abrem
  bloqueios, R13), Fluxo/Save (persistência).
- **Bidirecionalidade** (A1): `poderes-assinatura.md` e `movimento-do-explorador.md` citam a Travessia;
  `hud-exploracao.md` a lista como fonte do ícone do bloqueio.

## Visual/Audio Requirements

> `art-director` não consultado — Lean mode. Revisar manualmente antes da produção.

- Cada bloqueio é legível de longe pelo **visual do material** (espinheiro seco marrom, rocha com rachaduras
  brilhando, poço vazio, névoa espessa) e pela **marca dourada**.
- Abrir tem um momento visual forte (fogo se espalhando, rocha explodindo, água subindo) e som próprio — é a
  recompensa de ter escaneado.
- Ícones de efeito (chama, martelo/rachadura, gota, seta para cima/pilar, redemoinho, seta de avanço, ponte).

📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:travessia-e-bloqueios` to produce per-asset visual descriptions, dimensions, and generation prompts from this section.

## Game Feel

- Abrir um caminho deve dar a sensação de **"agora eu posso"**: o efeito responde em menos de 0,5 s
  (`poderes-assinatura.md`) e o caminho fica claramente livre.
- O ícone verde ao mirar transforma o bloqueio numa pergunta respondível, não num muro.

## UI Requirements

- Ícone do(s) efeito(s) sobre o bloqueio ao mirar (verde/branco).
- No seletor de ecos, destacar o eco que serve para o bloqueio mirado.

> **📌 UX Flag — Travessia e bloqueios**: This system has UI requirements. In Phase 4
> (Pre-Production), run `/ux-design` to create a UX spec for each screen or
> HUD element this system contributes to **before** writing epics. Stories that
> reference UI should cite `design/ux/[screen].md`, not the GDD directly.

## Cross-References

| Documento | O que referencia |
|---|---|
| `design/gdd/poderes-assinatura.md` | Efeitos de terreno e movimento, alcances, ecos |
| `design/gdd/movimento-do-explorador.md` | Escalada 1,8 m, água funda, quedas, planar |
| `design/gdd/fluxo-de-cenas.md` | Persistência de caminhos abertos |
| `design/gdd/game-concept.md` | MVP: "uma habilidade multiuso que abre um caminho"; antipilar de mundo contínuo |
| `design/gdd/provocacao-e-estimulos.md` | Estímulo do eco (A3); armadilhas naturais de uso único (A3) |
| `design/gdd/ia-de-criatura.md` | Criaturas aplicam o uso de terreno no mundo (R13) |
| `design/gdd/percepcao-e-furtividade.md` | Capim em chamas ou queimado e névoa aberta não escondem (R13) |
| `design/gdd/camera-terceira-pessoa.md` | Visor a 40% da altura (A2) |
| `design/gdd/hud-exploracao.md` | Ícone do efeito no bloqueio |
| `design/gdd/gdd-cross-review-2026-11-15.md` | Resoluções R13, A1, A2, A3, A5 |

## Acceptance Criteria

> Lente de QA (lean, Section H) aplicada. 1–8 e 11–13 automatizáveis; 9–10 playtest.

1. **GIVEN** um espinheiro seco, **WHEN** o explorador usa um eco de incendiar mirando nele a até 12 m, **THEN** ele queima e a passagem abre.
2. **GIVEN** o mesmo espinheiro, **WHEN** o explorador usa quebrar uma vez, **THEN** não abre; **AND** com o segundo uso, abre.
3. **GIVEN** uma rocha rachada, **WHEN** o explorador usa incendiar nela, **THEN** nada abre e o ícone de "quebrar" aparece por 2 s.
4. **GIVEN** um espinheiro queimado, **WHEN** o jogador vai ao Salão e volta, **THEN** continua queimado.
5. **GIVEN** uma ponte criada sobre água funda, **WHEN** passam 8 s, **THEN** ela some.
6. **GIVEN** uma borda de 3,5 m, **WHEN** o explorador ergue um pilar e pula nele, **THEN** alcança o topo; com saltar_alto, também.
7. **GIVEN** o jogador mirando um bloqueio com um eco que serve equipado, **WHEN** o visor passa sobre ele, **THEN** o ícone do efeito aparece verde; sem eco que sirva, branco.
8. **GIVEN** os dados de uma região, **WHEN** a validação de alcance roda, **THEN** nenhum bloqueio exige mais que o alcance do seu efeito.
9. **GIVEN** o bosque do MVP, **WHEN** um jogador novo chega ao espinheiro obrigatório, **THEN** a criatura de Brasa que o abre já está escaneável antes dele.
10. **(interação) GIVEN** uma criatura de Brasa usando a Rajada perto de um espinheiro seco, **WHEN** o efeito acontece, **THEN** o espinheiro queima e o caminho abre como se fosse o jogador.
11. **(A3) GIVEN** um espinheiro seco, **WHEN** o explorador o abre com um eco de incendiar, **THEN** é emitido exatamente 1 estímulo, do tipo elemento, com origem no ponto do eco.
12. **(R13) GIVEN** um espinheiro queimado com capim queimado em volta, **WHEN** a região é recarregada, **THEN** o espinheiro continua aberto e o capim voltou.
13. **(A3) GIVEN** uma armadilha natural de uso único já disparada, **WHEN** a região é recarregada, **THEN** ela está pronta de novo.
14. **(10a) GIVEN** um bloqueio de passagem fechado (espinheiro, rocha, névoa ou vento), **WHEN** o explorador usa o salto alto colado na face de fora mirando além dele, **THEN** termina do lado de fora, no chão.
15. **(4) GIVEN** o explorador no ar (depois de um pulo), **WHEN** usa um eco de saltar_alto ou investir, **THEN** nada sai, a recarga continua em 0 e aparece o aviso "Este eco só sai com os pés no chão".
16. **(10a) GIVEN** o vão do andaime, **WHEN** o explorador corre e pula na beira, **THEN** cai no vão; **AND** com investir, cruza.
17. **(10a) GIVEN** o píer da ilhota, **WHEN** o explorador cria a ponte e anda por ela, **THEN** sobe na ilhota com um pulo no fim; **AND** com investir, não chega.

## Open Questions

| Pergunta | Dono | Resolver até |
|---|---|---|
| ~~Quais criaturas do MVP têm cada efeito (o bosque precisa de incendiar no caminho obrigatório)~~ **Decidido pelo Claude, 2026-12-12**: os usos das 30 habilidades inatas estão em `dados/poderes/*.tres` (`uso_terreno` + `efeito_movimento`; resumo em `poderes-assinatura.md`). No Bosque, o Fumarel dá incendiar (Garra Cinzenta) e saltar_alto (Bote na Fumaça); o Craguil dá quebrar (Abalo de Placas, Lasca Veloz) | — | — |
| Ferramenta de validação de alcance (script no editor) | tools-programmer | Vertical Slice |
| ~~Validação de alcance no MVP~~ **Decidido pelo Claude, 2026-12-12**: até a ferramenta do editor, a checagem é o teste de integração `tests/integration/travessia/grota_teralume_test.gd` (AC 8, `RegrasTravessia.bloqueio_valido`). Como o protótipo ainda não tem escalada, `escalada_sem_eco` vale o pulo (1,2 m): erguer alcança 2 + 1,2 = 3,2 m | — | — |
| Bloqueios que se refazem (descartado agora) podem voltar como variante de região? | William | Alpha |
| ~~Onde fica o bloqueio obrigatório num mundo aberto?~~ **Decidido pelo Claude, 2026-12-12**: Teralume é contínuo e não tem corredor único, então o MVP fica na **Grota Velha** (Bosque, a sudoeste da Clareira, centro (−26, 28)): um anel de paredões de 5,5 m com duas bocas. O **Espinheiro da Grota** (obrigatório) fecha a boca que olha para a Clareira (incendiar; ou quebrar ×2); a **Rocha do Atalho** (opcional, quebrar) fecha a boca do fundo e abre o atalho para o sudoeste; a **borda do Mirante** (opcional, rochedo de 3 m dentro da Grota: saltar_alto ou erguer) leva à vista dos cinco marcos. O Fumarel e o Craguil do Bosque vivem entre a Clareira e a Grota (regra 7). Sem beco sem saída: sai-se pela boca por onde se entrou; do mirante se desce pulando | — | — |
| ~~Como a malha de navegação sabe que o bloqueio abriu?~~ **Decidido pelo Claude, 2026-12-12**: o bloqueio fechado entra na malha pré-assada como buraco; cada bloqueio tem um `NavigationLink3D` entre os dois lados, ligado quando ele abre (sem reassar a malha na carga) | — | — |
| ~~Persistência: por região ou global?~~ **Decidido pelo Claude, 2026-12-12**: os permanentes abertos ficam em `EstadoJogo.bloqueios_abertos` com id único no mundo (ex.: `teralume:espinheiro_grota`), gravados na hora em que abrem (Edge Case da derrota); temporários não são gravados | — | — |
| ~~Eco com terreno e movimento ao mesmo tempo~~ **Decidido pelo Claude, 2026-12-12**: o terreno acontece no ponto do eco e o movimento no explorador; se o terreno já abriu (ou rachou) um bloqueio, o explorador não se desloca no mesmo uso (o eco fez o que o alvo pedia) | — | — |
| ~~Criatura selvagem abrindo bloqueio~~ **Decidido pelo Claude, 2026-12-12**: quando a habilidade da criatura executa, o uso de terreno vale num raio igual ao da habilidade (mínimo 1 m) em volta do ponto dela; sem estímulo (A5) | — | — |
| Capim em chamas (R13a/b), luz de 20 s, chuva apagando o fogo, poço, névoa, vento, vão e água funda colocados no mundo | Level design / próxima rodada | Vertical Slice |
