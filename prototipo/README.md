# Ecos de Aetheris: protótipo de arena 3D (Godot 4)

Protótipo jogável do conceito em [`../docs/conceito-jogo-3d.md`](../docs/conceito-jogo-3d.md): um jogo de **ação 3D** em que as **cartas são o loadout**, como no anime *Chaotic*. Elas definem o monstro que você controla, o equipamento que ele carrega, o cenário da luta, o Cântico (magia musical) e os golpes que aparecem na sua mão durante o combate.

- Visual: **cel shading de anime com contorno**, cartas e HUD seguindo o conceito de GUI em [`../docs/gui-conceito.md`](../docs/gui-conceito.md).
- Conteúdo: **15 monstros (2 voadores e 1 com modelo 3D riggado), 24 ataques, 8 equipamentos, 6 Cânticos e 7 arenas** do mundo de Teralume ([`../docs/design-teralume.md`](../docs/design-teralume.md)).

> Nomes, monstros, símbolos e textos são **próprios**. Nada usa marca, nomes ou arte de *Chaotic*.

| Carregamento de Combate | Luta | Cântico (mini-ritmo) | Voo no Bosque Sussurrante |
|---|---|---|---|
| ![loadout](capturas/loadout.png) | ![luta](capturas/luta.png) | ![cantico](capturas/cantico.png) | ![voo](capturas/voo.png) |

## Como rodar

1. Instale o **Godot 4.7** ou mais novo (versão padrão, não precisa da versão .NET): <https://godotengine.org/download>
2. Abra o Godot → **Importar** → selecione `prototipo/project.godot`.
3. Aperte **F5** (ou o botão ▶).

Os monstros, equipamentos e arenas são cenas feitas de formas primitivas (em `cenas/`), então não há assets para baixar. A interface tem base **1920x1080** e a janela abre em 1280x720 (redimensione à vontade).

## Controles

| Ação | Teclado/mouse | Controle |
|---|---|---|
| Mover | WASD / setas | analógico esquerdo / D-pad |
| Câmera | mouse (Tab trava/destrava no inimigo) | R3 trava |
| Pular (voadores: subir alto) | Espaço | A |
| Esquivar (fica invulnerável por um instante) | Shift | B |
| Golpe básico | clique esquerdo / J | X |
| Cartas de ataque da mão | 1, 2, 3 | LB, Y, RB |
| Cântico | Q, depois a sequência com WASD | RT, depois D-pad |
| Soltar o mouse | Esc | |
| Mostrar controles | F1 | |

No loadout: setas ‹ › (ou clique na carta) trocam a carta. Clique nas cartas de ataque para pôr ou tirar do deck.

## O que está implementado

