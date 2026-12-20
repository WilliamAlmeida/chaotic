# Control Manifest

> **Engine**: Godot 4.7 (instalado 4.7.2.stable), GDScript, GL Compatibility, física 3D Jolt
> **Last Updated**: 2026-11-16
> **Manifest Version**: 2026-12-20 (emenda: chaves por elemento, ADR-0003 e ADR-0009)
> **ADRs Covered**: ADR-0001, ADR-0002, ADR-0003, ADR-0004, ADR-0005, ADR-0006, ADR-0007, ADR-0008, ADR-0009, ADR-0010
> **Status**: Active — regenerate with `/create-control-manifest update` when ADRs change

`Manifest Version` é a data em que este manifesto foi gerado. As stories a embutem quando são escritas, e o
`/story-readiness` compara a versão da story com esta para achar stories escritas contra regras antigas. Sempre
igual a `Last Updated`.

Este manifesto é a folha de consulta do programador, tirada das 10 ADRs Accepted, de `project.yaml`, das preferências
técnicas e da referência de engine. Para saber **por que** uma regra existe, leia a ADR. Nenhuma regra aqui é inventada:
cada uma cita a fonte.

**ADRs deixadas de fora**: nenhuma das 10 existentes. **Ainda não escritas** (e portanto sem regra aqui): ADR-0011
(atores por composição, `ControleLutador`), ADR-0012 (câmera), ADR-0013 (estímulos e percepção), ADR-0014 (Scan),
ADR-0015 (arenas e IA de duelista), ADR-0016 (HUD e telas), ADR-0017 (testes). Até elas serem aceitas, o código desses
sistemas segue o GDD, `architecture.md` (Module Ownership e API Boundaries) e as regras globais abaixo.

**Decidido pelo Claude (2026-11-16)**: onde a ADR traz o mesmo mandamento para duas camadas, a regra aparece na camada
do sistema que ela governa e é repetida em Global Rules quando vale para todas.

---

## Foundation Layer Rules

*Applies to: organização do projeto, autoloads e estado de jogo, modelo de dados, fluxo de cenas, determinismo, entrada,
orçamentos de desempenho*

### Required Patterns

**Organização (ADR-0001)**
- **O GDD manda.** Quando o protótipo e um GDD divergem, vale o GDD; se o GDD estiver errado, corrige-se o GDD primeiro
  — source: ADR-0001
- **Evolução, não reescrita**: o código de produção fica em `prototipo/`, um sistema por vez, com o jogo rodando entre
  uma story e outra; cada divergência vira uma story de refatoração com critério tirado do GDD — source: ADR-0001
- Código novo vai para `scripts/nucleo/` (regras puras, tipos compartilhados, `EstadoJogo`), `scripts/mundo/` (família
  Exploração) ou `scripts/luta/` (família Rede). Resources de dados ficam em `scripts/recursos/`; `.tres` em
  `dados/<tipo>/`; autoloads em `scripts/` — source: ADR-0001
- Um arquivo **existente** só muda de pasta numa story que já o altera, e o `.uid` vai junto no mesmo commit
  (FileSystem do editor, ou `git mv` do `.gd` e do `.gd.uid`) — source: ADR-0001
- Testes ficam em `prototipo/tests/unit/<sistema>/` e `prototipo/tests/integration/<sistema>/` — source: ADR-0001
- Toda story que mexe na luta termina com `--autoteste` rodando sem erro — source: ADR-0001
- Todo override com retorno tipado tem `return` explícito em todos os caminhos (4.7) — source: ADR-0001, ADR-0003,
  ADR-0009, ADR-0010
- Cântico fica no código, inalcançável no MVP (`ConfigLutador.cantico = null`) — source: ADR-0001

**Autoloads, estado e sinais (ADR-0002)**
- Exatamente **4 autoloads, nesta ordem**: `Dados`, `Entrada`, `Jogo`, `Fluxo` — source: ADR-0002
- `EstadoJogo` (`scripts/nucleo/estado_jogo.gd`, `extends Resource`) guarda só tipos simples, `id`s de catálogo e
  Resources de dados (`ScanDados`, `Montagem`, `EstadoRegiao`); a autoload `Jogo` o cria no `_ready()` e o mantém na
  memória — source: ADR-0002
- Leitura de `Jogo.estado` é livre; **escrita só pelos métodos de `Jogo`** (`registrar_scan`, `registrar_vitoria`,
  `salvar_estado_regiao`, `registrar_no`...) — source: ADR-0002
- Dado do catálogo guardado no `EstadoJogo` é **cópia** (`duplicate_deep()`) — source: ADR-0002, ADR-0003
- A raiz de cada cena (`Regiao`, `Salao`, `Batalha`) é a raiz de composição: injeta referências por `configurar(...)` e
  liga os sinais; sinais sobem, chamadas descem — source: ADR-0002
- Difusão muitos-para-muitos usa um **canal que é nó da cena** (ex.: `CanalEstimulos` da Região) — source: ADR-0002
- Funções de regra em `scripts/nucleo/` recebem dados e `rng` por parâmetro (não acessam autoloads) — source: ADR-0002,
  ADR-0005
