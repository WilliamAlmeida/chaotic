# Equipamento multiuso

> **Status**: Designed (implementado no protótipo; aguardando `/design-review`)
> **Author**: William + Claude
> **Last Updated**: 2026-12-12
> **Implements Pillar**: Kit Multiuso; O Lugar Luta Junto; Leitura no Grande
> **Workflow**: `standard` (Overview, Detailed Design, Formulas, Edge Cases, Dependencies, Acceptance Criteria)

> **Quick reference** — Layer: `Gameplay` · Priority: `Vertical Slice` · Key deps: `Dados de cartas e catálogo, Combate na Rede, Arenas e cenários vivos, Entrada e controle, HUD de luta`

## Overview

A carta de Equipamento deixa de ser só um bônus de atributo. Cada uma das 8 cartas tem agora **dois usos**:
o **passivo**, que já existia (um bônus de atributo e um elemento extra, somados à carta escaneada), e um
**ativo de ambiente**, que o lutador dispara na luta com **G** (teclado) ou **RT** (controle Xbox). O ativo
mexe na arena ou no movimento: racha o chão e derruba pilares, abre uma poça de lava ou de água, ergue uma
parede curta, levanta uma nuvem de areia, acalma um perigo do cenário, dá um impulso ou sopra o oponente para
longe. Todo ativo tem **recarga**, mostra um **aviso no chão** antes de sair (menos o impulso, que é
movimento) e **não dá dano direto**: o dano continua sendo das cartas e das habilidades. O equipamento **não
aparece no corpo da criatura** (decisão do usuário): fica na HUD (painel "Equip: ..." e o chip do ativo) e no
aviso de revelação.

## Detailed Design

### Core Rules

1. **Dois usos por carta.** `EquipamentoDados` guarda o passivo (`bonus_atributos`, `elemento`) e o ativo
   (grupo "Ativo de ambiente": `ativo_nome`, `ativo_descricao`, `ativo_tipo`, `ativo_recarga`, `ativo_preparo`,
   `ativo_alcance`, `ativo_raio`, `ativo_duracao`, `ativo_forca`, `ativo_dano_cenario`, `ativo_perigo`,
   `ativo_altura`). Nenhum número do ativo fica no código.
2. **Botão.** Ação nova `rede_usar_equipamento` no Mapa de Entrada: **G** no teclado e **RT** no controle.
   - Por quê: no contexto Rede todos os botões de face, LB/RB, LT, L3, R3, Start, Back e o D-pad já têm dono.
     O RT só servia ao Cântico, que está **fora do MVP** (A4). G fica ao lado de F (2ª habilidade) e não colide
     com R (reiniciar do Treino) nem com Q (Cântico no teclado).
   - **Conflito previsto:** quando o Cântico voltar (VS), RT tem dois donos. Hoje o `ControleJogador` testa o
     equipamento **antes** do Cântico, então RT = equipamento. Ver Open Questions.
3. **Quando pode usar.** Só com o lutador **Livre**, com controle e vivo (`Lutador.pode_agir`): não sai durante
   golpe, esquiva, Cântico, atordoamento ou derrota. Apertado no meio de um golpe, entra no buffer de entrada
   como as cartas (`AjustesCombate.buffer_entrada`). O ativo **não é golpe**: o lutador continua Livre e pode
   andar e agir enquanto o aviso corre.
4. **Os 7 efeitos** (lista fechada, `EquipamentoDados.TIPOS_ATIVO`; os verbos são os de terreno de
   `poderes-assinatura.md` regra 5):

   | Tipo | Verbo | O que faz |
   |---|---|---|
   | `fenda` | quebrar | Faixa reta à frente (na direção do alvo). Cada obstáculo na faixa leva `ativo_dano_cenario`; o alvo na faixa, no chão, é empurrado para longe (`ativo_forca`, reduzido pela Força dele). |
   | `poca` | incendiar / encharcar | Lança um **perigo temporário** (`ativo_perigo`: lava ou água) no ponto do alvo, até `ativo_alcance`. Usa as regras de perigo da arena (lava 9/s a quem está no chão; água × 0,55 de velocidade; voadores ignoram). |
   | `parede` | erguer | Fileira de blocos (obstáculos cilíndricos de raio 0,55 m) perpendicular à direção do alvo, `ativo_alcance` à frente. Bloqueia projéteis, dá cobertura, quebra com dano como os outros obstáculos. |
   | `nuvem` | soprar (areia) | Perigo temporário de **névoa** (cor de areia) centrado em quem usou: esconde quem está dentro sem atacar (regra de esconder da arena). Vale para os dois lados. |
   | `apagar` | acalmar | Desliga o **perigo ativo mais próximo** (lava, água, capim, névoa; do cenário ou de outro equipamento) por `ativo_duracao`. Ele volta sozinho, com aviso de 1 s antes. Sem perigo ao alcance, não sai e não gasta a recarga ("Nada para acalmar"). |
   | `impulso` | movimento | Soma `ativo_forca` (m/s) ao empurrão do próprio lutador, na direção do movimento (sem direção: para a frente). Sem aviso, como a esquiva; sem invulnerabilidade. |
   | `rajada` | soprar | Faixa à frente como a fenda, sem mexer em obstáculo: só empurra o alvo para longe. |

