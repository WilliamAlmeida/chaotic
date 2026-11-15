# Revisão cruzada dos GDDs (`/review-all-gdds`)

- **Data**: 2026-11-15
- **GDDs revisados**: 21 de 21 presentes
- **Não lidos**: nenhum (a Fase 4 não leu `camera-terceira-pessoa.md` inteiro, mas a Fase 2 leu os 21 por completo)
- **Foco**: completo (consistência, teoria de design e cenários entre sistemas)
- **Sistemas cobertos**: dados-de-cartas, atributos-e-estado, tempo-e-clima, entrada-e-controle, fluxo-de-cenas,
  camera-terceira-pessoa, movimento-do-explorador, poderes-assinatura, combate-na-rede, percepcao-e-furtividade,
  provocacao-e-estimulos, ia-de-criatura, scan-por-observacao, travessia-e-bloqueios, cartas-e-mao,
  arenas-e-locais-vivos, ia-de-duelista, pasta, hud-exploracao, hud-luta, tela-da-pasta
- **Desvio do processo**: como os 21 GDDs somam cerca de 320 KB, os revisores das fases 2, 3 e 4 leram os arquivos
  por conta própria, em vez de receber o conteúdo colado no prompt. Dois deles chegaram ao limite de passos e só
  entregaram o relatório depois que foram cobrados. Os bloqueantes foram conferidos no arquivo pelo coordenador.

## Veredito: FAIL → resolvido na mesma sessão

A revisão encontrou **15 bloqueantes** e **cerca de 40 avisos**. O usuário pediu: "Resolva você, você decide, quero
ver tudo finalizado". Por isso as decisões abaixo foram **tomadas pelo Claude** e aplicadas aos GDDs no mesmo dia,
cada uma com o seu código (R = bloqueante, A = aviso). Qualquer uma delas pode ser revista pelo usuário: cada GDD
alterado cita o código da resolução.

---

## Bloqueantes e resoluções

### Consistência

**R1. Deck entre rounds.**
- *Achado*: `combate-na-rede.md` r.3 diz que o deck não reinicia e que as cartas voltam ao fundo. `cartas-e-mao.md`
  r.7 e AC6 dizem que o deck inteiro é reembaralhado a cada round.
- *Decisão*: vale o modelo da Mão. As cartas usadas vão para o **descarte**. Quando o monte acaba, o descarte é
  reembaralhado. **A cada round**, monte, descarte e mão voltam juntos e são reembaralhados, e a mão é reposta.
  O Combate passa a listar o deck entre o que **reinicia** a cada round.

**R2. Escudo × dano mínimo de 1.**
- *Achado*: em `atributos-e-estado.md` o mínimo é aplicado antes do escudo (AC3: escudo de 40 zera um golpe de
  30). Em `combate-na-rede.md` o mínimo é aplicado depois do escudo.
- *Decisão*: o mínimo de 1 vale **antes do escudo**, e o escudo pode absorver o golpe inteiro. A fórmula do Combate
  fica: `dano_golpe = absorver_escudo(max(1, passiva_recebido(critico(passiva_causado(dano_base + elemental_final ×
  mult_elemental_passiva + dano_extra_condicao)))))`. O escudo é finito (tem valor e duração), então não há luta
  travada.

**R3. Tab no mundo.**
- *Achado*: em `camera-terceira-pessoa.md` Tab/R3 trava a câmera no mundo. Em `entrada-e-controle.md` Tab abre a
  Pasta/Ecodex.
- *Decisão*: **Travar câmera = Tab / R3 nos dois contextos**. No contexto Exploração, o **Ecodex** passa para
  **I / Back**. A **Pasta não abre no campo**: só no Salão (estação Pasta) e na Pré-luta (ver A6).

**R4. Tamanho do deck.**
- *Achado*: `dados-de-cartas.md` ainda valida de 6 a 10 cartas, e o Sugerir completa até 6.
- *Decisão*: vale o registro: **3 a 8 cartas, orçamento 20**. O Sugerir completa até 3 com os poderes da Rede (o
  jogador sempre tem 3). O AC3 passa a ser 3–8.