- Conexões de sinal usam `Callable` tipado (`sinal.connect(_metodo)`); HUDs reagem a sinais — source: ADR-0002
- Escrita do `Jogo` por quem: raízes de composição e `Fluxo`; `Entrada.definir_contexto` só o `Fluxo` — source: ADR-0002

**Modelo de dados (ADR-0003)**
- Todo dado de carta é um **Resource tipado `.tres`**, com `id` igual ao nome do arquivo; catálogo em
  `dados/catalogo.tres`, lista manual ordenada; índices `id → Resource` montados por `Dados` — source: ADR-0003
- Pastas: `dados/monstros/`, `dados/poderes/` (substitui `dados/ataques/`), `dados/npcs/`, `dados/passivas/`,
  `dados/locais/`, `dados/equipamentos/`, `dados/faccoes/`, `dados/ajustes/` — source: ADR-0003
- `ScanDados` referencia a espécie por `especie_id` (resolvida por `Dados.monstro(id)`); `null` = "carta indisponível" —
  source: ADR-0003
- O lutador lê atributos da `ScanDados`, nunca da `MonstroDados` (`ConfigLutador.monstro: ScanDados`) — source: ADR-0003
- Cartas de golpe são `PoderDados`; `AtaqueDados` deixa de existir ao fim da migração — source: ADR-0003
- Passivas são `PassivaDados` (gatilho enum + lista de `EfeitoPassiva`); nomes dos gatilhos mantêm os de `passivas.gd` —
  source: ADR-0003
- Números de ajuste vêm de `Ajustes*` (Combate, Mao, Scan, Tempo, Criatura, Fluxo, Entrada, Poderes) acessados por
  `Dados.ajustes(&"combate")` etc.; `Regras` guarda só invariantes — source: ADR-0003
- `LocalDados.cena_arena` é caminho (`@export_file("*.tscn") var cena_arena: String`) — source: ADR-0003
- Um teste gdUnit4 de **validação de conteúdo** percorre o catálogo; todo campo novo com regra de faixa entra nele —
  source: ADR-0003

**Fluxo de cenas (ADR-0004)**
- `main.tscn` é a moldura fixa: `CenaAtual` (PAUSABLE), `CamadaInterface` (layer 10, PAUSABLE), `CamadaPausa` (layer 50,
  WHEN_PAUSED), `CamadaTransicao` (layer 100, ALWAYS); `main.gd` só registra os nós no `Fluxo` — source: ADR-0004
- Troca de cena só pelo `Fluxo`, em `OCIOSO → SAINDO → TROCANDO → ENTRANDO`, com
  `ResourceLoader.load_threaded_request` e instanciação no thread principal — source: ADR-0004
- Pedido de troca vindo de sinal da física é adiado com `call_deferred`; pedido durante transição é recusado com aviso;
  Pausa pedida durante transição fica guardada — source: ADR-0004, ADR-0007
- Toda raiz de cena de jogo implementa `configurar(contexto: Dictionary)` e `ao_sair()` — source: ADR-0004
- Pré-luta, Resultado e estações abrem por `Fluxo.abrir_camada()` na `CamadaInterface`; o `Fluxo` mantém a pilha de
  contextos de entrada — source: ADR-0004
- Pausa usa `get_tree().paused`; nós que rodam pausados declaram `process_mode` explícito; nenhum nó de jogo dentro de
  `CenaAtual` é `ALWAYS`; o menu da Pausa dá foco ao primeiro botão — source: ADR-0004
- Durações de fade e caminhos de cena vêm de `AjustesFluxo`; `--autoteste`/`--simular` usam fades de 0 s e vão direto à
  `Batalha` IA×IA — source: ADR-0004

**Determinismo (ADR-0005)**
- Semente do mundo em `EstadoJogo.semente_mundo`; semente da luta em `ConfigPartida.semente`; **um gerador por domínio**
  criado com `Sorteio.gerador(semente, dominio)` (`scripts/nucleo/sorteio.gd`) — source: ADR-0005
- Domínios fixos da luta: `&"combate"`, `&"mao_a"`/`&"mao_b"`, `&"ia_a"`/`&"ia_b"`, `&"arena"`; do mundo: `&"partidas"`,
  `&"clima"`, `&"regiao:<id>"` — source: ADR-0005
- Funções puras de regra recebem o `rng` como parâmetro; testes passam um gerador com semente fixa — source: ADR-0005
- Ordem no quadro de exploração por `process_priority`, **sempre com as constantes de `Prioridades`**
  (`scripts/nucleo/prioridades.gd`): `RELOGIO` −100, `IA` 0, `SCAN` +100 — source: ADR-0005
- O handler da IA para `periodo_mudou`/`clima_mudou` é **síncrono** (sem `CONNECT_DEFERRED`, sem `await`) — source:
  ADR-0005
- Na luta, tudo que afeta o resultado roda no `_physics_process` (passo fixo 1/60 s); o `_process` da luta é só
  apresentação — source: ADR-0005
- A `Batalha` instancia e adiciona lutadores e controles sempre na mesma ordem (lado A, depois B) — source: ADR-0005
- Aleatoriedade cosmética pode usar o gerador global, mas só em `scripts/efeitos/`, `scripts/ui/` e `Efeitos` — source:
  ADR-0005

