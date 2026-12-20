# Movimento do explorador

> **Status**: Designed (aguardando `/design-review`)
> **Revisão cruzada**: resoluções de `gdd-cross-review-2026-11-15.md` aplicadas (códigos citados no texto).
> **Author**: William + Claude (`/design-system`)
> **Last Updated**: 2026-11-15
> **Last Verified**: 2026-11-15
> **Implements Pillar**: O Lugar Luta Junto (penhascos, cavernas e água como rota e risco); Momento Capturado (aproximar-se sem assustar)
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

O explorador é o duelista a pé em Teralume: anda, corre, se agacha, pula e escala bordas baixas. Cada
modo de andar faz um nível de ruído que as criaturas percebem, e uma barra de **Fôlego** que regenera
mede quanto dano ele aguenta (ataques, armadilhas, perigos do ambiente e quedas) antes de ser derrotado
e voltar ao Portal.

> **Quick reference** — Layer: `Core` · Priority: `MVP` · Key deps: `Entrada e controle, Câmera em 3ª pessoa`

## Overview

Na exploração o jogador não controla a criatura: controla o **explorador**, a pessoa com o scanner. O
movimento dele é o meio de chegar perto das criaturas sem ser notado e de atravessar regiões com
cavernas, penhascos e água. Ele tem três ritmos (agachado, andar, correr), um pulo que também escala
bordas baixas e uma barra de Fôlego. O sistema não decide se uma criatura percebe o jogador (isso é da
Percepção), mas publica **quanto barulho** cada passo faz. Sem ele não existe aproximação furtiva, rota
pelo penhasco nem risco na exploração. O jogador sente esse sistema o tempo todo: é o controle direto
dele no mundo.

## Detailed Design

### Core Rules

1. **Três ritmos.** O explorador se move em **agachado**, **andar** ou **correr** (Formulas).
   - **Correr**: analógico esquerdo no fim do curso (≥ 0,9) ou **Shift** segurado no teclado.
   - **Agachar**: alterna com C / B (`entrada-e-controle.md`). Agachado tem prioridade: agachado e correndo ao mesmo tempo = agachado.
   - **Andar**: qualquer outro movimento.
2. **Velocidade analógica.** A velocidade é proporcional ao quanto o analógico está empurrado, até a velocidade do ritmo; no teclado, sempre a velocidade cheia do ritmo.
3. **Direção.** O movimento é relativo à câmera (`entrada-e-controle.md`, regra 3); o explorador vira para a direção em que anda, exceto no modo **Mirar**, em que ele fica de frente para a mira e anda de lado.
4. **Mirando.** Segurando Mirar, o explorador **não corre** (anda ou agacha) e se move a 60% do ritmo atual.
5. **Ruído.** Cada ritmo tem um nível de ruído e um raio (Formulas). O sistema publica, a cada passo, a posição, o nível e o raio; a **Percepção** decide quem ouve. Pulos e aterrissagens fazem um ruído pontual.
6. **Pulo.** O pulo tem altura fixa (1,2 m). Pular de frente para uma **borda de até 1,8 m** (a partir do pé) agarra e sobe a borda automaticamente, em 0,6 s. Bordas mais altas não são escaláveis sem uma habilidade (Travessia).
   > **Protótipo (2026-12-13):** a escalada ainda não existe; o que se sobe sem eco é o pulo, 1,2 m
   > (`AjustesTravessia.escalada_sem_eco`). Os segredos de Teralume foram medidos com 1,2 m. Quando a escalada entrar,
   > rever as alturas (`travessia-e-bloqueios.md`, regra 10a).
7. **Rampas.** Inclinações até 40° são andáveis; acima disso o explorador escorrega.
8. **Água.** Água **rasa** (até a cintura) reduz a velocidade a 60% e torna o ruído de qualquer ritmo um nível acima (agachado vira andar). Água **funda** é uma barreira no MVP: o explorador não entra (Travessia decide as habilidades que permitem passar).
9. **Fôlego.** O explorador tem **Fôlego 100**. Ele cai com:
   - ataques de criaturas: golpe **leve 15**, **médio 30**, **pesado 50**. A IA de criatura é a dona do multiplicador de dano: a criatura no auge causa ×1,2 (valor de `ia-de-criatura.md`; este GDD só cita, A3). A IA classifica cada golpe;
   - armadilhas (valor definido pelo cenário). As armadilhas naturais de uso único voltam quando a região é recarregada (A3);
   - perigos do ambiente: o **capim em chamas** tira **10 de Fôlego por segundo** de quem está dentro (R13); outros perigos têm valor definido pelo cenário;
   - quedas (Formulas).
   **Janela após golpe (A5)**: depois de receber um golpe, o explorador fica **1,0 s sem receber outro golpe**, de qualquer fonte (ataques e armadilhas), para que várias Territoriais não somem golpes. O dano contínuo de perigo (capim em chamas) e o dano de queda não são golpes: não abrem a janela e não são bloqueados por ela.
   Após **4 s** sem sofrer dano (de qualquer tipo), o Fôlego regenera **20 por segundo** até 100.