**R5. Toque.**
- *Achado*: o Scan tem regra e critério de aceitação de "arrastar no toque", e a plataforma é PC.
- *Decisão*: o MVP é **PC (teclado/mouse e controle)**. As regras e os ACs saem do Scan, da Pasta e da Tela da
  pasta. O que o protótipo validou no celular fica numa nota: "controles de toque só se houver versão móvel (fora
  do MVP)". A HUD de exploração já condicionava isso e continua igual.

**R6. Fim da luta.**
- *Achado*: em `fluxo-de-cenas.md`, a luta vai para o Resultado quando a Energia de um lutador chega a 0.
- *Decisão*: Luta → Resultado quando **um lutador vence 2 rounds** (`combate-na-rede.md`).

**R7. Qual Local é usado.**
- *Achado*: o Fluxo diz que o jogador escolhe o Local. A pasta do NPC também tem Locais, e nenhuma regra os usa.
- *Decisão*: **o Local da luta é sorteado entre a carta de Local do jogador e a do oponente** (como no anime). Se
  o jogador marcou "sorteado", primeiro sorteia-se um dos Locais dele. A Pré-luta mostra os **dois candidatos**, e
  o sorteio acontece na transição para a luta. A Revanche sorteia de novo. Cada NPC tem **1 carta de Local**; um NPC
  sem Local usa a Central da Rede.

### Design

**R8. O auge sai quando o jogador quer.**
- *Achado*: descanso livre, auge por fúria com duas pedras, a carta ferida sem nenhum valor e o traço sempre
  combinando com o Local escolhido pelo jogador.
- *Decisão*, em cinco partes:
  1. **A fúria não dá mais auge.** Auge = `indice_momento = 2`. A fúria (2 reações com poder em 30 s, por 60 s)
     só muda o **comportamento**: a criatura reage mais rápido, e o poder espontâneo passa de ×0,7 para ×0,5 do
     intervalo. Provocar acelera o scan; o **momento** decide a qualidade da carta.
  2. **Toda espécie tem ao menos 1 período e 1 clima favoritos**, para que o índice 2 seja sempre alcançável (é
     regra de dados em `dados-de-cartas.md` e `tempo-e-clima.md`).
  3. **A carta ferida ganha o traço "Calejada"**: na luta, o Teste de Ânimo dela nunca dá o resultado ruim
     (falhar = neutro). É uma carta mais fraca, mas boa de virada.
  4. **Teto dos bônus de luta**: o bônus de traço e o Teste de Ânimo somam e têm **teto conjunto de +10%**
     (`bonus_luta_max = 0,10`). O teto fica em auge com traço = ×1,21. O piso teórico (ferida com Teste ruim = ×0,63) não acontece, porque a carta ferida é Calejada (parte 3) e fica entre ×0,70 e ×0,77; uma carta normal abalada fica em ×0,90.
  5. Com o R7, o traço deixa de ser garantido, porque o Local é sorteado.
- *Mantido por decisão anterior do usuário*: descansar continua **livre e ilimitado**. Esperar o momento é o pilar
  *Momento Capturado*; a carta melhor custa tempo, não recurso.

**R9. O pilar *O Lugar Luta Junto* não tinha caminho no MVP.**
- *Achado*: o jogador só tinha a Central da Rede, que é neutra.
- *Decisão*:
  - Com o R7, os NPCs trazem os Locais vivos.
  - **Vencer um NPC pela 1ª vez registra a carta de Local dele na coleção do jogador** e libera o próximo NPC da
    escada. Essa é a recompensa da luta e fecha o laço Rede → coleção.
  - O MVP tem uma escada de **3 NPCs** (Novato → Duelista → Mestre).
  - O **estado da carta do NPC é fixo por nível**: Novato = normal; Duelista = normal com traço; Mestre = auge.
  - A 1ª luta pode ser vencida com uma carta ferida.

### Cenários

**R10. Derrota antes de usar algum Nó.**
- *Decisão*: um jogo novo registra o **Nó da região inicial** como "último Nó usado". A derrota sempre tem destino.