5. **As 8 cartas** (o passivo é o que já existia, sem ajuste):

   | Equipamento | Passivo | Ativo | Tipo | Recarga | Aviso | Números |
   |---|---|---|---|---|---|---|
   | Lâmina de Basalto | Força +10, Pedra | Fenda de Basalto | fenda | 14 s | 0,6 s | faixa 9 m × 2 m; 150 nos obstáculos; empurrão 10 |
   | Cutelo Brasal | Força +10, Brasa | Brasa no Chão | poca (lava) | 16 s | 0,8 s | alcance 10 m; raio 2,2 m; 5 s |
   | Broquel de Cinza | Ânimo +10, Brasa | Muralha de Cinza | parede | 15 s | 0,4 s | 2,5 m à frente; 3,6 m de largura (4 blocos); 2,4 m de altura; 6 s |
   | Talismã da Duna | Ânimo +10, Pedra | Véu de Areia | nuvem (névoa) | 16 s | 0,3 s | raio 3 m; 5 s |
   | Concha da Memória | Mente +10, Maré | Maré Rasa | poca (água) | 13 s | 0,7 s | alcance 10 m; raio 2,6 m; 6 s |
   | Selo Prismático | Mente +10, Pedra | Selo de Calma | apagar | 12 s | 0,5 s | perigo com beirada a até 9 m; 8 s |
   | Lâmina de Fluxo | Agilidade +9, Maré | Correnteza | impulso | 9 s | — | 18 m/s (≈ 5,8 m) |
   | Sabre do Siroco | Agilidade +10, Tempestade | Rajada do Siroco | rajada | 12 s | 0,5 s | faixa 7 m × 2,8 m; empurrão 15 |

6. **Aviso (pilar Leitura no Grande).** Todo ativo com `ativo_preparo > 0` desenha a área no chão com a cor do
   equipamento (faixa para fenda, rajada e parede; círculo, com queda, para poça; círculo para nuvem e para o
   perigo que vai apagar) pelo tempo exato até sair. O efeito sai no fim do aviso **mesmo que o dono seja
   atordoado** no meio (já foi lançado), e mira o lugar marcado no começo (o alvo pode sair da faixa).
7. **Recarga e rounds.** O ativo começa **pronto em todo round** (como as assinaturas, ADR-0009). No começo de cada
   round (e no round refeito) tudo o que os ativos deixaram na arena some, os avisos pendentes são cancelados e
   os perigos apagados voltam. A Mente **não** reduz a recarga do ativo (fica para tuning).
