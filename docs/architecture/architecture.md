# Ecos de Aetheris — Master Architecture

## Document Status

- **Version**: 1
- **Status**: Draft (aguarda as ADRs críticas)
- **Last Updated**: 2026-11-16
- **Engine**: Godot 4.7 (instalado 4.7.2.stable), GDScript, renderer **GL Compatibility** (também em
  `rendering_method.mobile`), física 3D **Jolt** (padrão desde 4.6)
- **Workflow / densidade**: `standard` / `balanced`. São o mapa de camadas e a lista de ADRs críticas, com versões
  enxutas de propriedade, fluxo de dados e fronteiras de API.
- **Code root**: `prototipo/` (o `project.godot` fica ali) · **Test root**: `prototipo/tests/` (gdUnit4, ainda não
  instalado)
- **GDDs Covered** (21 do MVP): dados-de-cartas, entrada-e-controle, fluxo-de-cenas, tempo-e-clima,
  atributos-e-estado, camera-terceira-pessoa, movimento-do-explorador, poderes-assinatura, combate-na-rede,
  percepcao-e-furtividade, provocacao-e-estimulos, ia-de-criatura, scan-por-observacao, travessia-e-bloqueios,
  cartas-e-mao, arenas-e-locais-vivos, ia-de-duelista, pasta, hud-exploracao, hud-luta e tela-da-pasta. Foram lidos
  também `game-concept.md`, `systems-index.md` e `gdd-cross-review-2026-11-15.md`, com as resoluções R1–R15 e
  A1–A8 já aplicadas aos GDDs.
- **ADRs Referenced**: nenhuma, porque ainda não existe ADR (ver ADR Audit).
- **TD-ARCHITECTURE**: 2026-11-16, skipped (Lean mode)
- **LP-FEASIBILITY**: 2026-11-16, skipped (Lean mode)
- **Ressalva de entrada**: os GDDs **não passaram pelo `/design-review` individual**. O usuário dispensou essa
  etapa em 2026-11-16 (`production/gate-checks/2026-11-15-systems-design-to-technical-setup.md`). Erros de design
  que escaparam podem aparecer nas ADRs ou na implementação.
- **Processo**: o usuário autorizou a escrita e pediu que nada fosse perguntado. As escolhas que cabiam a ele estão
  marcadas **[Decidido pelo Claude (2026-11-16)]** e numeradas de D1 a D20 na tabela abaixo. Qualquer uma pode ser
  revista: basta citar o número.

### Decisões tomadas nesta sessão

| # | Decisão | Onde se detalha |
|---|---|---|
| D1 | O **GDD manda**. O código do protótipo é ponto de partida e referência, e diverge do GDD quando este é mais novo. O código de produção **evolui dentro de `prototipo/`**, refatorado aos poucos, sem reescrita *(decisão do coordenador)* | Principles §1, ADR-0001 |
| D2 | **4 autoloads, nesta ordem**: `Dados` (já existe), `Entrada`, `Jogo` e `Fluxo`. Nenhuma outra sem uma ADR | Module Ownership, ADR-0002 |
| D3 | **Não há barramento global de eventos.** A comunicação usa sinais diretos, com as referências injetadas pela raiz de cada cena. Quando há muitos emissores para muitos ouvintes, usa-se um **canal local da cena** (`CanalEstimulos` na Região) | Data Flow, ADR-0002 |
| D4 | O **`EstadoJogo`** é um Resource só de dados, sem referências a Node, mantido na memória pela autoload `Jogo` entre as cenas. No MVP não há gravação em disco; o save fica para o VS (ADR-0018) | ADR-0002 |
| D5 | **As 15 passivas viram dados**: `PassivaDados`, com um `gatilho` (enum) e uma lista de `EfeitoPassiva`, num `.tres` por passiva. O componente `Passivas` vira um intérprete | ADR-0003 |
| D6 | Os valores de ajuste saem de `Regras` e vão para Resources `Ajustes*` (`.tres`). `Regras` guarda só os invariantes (nomes de elementos, enums) | ADR-0003 |
| D7 | **RNG injetado**: um `RandomNumberGenerator` por domínio, com a semente vinda de `ConfigPartida.semente` (luta) ou de `EstadoJogo.semente_mundo` (mundo). Fica **proibido** usar `randf()`/`randi()` globais na lógica | ADR-0005 |
| D8 | A **ordem no quadro** é explícita, por `process_priority`: `RelogioMundo` (−100), depois a IA (0, com recálculo síncrono no sinal) e por último o `Scan` (+100). É assim que se cumpre o R11 | Data Flow, ADR-0005 |
| D9 | **Física**: Jolt. Lutador, explorador e criatura são `CharacterBody3D`, sem RigidBody. São 60 ticks/s com interpolação (já ligada). O ring-out usa um `Area3D` "zona de queda" com um limite de altura como reserva. **Não** se usa `WorldBoundaryShape3D` | ADR-0007 |
| D10 | **Troca de cena**: o `Fluxo` troca o filho de um nó `CenaAtual` em `main.tscn`, em vez de usar `change_scene_to_file`. A cena é carregada com `ResourceLoader.load_threaded_request` durante o fade e instanciada no thread principal. A Pausa e a transição são camadas fixas | ADR-0004 |
| D11 | **Orçamentos de desempenho provisórios** para o PC (MVP) e para o mobile (depois do MVP), medidos e revistos no `/perf-profile` | ADR-0008 |
| D12 | O renderer continua **GL Compatibility** no PC e no mobile. O MVP não usa nenhum recurso que dependa do RenderingDevice (`Compositor`, efeitos só do Forward+) | ADR-0008 |
| D13 | **Pastas**: o código novo entra em `scripts/nucleo/`, `scripts/mundo/` e `scripts/luta/`. Um arquivo existente só muda de pasta quando uma story mexe nele, e o `.uid` vai junto | ADR-0001 |
| D14 | Há uma **interface comum de controle** (`ControleLutador`): o jogador e a IA de duelista produzem as mesmas intenções | ADR-0011 |
| D15 | **Contrato de efeito de terreno**: um objeto do cenário entra no grupo `alvo_terreno` e implementa `receber_efeito_terreno(efeito, origem) -> bool`. Vale na arena e na região | ADR-0009 |
| D16 | Os **4 INTENT UNKNOWN** recebem um padrão provisório (detalhe em Open Questions). Cada um é um ajuste em dados, e o game-designer confirma ou troca | Open Questions |
| D17 | A **ordem de implementação** prioriza o laço "scan → carta → luta com a carta" *(decisão do coordenador)* | Required ADRs, ordem |
| D18 | `LocalDados.cena_arena` é um **caminho** (`@export_file`), não `PackedScene`, para o catálogo não carregar as arenas | ADR-0003 |
| D19 | Os ajustes ficam em 8 Resources: Combate, Mao, Scan, Tempo, Criatura (inclui IA), Fluxo, Entrada, Poderes | ADR-0003, 0006, 0009, 0010 |
| D20 | `--medir=<cenario>` no Fluxo, para medir os orçamentos com semente fixa | ADR-0004, 0008 |

---

## Engine Knowledge Gap Summary

O pin é Godot 4.7 e o editor instalado é o 4.7.2, então **não há diferença entre a versão instalada e o pin**. O
conhecimento do modelo vai até cerca do 4.3. As versões 4.4 (pouca cobertura), 4.5, 4.6 e 4.7 vieram depois e foram
conferidas em `docs/engine-reference/godot/`.

### HIGH RISK (decidir só com a referência aberta)