**R11. A virada de período no mesmo quadro em que o scan termina.**
- *Decisão*: no quadro da virada, a ordem é fixa:
  1. o **Tempo e clima** emite o sinal;
  2. a **IA de criatura** recalcula o estado **no próprio sinal** (não espera o tick de 10 Hz);
  3. o **Scan** lê o estado e os traços **no fim do quadro**.
- Assim, o estado e os traços da carta vêm sempre do mesmo instante.

**R12. O scan termina no mesmo quadro da derrota.**
- *Decisão*: **a conclusão do scan tem prioridade**, e a carta fica com o jogador.
- O painel de carta nova que ficou adiado aparece **ao chegar ao Salão**. A carta também ganha o selo "NOVA" na
  Pasta.

**R13. Fogo e névoa no esconderijo.**
- *Decisões*:
  - (a) Capim **em chamas** é perigo do ambiente: tira **10 de Fôlego por segundo** de quem está dentro.
  - (b) Capim em chamas, capim queimado e névoa aberta **não escondem**: o explorador perde o "escondido" na hora.
  - (c) O capim queimado **volta quando a região é recarregada** (é vegetação, não um bloqueio de Travessia).
  - (d) O poder de uma criatura selvagem **aplica o uso de terreno** no mundo, como na luta. É assim que as
    criaturas abrem caminhos (`travessia-e-bloqueios.md` r.12).

**R14. Clima por round e bônus de traço.**
- *Decisões*:
  - Os estados por round **podem mudar o clima lógico da arena** (afeta `f_clima`, visão e ruído).
  - O **bônus de traço é avaliado uma vez, no início da luta**, pelo **estado inicial do Local**, e fica fixo
    durante toda a luta.
  - O selo aparece no início e não some.
  - No Scan, a expressão "estado da arena" passa a ser "estado inicial do Local".
  - Um Local **sem traços declarados** (como a Central da Rede) **nunca** dá bônus de traço.

**R15. Round refeito e empates.**
- *Decisões*:
  - O round refeito **repete o mesmo número de round**, com o **mesmo estado do Local**.
  - Energia, recargas e deck reiniciam como num round novo.
  - As cargas de Cântico (VS) gastas não voltam.
  - O Teste de Ânimo pode disparar de novo.
  - O placar não muda.
  - KO e ring-out no mesmo quadro contam como empate (mesma regra).
- **Critério de desempate único**, usado no fim por tempo e no segundo empate:
  1. maior % de Energia;
  2. maior dano causado no round;
  3. maior dano causado na luta;
  4. sorteio com semente (também vale na IA contra IA).

---

## Avisos e resoluções

### Dependências (A1–A7)

**A1.** A coluna **Depends On** do `systems-index.md` é a referência. Cada GDD declara as dependências nos dois
sentidos:
- "Depende de" = não funciona sem;
- "Usa" = lê dados de forma opcional.

Correções:
- **Scan depende de Poderes**: o Scan lê `poderes_assinatura` da espécie. A lista de dependentes do Scan perde
  "Poderes".
- **Combate usa Scan** (via Atributos) e **depende de Fluxo** (`ConfigPartida`).
- **Pasta depende de Fluxo** (estação no Salão e Pré-luta) e **usa Cartas e mão** (validação do deck). O Fluxo
  "usa" a Pasta.
- **Scan usa Percepção** (aviso de Alerta). A Percepção lista o Scan como "usa", não como dependente duro.
- **Cartas e Arenas usam Poderes**, e o Poderes os lista como dependentes "usa".
- **Dados de cartas** lista todos os que leem os seus tipos: Arenas, IA de duelista, Fluxo, Tempo e clima e IA de
  criatura.
- **Entrada** lista Poderes e Tela da pasta.
- **HUDs**: os sistemas de jogo listam as HUDs como dependentes "usa"; as HUDs dependem só de seus sistemas
  centrais.
- **IA de duelista usa** Atributos, Poderes e Fluxo.
- **Câmera usa** a IA de criatura (lista de candidatas à trava).

### Botões e câmera (A2)