**Entrada (ADR-0006)**
- Autoload `Entrada` com `enum Contexto { EXPLORACAO, REDE, INTERFACE }`, sinais `contexto_mudou`, `dispositivo_mudou`,
  `controle_desconectado`, `definir_contexto()` e `em()` — source: ADR-0006
- Dispositivo classificado em `_input` pelo **tipo do evento** (Key/MouseButton/MouseMotion → `&"teclado_mouse"`;
  JoypadButton e JoypadMotion acima da zona morta de 0,3 → `&"controle"`); emite só quando o tipo muda — source:
  ADR-0006
- Ações no Input Map com prefixos por função (`rede_`, `expl_`, `interface_`, `camera_`, `mover_`), cada uma com evento
  de teclado/mouse **e** de controle, este em "All Devices"; nomes em `StringName` (`&"expl_mirar"`) no código de quadro
  — source: ADR-0006
- `ControleJogador` só processa com `Entrada.em(REDE)`; `ControleExplorador` só com `Entrada.em(EXPLORACAO)`, ligando e
  desligando `set_process_unhandled_input()`/`set_physics_process()` em `contexto_mudou` — source: ADR-0006
- Ações pontuais por `_unhandled_input`; movimento, câmera e ações de segurar por `Input.is_action_pressed()` e
  `Input.get_vector()` no `_physics_process` — source: ADR-0006
- `pausa` (Esc/Start) abre a Pausa por um nó da camada de Pausa do `Fluxo`; solta o mouse; clique esquerdo com mouse
  solto recaptura e não golpeia nem escaneia — source: ADR-0006
- Toda tela de Interface chama `grab_focus()` num controle inicial ao abrir e é testada só com o controle — source:
  ADR-0006
- Zona morta do dispositivo (0,3) e limite de correr (0,9) vêm de `AjustesEntrada` — source: ADR-0006

**Desempenho e renderer (ADR-0008)**
- O renderer fica **GL Compatibility** em `project.godot` (desktop e `rendering_method.mobile`) — source: ADR-0008
- Iluminação: 1 `DirectionalLight3D` com sombra; omni/spot sem sombra; aviso de golpe e marca dourada nunca dependem de
  pós-processamento — source: ADR-0008
- Orçamento validado no **build exportado em release**, em p95 numa janela de 60 s, v-sync desligado na medição —
  source: ADR-0008
- Toda ADR/sistema que roda por quadro declara quanto do orçamento consome — source: ADR-0008
- Nenhum sistema de jogo usa threads no MVP; só o carregamento de cena — source: ADR-0008, ADR-0004
- Linhas de `CanvasItem` nas HUDs são desenhadas mais grossas que no 4.6 (perderam o feather no 4.7) — source: ADR-0008

### Forbidden Approaches

- **Never** reescrever do zero ou criar outro `project.godot`/`src/` — reescrita custa semanas sem nada jogável —
  source: ADR-0001
- **Never** "preservar o comportamento antigo" contra o GDD sem mudança aprovada no GDD — source: ADR-0001
- **Never** reorganizar todas as pastas num commit só; mover só junto da mudança real — source: ADR-0001
- **Never** importar `scripts/luta/` a partir de `scripts/mundo/` (nem o contrário); a ponte são só dados (`ScanDados`,
  `ConfigPartida`) — source: ADR-0001
- **Never** guardar testes na raiz do repositório — source: ADR-0001
- **Never** adicionar uma 5ª autoload sem ADR — source: ADR-0002
- **Never** criar EventBus/SignalBus global (autoload `Eventos`) — fluxo de dados invisível e ordem de entrega
  imprevisível, o que fere o R11 — source: ADR-0002
- **Never** guardar `Node`, `Callable`, `Signal`, `PackedScene` ou referência a cena no `EstadoJogo` — source: ADR-0002
- **Never** alterar `Jogo.estado.*` diretamente fora dos métodos de `Jogo`; **never** guardar e alterar um Resource do
  catálogo — source: ADR-0002, ADR-0003
- **Never** procurar pai/irmão por caminho (`get_node("../..")`, `/root/...`) nem por
  `get_tree().get_first_node_in_group()` para obter dependência (grupos continuam permitidos para *consultas* como
  `alvo_terreno` e `fino`) — source: ADR-0002
- **Never** fazer polling de outros nós por `$NodePath` a cada quadro numa HUD — source: ADR-0002
- **Never** manter estado persistente em nós de uma cena "Mundo" que nunca descarrega, nem uma autoload por sistema —
  source: ADR-0002
- **Never** fazer `ScanDados` estender `MonstroDados` — mistura identidade com instância — source: ADR-0003
- **Never** manter passivas como `match` por nome em `passivas.gd` (o componente `Passivas` não tem `match` por nome de
  passiva) — source: ADR-0003
- **Never** usar JSON/CSV como tabela de ajuste — perde tipagem e Inspector — source: ADR-0003
- **Never** alterar um Resource devolvido por `Dados` — source: ADR-0003
- **Never** usar `change_scene_to_file()`/`change_scene_to_packed()` nem trocar o filho de `CenaAtual` fora do `Fluxo` —
  source: ADR-0004