8. **Revelação.** Fica como hoje: os dois equipamentos são revelados na introdução do 1º round ("Equipamentos
   revelados!"), antes de qualquer uso ser possível. `usar()` chama `revelar_equipamento()` por garantia
   (idempotente) para modos sem introdução. O primeiro uso não tem revelação própria.
9. **IA** (`UsoEquipamento.deve_usar_ia`, chamada a cada tick pelo `ControleIA`; não consome gerador):
   - **Novato não usa** o ativo: a escada é a mesma das assinaturas (`NpcDados.assinaturas_max = 0` desliga
     também o ativo, via `Lutador.limitar_assinaturas`). Duelista e Mestre (assinaturas_max ≥ 1) usam.
   - `poca`: alvo visível, no chão, fora de um perigo e a até 90% do alcance.
   - `fenda`, `rajada`: alvo visível, no chão, a até 90% do comprimento da faixa.
   - `parede`: alvo a ≥ 5 m e (preparando um projétil ou com um projétil dele a < 12 m).
   - `nuvem`: alvo a ≥ 5 m, Energia < 60% e fora de golpe.
   - `apagar`: o próprio lutador está em lava/água do perigo mais próximo, ou o alvo está escondido nele.
   - `impulso`: foge de lado e para trás de investida, salto ou área do alvo a < 7 m; ou encurta quando o alvo está a > 13 m.
10. **HUD.** Um chip acima das assinaturas, no padrão do `ChipAssinatura`: tecla (G / RT conforme o dispositivo),
    ícone da carta (espada, escudo, amuleto), nome do ativo e "Equipamento · <nome>". Recarregando, escurece com
    o relógio radial e os segundos; bloqueado (atordoado), borda laranja. Some se o equipamento não tem ativo.

### States and Transitions

| Estado do ativo | Entra quando | Sai quando |
|---|---|---|
| Pronto | começo do round; recarga chega a 0 | o lutador usa |
| Aviso (pendente) | usou com preparo > 0 | o preparo acaba (efeito sai) ou o round recomeça (cancela) |
| Recarregando | usou | recarga chega a 0 |
| Na arena (poça, nuvem, parede, perigo apagado) | o efeito saiu | `ativo_duracao` acaba, a parede é destruída ou o round recomeça |

### Interactions with Other Systems

- **Arena** (`arena.gd`): `adicionar_perigo` / `remover_perigo` e `adicionar_obstaculo` / `remover_obstaculo`.
  O perigo mais novo entra no começo da lista e vale primeiro onde dois se cobrem (água da Concha sobre a lava
  da Caldeira apaga a lava ali). `Perigo.ativo` (Selo) faz `contem` e `esconde` responderem falso.
- **Batalha** (sem mudança): continua aplicando os perigos a cada tick por `arena.perigo_em`; por isso poça e
  nuvem já valem para lava, lentidão e esconder, inclusive para quem usou.
- **Projéteis e IA** (sem mudança): já param em obstáculo (`obstaculo_em`) e checam `linha_livre`, então a
  parede bloqueia projétil e faz a IA não atirar através dela.
- **Combate**: o empurrão usa `Lutador.empurrar` (fator da Força do alvo e passivas); o impulso usa o novo
  `Lutador.impulsionar` (sem fator).

## Formulas

- **Faixa (fenda, rajada)**: com `o` = posição de quem usou e `d` = direção plana até o alvo no momento do uso,
  o segmento vai de `o` a `o + d × ativo_alcance`. Um obstáculo é atingido se
  `dist(centro, segmento) ≤ ativo_raio + raio_obstaculo`; o alvo é empurrado se
  `dist(pos_alvo, segmento) ≤ ativo_raio + raio_acerto_alvo` e ele não está no alto.
  Empurrão efetivo = `ativo_forca × fator_empurrao(Força_alvo) × passivas` (`Atributos.fator_empurrao`).
  *Ex.:* Rajada (15) num alvo com fator 0,8 → 12 m/s, que decai a 28 m/s² → ≈ 2,6 m.
- **Ponto da poça**: `p = o + limit_length(pos_alvo − o, ativo_alcance)`, preso a `RAIO − 1 m` do centro da arena.
- **Parede**: centro `c = o + d × ativo_alcance`; blocos `n = ceil(2 × ativo_raio / (2 × 0,55))`, de
  `c − lado × (ativo_raio − 0,55)` a `c + lado × (ativo_raio − 0,55)`, com `lado = (−d.z, 0, d.x)`. Bloco a menos
  de `0,55 + raio_acerto` de um lutador, ou fora de `RAIO − 1 m`, não nasce. Vida de cada bloco = a do obstáculo
  (`40 + 12 × altura + 25 × raio` ≈ 82).
- **Selo**: perigo alvo = o de menor `max(0, dist(o, centro) − raio)` entre os ativos com esse valor ≤ `ativo_alcance`.
- **Impulso**: `v0 = ativo_forca`, desaceleração do empurrão `a = 28 m/s²` → distância `≈ v0² / (2a)`.
  *Ex.:* 18 m/s → 5,8 m (a esquiva cobre perto disso, mas tem invulnerabilidade; o impulso não).
- **Dano**: 0 direto. Só a lava da poça dá dano, pela regra da arena (`dano_lava_por_segundo` = 9/s): ficar a poça
  inteira (5 s) dentro custa 45 de Energia; sair na hora, ~5–10.

## Edge Cases

- **Sem equipamento, ou carta sem ativo** (`ativo_tipo = ""`): `usar` devolve false; o chip da HUD não aparece.
- **Selo sem perigo ao alcance**: não sai, não gasta recarga; texto "Nada para acalmar". Na Central da Rede (sem
  perigos) o Selo só serve contra poças e nuvens do oponente.
- **Selo num perigo de outro equipamento**: vale; se o dono do perigo tirá-lo antes, o Selo não faz nada ao
  expirar. O Selo não mira perigo que já está apagado nem os criados pelo próprio lutador.
- **Parede em cima de lutador**: o bloco que cairia nele fica de fora (a parede sai com um buraco).
- **Parede destruída**: cada bloco quebra sozinho com dano (projétil, área, salto, fenda) e sai da lista na hora.
- **Poça sobre perigo existente**: a mais nova vale (água apaga lava ali; lava sobre água queima).
- **Alvo voando alto**: fenda e rajada não o empurram; a IA não lança poça em voador (lava e água não pegam nele).
- **Alvo sai da faixa durante o aviso**: não é empurrado (o efeito vale no lugar marcado).
- **Dono atordoado ou derrotado durante o aviso**: o efeito sai assim mesmo. Derrotado, o que ele deixou na
  arena continua até o fim da duração ou do round.
- **Impulso contra a borda ou obstáculo**: para ali (física do `move_and_slide` e o limite da arena).
- **Round novo ou refeito**: tudo some e o ativo fica pronto (regra 7).
- **Sala de Treino com "recargas instantâneas"**: o ativo do equipamento **não** é zerado a cada tick (a Batalha
  não foi mexida); fica para depois.

## Dependencies

| Sistema | Tipo | O que usa |
|---|---|---|
| Dados de cartas e catálogo (`dados-de-cartas.md`) | dura | `EquipamentoDados` e as 8 cartas |
| Combate na Rede (`combate-na-rede.md`) | dura | estados do Lutador, empurrão, rounds, buffer de entrada |
| Arenas e cenários vivos (`arenas-e-locais-vivos.md`) | dura | perigos, obstáculos, esconder, `perigo_em`, `linha_livre` |
| Entrada e controle (`entrada-e-controle.md`) | dura | ação `rede_usar_equipamento` (G / RT) |
| HUD de luta (`hud-luta.md`) | suave | chip do ativo |
| IA de duelista (`ia-de-duelista.md`) | suave | `deve_usar_ia`; escada de NPCs |

## Acceptance Criteria

Testes em `prototipo/tests/unit/equipamento/uso_equipamento_test.gd` e
`prototipo/tests/integration/equipamento/luta_com_ativos_test.gd`.

1. **GIVEN** as 8 cartas, **THEN** cada uma tem passivo e ativo com os números que o tipo pede, e os 7 tipos aparecem.
2. **GIVEN** um ativo pronto, **WHEN** o lutador usa, **THEN** a recarga vira `ativo_recarga`, o sinal `equipamento_usado` sai e um 2º uso é recusado até a recarga acabar.
3. **GIVEN** o lutador atordoado, derrotado, sem controle ou no meio de um golpe, **WHEN** tenta usar, **THEN** nada sai e a recarga não muda.
4. **GIVEN** um ativo usado, **WHEN** começa um round, **THEN** ele está pronto e o que deixou na arena sumiu (inclusive aviso pendente).
5. **Fenda**: obstáculo na faixa é derrubado, o de fora não; o alvo na faixa é empurrado e não perde Energia.
6. **Rajada**: empurra o alvo na faixa; alvo que saiu da faixa durante o aviso não é empurrado.
7. **Poça**: depois do aviso o ponto do alvo vira lava (ou água) e volta a nada depois da duração; longe, cai no limite do alcance; água nova sobre lava vale primeiro.
8. **Parede**: depois do aviso a linha entre os lutadores fica bloqueada; depois da duração fica livre; nenhum bloco nasce em cima de um lutador.
9. **Nuvem**: o lugar de quem usou vira névoa (esconde) pela duração.
10. **Selo**: o perigo mais próximo deixa de valer e volta depois da duração; sem perigo ao alcance, não sai nem gasta recarga.
11. **Impulso**: o lutador anda mais de 2 m na direção do movimento (ou para a frente, sem direção) só pelo impulso.
12. **IA**: lança a poça só no alcance; não usa atordoada; o Novato (assinaturas_max 0) não usa; usa o Selo para sair da lava.
13. **Integração**: lutas IA x IA com os 8 equipamentos em rodízio terminam com vencedor, sem erro de script, com ativos usados, e a mesma semente dá as mesmas lutas.
14. **Balanço**: com o rodízio de equipamentos (passivo e ativo), toda espécie fica entre 40% e 60% de vitória no simulador (Fumarel até 65%, aceito pelo usuário), e a luta do Marco A contra o Novato não muda de forma relevante. Registro em `production/qa/balanco/equipamento-multiuso-2026-12-12.md`.
15. **Evidência visual**: capturas de 2–3 ativos na arena em `production/qa/evidence/equipamento-ativo-*.webp`.

## Open Questions

- **RT com dois donos no VS**: quando o Cântico voltar, propor Cântico em "segurar RT" ou mover o equipamento
  para outro botão (decidir no GDD de Cântico).
- **Mente na recarga do ativo**: hoje não reduz; avaliar no playtest.
- **Campo próprio no NPC**: trocar a regra "assinaturas_max = 0 desliga o ativo" por `NpcDados.usa_ativo_equipamento`
  quando a frente de NPCs liberar o arquivo.
- **Explorador**: o uso do equipamento fora da luta (terreno e movimento no mundo, pilar Kit Multiuso) não está
  neste GDD.