| Conceito | Como funciona no protótipo |
|---|---|
| **Facções** | Clã das Cinzas, Reino das Marés, Colmeia de Rocha e Nômades da Areia, cada uma com paleta, marca e símbolo de Cântico |
| **Carta de Monstro** | 15 monstros com Agilidade, Força, Mente, Ânimo, Energia, elementos, cargas de Cântico e **passiva própria** (as 12 funcionam na luta). O modelo é montado pela forma (`agil`, `robusto`, `mistico`) mais as peças de silhueta da lista `pecas` |
| **Atributos na ação** | Agilidade → velocidade e recarga da esquiva · Força → golpe básico e resistência a empurrões · Mente → recarga das cartas e força dos Cânticos · Ânimo → crítico e resistência a atordoamento |
| **Deck de ataques** | 6 a 10 cartas, **orçamento de 20 pontos** e **mão de 3** que recarrega após o uso |
| **Arquétipos** | Projétil, Área, Investida e Salto, com aviso no chão, onda de choque e cor do elemento |
| **Desafio / Teste / Falha** | Condições comparando atributos. A carta na mão mostra **ATIVA** (verde) contra o inimigo atual |
| **Equipamento** | Espada, escudo ou amuleto visível no modelo, **oculto até o início da luta** |
| **Cântico** | Cura, dano ou **escudo** (absorve dano por 8 s). Aperte Q e a sequência de 4 teclas; dano ou erro interrompe. Monstro da mesma facção do Cântico ganha +15% |
| **Local** | 6 arenas com bônus elemental, **iniciativa** (quem vence começa com a mão pronta), lava, água que deixa lento e rajadas de vento. Pode ser sorteado |
| **Visual anime** | Shader de cel shading em 2 tons com sombra roxa e rim light, contorno de espessura constante, olhos grandes, contador de **combo** ("3 GOLPES – Boa Sequência!") |
| **Interface** | Cartas desenhadas em código (estados normal, hover, selecionada, desabilitada e recarregando), retrato 3D do monstro dentro da carta e na HUD, ícones e símbolos vetoriais |
| **Voo** | Monstros com `voa` ligado (Aerisca, Cinzalar) pairam acima do chão, ignoram lava e água e batem asas. Com Espaço sobem alto por ~2 s: lá em cima só **projéteis** os alcançam (Área, Investida, Salto e golpe básico erram) |
| **Cenário** | Obstáculos **bloqueiam projéteis** (cobertura) e **quebram** com dano (projéteis, Área e Salto). **Capim alto** e **névoa** escondem quem não está atacando: projéteis não perseguem e a IA perde você de vista |
| **IA** | Mantém a distância certa para as cartas da mão. Se o monstro dela é **mais rápido**, faz kiting (ataca de longe, recua, esquiva investidas e não se deixa encurralar). Espera recarga **atrás de obstáculos** ou no capim, não atira em pilar no caminho, caça quem se escondeu, sobe quando é voadora e contra voadores no alto usa só projéteis. Também interrompe Cânticos, usa escudo e evita lava |

## Arquitetura

O projeto segue os padrões de construção do Godot: **cenas** compostas por nós, **Resources** tipados para os dados e **sinais** para a comunicação.

- **Cartas** são Resources em `dados/`, editáveis no Inspector: `MonstroDados`, `AtaqueDados` (com uma `CondicaoDados`), `EquipamentoDados`, `CanticoDados`, `LocalDados` e `FaccaoDados`. O `dados/catalogo.tres` lista as cartas na ordem do loadout; o autoload `Dados` dá acesso a elas por id.
- **Lutador** (`cenas/lutador.tscn`): `CharacterBody3D` com componentes (`Energia`, `Mao`, `Cantico`, `Passivas`) e uma **máquina de estados** por nós (`Livre`, `Esquiva`, `Acao`, `Cantando`, `Atordoado`, `Derrotado`). O jogador e a IA são nós `Controle` filhos do lutador. O modelo 3D é a cena da carta de Monstro.
- **Monstros** (`cenas/monstros/<id>.tscn`): raiz `ModeloMonstro` (animação procedural, asas, órbita e os `Marker3D` de encaixe do equipamento) ou `ModeloGlb` (modelo importado com `AnimationTree`).
- **Arenas** (`cenas/arenas/<id>.tscn`): raiz `Arena` com céu, luz, chão e borda. Obstáculos (`cenas/cenario/obstaculo.tscn`) e perigos (`perigo.tscn`) são nós `@tool`: mude raio, altura, estilo ou tipo no Inspector e a malha se atualiza no editor.
- **Interface**: `loadout.tscn` (com 4 `ui/coluna_loadout.tscn`), `hud.tscn` (com `ui/painel_lutador.tscn`), `ui/carta.tscn` e `ui/retrato_monstro.tscn`. Os ornamentos vetoriais são desenhados em `_draw` (ou pelo sinal `draw` dos nós da cena). O tema está em `ui/tema.tres` e os controles no **Mapa de Entrada** do projeto.
- **Efeitos** (`cenas/efeitos/`): explosão, aviso no chão, imagem residual e texto flutuante.