- **Never** carregar cena de forma síncrona com `load()` atrás do fade, nem manter todas as cenas carregadas alternando
  visibilidade — source: ADR-0004
- **Never** dar `preload` a cenas de topo em `main.gd` ou no `Fluxo` (sai o `preload` atual de `batalha.tscn` e
  `loadout.tscn`) — source: ADR-0004
- **Never** instanciar nós ou mexer na árvore fora do thread principal — source: ADR-0004
- **Never** abrir Pré-luta, Resultado ou estações como filhos soltos da cena — source: ADR-0004
- **Never** chamar `randf()`, `randi()`, `randf_range()`, `randi_range()`, `randomize()`, `seed()`, `Array.shuffle()`
  nem `Array.pick_random()` em código de lógica — usar `Sorteio` e gerador injetado — source: ADR-0005
- **Never** criar `RandomNumberGenerator.new()` sem semente num nó; só a raiz de composição ou o `Jogo` criam
  geradores, via `Sorteio.gerador` — source: ADR-0005
- **Never** compartilhar um gerador entre dois consumidores (exceção: as criaturas de uma região compartilham
  `&"regiao:<id>"`, sempre chamado pelo `AgendadorIA` em ordem fixa) — source: ADR-0005
- **Never** escrever número solto em `process_priority`; **never** usar `call_deferred` ou "fim de quadro" manual para
  o R11 (a IA atrasaria até 100 ms) — source: ADR-0005
- **Never** usar `Time.get_ticks_msec()`/`Time.get_unix_time_from_system()` para decidir lógica (exceção: a semente
  inicial do mundo num jogo novo) — source: ADR-0005
- **Never** usar `seed()` global no início da luta, nem um único gerador da luta para todos — source: ADR-0005
- **Never** testar `KEY_*`, `JOY_BUTTON_*` ou `MOUSE_BUTTON_*` para ação de jogo; só ações do Input Map (exceção:
  `Entrada` classifica eventos por tipo) — source: ADR-0006
- **Never** usar `event.device == 0` para distinguir dispositivo — source: ADR-0006, `deprecated-apis.md`
- **Never** chamar `Entrada.definir_contexto()` fora do `Fluxo` — source: ADR-0006
- **Never** ler ações `expl_*` num consumidor de `rede_*` (e vice-versa) — source: ADR-0006
- **Never** chamar `set_input_as_handled()` em `Entrada._input` — source: ADR-0006
- **Never** mutar o Input Map em tempo de execução para trocar de contexto — source: ADR-0006
- **Never** adicionar à lista proibida do MVP sem emenda da ADR-0008: `Compositor`/`CompositorEffect`, SMAA 1x, Shader
  Baker, `AreaLight3D`, saída HDR, SSR, SSAO/SSIL, SDFGI/VoxelGI, névoa volumétrica e glow (suporte no Compatibility sem
  fonte) — source: ADR-0008
- **Never** validar orçamento no editor; **never** tornar o harness de medição um teste bloqueante de CI — source:
  ADR-0008

### Performance Guardrails

- **Quadro (PC, p95)**: 16,67 ms; mobile (depois do MVP) 33,3 ms como piso — source: ADR-0008
- **Lógica GDScript** (`_process` + `_physics_process`): ≤ 4 ms (mobile ≤ 6 ms) — source: ADR-0008
- **Renderização**: ≤ 8 ms (mobile ≤ 20 ms) — source: ADR-0008
- **Troca de cena** (fade + carga): ≤ 2 s no PC, ≤ 4 s no mobile; o GDD aceita no máximo 3,0 s do ponto de vista do
  jogador — source: ADR-0004, ADR-0008, `fluxo-de-cenas.md`
- **Draw calls e memória**: **NOT ASSESSED**; teto = maior p95/pico medido + 30%, fixado na 1ª medição do Marco A (se o
  render já passar de 8 ms, abre-se `/perf-profile` antes) — source: ADR-0008
- `duplicate_deep()` de `ScanDados` é pontual (fim do scan), fora do caminho do quadro — source: ADR-0002

---

## Core Layer Rules

*Applies to: física e colisão, poderes, combate, atributos, movimento do explorador, câmera*

### Required Patterns

**Física (ADR-0007)**
- Motor 3D **Jolt fixado** em Project Settings → Physics → 3D → Physics Engine (não depender do padrão); **60 ticks/s**
  explícitos, interpolação de física **ligada**; lógica e movimento no `_physics_process`, visuais no `_process` lendo a
  posição interpolada — source: ADR-0007
- Lutador, Explorador e Criatura são `CharacterBody3D` movidos por `move_and_slide()`; cenário é `StaticBody3D`
  (animado/destrutível `AnimatableBody3D`); zonas são `Area3D` — source: ADR-0007
- Gravidade aplicada pelo próprio ator (`velocity.y -= gravidade * delta`), queda limitada a `velocidade_queda_max`;
  empurrão = vetor somado à velocidade horizontal com decaimento, módulo ≤ `AjustesCombate.empurrao_max` (33 m/s) —
  source: ADR-0007