- **Física (4.6 e 4.7)**: o Jolt é o padrão. No 4.7 o sinal de `plane.d` do `WorldBoundaryShape3D` se inverteu em
  relação ao 4.6 (por isso a D9 evita esse shape no ring-out). O `Area3D` passou a reportar `SoftBody3D` (o projeto
  não usa soft body). Com o Jolt, `HingeJoint3D.damp` não funciona. A interpolação 3D foi refeita no 4.5: a API é a
  mesma, mas por dentro mudou. *Impacto*: Combate (empurrão de até 33 m/s e ring-out), Arenas, Movimento e Câmera.
  **NEEDS VERIFICATION**: a `physics.md` não diz se o `move_and_slide()` do `CharacterBody3D` com Jolt varre a
  trajetória a 33 m/s, que dá 0,55 m por tick, sem atravessar colisores finos. Isso vira teste obrigatório na
  ADR-0007.
- **Entrada (4.5 e 4.7)**: no 4.7, mouse e teclado têm `InputEvent.DEVICE_ID_MOUSE` / `DEVICE_ID_KEYBOARD`, e não
  mais `0`. Desde o 4.5 o controle passa pelo SDL3. *Impacto*: a detecção do último dispositivo (ícones das HUDs)
  tem de olhar o **tipo do evento**, nunca `device == 0`.
- **UI (4.5, 4.6 e 4.7)**: o foco do mouse/toque e o do teclado/controle ficaram separados (4.6). Há renomeações em
  `RichTextLabel` (`UPDATE_WIDTH_UNIT`, `width_unit`) e `accessibility_live` virou `AccessibilityServer.*` (4.7). O
  AccessKit entrou no 4.5. *Impacto*: a Tela da pasta e a Pausa precisam ser navegáveis só com o controle; HUDs.
- **Renderização (4.6 e 4.7)**: o glow agora vem antes do tonemapping (4.6). As linhas de `CanvasItem` ficaram sem
  feather e parecem mais finas (4.7), o que afeta os ornamentos vetoriais das HUDs. *Impacto*: HUDs e o visual do
  ciclo de dia.
- **GDScript (4.5 e 4.7)**: um override de método com retorno tipado herda o tipo e exige `return` explícito (4.7).
  Há `@abstract` e argumentos variádicos (4.5). *Impacto*: a hierarquia `Estado` e o `ControleLutador`.

### MEDIUM RISK (conferir as APIs-chave)

- **Resources (4.5)**: `duplicate_deep()` é o jeito de copiar Resources aninhados, como a `ScanDados` derivada de
  uma espécie ou o `EstadoJogo`.
- **Animação (4.5–4.7)**: a IK voltou via `SkeletonModifier3D` (4.6). `LookAtModifier3D.relative` passou a ter
  padrão `false` (4.7). Há `Tween.tween_await()` (4.7). *Impacto*: o olhar da criatura na direção percebida, se for
  usado.
- **Navegação**: nada mudou no 4.7, e o servidor 2D se separou do 3D no 4.5, o que não afeta este jogo. O risco é de
  **escala** (12 criaturas), não de API.
- **Áudio (4.7)**: o padrão de `area_mask` virou `0` (só pesa no VS, com o áudio).

### NOT SOURCEABLE (a referência não cobre; não decidir sem verificar)

- Se `Compositor`/`CompositorEffect`, SMAA 1x e o Shader Baker existem no **GL Compatibility**: os módulos
  `rendering.md` e `current-best-practices.md` não dizem em que renderer cada um vale. Por isso a D12 os deixa fora
  do MVP.
- O custo do cel shading com contorno no Compatibility em hardware móvel: não há número no repositório.
- Limites de draw calls e de memória: `project.yaml` registra de propósito que não há número com fonte.

### Sistemas que tocam domínios HIGH/MEDIUM

Combate na Rede, Arenas e Movimento → Física (HIGH) · Entrada, HUD de exploração, HUD de luta e Tela da pasta →
Entrada/UI (HIGH) · Tempo e clima → Renderização (HIGH, luz e céu por período) · Dados de cartas e Scan → Resources
(MEDIUM) · IA de criatura → Navegação (MEDIUM, escala) e Animação (MEDIUM) · Câmera → Física (interpolação, HIGH).

---

## Technical Requirements Baseline

Foram extraídos de 21 GDDs, mais `project.yaml`/`game-concept.md` para a linha Plataforma. São **89 requisitos: 0
registrados e 89 provisórios** (TR registry: `docs/architecture/tr-registry.yaml` lido, com `requirements: []`).
**Todos os IDs abaixo são provisórios.** Não cite nenhum deles como permanente antes do `/architecture-review`.

Leitura: a extração usou os Greps por seção (Dependencies e Interactions with Other Systems de todos os GDDs, Detailed
Design de fluxo e dados, mais buscas dirigidas a fórmulas, ticks, sementes e INTENT UNKNOWN), e não a leitura inteira
de cada GDD. Nenhum GDD ficou sem contribuir. A lista é **resumida por sistema**; o detalhe numérico continua nos
GDDs.