## Criar ou alterar conteúdo

Tudo pelo editor, sem mexer em código:

- **Ataque**: duplique um `.tres` de `dados/ataques/` e edite custo, arquétipo, dano, `bonus_elemento`, velocidade e tamanho (em Área e Salto o raio é `tamanho` × 2,2). A `condicao` tem tipo (`desafio`, `teste`, `falha`), atributo, valor/margem e efeito: `dano_extra`, `atordoar` (segundos), `empurrar` (força de 1 a 10), `cura` ou `roubar_carga`.
- **Monstro**: duplique uma cena de `cenas/monstros/` e ajuste as peças no editor 3D (asas e órbita são apontadas no Inspector da raiz; os encaixes do equipamento são os `Marker3D` `Encaixe*`). Depois duplique um `.tres` de `dados/monstros/` e aponte `cena` para a nova cena.
- **Arena**: duplique uma cena de `cenas/arenas/`, mova ou acrescente obstáculos e perigos (`lava` dá dano, `agua` deixa lento, `mato` e `nevoa` escondem) e crie o `LocalDados` com `cena_arena`.
- **Equipamento e Cântico**: o mesmo padrão em `dados/equipamentos/` (o modelo fica em `cenas/equipamentos/`) e `dados/canticos/`.

Toda carta nova precisa entrar no `dados/catalogo.tres`.

**Arte final das cartas:** salve `arte/cartas/<id>.png` e ela substitui a arte procedural automaticamente.

## Modelos 3D próprios (GLB riggado)

Um monstro pode usar um modelo 3D no lugar das formas primitivas. A cena dele tem raiz `ModeloGlb` e instancia o GLB (hoje só o **Fumarel** usa GLB; as outras criaturas ainda são de primitivas). O modelo:

- recebe o cel shading e o contorno usando as **cores de vértice** do GLB;
- anima por uma `AnimationTree`: um nó Transition `estado` escolhe o clipe conforme o estado do lutador (`parado`, `andar`, `correr`, `atacar`, `conjurar`, `investida`, `salto`, `esquiva`, `cantar`, `dano`, `atordoado` e `derrota`) e um TimeScale `velocidade` encaixa os golpes na duração da ação. Os clipes em loop estão marcados nas opções de importação do GLB;
- prende o equipamento em `BoneAttachment3D` nos ossos `Hand.R`, `Hand.L` e `Chest`;
- aparece animado (respirando) na carta e no retrato da HUD.

Se o GLB tiver outros nomes (Mixamo, AccuRig etc.), renomeie os clipes nas opções de importação (**Importar → Avançado**) e troque o `bone_name` dos `BoneAttachment3D` dos encaixes.

### Criaturas geradas por script (as 15)

`ferramentas/criaturas/gerar_criatura.py <especie> <saida.glb>` cria uma criatura inteira (malha, pintura, esqueleto com até 24 ossos e as 12 animações) e exporta o GLB. A parte compartilhada (esqueleto, pesos, animações e exportação) fica nesse arquivo, com um conjunto de animações para quadrúpedes e outro para bípedes; cada espécie tem o seu arquivo (`fumarel.py`, `talhuno.py`, `velamar.py` etc.) com:

- `CORPO`: `"quadrupede"` (padrão), `"bipede"`, `"mistico"` (sem pernas, flutuando, com um manto que desce da bacia), `"raptor"` (bípede de corpo horizontal, com a cauda de contrapeso), `"gorila"` (bípede de braços longos apoiado nos punhos), `"ave"` ou `"serpente"` (voam sempre: a pose base é a de voo, e as asas são os ossos dos braços), que escolhe o esqueleto e o conjunto de animações;
- `NOS`: posição e raio de cada trecho do corpo (bacia, coluna, cabeça, os quatro membros e, se tiver, a cauda);
- `pintar()`: a cor de cada vértice, pela região do corpo (ou `(cor, brilho)` para o que acende);
- `pecas()`: chifres, barbatanas, garras, olhos, blocos e outras peças rígidas (`cone`, `esfera`, `caixa`, com chanfro e um tom por face, e `folha`, uma superfície fina com um osso por ponto, para asas, membranas e leques). Os cones nascem da superfície real do corpo (a subdivisão encolhe a malha), para não ficarem soltos nem vazarem; todas as peças aceitam `brilho`;
- `ANIM` (opcional): o estilo de movimento (`ondulacao` lateral do tronco, `erguer_cauda`, quanto `sentar` no Cântico);
- `CLIPES` (opcional): clipes próprios de habilidade, `{"clipe_001": (quadros, funcao(t, a))}`. O id é neutro e o vínculo fica no campo `clipe` do `.tres` da habilidade; a primeira metade do clipe é o preparo e a segunda é o golpe. A tabela dos ids está em `design/conteudo/criaturas-modelos.md` ("Clipes de habilidade"). Depois de mexer nos clipes, rode de novo o `criar_cena_glb.py`, que lê os clipes do GLB e os põe na árvore de animação.

O que brilha (fissuras, núcleos, olhos) vai no alfa da cor de vértice (alfa = 1 - brilho); o shader `toon` acende essas partes com `forca_brilho_vertice`, que o `ModeloGlb` liga, e o visualizador web faz o mesmo.

Para uma espécie nova: copie o arquivo de uma espécie parecida, gere o GLB, importe no Godot e rode as duas ferramentas da cena:

```bash
python ferramentas/criaturas/criar_cena_glb.py cindravil --escala 0.8 --distancia 1.1 --altura 0.62
godot --headless --path prototipo res://ferramentas/criaturas/ajustar_encaixes.tscn -- --id=cindravil
```

Para outro corpo, passe `--corpo bipede` (ou `raptor`, `gorila`, `mistico`, `ave`, `serpente`) às duas (na segunda, `--corpo=bipede`). A cada geração o gerador imprime uma auditoria: vira para fora as faces viradas para dentro e encosta no corpo as peças soltas. A primeira escreve `cenas/monstros/<id>.tscn` (raiz `ModeloGlb`, árvore das 12 animações, encaixes nas mãos, ou nos ombros de um quadrúpede, e no peito) e marca os clipes de loop no `.import`; a segunda calcula onde ficam os encaixes do equipamento.

O `bpy` do PyPI hoje só existe para Python 3.13. Nesta máquina ele está num ambiente do WSL (`~/.venvs/bpy`, criado com `uv venv --python 3.13` e `uv pip install bpy numpy pillow`):

```bash
wsl -d Ubuntu-22.04 -- bash -lc 'cd /mnt/c/wamp/www/claude/projects/chaotic/prototipo && ~/.venvs/bpy/bin/python ferramentas/criaturas/gerar_criatura.py cindravil modelos/cindravil/cindravil.glb'
godot --headless --path prototipo --import
```

Os clipes em loop (`parado`, `andar`, `correr`, `cantar`, `atordoado`, `investida`) ficam marcados no `.import` de cada GLB. Para conferir o resultado: `ferramentas/capturar_vistas_criaturas.tscn` (frente, lado e costas), `ferramentas/capturar_animacoes_glb.tscn -- --id=<id>` (6 poses de cada clipe; com `--proprios`, 8 poses dos clipes de habilidade), `ferramentas/capturar_telas.tscn -- --jogador=<id> --inimigo=<id>` (uma luta) e o visualizador web.

### Visualizador de modelos (fora do jogo)