- Projéteis e objetos arremessados detectam colisão por **raio do ponto anterior ao atual** a cada tick
  (`intersect_ray`) — source: ADR-0007
- Ring-out usa a `ZonaQueda` (`Area3D` + `BoxShape3D`, ≥ 4 m de altura, camada `zonas`) **e** `Arena.altura_limite`
  (padrão −5 m); o lutador marca `caiu` uma vez só — source: ADR-0007
- A `Batalha` acumula os eventos de fim de round de um tick (`&"ko"`, `&"ring_out"`) e os resolve no começo do tick
  seguinte, todos como simultâneos (KO + ring-out no mesmo tick = empate) — source: ADR-0007, ADR-0005
- Colisores de parede/obstáculo com espessura ≥ 0,3 m; raio mínimo da cápsula de lutador 0,35 m — source: ADR-0007
- Camadas de colisão nomeadas (1 `terreno`, 2 `atores`, 3 `criaturas`, 4 `obstaculos`, 5 `zonas`, 6 `fino`), sempre
  usadas pelas constantes de `scripts/nucleo/camadas.gd` (`Camadas.*`); a câmera testa só `terreno` — source: ADR-0007
- Se o teste de tunelamento falhar, o lutador sub-divide o movimento em `N = ceil(|v|·delta / raio_capsula)` passos,
  atrás de um flag em `AjustesCombate` — source: ADR-0007
- Valores físicos (gravidade, empurrão máximo, decaimento, queda máxima, raio da cápsula) vêm de `Ajustes*` — source:
  ADR-0007

**Poderes (ADR-0009)**
- **Um** componente `ExecutorPoder` (`scripts/nucleo/poderes/executor_poder.gd`) executa todo `PoderDados`, com perfil
  `LUTA`, `CHAVE` (antes `ECO`; emenda de 2026-12-20) ou `CRIATURA` definido na cena do ator; configurado pela raiz com
  `configurar(ator, ajustes, rng, canal, no_efeitos)` — source: ADR-0009
- **Chaves (2026-12-20)**: o explorador não equipa poderes; executa a chave de um elemento aprendido
  (`Colecao.chaves`, 0–4). **Proibido**: efeito de movimento em qualquer perfil, `aplicar_movimento()`, pilar e ponte
  temporários, roda de ecos — source: ADR-0009 (emenda)
- Pipeline de `usar(poder, mira)`: `pode_usar` → emite `poder_anunciado(poder, ator)` **no início** do anúncio →
  espera o anúncio do perfil → resolve o ponto (mira limitada ao alcance) → combate / terreno → recarga (sem movimento desde 2026-12-20);
  `interromper()` cancela o efeito e inicia a recarga cheia — source: ADR-0009
- O executor **não calcula dano**: ao acertar emite `acertou(alvo, poder)` e o dono aplica a regra (`calcular_dano`;
  criatura: `RegrasCriatura.dano_ataque`) — source: ADR-0009
- Contrato de terreno (D15): objeto no grupo `&"alvo_terreno"`, com colisor na camada física dedicada `terreno_reativo`
  e `receber_efeito_terreno(efeito: EfeitoTerreno, origem: Node3D) -> bool` (`true` = aceitou e mudou); alvos achados
  por **uma consulta de forma esférica** por uso, entregues por distância e desempate por `instance_id` — source:
  ADR-0009
- `EfeitoTerreno` é `RefCounted` criado por uso; o `PoderDados` de catálogo nunca é passado nem alterado — source:
  ADR-0009
- Recarga é função pura `RegrasPoder.recarga(poder, slot, mente, auge, ajustes)`; assinaturas ficam prontas no início
  de cada round, inclusive o refeito (`reiniciar_round()`) — source: ADR-0009
- Valores (alcance da chave 12 m, recarga da chave 3 s, anúncio 0,6 s, névoa 30 s, vapor 6 s, fogo 10 Fôlego/s, chuva
  5 s) vêm de `AjustesPoderes` — source: ADR-0009
- Quem implementa `alvo_terreno` sobe sinal (`aberto`, `estado_mudou`) e a raiz da Região grava em
  `Jogo.estado_regiao` — source: ADR-0009
- Regras puras estáticas e testáveis sem cena: `Combate.calcular_dano(ctx, rng)`, `Combate.desempatar(a, b, rng)`
  (R2, R15) — source: `architecture.md` API Boundaries, ADR-0005

### Forbidden Approaches

- **Never** usar `RigidBody3D` para atores nem para projéteis — o resultado da luta é controlado pela lógica, não pela
  resolução de contatos; lutadores não se empurram por colisão — source: ADR-0007
- **Never** usar `WorldBoundaryShape3D` (sinal de `plane.d` mudou entre 4.6 e 4.7 no Jolt), `SoftBody3D` nem
  `HingeJoint3D.damp` — source: ADR-0007
- **Never** manter GodotPhysics3D como motor — source: ADR-0007
- **Never** usar só a altura **ou** só a `ZonaQueda` para o ring-out; os dois juntos — source: ADR-0007
- **Never** trocar de cena dentro de um callback de física — source: ADR-0007
- **Never** mover corpo no `_process` — source: ADR-0007
- **Never** usar números soltos em máscara/camada de colisão — source: ADR-0007
- **Never** escrever uma segunda implementação de poder por ator (PoderLuta/Eco/PoderCriatura) — source: ADR-0009
- **Never** instanciar hitbox, emitir `acertou` ou chamar regra de dano no perfil `ECO`; só o perfil `ECO` emite
  estímulo (exatamente 1 por uso); implementadores de `alvo_terreno` não emitem estímulo — source: ADR-0009