- **Escanear = botão esquerdo / RT, só enquanto mira** (botão direito / LT). Sem a tecla E.
  - Soltar a mira interrompe a **marcação**: a barra esvazia devagar e não zera.
  - Depois de marcada, **acompanhar** não exige mirar.
- **Provocar**: segurar F/Y mira o arco, e soltar arremessa. **Cancelar = Interagir (E / X)** enquanto segura.
  B/botão direito não cancelam mais.
- **Visor do scanner**: centro horizontal, a **40% da altura**. A Câmera passa a definir isso, e a trava no mundo
  usa o visor como centro de referência.
- **Tela da pasta**: LB/RB trocam montagens, mapeados no contexto Interface da Entrada.
- **Contexto no Salão**: o explorador anda no Salão no contexto **Exploração**, e cada estação ou menu entra no
  contexto **Interface**.

### Nomes e valores (A3)

- **Estado da luta × estado da carta**: o Teste de Ânimo na luta passa a ter os resultados **"inspirado" (+10%)**
  e **"abalado" (−10%)**, com os selos INSPIRADO e ABALADO. Os nomes ferida/normal/auge ficam só para o estado
  capturado na carta. A nota obsoleta "precisam ser reconciliados" sai do Atributos.
- **`AtaqueDados`** → `PoderDados` em todo o `dados-de-cartas.md`. Entram as linhas de `PoderDados`,
  `poderes_assinatura`, afinidades (períodos/climas favoritos) e `NpcDados`.
- **Auge**: fator **1,1** fixo (sai o "até 1,1").
- **Eco**:
  - alcance de **12 m** e névoa aberta por **30 s**, definidos no Poderes;
  - o eco emite **um** estímulo do tipo **elemento** (a Provocação é a dona do contrato);
  - a origem do estímulo é o **ponto do eco**, não o explorador;
  - abrir um bloqueio com um eco emite só o estímulo do eco, não dois.
- **Marca "fino"**: obstáculos finos ficam no grupo `fino`, definido pela Câmera; as Arenas e as regiões aplicam o
  grupo.
- **`f_clima`** entra na fórmula do Combate: `elemental_final = elemental × f_clima`.
- **Faixa de dano** do Combate corrigida para "1 a ~67 num crítico com bônus máximos (sem clima)".
- **Recarga da assinatura**: de 6 a 12 s, comparável às cartas médias e caras. Sai o "no meio".
- **Duas assinaturas**: a 2ª tem recarga ×1,5.
- **Taxa de visão** no auge (×1,25) e **audição** no sono (×0,5): dona é a Percepção (modificadores na fórmula); a
  IA só cita.
- **Dano ×1,2** da criatura no auge: dona é a IA; o Movimento só cita.
- **Percepção, AC5**: o texto passa a seguir a fórmula: com chuva, o ganho de ruído correndo a 5 m fica em cerca
  de 70% do ganho com céu limpo. A faixa "5,1 m (base 17)" é corrigida para o mínimo de `visao_base` (10 → 3 m).
- **Provocação, textos**: a pedra faz a criatura investigar se cair a até ~2,5 m. O eco é "provocação forte" se
  explodir a até ~3 m. Os números da fórmula não mudam.
- **Armadilhas naturais de uso único** voltam quando a região é recarregada. Só os caminhos abertos persistem.
- **Capim seco × chuva**: a chuva prevalece (o fogo apaga em 5 s). O capim seco só dobra o alastramento enquanto
  queima.
- **Poder interrompido depois do anúncio**: conta para o scan, porque o anúncio foi visto e o poder começou.

### Escopo (A4)

- **O Cântico fica no Vertical Slice**, como já dizia o índice. No MVP:
  - a luta não tem Cântico;
  - o kit inicial não tem Cânticos;
  - a coluna Cântico da Pasta aparece bloqueada ("em breve");
  - a HUD e a IA de duelista tratam o Cântico como recurso de VS.
  - Isso também reduz a carga de atenção da luta (Fase 3b).
- **Ressonância**: continua VS, citada só como futuro.

### Comportamento das criaturas (A5)

- **Vários atacantes**: depois de receber dano, o explorador fica **1,0 s sem receber outro golpe** (de qualquer
  fonte). Isso evita a soma de golpes de várias Territoriais.