| Req ID (provisório) | Sistema | Requisito | Domínio |
|---|---|---|---|
| TR-dados-001 | Dados de cartas | Toda carta é um Resource tipado `.tres`; `id` = nome do arquivo; catálogo manual ordenado | Core |
| TR-dados-002 | Dados de cartas | Separação entre espécie (`MonstroDados`) e carta escaneada (`ScanDados`, criada em jogo e serializável) | Core/Persistência |
| TR-dados-003 | Dados de cartas | `PoderDados` substitui `AtaqueDados`: uso de combate, efeito de terreno do elemento e `recarga_base` (sem movimento desde 2026-12-20, emenda do ADR-0003) | Core |
| TR-dados-004 | Dados de cartas | `NpcDados` com pasta fixa, 1 Local e nível; escada de 3 NPCs | Core |
| TR-dados-005 | Dados de cartas | Validação de conteúdo: espécie com 1–2 períodos e 1–2 climas favoritos (espécie sem favorito é erro detectável em teste) | Core |
| TR-dados-006 | Dados de cartas | As 15 passivas existem como dados, não só como código (gate) | Core |
| TR-dados-007 | Dados de cartas | Validação do deck: 3–8 cartas, orçamento 20, sem cópia, sem assinatura da própria espécie (R4) | Core |
| TR-entrada-001 | Entrada | Contextos Exploração / Rede / Interface, trocados pelo Fluxo (no Salão: Exploração andando, Interface nas estações) | Input |
| TR-entrada-002 | Entrada | Teclado/mouse e controle Xbox; "último dispositivo" para os ícones (4.7: DEVICE_ID_*) | Input |
| TR-entrada-003 | Entrada | Ações no InputMap; Pausa com Esc/Start | Input |
| TR-entrada-004 | Entrada | Ações de segurar e soltar (mirar, escanear só mirando, provocar, cancelar com Interagir) | Input |
| TR-fluxo-001 | Fluxo de cenas | Uma cena de jogo por vez (Região / Salão / Luta); Pré-luta, Resultado e Pausa como camadas | Core |
| TR-fluxo-002 | Fluxo de cenas | `ConfigPartida` com o Local sorteado entre os dois candidatos na transição; a Revanche sorteia de novo (R7) | Core |
| TR-fluxo-003 | Fluxo de cenas | Estado persistente da região ao descarregar (caminhos, objetos destruídos, itens); criaturas renascem | Persistência |
| TR-fluxo-004 | Fluxo de cenas | Último Nó usado (o jogo novo já registra o Nó inicial), NPCs vencidos, carta nova adiada para o Salão (R10, R12) | Core |
| TR-fluxo-005 | Fluxo de cenas | Transições: fade → carregamento → fade; transição estilizada ao entrar na Rede | Core/UI |
| TR-fluxo-006 | Fluxo de cenas | `--autoteste` e `--simular=N` vão direto a lutas IA×IA (headless) | Core |
| TR-fluxo-007 | Fluxo de cenas | Pausa por cima de qualquer cena jogável | Core |
| TR-tempo-001 | Tempo e clima | Relógio de 4 períodos (ciclo padrão de 1440 s, durações em dados); parado no Salão, na Luta e na Pausa; o descanso avança o período | Core |
| TR-tempo-002 | Tempo e clima | Clima por região sorteado na virada, com pesos e regra de não repetição (gerador com semente) | Core |
| TR-tempo-003 | Tempo e clima | Sinal de virada de período/clima com ordem fixa no quadro: relógio → IA → Scan (R11) | Core |
| TR-tempo-004 | Tempo e clima | Índice de momento favorável por espécie (0–2; auge = 2) | Core |
| TR-tempo-005 | Tempo e clima | Luz e céu por período a partir de tabela de dados; transição de 30 s sem pausa; avisos e marca dourada sempre visíveis | Rendering |
| TR-atributos-001 | Atributos e estado | Atributos 0–100 e derivados (velocidade, recargas, crítico, resistências) por fórmula pura | Core |
| TR-atributos-002 | Atributos e estado | Estado da carta ferida / normal / auge (fator 0,7 / 1,0 / 1,1); traço Calejada | Core |
| TR-atributos-003 | Atributos e estado | Teste de Ânimo (inspirado/abalado) mais bônus de traço, com teto conjunto de +10% (R8) | Core |
| TR-atributos-004 | Atributos e estado | Iniciativa pelo atributo do Local; regra de empate (INTENT UNKNOWN → D16) | Core |
| TR-camera-001 | Câmera | Câmera orbital com modos Explorar / Luta / Mirar; visor no centro horizontal, a 40% da altura | Rendering/Input |
| TR-camera-002 | Câmera | Trava em alvo (Tab/R3) nos dois contextos; candidatas vêm da IA de criatura | Core |
| TR-camera-003 | Câmera | Colisão: só o terreno empurra; obstáculos do grupo `fino` ficam transparentes; cavernas e penhascos | Physics |
| TR-camera-004 | Câmera | Inclinação com voador alto, pivô a 4,6 m (INTENT UNKNOWN → D16) | Core |
| TR-movimento-001 | Movimento | Explorador `CharacterBody3D`: andar, correr, agachar, escalar bordas ≤ 1,8 m, água funda, queda | Physics |
| TR-movimento-002 | Movimento | Fôlego (a "vida" do explorador); 1,0 s sem receber golpe depois de um dano (A5) | Core |
| TR-movimento-003 | Movimento | Eventos de ruído (posição, raio) para a Percepção | Core |
| TR-movimento-004 | Movimento | Derrota no mundo → volta ao Salão pelo último Nó usado | Core |
| TR-poderes-001 | Poderes | 1–2 assinaturas por espécie; recarga de 6–12 s; a 2ª ×1,5 | Core |
| TR-poderes-002 | Poderes | O mesmo executor serve o lutador, o explorador (chave do elemento, emenda de 2026-12-20 do ADR-0009) e a criatura selvagem | Core |
| TR-poderes-003 | Poderes | Efeitos de terreno sobre o cenário (capim, rocha, gêiser, névoa, pilar) na arena e na região (R13d) | Physics/Core |
| TR-poderes-004 | Poderes | 4 chaves por elemento, aprendidas no scan (substitui "até 3 ecos", 2026-12-20); uma chave emite 1 estímulo de elemento no ponto da chave (A3) | Core |
| TR-poderes-005 | Poderes | Capim em chamas: perigo de 10 Fôlego/s, alastramento, chuva apaga em 5 s | Core |
| TR-combate-001 | Combate | Duelo em tempo real: básico, esquiva, cartas e assinatura numa máquina de estados por lutador | Core |
| TR-combate-002 | Combate | Fórmula de dano completa, com o mínimo de 1 antes do escudo (R2) e `f_clima`, como função pura | Core |
| TR-combate-003 | Combate | Melhor de 3, round refeito, desempate único em 4 critérios com sorteio semeado (R6, R15) | Core |
| TR-combate-004 | Combate | Empurrão de 0,9 a 33 m/s; ring-out por queda decide o round; KO e ring-out no mesmo quadro = empate | Physics |
| TR-combate-005 | Combate | Aviso no chão/corpo para golpes grandes; hitstop de 0,05 s; câmera lenta de 0,5 s no ring-out | Rendering/Core |
| TR-combate-006 | Combate | Lutas IA×IA com a mesma semente dão o mesmo resultado | Core |
| TR-mao-001 | Cartas e mão | Mão de 3 com reposição; recarga = f(custo, Mente) | Core |
| TR-mao-002 | Cartas e mão | Descarte, reembaralho e reinício de monte/descarte/mão a cada round e no round refeito (R1) | Core |
| TR-mao-003 | Cartas e mão | Condições Desafio / Teste / Falha com o selo ATIVA | Core |
| TR-mao-004 | Cartas e mão | Passivas alteram a recarga e a mão (via `PassivaDados`) | Core |
| TR-arenas-001 | Arenas | A arena é uma cena com raiz `Arena`: obstáculos, perigos, esconderijos e armadilhas acionáveis | Core |
| TR-arenas-002 | Arenas | Estados por round mudam o clima lógico; o bônus de traço é avaliado uma vez, pelo estado inicial do Local (R14) | Core |
| TR-arenas-003 | Arenas | Penhascos e zonas de ring-out | Physics |
| TR-arenas-004 | Arenas | Consultas da arena para a IA (cobertura, esconderijos, perigos, trechos abertos) | Core |
| TR-arenas-005 | Arenas | O escondido é revelado a 4 m e nos últimos 15 s do round (A7) | Core |
| TR-iaduelista-001 | IA de duelista | Usa as mesmas ações do jogador | Core |
| TR-iaduelista-002 | IA de duelista | Estilo por NPC e nível; tempo de pensar; o Novato erra de propósito | Core |
| TR-iaduelista-003 | IA de duelista | Decisões com RNG semeado (simulação reproduzível) | Core |
| TR-percepcao-001 | Percepção | Medidor por criatura com 4 estados; visão (cone + linha de visão) e audição (eventos de ruído) | Physics/Core |
| TR-percepcao-002 | Percepção | Modificadores por período, clima, sono e auge | Core |
| TR-percepcao-003 | Percepção | Zonas de esconderijo (capim, névoa, caverna), invalidadas por fogo e por névoa aberta (R13b) | Core |
| TR-percepcao-004 | Percepção | Linha de visão com custo controlado para até 12 criaturas | Physics/Perf |
| TR-provocacao-001 | Provocação | Contrato `Estimulo` (tipo, posição, intensidade, elemento, origem), emitido sem conhecer a IA | Core |
| TR-provocacao-002 | Provocação | Arremesso com arco e ponto de queda; cancelar com Interagir | Physics/Input |
| TR-provocacao-003 | Provocação | Atenuação por chuva e vento; armadilhas de uso único que voltam quando a região recarrega | Core |
| TR-iacriatura-001 | IA de criatura | Camadas de comportamento por prioridade; decisões a 10 Hz | Core |
| TR-iacriatura-002 | IA de criatura | Temperamentos Arisca / Territorial / Curiosa em dados; comportamento por arquétipo de esqueleto, não por espécie | Core |
| TR-iacriatura-003 | IA de criatura | Poder espontâneo a cada 20–35 s; anúncio de poder (qual e quando) para o Scan | Core |
| TR-iacriatura-004 | IA de criatura | Navegação 3D em bosque, caverna e penhasco | Navigation |
| TR-iacriatura-005 | IA de criatura | Até 12 criaturas ativas; as que estão a mais de 60 m ficam em rotina simplificada | Perf |
| TR-iacriatura-006 | IA de criatura | Recálculo de estado no sinal de virada (R11); renascimento semeado (18–22% feridas) | Core |
| TR-iacriatura-007 | IA de criatura | A Arisca sai de cena além de 30 m e volta em 60 s (A5) | Core |
| TR-scan-001 | Scan | Marcar (mirando; a barra esvazia devagar ao soltar) e depois acompanhar sem mirar; raio pelo visor | Core/Physics |
| TR-scan-002 | Scan | Cada poder visto é registrado; o progresso se perde se a criatura sai de cena ou se a região recarrega | Core |
| TR-scan-003 | Scan | A conclusão cria a `ScanDados` lendo estado e traços no fim do quadro (R11) e tem prioridade sobre a derrota (R12) | Core |
| TR-scan-004 | Scan | Atributos capturados calculados por fórmula | Core |
| TR-travessia-001 | Travessia | Bloqueios abertos por efeito; estado permanente por região | Core/Persistência |
| TR-travessia-002 | Travessia | Alcance pela mira; criaturas também abrem bloqueios (R13d) | Core |
| TR-pasta-001 | Pasta | Coleção (ScanDados, poderes registrados, chaves, Locais) e montagens salvas | Persistência |
| TR-pasta-002 | Pasta | Validação e estados (inválida, Incompleta), Sugerir, descarte com confirmação (A6) | Core/UI |
| TR-pasta-003 | Pasta | Abre só no Salão e na Pré-luta | Core |
| TR-hudexp-001 | HUD de exploração | Visor, barra do scan, alerta por criatura, Fôlego, período e clima, lidos dos sistemas | UI |
| TR-hudexp-002 | HUD de exploração | Painel de carta nova adiado para o Salão (R12) | UI |
| TR-hudluta-001 | HUD de luta | Energia com rastro, mão, assinatura, placar, cronômetro, selos e ícones por dispositivo | UI |
| TR-telapasta-001 | Tela da pasta | Navegação completa por controle (foco duplo do 4.6); LB/RB trocam montagens | UI/Input |
| TR-telapasta-002 | Tela da pasta | Mostra os dois candidatos a Local e o estado inicial e traços (R7, R14) | UI |
| TR-plataforma-001 | Plataforma | 60 fps / 16,67 ms no PC (MVP) | Perf |
| TR-plataforma-002 | Plataforma | Mobile depois do MVP: nenhuma decisão do MVP pode impedir o porte (renderer, entrada, UI) | Perf/Rendering |
| TR-plataforma-003 | Plataforma | Sem rede, single-player | Core |