- **Never** gravar em autoload a partir de um implementador de `alvo_terreno` — source: ADR-0009
- **Never** usar sinal global/EventBus nem `Area3D` persistente em cada objeto para entregar efeito de terreno —
  source: ADR-0009
- **Never** fixar valores de poder no código — source: ADR-0009

### Performance Guardrails

- **Física (Jolt)**: ≤ 2,5 ms no PC (≤ 4 ms mobile) com até 13 `CharacterBody3D` e alguns raios por tick — source:
  ADR-0007, ADR-0008
- **Consulta de terreno**: uma consulta de forma por uso de poder; vigiar o alastramento do fogo — source: ADR-0009
- **Deslocamento máximo por tick** 33 m/s ÷ 60 = 0,55 m (base para espessura mínima de colisor) — source: ADR-0007

---

## Feature Layer Rules

*Applies to: IA de criatura (Exploração), Scan, Travessia, Pasta, Cartas e mão, Arenas, IA de duelista*

### Required Patterns

**IA de criatura (ADR-0010)**
- `Criatura.tscn` = `CharacterBody3D` + `Modelo` + `Percepcao` + `CerebroCriatura` + `NavigationAgent3D` +
  `ExecutorPoder` (perfil `CRIATURA`); a `Regiao` configura cada criatura no `_ready()` com
  `configurar(especie, origem, pontos, relogio, canal, rng, ajustes_ia, agendador)` — source: ADR-0010
- Eventos tratados na hora (virada de período/clima → `recalcular_estado()`; estímulo; alerta; poder); decisões no
  **tick de 10 Hz** (`CerebroCriatura.tick(0,1)`) — source: ADR-0010
- Camadas por prioridade: `Dormindo`, `Alerta`, `Reagindo`, `Investigando`, `Rotina`, mais `ForaDeCena`; `Reagindo`
  travado até o fim do poder; estado ferida/normal/auge separado do comportamento; fúria é modificador à parte —
  source: ADR-0010
- 3 comportamentos em código (`AlertaArisca`, `AlertaTerritorial`, `AlertaCuriosa`, base `@abstract
  ComportamentoAlerta`); o resto em dados (`TemperamentoDados`, `AjustesCriatura`, `MonstroDados`) — source: ADR-0010
- `AgendadorIA` (nó da Região, `process_priority = Prioridades.IA`): acumulador defasado por criatura, **no máximo 1
  tick por criatura por quadro**, ordem fixa por índice, no máximo 1 consulta de fuga por quadro; mede o próprio custo
  (`custo_ultimo_quadro_ms()`) — source: ADR-0010
- Navegação: `NavigationRegion3D` com navmesh **pré-assado no editor**; camadas 1 = chão, 2 = voo; toda criatura define
  `navigation_layers`; seguir `get_next_path_position()` só se `is_navigation_finished()` for falso, e `move_and_slide()`
  — source: ADR-0010
- LOD: ativa = ≤ 60 m do explorador **e** entre as 12 mais próximas (histerese 65 m, recalculado 2×/s); as demais em
  Rotina simplificada — source: ADR-0010
- Regras numéricas como funções puras de `RegrasCriatura` (`estado_mundo`, `intervalo_espontaneo`, `recarga_poder`,
  `dano_ataque`, `nasce_ferida`) com `AjustesCriatura` e `rng` por parâmetro — source: ADR-0010
- Renascimento ao carregar a Região, semeado por `EstadoJogo.semente_mundo` + índice da criatura; Arisca fora de cena
  (> 30 m em fuga) fica **na árvore**, com processamento e colisão desligados, e volta em 60 s — source: ADR-0010
- Criaturas não são derrotadas; o `AgendadorIA` expõe `criaturas_ativas()` à Câmera — source: ADR-0010

**Regras de arquitetura que valem para estes sistemas (fonte: `architecture.md`; ADRs 0011–0016 ainda não escritas)**
- A família Exploração (Percepção, Provocação, IA de criatura, Scan, Travessia) não importa nada da família Rede
  (Cartas e mão, Arenas, IA de duelista) e vice-versa; a ponte são `ScanDados` → `Pasta` → `ConfigPartida` — source:
  ADR-0001, `architecture.md` System Layer Map
- `Scan` roda com `process_priority = Prioridades.SCAN` e cria a `ScanDados` lendo estado e traços no fim do quadro
  (R11); a conclusão tem prioridade sobre a derrota do explorador (R12) — source: ADR-0005, `architecture.md` Data Flow
- `Pasta` é lógica pura em `scripts/nucleo/pasta.gd` (`validar`, `sugerir`, `montar_config`, `rng` por parâmetro) e
  sorteia o Local com o gerador `&"partidas"` — source: ADR-0002, ADR-0005, `architecture.md` API Boundaries