- **Sono**: é verificado por **condição contínua** (período oposto ao favorito e Rotina), não só no evento de
  virada.
- **"Some"**: a Arisca que passa de 30 m **sai de cena** (é removida) e volta ao ponto de origem depois de 60 s. O
  progresso do scan dela se perde.
- **Estímulo durante "Reagindo"**: é descartado, mas conta para a habituação.
- **Poderes de criaturas não são estímulos** para outras criaturas no MVP (sem cadeias).
- **Acordar com impacto direto**: a Percepção passa a prever que um impacto direto numa criatura dormindo põe o
  medidor em 60 (Desconfiada).

### Pasta (A6)

- Só o **Lutar** (na Pré-luta) é bloqueado por uma pasta inválida. **Desafiar** sempre abre a Pré-luta, exceto sem
  nenhuma carta de monstro ("Escaneie uma criatura primeiro").
- A Pasta ganha o estado **Incompleta** ("A montagem perdeu o monstro: escolha outro"), diferente de "sem carta de
  monstro".
- Descartar uma carta pede confirmação.

### Rede (A7)

- **Esconder-se para ganhar no tempo**: na Rede, quem está escondido é revelado se o oponente chegar a até 4 m; nos
  **últimos 15 s** do round, o capim e a névoa não escondem.

### Pilares (A8, registrados em `game-concept.md`)

- **Pilar 2, exceções do MVP**: os 3 poderes da Rede e os equipamentos do kit podem ser só de combate. O
  equipamento multiuso entra no VS.
- **Pilar 5**: só é testado no VS (Ressonância). No MVP vale o teto de +10% do R8.

### Fica para o `/balance-check` (aceito para o MVP; números que se ajustam no playtest)

- Peso do Ânimo (iniciativa da Central, crítico, Teste).
- Ring-out contra dano. Fica como teste explícito do MVP, que é pergunta aberta do conceito.
- Deck pequeno de cartas caras contra deck grande; o orçamento de 20 com coleção pequena.
- Alcance de marcação de 30 m contra visão de 20 m. O valor foi validado no protótipo; vigiar se a furtividade fica
  opcional.
- Escanear em Alerta e o Fôlego que se recupera em 9 s.
- Gêiser e pilar perto do penhasco.

---

## GDDs alterados

| GDD | Resoluções aplicadas |
|---|---|
| combate-na-rede.md | R1, R2, R6, R14, R15, A1, A3 (`f_clima`, faixa de dano), A4, A7 |
| cartas-e-mao.md | R1, A1 |
| hud-luta.md | R14, R15, A3 (inspirado/abalado), A4 |
| atributos-e-estado.md | R2, R8 (teto, Calejada), A3 |
| dados-de-cartas.md | R4, R8 (favoritos), A1, A3 (`PoderDados`, `NpcDados`, 1,1) |
| poderes-assinatura.md | R13, A1, A3 (eco, recarga, 2ª assinatura) |
| scan-por-observacao.md | R5, R8, R11, R12, R14, A1, A2, A3 |
| tempo-e-clima.md | R8 (favoritos), R11, R14, notas obsoletas |
| ia-de-criatura.md | R8 (fúria), R11, R13, A3, A5 |
| percepcao-e-furtividade.md | R13, A1, A3, A5 |
| provocacao-e-estimulos.md | A2 (cancelar), A3 (eco, textos, armadilhas) |
| entrada-e-controle.md | R3, A1, A2, A4 |
| camera-terceira-pessoa.md | R3, A1, A2 (visor 40%), A3 ("fino") |
| movimento-do-explorador.md | R10, R13, A3, A5 |
| fluxo-de-cenas.md | R6, R7, R9, R10, R12, A1, A6 |
| pasta.md | R5, R7, R9, A1, A4, A6 |
| tela-da-pasta.md | R5, R7, A2, A4, A6 |
| arenas-e-locais-vivos.md | R7, R9, R14, A3, A7 |
| ia-de-duelista.md | R7, R9, A1, A4 |
| travessia-e-bloqueios.md | R13, A3 |
| hud-exploracao.md | R12, A2 |