---

## System Layer Map

```
┌──────────────────────────────────────────────────────────────────────────────┐
│ PRESENTATION   HUD de exploração · HUD de luta · Tela da pasta               │
│                (VS: Áudio · Alpha: Menus) · efeitos visuais (Telegrafo...)   │
├──────────────────────────────────────────────────────────────────────────────┤
│ FEATURE        Exploração: Percepção · Provocação · IA de criatura · Scan    │
│                            · Travessia                                       │
│                Rede:       Cartas e mão · Arenas vivas · IA de duelista      │
│                Meta:       Pasta  (VS: Ecodex, Cântico, Ressonância...)      │
├──────────────────────────────────────────────────────────────────────────────┤
│ CORE           Atributos e estado · Câmera 3ª pessoa · Movimento do          │
│                explorador · Poderes-assinatura · Combate na Rede             │
├──────────────────────────────────────────────────────────────────────────────┤
│ FOUNDATION     Dados de cartas (autoload Dados) · Entrada (autoload Entrada) │
│                · Estado de jogo (autoload Jogo: EstadoJogo + RelogioMundo =  │
│                Tempo e clima) · Fluxo de cenas (autoload Fluxo)              │
│                (VS: Salvar e carregar)                                       │
├──────────────────────────────────────────────────────────────────────────────┤
│ PLATFORM       Godot 4.7.2 · Jolt · GL Compatibility · SDL3 · Windows (MVP)  │
└──────────────────────────────────────────────────────────────────────────────┘
        Regra de dependência: só para baixo. Para cima, só por sinal.
```

**Foundation.** Fica aqui o que vale para as duas metades do jogo e precisa existir antes de qualquer cena. O
**Estado de jogo** é um módulo de infraestrutura sem GDD próprio. Ele surgiu porque o Fluxo descarrega a cena anterior
(TR-fluxo-001) e a coleção, o progresso e o estado das regiões precisam continuar existindo. **Tempo e clima** mora
dentro dele (`RelogioMundo`), porque o relógio é global, atravessa as cenas, para no Salão e avança no descanso. Os
quatro módulos Foundation são autoloads (D2); todo o resto vive dentro das cenas. *Engine*: Entrada (HIGH, device IDs
do 4.7) e Tempo e clima (HIGH, luz e glow do 4.6).

**Core.** São os sistemas que o exploração e o duelo compartilham, ou que são gargalos (Atributos, Poderes e Combate
sustentam 8 sistemas). Seguindo o índice, o **Combate na Rede** fica no Core e não no Feature: Cartas, Arenas e IA de
duelista são construídos em cima dele. Os **Poderes-assinatura** são Core porque o mesmo executor atende o lutador, o
eco do explorador e a criatura selvagem (TR-poderes-002). *Engine*: Física (HIGH) em Combate, Movimento e Câmera.

**Feature.** É dividido em duas famílias que **não se enxergam**: a família Exploração não importa nada da família
Rede, e o contrário também vale. A ponte entre as duas é só de **dados**: a `ScanDados` que o Scan cria no
`EstadoJogo` e que a Pasta coloca na `ConfigPartida`. É essa separação que deixa construir o laço
"scan → carta → luta" cedo, com cada lado ainda mínimo.

**Presentation.** HUDs e telas só leem e mostram: escutam sinais e consultam getters, e nunca mudam o estado do jogo
(com exceção das intenções do jogador que passam pela Pasta). Os efeitos visuais (`Telegrafo`, `Explosao`,
`TextoFlutuante`) ficam aqui, chamados pela camada de baixo por uma fachada (`Efeitos`).

---

## Module Ownership

Leitura: **Possui** = estado exclusivo · **Expõe** = o que os outros podem ler ou chamar · **Consome** = o que lê ·
**APIs de engine** = com o risco.

### Foundation

| Módulo (onde) | Possui | Expõe | Consome | APIs de engine |
|---|---|---|---|---|
| `Dados` (autoload, `scripts/dados.gd`) | Índices `id → Resource` do catálogo; nada mutável | `monstro(id)`, `poder(id)`, `local(id)`, `npc(id)`, `passiva(id)`, `ajustes(tipo)`, `deck_sugerido()` | `dados/catalogo.tres` | `Resource`, `ResourceLoader` (LOW) |
| `Entrada` (autoload, novo) | Contexto ativo; último dispositivo | `contexto`, `definir_contexto()`, sinais `contexto_mudou`, `dispositivo_mudou` | eventos do `Input` | `InputEvent`, `DEVICE_ID_*` (**HIGH**, 4.7) |
| `Jogo` (autoload, novo) | `EstadoJogo` (coleção, progresso, estado por região, `semente_mundo`); nó filho `RelogioMundo` | `estado` (somente leitura por convenção), `registrar_scan()`, `registrar_vitoria()`, `estado_regiao(id)`; `RelogioMundo`: `periodo`, `clima(regiao)`, `indice_momento(especie)`, sinais `periodo_mudou`, `clima_mudou` | `Dados` | `Resource.duplicate_deep()` (MEDIUM, 4.5), `RandomNumberGenerator` |
| `Fluxo` (autoload, novo, absorve parte de `main.gd`) | Cena atual, pilha de camadas, `ConfigPartida` em montagem, último Nó | `ir_para_regiao()`, `ir_para_salao()`, `iniciar_luta(config)`, `pausar()`; sinais `cena_trocada`, `luta_terminou` | `Jogo`, `Entrada`, `Dados` | `ResourceLoader.load_threaded_request` (thread), `SceneTree.paused`, `process_mode` (LOW) |