- `ControleIA` (IA de duelista) usa as mesmas intenções do `ControleJogador` (`ControleLutador`) e o RNG `&"ia_a"` /
  `&"ia_b"` — source: ADR-0005, `architecture.md` D14

### Forbidden Approaches

- **Never** decidir no `_process` da criatura; só o `AgendadorIA` chama `CerebroCriatura.tick()` — source: ADR-0010
- **Never** esperar o tick para recalcular o estado na virada de período/clima (o R11 exige no próprio sinal) —
  source: ADR-0010
- **Never** criar um script por espécie; comportamento por espécie vem de dados — source: ADR-0010
- **Never** usar behavior tree genérica (addon), `Timer` por criatura nem decisão por quadro — source: ADR-0010
- **Never** deixar `navigation_layers` no padrão (todas) — source: ADR-0010, `modules/navigation.md`
- **Never** liberar e recriar uma criatura que saiu de cena — source: ADR-0010
- **Never** gerar estímulo a partir de poder de criatura (A5) — source: ADR-0010, ADR-0009
- **Never** ligar avoidance no MVP sem passar `velocity` a cada quadro e mover em `velocity_computed` — source: ADR-0010
- **Never** fazer bake de navmesh em tempo de jogo no MVP — source: ADR-0010

### Performance Guardrails

- **IA de criatura (12 ativas, 10 Hz escalonado)**: ≤ 1,5 ms por quadro no PC (≤ 2,5 ms mobile), ~2 ticks/quadro a
  60 fps — source: ADR-0010, ADR-0008
- **Raycasts de percepção**: ≤ 24 por quadro no PC (2 por criatura; ≤ 12 mobile) — source: ADR-0008
- **Consultas de fuga**: ≤ 1 por quadro em toda a Região — source: ADR-0010

---

## Presentation Layer Rules

*Applies to: HUD de exploração, HUD de luta, Tela da pasta, Pausa, Pré-luta, Resultado, efeitos visuais*

### Required Patterns

- HUDs e telas só leem e mostram: reagem a sinais e consultam getters; nunca mudam estado do jogo (exceção: as
  intenções do jogador que passam pela Pasta) — source: ADR-0002, `architecture.md` System Layer Map
- Telas no contexto `INTERFACE` chamam `grab_focus()` ao abrir, garantem foco em `dispositivo_mudou(&"controle")` e
  têm o estilo de foco testado nas duas vias (mouse e controle) — source: ADR-0006
- Os ícones das HUDs seguem `Entrada.dispositivo_mudou` — source: ADR-0006
- Camadas de UI abrem por `Fluxo.abrir_camada()` na `CamadaInterface` — source: ADR-0004
- Legibilidade antes de efeito: aviso de golpe e marca dourada não dependem de pós-processamento — source: ADR-0008
- Efeitos visuais (`Telegrafo`, `Explosao`, `TextoFlutuante`) são chamados pela camada de baixo por uma fachada
  (`Efeitos`); jitter e partículas cosméticas podem usar o RNG global só aqui — source: `architecture.md`, ADR-0005
- Cenas temporárias de poder (`pilar_erguido.tscn`, `ponte_temporaria.tscn`) são filhas do nó `Efeitos` injetado pela
  raiz — source: ADR-0009

### Forbidden Approaches

- **Never** polling por `$NodePath` a cada quadro numa HUD; usar `@onready var` e sinais — source: ADR-0002,
  `deprecated-apis.md`
- **Never** usar `Compositor`/`CompositorEffect`, glow, SSR, SSAO, `AreaLight3D`, SMAA, saída HDR no MVP — source:
  ADR-0008
- **Never** depender de pós-processamento para aviso de golpe — source: ADR-0008
- **Never** instalar addon pela aba AssetLib do editor (4.7: Asset Store) — source: `deprecated-apis.md`

---

## Global Rules (All Layers)

### Naming Conventions

Convenção do projeto: **identificadores, nós, arquivos e comentários em português** (`CLAUDE.md`).

| Element | Convention | Example | Source |
|---------|-----------|---------|--------|
| Classes | PascalCase | `ScanDados`, `ExecutorPoder`, `CerebroCriatura` | `naming.classes` em project.yaml |
| Variables | snake_case | `semente_mundo`, `altura_limite` | `naming.variables` em project.yaml |
| Signals/Events | passado (snake_case) | `contexto_mudou`, `carta_concluida`, `poder_anunciado` | `naming.signals` em project.yaml |
| Files | snake_case | `estado_jogo.gd`, `executor_poder.gd` | `naming.files` em project.yaml |
| Scenes | snake_case | `criatura.tscn`, `regiao_cinza.tscn` | `naming.scenes` em project.yaml |
| Constants | SCREAMING_SNAKE | `ZONA_MORTA_DISPOSITIVO`, `Prioridades.RELOGIO` | `naming.constants` em project.yaml |
| Ações do Input Map | prefixo por função, `StringName` | `&"rede_basico"`, `&"expl_mirar"` | ADR-0006 |
| Testes (gdUnit4) | `[sistema]_[funcionalidade]_test.gd`, `test_[cenario]_[esperado]` | `scan/scan_registro_test.gd` | `.claude/rules/test-standards.md` |