Para ver um `.glb` em 3D sem abrir o Godot, rode o servidor com o [bun](https://bun.sh) e abra `http://localhost:5180`:

```bash
bun prototipo/ferramentas/visualizador/servidor.ts
```

A página lista todos os `.glb` de `prototipo/modelos`, deixa girar e aproximar com o mouse, tocar cada animação, pausar, mudar a velocidade e andar quadro a quadro (`Espaço`, `←` `→`, `1`–`9`), além de mostrar o esqueleto e a malha. Quando o `.glb` é gerado de novo, o modelo recarrega sozinho, mantendo a câmera e a animação. A sombra em faixas imita o cel shading do jogo, mas não é o mesmo shader: o visual final é o do Godot. O Three.js vem de uma CDN, então a página precisa de internet. Outra porta: `PORTA=5200 bun ...`.

### Rig automático de um modelo gerado por IA

`ferramentas/riggar_modelo.py` transforma um GLB **só com geometria** (como o do Hunyuan3D) num personagem pronto para o jogo. Ele usa o Blender como módulo Python (`pip install bpy`, Python 3.13). O modelo de entrada deve estar em **pose T** (braços abertos, sem encostar no corpo):

```bash
# pintura copiada de uma versão anterior já riggada da mesma personagem
python ferramentas/riggar_modelo.py entrada_pose_t.glb versao_anterior.glb modelos/nome/nome.glb
# ou pintura projetada de uma imagem de referência (vista de frente)
python ferramentas/riggar_modelo.py entrada.glb referencia.png modelos/nome/nome.glb
```

1. Centraliza a malha e subdivide uma vez (mais resolução para a pintura).
2. Cria o **esqueleto**: tronco, braços, pernas e 7 ossos de cauda, nas posições da tabela `JUNTAS` (medidas por fatias da malha; para outro modelo, meça e troque a tabela).
3. Calcula **pesos automáticos** (difusão de calor do Blender), com cada braço limitado a um tubo em volta dos seus ossos.
4. **Abaixa os braços** (pose T → pose A) e grava essa pose como repouso, que é a que as animações esperam.
5. **Pinta** cores de vértice: copiadas de um GLB riggado anterior (cada vértice é levado pelo seu osso até o outro modelo e pega a cor do vértice mais próximo da mesma região) ou projetadas da imagem de referência. O cabelo (vermelho) fica preso à cabeça e ao peito.
6. Gera as 12 **animações** e exporta o GLB.

### Vistas para pintura externa

`ferramentas/renderizar_vistas.py entrada.glb pasta` renderiza a malha crua (argila cinza) de frente, costas e laterais, em câmera ortográfica com enquadramento fixo (`enquadramento.json`). As vistas servem para pintar num gerador de imagem e depois projetar a pintura de volta no modelo.

## Sala de Treino

Ferramenta para testar criaturas e magias sem mexer no progresso. Abre pela estação **Treino** do Salão
([E]/[X]) ou, de qualquer lugar, com **F2** (ação `abrir_treino`, só teclado).

- **Configuração**: seu monstro e o do oponente (qualquer um do catálogo, ignorando a coleção), deck com qualquer
  poder (3 a 8, sem orçamento), assinaturas da espécie em E/F ou trocadas por qualquer poder, qualquer Local,
  oponente (boneco parado, boneco que só esquiva, IA do Novato ou a IA da Campeã, mais difícil) e os interruptores Energia infinita, Recargas
  instantâneas e Câmera lenta (0,5×). **Entrar** abre a luta.
- **Luta de treino** (`ConfigPartida.modo_treino`): sem rounds nem tempo; quem zera faz o round reiniciar.
  Não registra vitória nem muda a coleção. **R** (ou o botão Reiniciar) volta posições e Energia; **L** liga e
  desliga o log; **Esc** abre a Pausa com "Voltar à configuração" e "Sair para o Salão".
- **Log de combate**: painel lateral rolável com tempo, quem e o quê (cartas, assinaturas, dano com
  base + elemento + crítico + condição − escudo = total, esquiva, acerto, erro, recarga pronta, teleguiado
  corrigindo a rota, empurrão e atordoamento). Também vai para `user://treino_log.txt`; o caminho real aparece
  no painel.
- **Sala da criatura (só teste, fora do jogo)**: sala cinza com o explorador e uma criatura solta. **1** e **2** forçam as
  habilidades dela (com o aviso de 0,6 s), **L** abre o registro e o scan funciona sem entrar na coleção. Não mexe no save:
  `godot --path prototipo res://ferramentas/sala_criatura.tscn -- --criatura=fumarel`
- Os números (3 a 8, 0,5×, atrasos) ficam em `AjustesFluxo`. Capturas: `ferramentas/capturar_treino.tscn`.

## Simular partidas (balanceamento)

```bash
godot --headless --path prototipo --fixed-fps 60 -- --simular=96
```

Roda partidas **IA contra IA** sem janela e imprime as vitórias de cada monstro. `--autoteste` roda só uma partida. As linhas `Parameter "m" is null` (mesh_storage.h) são ruído do renderizador vazio do modo headless e podem ser ignoradas.

Para atualizar as capturas do loadout e de uma luta: `godot --path prototipo res://ferramentas/capturar_telas.tscn`.

## Estrutura

```
prototipo/
├── project.godot          # Godot 4.7, Compatibility, base 1920x1080, Mapa de Entrada, tema
├── main.tscn              # alterna loadout ↔ batalha; modo de simulação
├── dados/                 # cartas (.tres) e catalogo.tres
├── cenas/
│   ├── loadout.tscn, batalha.tscn, hud.tscn, lutador.tscn, projetil.tscn, camera_orbita.tscn
│   ├── monstros/          # um modelo por monstro (ModeloMonstro / ModeloGlb)
│   ├── equipamentos/      # um modelo por equipamento
│   ├── arenas/            # uma arena por Local
│   ├── cenario/           # obstáculo e perigo (@tool)
│   ├── efeitos/           # explosão, aviso, imagem residual, texto flutuante
│   └── ui/                # carta, retrato, painel do lutador, coluna do loadout
├── ui/tema.tres           # tema dos Controls (botões, barras, variações)
├── modelos/               # GLBs importados (vazio até os modelos definitivos)
├── fontes/                # Cinzel, Rajdhani e Exo 2 (licença OFL)
├── shaders/               # toon.gdshader (cel shading) e contorno.gdshader
├── ferramentas/           # rig de GLB, vistas para pintura e capturas de tela
└── scripts/
    ├── dados.gd           # autoload: catálogo, deck sugerido, loadout da IA
    ├── main.gd, loadout.gd, batalha.gd, hud.gd
    ├── lutador.gd         # o monstro em combate: ações, atributos derivados, ganchos de dano
    ├── combate.gd         # dano, condições e efeitos
    ├── controle_jogador.gd, controle_ia.gd, camera_orbita.gd, projetil.gd, efeitos.gd
    ├── componentes/       # energia, mão de cartas, Cântico, passivas
    ├── estados/           # máquina de estados do lutador
    ├── recursos/          # classes das cartas e das configurações de partida
    ├── modelos/           # ModeloMonstro e ModeloGlb
    ├── cenario/           # Arena, Obstaculo, Perigo
    ├── efeitos/           # scripts das cenas de efeito
    └── ui/                # carta, retrato, painel, coluna, ícones e paleta
```

## Exportar

Nada especial: cartas, cenas e tema são recursos do Godot e entram no executável normalmente.

## Próximos passos sugeridos

1. Jogar e ajustar a sensação (velocidade, recarga, dano) e o balanceamento entre os 12 monstros.
2. Arte das cartas (`arte/cartas/<id>.png`) e modelos `.glb` com animação no lugar das primitivas.
3. Tabuleiro tático 3x3 entre as lutas (ver `design-teralume.md`).
4. Exploração com escaneamento de Ecos (25/50/75/100%).
5. Circuitos de arenas com chefes que mudam regras; depois, a 5ª facção.