### Core

| Módulo | Possui | Expõe | Consome | APIs de engine |
|---|---|---|---|---|
| Atributos (`scripts/nucleo/atributos.gd`, puro, estático) | Nada (funções) | `derivados(scan, ajustes)`, `teste_animo(rng)`, `bonus_traco()`, `iniciativa()` | `ScanDados`, `Ajustes*` | nenhuma |
| Câmera (`CameraOrbita` → modos) | Modo, pitch e yaw, alvo travado | `modo`, `frente_plana()`, `raio_visor()`, `travar(alvo)` | `Entrada`, candidatas da IA, grupo `fino` | `Camera3D`, `ShapeCast3D`/raycast, interpolação (**HIGH**) |
| Explorador (`scripts/mundo/explorador.tscn`) | Posição, Fôlego, postura | sinais `ruido_emitido`, `derrotado`, `folego_mudou` | `Entrada`, Câmera, Poderes (chaves) | `CharacterBody3D` + Jolt (**HIGH**) |
| Poderes (`ExecutorPoder`, componente) | Recargas das assinaturas e da chave | `pode_usar(poder)`, `usar(poder, alvo)`, sinal `poder_anunciado(poder, ator)` | `PoderDados`, Atributos | `Area3D`, grupo `alvo_terreno` (D15) |
| Combate (`Lutador`, `Combate`, `Batalha`) | Energia, escudo, estado da máquina, rounds, placar | `iniciar(config)`, sinais `round_terminou`, `luta_terminou(resultado)`, `dano_aplicado` | `ConfigPartida`, Poderes, Mão, Arena, `ControleLutador` | `CharacterBody3D` + Jolt (**HIGH**) |

### Feature

| Módulo | Possui | Expõe | Consome | APIs de engine |
|---|---|---|---|---|
| Percepção (componente da criatura) | Medidor e estado de alerta, última posição vista | `estado_alerta`, sinal `alerta_mudou` | ruído do explorador, `CanalEstimulos`, zonas de esconderijo, `RelogioMundo` | raycast de linha de visão (orçado), `Area3D` (MEDIUM) |
| Provocação (componente do explorador + armadilhas) | Arremesso em curso, recarga | emite `Estimulo` no `CanalEstimulos` | `Entrada`, `RelogioMundo` | física de projétil simples |
| IA de criatura (`Criatura.tscn`: modelo + `Percepcao` + `CerebroCriatura` + `NavigationAgent3D` + `ExecutorPoder`) | Camada de comportamento ativa, estado ferida/normal/auge, habituação | sinais `poder_anunciado`, `saiu_de_cena`; getters de estado | `RelogioMundo`, `CanalEstimulos`, `Dados` | `NavigationAgent3D` (MEDIUM, escala), `AnimationTree` (MEDIUM) |
| Scan (componente do explorador) | Alvo marcado, progresso, poderes vistos | sinais `marcacao_mudou`, `poder_registrado`, `carta_concluida(scan)` | Câmera, Criatura, `RelogioMundo`, `Jogo` | raycast pelo visor |
| Travessia (`Bloqueio`, alvo de terreno) | Aberto/fechado | `receber_efeito_terreno()`, sinal `aberto` | `Jogo.estado_regiao` | `StaticBody3D`/`Area3D` |
| Cartas e mão (`MaoCartas`) | Monte, descarte, mão, recargas | `usar(i)`, `reiniciar_round(rng)`, sinal `mao_mudou` | deck da `ConfigLutador`, `Passivas` | nenhuma |
| Arenas (`Arena`, `Perigo`, `Obstaculo`, armadilhas) | Estado do round, clima lógico, armadilhas | `consultas` (cobertura, esconderijo, perigos), `zona_queda`, sinal `estado_round_mudou` | `LocalDados`, Poderes | `Area3D` (ring-out), `StaticBody3D` |
| IA de duelista (`ControleIA` : `ControleLutador`) | Plano tático | as mesmas intenções do `ControleJogador` | Arena (consultas), Mão, `NpcDados` | nenhuma nova |
| Pasta (`scripts/nucleo/pasta.gd`, lógica pura) | Nada próprio: opera sobre `EstadoJogo.colecao` e `montagens` | `validar(montagem) -> ResultadoValidacao`, `sugerir()`, `montar_config()` | `Jogo`, `Dados` | nenhuma |

### Presentation

| Módulo | Possui | Consome | APIs de engine |
|---|---|---|---|
| HUD de exploração, HUD de luta, Tela da pasta (`CanvasLayer`/`Control`) | Só o estado visual | sinais e getters dos sistemas acima; `Entrada.dispositivo_mudou` | `Control`, foco duplo (**HIGH**, 4.6), `RichTextLabel` (4.7), linhas de `CanvasItem` (4.7) |

### Dependências (resumo)

```
 HUD exp ──► Scan, Percepção, RelogioMundo        HUD luta ──► Combate, Mão
 Tela pasta ──► Pasta ──► Jogo, Dados
 Scan ──► Câmera, Criatura(sinais), RelogioMundo, Jogo
 Criatura ──► Percepção ──► CanalEstimulos ◄── Provocação, Poderes(eco)
 Criatura, Lutador, Explorador ──► ExecutorPoder ──► alvo_terreno (Travessia, Arena, cenário)
 Combate ──► Mão, Arena, Atributos, ControleLutador ◄── ControleJogador | ControleIA
 Fluxo ──► Jogo, Entrada, Dados          (todos) ──► Dados (somente leitura)
```

---

## Data Flow

### 1. Caminho do quadro (exploração)

```
_physics_process (60 Hz)                          _process (por quadro)
Entrada ─► Explorador.move_and_slide ─► ruído ─┐   RelogioMundo (prio −100) ─► periodo_mudou ─┐
            Câmera (frente plana)               │                                     IA recalcula (síncrono, R11)
Criatura: NavigationAgent3D ─► move_and_slide   │   CerebroCriatura: tick a 10 Hz, escalonado ◄┘
                                                ▼        (cada criatura num quadro diferente)
                                      Percepção (sinais)  Scan (prio +100): lê estado e traços ─► carta_concluida
                                                                                 └─► Jogo.registrar_scan(ScanDados)
                                                          HUDs: escutam sinais; nada de polling por $NodePath
```

O movimento e a colisão ficam no `_physics_process` (60 Hz, com interpolação ligada). As decisões ficam no
`_process`, em ordem fixa por `process_priority` (D8). O `RelogioMundo` roda primeiro. A IA reage **dentro do sinal**
de virada, e o Scan roda por último e fecha o scan com o estado do mesmo instante (R11). A IA a 10 Hz é **escalonada**:
um `AgendadorIA` da Região distribui as criaturas pelos quadros, e as que estão a mais de 60 m só se deslocam
(TR-iacriatura-005). Isso evita um pico a cada 100 ms.

### 2. Caminho do quadro (luta)

```
ControleJogador | ControleIA ─► intenções ─► Lutador.MaquinaEstados ─► move_and_slide (Jolt)
                                              └─► ExecutorPoder/MaoCartas ─► Projetil / área / investida
Combate.calcular_dano (função pura, rng da luta) ─► Energia ─► sinais ─► HUD de luta
Arena.zona_queda (Area3D body_entered) ─► Batalha: ring-out ─► round_terminou ─► (2 rounds) luta_terminou ─► Fluxo
```

### 3. Comunicação por sinais

As chamadas descem e os sinais sobem. A raiz de cada cena (`Regiao`, `Salao`, `Batalha`) é a **raiz de composição**:
no `_ready()` ela injeta as referências (`criatura.configurar(relogio, canal_estimulos, rng)`) e liga os sinais.
**Não há EventBus global (D3).** A única "difusão" é o `CanalEstimulos`, um nó da Região que recebe `Estimulo` de
quem emite (pedra, eco, armadilha, ruído) e o entrega às criaturas próximas. É um canal com escopo de cena, que some
quando a região é descarregada, e é ele que mantém a Provocação sem conhecer a IA (o ciclo evitado no índice).