### Performance Budgets

| Target | Value | Source |
|--------|-------|--------|
| Framerate | 60 fps (PC, MVP) | `performance.target_framerate` em project.yaml |
| Frame budget | 16,67 ms | `performance.frame_budget_ms` em project.yaml |
| Draw calls | **NOT ASSESSED** (sem número sourceado; medir na 1ª build do Marco A) | `performance.draw_call_limit` vazio; ADR-0008 |
| Memory ceiling | **NOT ASSESSED** (idem) | `performance.memory_ceiling_mb` vazio; ADR-0008 |

### Approved Libraries / Addons

- **gdUnit4 6.2.2** — aprovado para testes automáticos, instalado em `prototipo/addons/gdUnit4/` — source:
  `project.yaml` (`testing.framework`), `prototipo/tests/README.md`; ADR-0017 (testes) ainda não escrita
- Nenhum outro addon aprovado — source: `.claude/docs/technical-preferences.md` ("None configured yet")

### Forbidden APIs (Godot 4.7)

Filtradas ao que este projeto constrói (3D, GDScript, Jolt, GL Compatibility). Fonte:
`docs/engine-reference/godot/deprecated-apis.md`.

- `yield()` → use `await signal` (4.0)
- `connect("sinal", obj, "metodo")` → use `sinal.connect(callable)` (4.0)
- `instance()` / `PackedScene.instance()` → use `instantiate()` (4.0)
- `get_world()` → use `get_world_3d()` (4.0)
- `OS.get_ticks_msec()` → use `Time.get_ticks_msec()` (4.0; e só fora de lógica, ADR-0005)
- `duplicate()` em Resources aninhados → use `duplicate_deep()` (4.5)
- `Navigation3D` → use `NavigationServer3D` (4.0)
- `VisibilityNotifier3D` → use `VisibleOnScreenNotifier3D` (4.0)
- `event.device == 0` para detectar mouse/teclado → use o tipo do evento (`InputEventMouse`, `InputEventKey`) (4.7)
- Pattern: `connect()` por string, `$NodePath` dentro de `_process()`, `Array`/`Dictionary` sem tipo, GodotPhysics3D em
  projeto novo, cadeias manuais de viewport de pós-processamento
- `RichTextLabel.ImageUpdateMask.UPDATE_WIDTH_IN_PERCENT`, `add_image()`/`update_image()` com
  `width_in_percent`/`height_in_percent`, `DisplayServer.AccessibilityLiveMode` (4.7) — só se a UI vier a usá-los
- Fora de escopo e **não** copiadas (a regra de 2D/outras áreas não se aplica a este projeto 3D): `TileMap`,
  `Navigation2D`, `VisibilityNotifier2D`, `YSort`, `EditorSceneFormatImporterFBX`, `Skeleton3D.bone_pose_updated`,
  `AudioEffectSpectrumAnalyzer.tap_back_pos`, `Shader.set_default_texture_parameter()` com `Texture2D`

**Unresolved**: nenhum item da tabela ficou sem classificação.

### Required Patterns da referência de engine (`current-best-practices.md`)

- Override de método com retorno tipado tem `return` explícito (4.7; a correção é `return null`) — source:
  `current-best-practices.md`, ADR-0001
- `@abstract` (4.5) para classes e métodos abstratos (ex.: `ComportamentoAlerta`, `ControleLutador`); método abstrato
  sem corpo — source: `current-best-practices.md`, ADR-0010
- Lambda captura variáveis locais **por valor**; compartilhe estado por um Dictionary/Array/objeto — source:
  `current-best-practices.md`
- Escrever um elemento de array empacotado não chama o setter da propriedade (4.7); atribua o array inteiro quando o
  setter precisar rodar — source: `current-best-practices.md`
- Foco duplo da UI (4.6): foco de mouse/toque separado do foco de teclado/controle — source: ADR-0006,
  `modules/ui.md`

### Cross-Cutting Constraints

- Gameplay values são **data-driven**: nenhum número de ajuste fixo no código — source: ADR-0003, `coding-standards.md`
- Toda regra (dano, desempate, validação do deck, atributos capturados, recarga, estado da criatura) é **função pura**
  com dados e `rng` como parâmetro, para virar teste gdUnit4 sem abrir cena — source: `architecture.md` Principle 3,
  ADR-0005
- Dependência só para baixo (Presentation → Feature → Core → Foundation); para cima, só por sinal — source:
  `architecture.md` System Layer Map, ADR-0002
- Toda API pública tem doc comment (`##`) — source: `.claude/docs/coding-standards.md`
- Todas as **verificações NOT SOURCEABLE** das ADRs são tarefas de teste, não suposições: `process_priority` entre ramos
  da árvore, tunelamento a 33 m/s no Jolt, `load_threaded_*` no 4.7.2, `Input.joy_connection_changed` com SDL3, consulta
  esférica de física, determinismo do `--simular` com Jolt, `String.hash()` estável — source: ADR-0004, 0005, 0006,
  0007, 0009
- Uma "parse check" não é uma execução: toda story com algo observável é lançada e fotografada em
  `production/qa/evidence/` — source: `.claude/docs/coding-standards.md`