10. **Derrota.** Fôlego 0 = **derrota**: o explorador volta ao Salão pelo último Portal usado (`fluxo-de-cenas.md`). Um jogo novo registra o **Portal da região inicial** como "último Portal usado", então a derrota sempre tem destino (R10). O scan em andamento é perdido; cartas já obtidas não. Se o scan **termina no mesmo quadro** da derrota, a conclusão do scan tem prioridade e a carta fica com o jogador; o painel de carta nova aparece ao chegar ao Salão (R12, `scan-por-observacao.md`).
11. **Quedas.** Cair até 5 m não causa dano. Entre 5 m e 12 m tira Fôlego proporcional à altura; a partir de 12 m derrota (Formulas). Cair em água funda não causa dano (o explorador sai na borda mais próxima). (O eco **planar**, que anulava o dano, saiu em 2026-12-20: `travessia-e-bloqueios.md`, "Removido nesta revisão".)
12. **Durante ações.** Interagir, arremessar a provocação e escalar uma borda param o movimento enquanto duram; escanear não para o movimento (o Scan decide se o movimento atrapalha a leitura). Segurar Provocar para mirar o arco e cancelar com Interagir (E / X) seguem `provocacao-e-estimulos.md` (A2); só o arremesso (ao soltar) para o movimento.
13. **Capim e névoa** (R13). O capim em chamas, o capim queimado e a névoa aberta **não escondem**: o explorador dentro deles perde o "escondido" na hora (regra da Percepção; este sistema só publica a posição e a postura). O capim queimado volta quando a região é recarregada.

### States and Transitions

| Estado | Entra quando | Sai quando |
|---|---|---|
| Parado | Sem entrada de movimento | Entrada de movimento |
| Agachado | Alternar agachar | Alternar de novo; pular (levanta) |
| Andando | Movimento abaixo do limiar de correr | Correr; parar; agachar |
| Correndo | Analógico ≥ 0,9 ou Shift | Soltar; agachar; Mirar |
| No ar | Pular ou sair de uma borda | Tocar o chão (aplica dano de queda) |
| Escalando borda | Pular de frente para borda de até 1,8 m | Fim dos 0,6 s |
| Na água rasa | Entrar em água rasa | Sair dela |
| Derrotado | Fôlego chega a 0 | Fluxo de cenas leva ao Salão pelo último Portal usado (ou o Portal da região inicial, R10) |

A **janela após golpe** (1,0 s, A5) é um temporizador paralelo a esses estados, não um estado de movimento: o explorador continua se movendo normalmente.

### Interactions with Other Systems

| Sistema | Direção | Dados |
|---|---|---|
| Entrada e controle | Entrada → Movimento | vetor de movimento, correr (Shift / fim de curso), agachar, pular, interagir, provocar, mirar |
| Câmera em 3ª pessoa | Câmera → Movimento | frente e direita da câmera; modo Mirar |
| Percepção e furtividade | Movimento → Percepção | posição, ritmo, nível e raio de ruído por passo; agachado (silhueta baixa); a Percepção decide o "escondido" (capim em chamas, queimado e névoa aberta não escondem, R13) |
| Provocação e estímulos | Movimento → Provocação | posição e direção do arremesso; o arremesso para o movimento |
| Travessia e bloqueios | Travessia → Movimento | bordas escaláveis, água funda, caminhos abertos por habilidades |
| IA de criatura | IA → Movimento | golpes ao Fôlego (leve/médio/pesado; ×1,2 no auge, valor da IA, A3) |
| Cenário / Habilidades inatas | → Movimento | armadilhas; perigos do ambiente, incluindo o capim em chamas (10/s, R13), que a habilidade de uma criatura selvagem pode acender ao aplicar o uso de terreno no mundo (R13) |
| Fluxo de cenas | Movimento → Fluxo | derrota (Fôlego 0); o Fluxo leva ao último Portal usado (Portal da região inicial num jogo novo, R10) |
| Scan por observação | Scan ↔ Movimento | scan concluído no quadro da derrota tem prioridade (R12) |
| HUD de exploração | Movimento → HUD | Fôlego, ritmo atual (ícone de ruído) |