### 4. Estado entre cenas e save/load

```
Região ──descarregar──► Jogo.estado.regioes[id] = {caminhos_abertos, destruidos, itens}   (criaturas não)
Scan ──► Jogo.estado.colecao.scans += ScanDados (nova, duplicate_deep da base)            (R12: antes da derrota)
Pré-luta ─► Pasta.montar_config() ─► ConfigPartida{jogador, npc, local sorteado, semente} ─► Fluxo ─► Batalha
Batalha ─► ResultadoLuta ─► Fluxo ─► Jogo.registrar_vitoria(npc) (Local do NPC entra na coleção, R9)
VS: Jogo.estado ──serializar──► user://  (formato na ADR-0018; nunca .tres com script embutido)
```

No MVP não há save: o `EstadoJogo` vive na memória enquanto o jogo roda (D4). Ele é desenhado desde já para ser
serializável: só tipos simples, `id`s de catálogo e Resources de dados, sem nenhum Node.

### 5. Ordem de inicialização

`Dados` (indexa o catálogo) → `Entrada` → `Jogo` (cria o `EstadoJogo` novo, com a semente e o Nó inicial
registrado, R10) → `Fluxo` (lê a linha de comando: `--simular` / `--autoteste` vão direto à luta) → `main.tscn`
→ primeira cena. Dentro de cada cena, a raiz de composição configura os filhos antes do primeiro quadro.

### Fronteiras de thread

Só o **carregamento** de Região, Arena e Salão cruza threads (`load_threaded_request` durante o fade, D10). A
instanciação e todo o resto ficam no thread principal. Nenhum sistema de jogo usa threads no MVP.

---

## API Boundaries

Os contratos estão em GDScript. Os nomes seguem `project.yaml` (classes em PascalCase e sinais no passado). Os tipos
de engine usados (`Resource`, `Node3D`, `RandomNumberGenerator`, `Signal`) existem sem mudança de assinatura no 4.7.
Cuidado com o 4.7: um override com retorno tipado precisa de `return` explícito.

```gdscript
# --- Foundation ---------------------------------------------------------------
# Dados (autoload): somente leitura. Garante: nunca devolve um Resource que outro sistema possa alterar.
func monstro(id: StringName) -> MonstroDados
func poder(id: StringName) -> PoderDados
func npc(id: StringName) -> NpcDados
func passiva(id: StringName) -> PassivaDados
func ajustes(tipo: StringName) -> Resource          # AjustesCombate, AjustesScan... (D6)

# Entrada (autoload)
enum Contexto { EXPLORACAO, REDE, INTERFACE }
signal contexto_mudou(novo: Contexto)
signal dispositivo_mudou(tipo: StringName)          # &"teclado_mouse" | &"controle"; decide pelo TIPO do evento (4.7)
func definir_contexto(c: Contexto) -> void          # invariante: só o Fluxo chama

# Jogo (autoload) + RelogioMundo (filho)
var estado: EstadoJogo                               # leitura livre; escrita só pelos métodos abaixo
func registrar_scan(scan: ScanDados) -> void         # garante: selo NOVA e painel adiado (R12)
func registrar_vitoria(npc: NpcDados) -> bool        # true se foi a 1ª vitória (Local registrado, R9)
func estado_regiao(id: StringName) -> EstadoRegiao
signal periodo_mudou(periodo: StringName)            # emitido no _process de prioridade −100 (D8)
signal clima_mudou(regiao: StringName, clima: StringName)
func indice_momento(especie: MonstroDados) -> int    # 0..2

# Fluxo (autoload)
func iniciar_luta(config: ConfigPartida) -> void     # invariante: config validada pela Pasta; Local já sorteado
signal luta_terminou(resultado: ResultadoLuta)

# --- Core ---------------------------------------------------------------------
# ControleLutador (base de ControleJogador e ControleIA; D14)
@abstract class_name ControleLutador extends Node
@abstract func intencoes(delta: float) -> IntencoesLutador   # mover, basico, esquiva, carta(i), assinatura

# ExecutorPoder (lutador, explorador/eco e criatura)
func pode_usar(poder: PoderDados) -> bool
func usar(poder: PoderDados, mira: Vector3) -> void
signal poder_anunciado(poder: PoderDados, ator: Node3D)      # o Scan conta este sinal (A3: interrompido conta)

# Contrato de terreno (D15): todo objeto no grupo &"alvo_terreno"
func receber_efeito_terreno(efeito: EfeitoTerreno, origem: Node3D) -> bool   # true = o efeito mudou o objeto

# Combate: funções puras e estáticas, testáveis sem cena
static func calcular_dano(ctx: ContextoDano, rng: RandomNumberGenerator) -> ResultadoDano   # R2
static func desempatar(a: PlacarLutador, b: PlacarLutador, rng: RandomNumberGenerator) -> int  # R15

# --- Feature ------------------------------------------------------------------
class_name Estimulo extends RefCounted   # tipo, posicao, intensidade, elemento, origem
# CanalEstimulos (nó da Região)
func emitir(e: Estimulo) -> void          # garante: entrega só às criaturas no raio; não conhece a IA
signal estimulo_emitido(e: Estimulo)

# Criatura
signal poder_anunciado(poder: PoderDados, criatura: Criatura)
signal saiu_de_cena(criatura: Criatura)   # A5: o Scan zera o progresso
func estado_momento() -> StringName       # &"ferida" | &"normal" | &"auge"; válido no fim do quadro

# Scan
signal carta_concluida(scan: ScanDados)   # garante: estado e traços do mesmo instante (R11)

# Pasta (puro)
static func validar(m: Montagem, colecao: Colecao) -> ResultadoValidacao   # ok | motivos[] | incompleta
static func montar_config(m: Montagem, npc: NpcDados, rng: RandomNumberGenerator) -> ConfigPartida  # sorteia o Local (R7)

# Arena (consultas para a IA de duelista)
func pontos_cobertura(de: Vector3) -> PackedVector3Array
func perigos_ativos() -> Array[Perigo]
signal estado_round_mudou(estado: StringName, clima_logico: StringName)
```

**Invariantes gerais.** (1) Nenhuma função de regra lê `randf()` global: o `rng` é sempre um parâmetro (D7). (2)
Resources de catálogo nunca são alterados em jogo; um valor derivado é sempre uma cópia (`duplicate_deep()`). (3)
Um sinal emitido durante o `_physics_process` não pode trocar de cena: quem recebe adia com `call_deferred` (vale para
o Fluxo).

---

## ADR Audit

**Não há nenhuma ADR** em `docs/architecture/` (só existe `tr-registry.yaml`, vazio). A checagem de qualidade das
ADRs, portanto, não se aplica, e a cobertura de rastreabilidade é **0 de 89: todos os requisitos são gaps**. A tabela
abaixo agrupa os gaps por ADR que deve cobri-los. É a forma resumida que o `standard` pede. O mapa requisito a
requisito fica para o `/architecture-review`, que cria a matriz de rastreabilidade.

| ADR prevista | Requisitos (provisórios) cobertos | Status |
|---|---|---|
| ADR-0001 | TR-dados-003, TR-dados-007, TR-mao-002 (divergências entre protótipo e GDD) | ❌ GAP |
| ADR-0002 | TR-tempo-001, TR-fluxo-003, TR-fluxo-004, TR-dados-002, TR-pasta-001, TR-provocacao-001 (canal) | ❌ GAP |
| ADR-0003 | TR-dados-001..007, TR-mao-004, TR-poderes-001, TR-iacriatura-002 | ❌ GAP |
| ADR-0004 | TR-fluxo-001, -002, -005, -006, -007, TR-pasta-003, TR-entrada-001 | ❌ GAP |
| ADR-0005 | TR-tempo-002, -003, TR-iacriatura-006, TR-scan-003, TR-combate-003, -006, TR-iaduelista-003, TR-fluxo-002 | ❌ GAP |
| ADR-0006 | TR-entrada-001..004, TR-telapasta-001 | ❌ GAP |
| ADR-0007 | TR-combate-004, TR-arenas-003, TR-movimento-001, TR-camera-003, TR-provocacao-002 | ❌ GAP |
| ADR-0008 | TR-plataforma-001..003, TR-iacriatura-005, TR-percepcao-004, TR-tempo-005 | ❌ GAP |
| ADR-0009 | TR-poderes-001..005, TR-travessia-001..002, TR-arenas-001 | ❌ GAP |
| ADR-0010 | TR-iacriatura-001..007, TR-camera-002 | ❌ GAP |
| ADR-0011 | TR-combate-001, -002, TR-atributos-001..004, TR-movimento-001..004, TR-mao-001..003, TR-iaduelista-001 | ❌ GAP |
| ADR-0012 | TR-camera-001..004 | ❌ GAP |
| ADR-0013 | TR-percepcao-001..004, TR-provocacao-001..003, TR-movimento-003 | ❌ GAP |
| ADR-0014 | TR-scan-001..004, TR-tempo-004 | ❌ GAP |
| ADR-0015 | TR-arenas-001..005, TR-iaduelista-001..002, TR-combate-005 | ❌ GAP |
| ADR-0016 | TR-hudexp-001..002, TR-hudluta-001, TR-telapasta-001..002, TR-pasta-002 | ❌ GAP |

Todo TR da baseline aparece em pelo menos uma linha. Contagem: 0 cobertos e 89 gaps.

### Divergências conhecidas entre protótipo e GDD (vale o GDD, D1)

| Tema | Protótipo hoje | GDD (manda) |
|---|---|---|
| Tipo da carta de golpe | `AtaqueDados` | `PoderDados`, com efeito de terreno do elemento (A3; sem movimento desde 2026-12-20) |
| Deck | 6–10 cartas | 3–8, orçamento 20 (R4) |
| Monstro na luta | espécie (`MonstroDados`) | `ScanDados`, com atributos capturados |
| Local | escolhido no loadout | sorteado entre o do jogador e o do NPC (R7) |
| Oponente | loadout aleatório (`gerar_loadout_ia`) | `NpcDados`, escada de 3 (R9) |
| Cântico | na luta | Vertical Slice (A4) |
| Passivas | código em `passivas.gd` | dados (`PassivaDados`, D5) |
| Aleatoriedade | `randf`/`randi` em `batalha`, `lutador`, `controle_ia`, `perigo` e `dados` | RNG semeado e injetado (D7) |
| Esc | só solta o mouse | abre a Pausa (D16) |

---

## Required ADRs

Os números são uma sugestão de ordem; o `/architecture-decision` atribui o número final. **Crítica** = obrigatória
no `standard` antes de codar a camada correspondente.

### Antes de qualquer código (Foundation)

| # | Título | Domínio | Risco de engine | Crítica | TRs |
|---|---|---|---|---|---|
| ADR-0001 | O GDD manda: evolução incremental do protótipo em `prototipo/` e organização de pastas | Core | LOW | **Sim** | TR-dados-003, TR-dados-007, TR-mao-002 |
| ADR-0002 | Autoloads mínimas (`Dados`, `Entrada`, `Jogo`, `Fluxo`), `EstadoJogo` e comunicação por sinais sem barramento global | Core | LOW | **Sim** | TR-tempo-001, TR-fluxo-003/004, TR-dados-002, TR-pasta-001, TR-provocacao-001 |
| ADR-0003 | Modelo de dados das cartas: espécie × `ScanDados`, `PoderDados`, `NpcDados`, `PassivaDados` e `Ajustes*` | Core | MEDIUM (`duplicate_deep` 4.5; override tipado 4.7) | **Sim** | TR-dados-001..007, TR-mao-004, TR-poderes-001, TR-iacriatura-002 |
| ADR-0004 | Fluxo de cenas: `CenaAtual`, camadas, carregamento em thread e Pausa | Core | LOW | **Sim** | TR-fluxo-001/002/005/006/007, TR-pasta-003, TR-entrada-001 |
| ADR-0005 | Determinismo: RNG semeado e injetado, ordem no quadro por `process_priority` (R11) | Core | MEDIUM (interpolação refeita no 4.5) | **Sim** | TR-tempo-002/003, TR-iacriatura-006, TR-scan-003, TR-combate-003/006, TR-iaduelista-003, TR-fluxo-002 |
| ADR-0006 | Entrada: contextos, último dispositivo e Pausa | Input | **HIGH** (DEVICE_ID 4.7, SDL3 4.5, foco duplo 4.6) | **Sim** | TR-entrada-001..004, TR-telapasta-001 |
| ADR-0007 | Física: Jolt, atores `CharacterBody3D`, empurrão até 33 m/s, ring-out por zona de queda, 60 Hz com interpolação | Physics | **HIGH** (Jolt padrão 4.6; `WorldBoundaryShape3D` 4.7) | **Sim** | TR-combate-004, TR-arenas-003, TR-movimento-001, TR-camera-003, TR-provocacao-002 |
| ADR-0008 | Orçamentos de desempenho (PC agora, mobile depois) e GL Compatibility | Rendering | **HIGH** (glow 4.6; recursos sem fonte no Compatibility) | **Sim** | TR-plataforma-001..003, TR-iacriatura-005, TR-percepcao-004, TR-tempo-005 |

### Antes do sistema correspondente (Core e Feature)

| # | Título | Domínio | Risco de engine | Crítica | TRs |
|---|---|---|---|---|---|
| ADR-0009 | Poderes: `ExecutorPoder` compartilhado e contrato `alvo_terreno` | Core/Physics | MEDIUM | **Sim** | TR-poderes-001..005, TR-travessia-001/002, TR-arenas-001 |
| ADR-0010 | IA de criatura: camadas, agendamento escalonado a 10 Hz, `NavigationAgent3D`, LOD a 60 m | Navigation/Core | MEDIUM | **Sim** | TR-iacriatura-001..007, TR-camera-002 |
| ADR-0011 | Atores por composição (Lutador, Explorador, Criatura), `ControleLutador` e regras puras testáveis | Core | MEDIUM (`@abstract` 4.5; override 4.7) | Não (deve ter) | TR-combate-001/002, TR-atributos-001..004, TR-movimento-001..004, TR-mao-001..003, TR-iaduelista-001 |
| ADR-0012 | Câmera única com modos Explorar / Luta / Mirar | Rendering/Physics | **HIGH** (interpolação) | Não | TR-camera-001..004 |
| ADR-0013 | Estímulos (`CanalEstimulos`) e percepção com raycasts orçados | Physics/Core | MEDIUM | Não | TR-percepcao-001..004, TR-provocacao-001..003, TR-movimento-003 |
| ADR-0014 | Scan: marcação, registro de poderes e criação da `ScanDados` no fim do quadro | Core | LOW | Não | TR-scan-001..004, TR-tempo-004 |
| ADR-0015 | Arenas vivas (estados por round, armadilhas, consultas) e IA de duelista | Core | LOW | Não | TR-arenas-001..005, TR-iaduelista-001/002, TR-combate-005 |
| ADR-0016 | HUD e telas: ligação por sinais, tema, foco duplo, ícones por dispositivo | UI | **HIGH** (4.6/4.7) | Não | TR-hudexp-*, TR-hudluta-001, TR-telapasta-*, TR-pasta-002 |
| ADR-0017 | Testes: gdUnit4 headless, regras puras e simulação IA×IA como teste de integração | Core | LOW (gdUnit4 6.2.2 roda no 4.7.2, fora da lista oficial) | Não | transversal |