## Formulas

The **velocidade_explorador** formula is defined as:

`velocidade = v_ritmo × intensidade × (0,6 se mirando, senão 1) × (0,6 se água rasa, senão 1)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| v_ritmo | float (m/s) | agachado 1,0–2,5; andar 2,5–4,5; correr 5,0–7,5 | data file | velocidade do ritmo (proposta: 1,8 / 3,5 / 6,0) |
| intensidade | float | 0–1 | calculated | quanto o analógico está empurrado (teclado = 1) |

**Output Range:** 0 a 6,0 m/s com os valores propostos; mínimo útil ~0,4 m/s (agachado, mirando, na água).
**Example:** correndo com o analógico no fim → 6,0 m/s; agachado mirando → 1,8 × 0,6 = 1,08 m/s.
> Comparação: a criatura mais lenta da luta anda 5,6 m/s e a mais rápida 8,7 m/s (`atributos-e-estado.md`); correndo, o explorador fica perto das criaturas lentas.

---

The **raio_ruido** formula is defined as:

`raio_ruido = raio_base × nivel_ruido(ritmo, agua_rasa)`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| raio_base | float (m) | 10–25 | data file | raio do ruído máximo (proposta 16) |
| nivel_ruido | float | 0–1 | data file | agachado 0,15; andar 0,45; correr 1,0; na água rasa sobe um nível (agachado → 0,45; andar → 1,0) |
| ruido_aterrissagem | float | 0–1 | data file | nível pontual ao tocar o chão (proposta 0,6; queda acima de 5 m: 1,0) |

**Output Range:** 2,4 m (agachado) a 16 m (correndo). Quem ouve é a Percepção, que pode reduzir o raio com clima (chuva) e cobertura.
**Example:** andando → 16 × 0,45 = 7,2 m; correndo na água rasa → 16 m.

---

The **dano_queda** formula is defined as:

`dano_queda = 0 se h < h_seguro; Folego_max × (h − h_seguro) / (h_fatal − h_seguro) se h_seguro ≤ h < h_fatal; Folego_max se h ≥ h_fatal`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| h | float (m) | 0–∞ | calculated | altura da queda (do ponto mais alto ao chão) |
| h_seguro | float (m) | 3–8 | data file | altura sem dano (proposta 5) |
| h_fatal | float (m) | 8–20 | data file | altura que derrota (proposta 12); precisa ser maior que h_seguro |
| Folego_max | float | 100 | constant | Fôlego cheio |

**Output Range:** 0 a 100. Com 5 e 12: cair 8,5 m tira 50.
**Example:** queda de 7 m → 100 × (7 − 5) / 7 ≈ 29 de Fôlego.

---

The **dano_ambiente** formula is defined as (R13):

`dano_ambiente = taxa_perigo × tempo_dentro`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| taxa_perigo | float (/s) | 0–50 | data file (cenário) | capim em chamas = 10 (R13) |
| tempo_dentro | float (s) | 0–∞ | calculated | tempo dentro do perigo |

**Output Range:** 0 a 100. Com o capim em chamas, Fôlego cheio zera em 10 s parado dentro do fogo.
**Example:** atravessar 1,5 s de capim em chamas → 15 de Fôlego; a espera de regeneração recomeça.

---

The **janela_pos_golpe** rule is defined as (A5):

`golpe aceito = tempo_desde_golpe ≥ janela_pos_golpe`; um golpe recusado não causa dano nem reinicia a janela

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| janela_pos_golpe | float (s) | 0,5–1,5 | data file | tempo sem receber outro golpe após um golpe (decidido 1,0, A5) |
| tempo_desde_golpe | float (s) | 0–∞ | calculated | tempo desde o último golpe aceito |

**Output Range:** no máximo 1 golpe por segundo, somando todas as fontes; com golpes pesados (50), o explorador aguenta pelo menos 1 s mesmo cercado.
**Example:** duas Territoriais acertam golpes médios com 0,4 s de diferença → só o primeiro (30) conta.

---

The **regeneracao_folego** formula is defined as:

`Folego(t) = min(Folego_max, Folego + taxa_regen × delta)` quando `tempo_desde_dano ≥ espera_regen`

**Variables:**
| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| taxa_regen | float (/s) | 5–50 | data file | regeneração por segundo (proposta 20) |
| espera_regen | float (s) | 2–8 | data file | tempo sem dano (golpe, perigo ou queda) antes de regenerar (proposta 4) |

**Output Range:** do 0 ao 100 em 5 s de regeneração (após os 4 s de espera): recuperação total em 9 s.
**Example:** com Fôlego 40, sem dano por 4 s → em mais 3 s chega a 100.

> **Lente de sistemas (lean, Section D):** limites conferidos. `h_fatal ≤ h_seguro` dividiria por zero → os dados exigem `h_fatal > h_seguro` (Edge Cases). Fôlego não tem laço de realimentação. Comparação com a luta registrada para o balanceamento de perseguição.

## Edge Cases

- **If os dados tiverem `h_fatal ≤ h_seguro`**: usa os padrões (5 e 12) e registra um aviso.
- **If o jogador correr agachado** (Shift com agachar ativo): fica agachado (regra 1).
- **If o jogador mirar enquanto corre**: para de correr e passa a andar a 60% (regra 4).
- **If uma queda começar dentro de uma escalada** (borda some, ex.: plataforma quebrada): a queda conta do ponto mais alto atingido.
- **If o explorador tomar dano durante a regeneração**: a regeneração para e a espera de 4 s recomeça.
- **If dois golpes chegarem no mesmo quadro** (ex.: duas criaturas): vale só o maior, e a janela de 1,0 s começa nesse quadro (A5). Dano contínuo de perigo e dano de queda do mesmo quadro somam a esse golpe; se a soma zera o Fôlego, é derrota.
- **If um golpe chegar durante a janela de 1,0 s**: é ignorado (sem dano) e não reinicia a janela (A5).
- **If o explorador estiver no capim em chamas durante a janela**: o fogo continua tirando 10 por segundo (não é golpe, A5, R13).
- **If o explorador for golpeado e cair de um penhasco dentro da janela**: o dano de queda vale normalmente (queda não é golpe, A5).
- **If o explorador estiver escondido no capim e ele pegar fogo**: perde o "escondido" na hora e passa a tomar 10 de Fôlego por segundo enquanto estiver dentro (R13).
- **If o explorador cair em água funda**: sem dano; ele é colocado na borda mais próxima (regra 11).
- **If o explorador for derrotado durante um arremesso ou escalada**: a ação é cancelada e a derrota acontece na hora.
- **If o explorador for derrotado antes de usar algum Portal**: volta ao Salão pelo Portal da região inicial, que um jogo novo registra como "último Portal usado" (R10).
- **If o scan terminar no mesmo quadro da derrota**: a conclusão do scan tem prioridade, a carta fica com o jogador e o painel de carta nova aparece ao chegar ao Salão (R12).
- **If o explorador estiver numa rampa acima de 40° parado**: escorrega até uma inclinação andável; escorregar conta como queda só a partir do momento em que perde contato com o chão.
- **If o jogador entrar num Portal com Fôlego baixo**: o Fôlego volta a 100 ao sair do Salão.

## Dependencies

Convenção (A1): "Depende de" = não funciona sem; "Usa" = lê dados de forma opcional. A coluna **Depends On** de `systems-index.md` é a referência.

- **Depende de**: Entrada e controle (dura), Câmera em 3ª pessoa (dura).
- **Dependem deste**: Percepção e furtividade (dura: ruído e postura), Provocação e estímulos (dura: arremesso), Travessia e bloqueios (dura: pulo, escalada, água).
- **Usam este**: HUD de exploração (Fôlego e ruído), Fluxo de cenas (sinal de derrota), Onboarding (VS).
- **Recebe dano de**: IA de criatura no mundo (golpes; dona do ×1,2 no auge, A3) e perigos do cenário (armadilhas; capim em chamas 10/s, R13).
- **Bidirecionalidade**: `entrada-e-controle.md` e `camera-terceira-pessoa.md` citam o Movimento do explorador. Este GDD acrescenta **correr** ao mapa de exploração (atualizado em `entrada-e-controle.md`).

## Visual/Audio Requirements

> `art-director` não consultado — Lean mode. Revisar manualmente antes da produção.

- Animações: parado, andar, correr, agachado (parado e andando), pular, cair, aterrissar (leve e forte), escalar borda, andar na água, arremessar, derrota.
- O ruído é legível: um anel discreto no chão a cada passo quando correndo (desligável nas opções), e sons de passo por superfície (terra, pedra, água, capim).
- A barra de Fôlego só aparece quando não está cheia.
- Durante a janela após golpe (1,0 s, A5), um retorno curto de dano (piscar ou tremor leve) para o jogador saber que levou o golpe.

📌 **Asset Spec** — Visual/Audio requirements are defined. After the art bible is approved, run `/asset-spec system:movimento-do-explorador` to produce per-asset visual descriptions, dimensions, and generation prompts from this section.

## Game Feel

- Aceleração curta: chega à velocidade do ritmo em **0,15 s** e para em **0,1 s**, para a furtividade ser precisa.
- O agachar é imediato (sem animação longa que atrase a resposta).
- A escalada automática nunca acontece sem o jogador pedir (só com o pulo), para ele não subir sem querer numa borda perto de uma criatura.

## UI Requirements

- HUD de exploração: barra de Fôlego (só quando abaixo de 100) e ícone do ritmo/ruído atual.
- Aviso de botão "Escalar" quando o explorador está de frente para uma borda escalável.

> **📌 UX Flag — Movimento do explorador**: This system has UI requirements. In Phase 4
> (Pre-Production), run `/ux-design` to create a UX spec for each screen or
> HUD element this system contributes to **before** writing epics. Stories that
> reference UI should cite `design/ux/[screen].md`, not the GDD directly.

## Cross-References

| Documento | O que referencia |
|---|---|
| `design/gdd/entrada-e-controle.md` | Mapa da exploração (agora com correr); cancelar a provocação com Interagir (A2) |
| `design/gdd/camera-terceira-pessoa.md` | Modo Mirar e direção relativa à câmera |
| `design/gdd/fluxo-de-cenas.md` | Derrota do explorador volta ao último Portal; Portal da região inicial num jogo novo (R10) |
| `design/gdd/ia-de-criatura.md` | Classificação dos golpes e o ×1,2 no auge (dona, A3); várias Territoriais (A5) |
| `design/gdd/percepcao-e-furtividade.md` | Capim em chamas, capim queimado e névoa aberta não escondem (R13) |
| `design/gdd/poderes-assinatura.md` | Habilidade de criatura selvagem aplica o efeito de terreno do elemento no mundo (R13); sem planar desde 2026-12-20 |
| `design/gdd/provocacao-e-estimulos.md` | Arremesso segurando e cancelando (A2); armadilhas de uso único voltam ao recarregar (A3) |
| `design/gdd/scan-por-observacao.md` | Scan concluído no quadro da derrota (R12) |
| `design/gdd/atributos-e-estado.md` | Velocidades das criaturas (comparação para perseguição) |
| `design/gdd/tempo-e-clima.md` | A chuva pode reduzir o ruído (Percepção decide) |
| `design/gdd/gdd-cross-review-2026-11-15.md` | Resoluções R10, R12, R13, A1, A2, A3, A5 |

## Acceptance Criteria

> Lente de QA (lean, Section H) aplicada. Os critérios 1–8 e 12–15 pedem teste automatizado; 9–11 pedem playtest.

1. **GIVEN** o explorador em terreno plano, **WHEN** o jogador empurra o analógico até o fim, **THEN** a velocidade estabiliza em 6,0 m/s (±0,1) em até 0,15 s; a 50% do curso, 1,75 m/s (metade de andar).
2. **GIVEN** o explorador agachado, **WHEN** o jogador segura Shift e anda, **THEN** a velocidade é 1,8 m/s e o ruído é de agachado.
3. **GIVEN** o explorador correndo, **WHEN** o jogador segura Mirar, **THEN** a velocidade cai para 3,5 × 0,6 = 2,1 m/s e ele fica de frente para a mira.
4. **GIVEN** o explorador andando em água rasa, **WHEN** um passo acontece, **THEN** o raio de ruído publicado é 16 m (andar sobe para o nível de correr) e a velocidade é 2,1 m/s.
5. **GIVEN** quedas de 4 m, 7 m e 12 m, **WHEN** o explorador aterrissa, **THEN** perde 0, ≈ 29 e 100 de Fôlego (a última é derrota).
6. **GIVEN** Fôlego 40, **WHEN** passam 4 s sem dano e mais 3 s, **THEN** o Fôlego é 100; **AND** se houver dano no segundo 2 da espera, a espera recomeça.
7. **GIVEN** uma borda de 1,7 m e outra de 2,0 m, **WHEN** o jogador pula de frente para cada uma, **THEN** escala a primeira em 0,6 s e não escala a segunda.
8. **GIVEN** Fôlego 10 e um ataque de 15, **WHEN** o ataque acerta, **THEN** o explorador é derrotado e o Fluxo de cenas leva ao Salão pelo último Portal.
9. **GIVEN** o explorador agachado a 3 m de uma criatura, **WHEN** ele se move devagar, **THEN** o anel de ruído não aparece e a criatura não reage ao som (com Percepção implementada).
10. **GIVEN** o jogador soltando o analógico, **WHEN** o explorador para, **THEN** ele para em até 0,1 s, sem deslizar.
11. **(interação) GIVEN** uma criatura a 10 m, **WHEN** o explorador corre na direção dela, **THEN** a Percepção recebe ruído de raio 16 m a cada passo.
12. **GIVEN** Fôlego 100 e duas criaturas que acertam golpes médios (30) com 0,4 s de diferença, **WHEN** os dois golpes chegam, **THEN** o Fôlego fica em 70; **AND** um terceiro golpe médio 1,0 s após o primeiro deixa o Fôlego em 40 (A5).
13. **GIVEN** Fôlego 100, **WHEN** o explorador fica 3 s dentro de capim em chamas, **THEN** o Fôlego cai para 70 (±1) e ele não está "escondido" em nenhum momento (R13).
14. **GIVEN** um jogo novo em que nenhum Portal foi usado, **WHEN** o Fôlego chega a 0, **THEN** o Fluxo de cenas leva o explorador ao Salão pelo Portal da região inicial (R10).
15. **(interação) GIVEN** um scan que termina no mesmo quadro em que o Fôlego chega a 0, **WHEN** a derrota é processada, **THEN** a carta fica na coleção e o painel de carta nova aparece ao chegar ao Salão (R12).

## Open Questions

| Pergunta | Dono | Resolver até |
|---|---|---|
| ~~Velocidades e raio de ruído~~ **Decidido 2026-11-15**: 1,8 / 3,5 / 6,0 m/s e 16 m são os valores base do MVP; o playtest só faz ajuste fino dentro das faixas da tabela de Formulas | Playtest | MVP |
| ~~Quanto Fôlego tira cada criatura?~~ **Decidido 2026-11-15**: escala base por peso do golpe — leve 15, médio 30, pesado 50; uma criatura no auge causa ×1,2 (dona: IA de criatura, A3). A IA de criatura classifica cada golpe nessa escala | GDD de IA de criatura (aplica) | Antes do protótipo do scan |
| ~~Correr gasta recurso?~~ **Decidido 2026-11-15**: não. Correr é livre; o custo é o ruído (16 m), que já cria a decisão | — | — |
| ~~Natação?~~ **Decidido 2026-11-15**: não haverá natação. Água funda continua barreira, atravessada só por habilidades (preserva o pilar *Kit Multiuso*: a água é uma porta que uma habilidade abre) | — | — |
| ~~O golpe tem outro efeito além do Fôlego?~~ **Decidido pelo Claude, 2026-12-12**: um empurrão curto para longe da criatura (6 m/s por 0,25 s, sem controle) e o piscar vermelho com a barra tremendo; sem atordoamento nem derrubada | — | — |
| ~~Cadência dos passos e ruído do pulo?~~ **Decidido pelo Claude, 2026-12-12**: um evento de ruído por passo, 1,5 / 2 / 3 passos por segundo (agachado / andar / correr), como nos exemplos da Percepção; o pulo faz ruído de andar (0,45) e a aterrissagem 0,6. Correr continua sem gastar Fôlego (decisão de 2026-11-15) | — | — |
| Quedas com dano, água rasa e escalada de borda ainda não estão no protótipo (a derrota hoje vem só dos golpes) | Programação | Vertical Slice |