### Pode ficar para depois

- **ADR-0018**: Save e formato de serialização (VS). O formato não pode carregar `.tres` com script vindo de
  `user://`; o ADR decide entre JSON e `var_to_bytes` sem objetos.
- Shader de cel shading com contorno no GL Compatibility (depois de medir o custo).
- Áudio: buses e pool de SFX (VS).
- Toque e `VirtualJoystick` (4.7) na versão mobile.

### Ordem de implementação: o laço primeiro (D17)

1. **Marco A, laço mínimo** (valida o maior risco que falta). ADRs 0001–0008 → `ScanDados`, `PoderDados`,
   `NpcDados` → `Jogo`/`EstadoJogo` → `Fluxo` mínimo (Região cinza → Salão → Pré-luta → Luta → Resultado) →
   Explorador com câmera em Explorar/Mirar → **uma** criatura (Rotina e poder espontâneo com anúncio, sem Percepção)
   → Scan (marcar e acompanhar) gerando uma `ScanDados` com estado fixo → o Lutador lê a `ScanDados` → melhor de 3
   contra o Novato. *Pronto quando* a carta escaneada entra na luta e os atributos capturados mudam o resultado.
2. **Marco B, o momento.** `RelogioMundo` e clima, estado ferida/normal/auge e ordem R11, Percepção, Provocação,
   `CanalEstimulos`, IA completa com 3 temperamentos, Travessia com um eco.
3. **Marco C, a Rede viva.** Arenas com armadilha, ring-out e estados por round, escada de 3 NPCs, Pasta e Tela da
   pasta completas, HUDs finais e passivas como dados ligadas à mão.

---

## Architecture Principles

1. **O GDD manda; o protótipo é o ponto de partida.** Quando divergem, vale o GDD, e a divergência vira uma story
   de refatoração, não um remendo. O código evolui dentro de `prototipo/`, um sistema por vez e sem reescrita, porque
   é um projeto hobby de uma pessoa só e o protótipo já tem luta jogável.
2. **Composição Godot.** O projeto usa cenas `.tscn` compostas por nós, Resources tipados para tudo que é dado
   (cartas, passivas, ajustes, NPCs) e sinais para subir eventos. As autoloads ficam restritas ao que **precisa**
   atravessar as cenas: são 4, e cada nova exige uma ADR.
3. **A regra é separada do nó.** Fórmulas e decisões (dano, desempate, validação do deck, atributos capturados)
   são funções puras com os dados e o `rng` como parâmetro. Os nós só ligam essas funções à física, à animação e à
   UI. É assim que tudo isso vira teste do gdUnit4 sem abrir uma cena, e nenhum número de gameplay fica fixo no
   código.
4. **O determinismo é projetado.** RNG semeado e injetado, ordem de quadro explícita e lutas IA×IA reproduzíveis.
   Os GDDs dependem disso (R11, R15, sorteio do Local, renascimento), e é isso que deixa o `--simular` servir como
   ferramenta de balanceamento.
5. **O mobile entra no orçamento desde o início.** É 60 fps no PC, mas nada entra no MVP se impedir o porte: sem
   recurso só do Forward+, com IA escalonada, raycasts contados e criaturas com LOD. Legibilidade (aviso visível,
   marca dourada) vem antes de efeito.

### Orçamentos provisórios (D11; revisar no `/perf-profile`)

São **metas de projeto, não fatos da engine**. Os números foram escolhidos aqui e ainda não têm medição.

| Item | PC (MVP) | Mobile (depois do MVP) |
|---|---|---|
| Quadro | 16,67 ms (60 fps) | 33,3 ms (30 fps) como piso; 60 fps desejável |
| Lógica GDScript (`_process` + `_physics_process`) | ≤ 4 ms | ≤ 6 ms |
| IA de criatura (12 ativas, 10 Hz escalonado) | ≤ 1,5 ms por quadro | ≤ 2,5 ms |
| Física (Jolt) | ≤ 2,5 ms | ≤ 4 ms |
| Raycasts de percepção | ≤ 24 por quadro (2 por criatura) | ≤ 12 |
| Renderização | ≤ 8 ms | ≤ 20 ms |
| Troca de cena (fade + carga) | ≤ 2 s | ≤ 4 s |
| Draw calls e memória | sem número com fonte: medir na região do MVP e fixar na ADR-0008 | idem |

---

## Open Questions

**INTENT UNKNOWN do gate com padrão provisório (D16).** Cada um é um ajuste em dados, e o game-designer confirma ou
troca na próxima revisão do GDD correspondente.

| Questão | Padrão provisório | Por quê |
|---|---|---|
| Empate de iniciativa (`atributos-e-estado.md`) | **Sorteio com a semente da luta** (`AjustesCombate.iniciativa_empate = &"sorteio"`) | "Favorecer o jogador" não faz sentido em IA×IA (`--simular`), e o R15 já usa sorteio semeado como último critério |
| Teto de 100 no atributo de luta | **Sem teto** no atributo; cada fórmula derivada mantém o seu limite (ex.: `max(0,4; 1 − mente × 0,004)`) | O teto conjunto de +10% (R8) já limita o bônus; cortar em 100 apagaria o efeito do auge nos monstros de base 91 ou mais |
| Pausa × Esc (`entrada-e-controle.md`) | **Esc/Start abrem a Pausa**, que solta o mouse; o comportamento antigo deixa de existir | Um botão por função; a Pausa é uma camada do Fluxo com `process_mode` próprio |
| Inclinação da câmera com voador alto | No MVP, **o limite de inclinação vai até −1,1 rad**, sem ajuste automático; revisar no playtest | É menor e reversível; o ajuste automático pode virar um modo da câmera depois |
| Nomes dos gatilhos das passivas (`cartas-e-mao.md`) | **Manter os nomes atuais** de `passivas.gd` como valores de `PassivaDados.Gatilho` (`ao_esquivar`, `ao_usar_carta`, `ao_saltar`, `ao_acertar`, `ao_receber_dano`, `ao_ser_empurrado`, `ao_curar`...). `ao_concluir_cantico` fica declarado e sem efeito até o VS | Preserva as 15 passivas que já foram jogadas |

**Ainda em aberto (resolver antes da camada indicada):**

- **Hardware de referência do PC e do celular-alvo**: sem ele, os orçamentos não têm como ser verificados. Precisa
  estar definido antes da ADR-0008.
- **Draw calls e memória**: o número sai da primeira medição na região do MVP (ADR-0008).
- **O `move_and_slide()` com Jolt a 33 m/s não atravessa colisores finos?** É NEEDS VERIFICATION. O teste vai na
  ADR-0007, antes do refactor do Combate.
- **Recursos no GL Compatibility** (Compositor, SMAA, Shader Baker): NOT SOURCEABLE na referência. Conferir na
  documentação oficial antes de qualquer pós-processamento (ADR-0008).
- **Renderer do mobile**: continuar no Compatibility ou testar o Mobile? Decidir depois do MVP, com medição.
- **Formato do save** (ADR-0018, antes do VS).
- **gdUnit4 no 4.7.2**: roda (6.2.2), mas o README não lista o 4.7.2. Fixar a versão no `/test-setup`.
- **INTENT UNKNOWN que não afetam a arquitetura**: duas direções no mesmo quadro no Cântico (VS) e o tempo do rastro
  de dano da HUD (~0,6 s). Ficam com o designer.
- **Bidirecionalidade e revisão dos GDDs**: os GDDs não passaram pelo `/design-review` (ver Document Status). Se uma
  revisão futura mudar um contrato entre sistemas, esta arquitetura e as ADRs afetadas precisam ser atualizadas.
