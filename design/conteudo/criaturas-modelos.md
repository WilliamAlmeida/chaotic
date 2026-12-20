# Criaturas: modelos atuais e o que melhorar

*Criado: 2026-11-23. Atualizado: 2026-12-19 (frente G4: clipes de vida para todos os corpos; mais detalhe no Dunamonte,
no Miralume e no Craguil). Status: levantamento, base para o trabalho de arte e animação. as 15 criaturas têm o modelo novo
(GLB com esqueleto, 2026-11-23): quatro quadrúpedes (Fumarel, Cindravil, Craguil e Abissarca), cinco bípedes
(Talhuno, Sirocal, Braseonte, Dunamonte e Velamar), quatro místicos (Miralume, Nacarim, Pirocanto e Prismolito), uma
ave (Aerisca) e uma serpente alada (Cinzalar). As imagens abaixo são as do modelo atual.*

> **Para que serve.** Registra como cada uma das 15 criaturas jogáveis está **hoje** no protótipo (frente, lado e
> costas), junto com o tipo e as habilidades dela, para decidirmos depois como melhorar o modelo e quais animações
> fazer. Os números e as habilidades vêm de `prototipo/dados/monstros/*.tres`. As regras de cada habilidade estão em
> [bestiario.md](bestiario.md), e os prompts de concept art estão em `docs/design-teralume.md` §2.
>
> **Como atualizar as imagens.** Rode a ferramenta abaixo **sem** `--headless`, porque o renderer precisa de janela.
> Ela salva `<id>-frente.png`, `<id>-lado.png`, `<id>-costas.png`, a tira `<id>-vistas.png` e `elenco-frente.png`:
>
> ```
> godot --path prototipo res://ferramentas/capturar_vistas_criaturas.tscn -- --pasta=C:/.../design/conteudo/criaturas
> ```
>
> A câmera é ortográfica, fica parada, e quem gira é a criatura. Assim a luz é a mesma nas três vistas e é a mesma
> das cartas. A vista "lado" mostra o lado direito da criatura. Nas tiras, a ordem é sempre **frente · lado · costas**.

## Elenco na mesma escala

![Elenco de frente, na mesma escala](criaturas/elenco-frente.webp)

![Elenco em silhueta preta](criaturas/elenco-silhueta.webp)

Ordem da esquerda para a direita: Abissarca, Aerisca, Braseonte, Cindravil, Cinzalar, Craguil, Dunamonte, Fumarel,
Miralume, Nacarim, Pirocanto, Prismolito, Sirocal, Talhuno e Velamar. A segunda imagem é o mesmo elenco em preto
chapado (`capturar_vistas_criaturas.tscn -- --silhueta`): cada espécie tem de ser reconhecível só pelo contorno.

> **Imagens (2026-12-19, frente G4).** A ferramenta salva em `.webp`; os `.png` antigos desta pasta são de antes da
> G4 e ficaram obsoletos. Com `--id=<id>` ela captura só uma espécie (sem o elenco).

## Como os modelos são feitos hoje

- **Primitivas com cel shading.** Cada criatura é uma cena `prototipo/cenas/monstros/<id>.tscn` montada com cápsulas,
  esferas, cones e caixas. Usa o shader `toon` com contorno e não tem textura, rig nem esqueleto. Isso segue a decisão
  de manter modelos provisórios até a fase de arte.
- **Antes eram só três corpos-base** (bípede ágil, bloco robusto e místico flutuante), que mudavam só de cor e de
  acessórios. Desde 2026-11-23 nenhuma criatura usa mais esse molde: as 15 estão em GLB.

- **Animação procedural** (`ModeloMonstro.animar`, que as criaturas de primitivas usavam):
  - flutuação para quem voa ou é místico;
  - quique ao correr;
  - achatamento de 0,2 s ao agir e estiramento na esquiva;
  - tremida quando atordoada e giro enquanto canta;
  - batida das asas e giro da órbita;
  - flash branco ao levar dano e tombo na derrota.

  Não há pose nem movimento próprio de cada habilidade: uma investida e uma área parecem iguais no corpo. Quem
  diferencia é o efeito visual (`VisualPoder`) e o aviso no chão.
- **O caminho para modelos com rig já existe.** O `ModeloGlb` troca a animação procedural por uma `AnimationTree`
  com clipes, a partir de um `.glb` com esqueleto. Os quatro quadrúpedes (**Fumarel**, **Cindravil**, **Craguil** e **Abissarca**) cinco bípedes
  (**Talhuno**, **Sirocal**, **Braseonte**, **Dunamonte** e **Velamar**) quatro místicos (**Miralume**, **Nacarim**,
  **Pirocanto** e **Prismolito**), uma ave (**Aerisca**) e uma serpente alada (**Cinzalar**) estão nesse caminho. Todos saem de `prototipo/ferramentas/criaturas/gerar_criatura.py`,
  que é compartilhado (malha, esqueleto de até 24 ossos e um conjunto de 12 animações por tipo de corpo); cada espécie
  tem um arquivo próprio nessa pasta com o tipo de corpo, a forma, a pintura, as peças e o estilo de movimento.
- **Retrato de rosto (cartões do Acervo, Bestiário).** É a imagem pronta `prototipo/ui/criaturas/<id>_rosto.webp`, gerada por `ferramentas/gerar_miniaturas` a partir do `RetratoMonstro`. O enquadramento de cada espécie fica em dados, nos campos `rosto_distancia`, `rosto_altura` e `rosto_lateral` de `MonstroDados` (`dados/monstros/<id>.tres`); a cabeça inteira, com chifres ou coroa, tem de aparecer centralizada. Depois de refazer um modelo, rodar `ferramentas/ajustar_retratos_rosto` (calcula um ponto de partida pelo osso `Head`), conferir a folha de `ferramentas/folha_retratos_rosto` e regenerar com `gerar_miniaturas -- --so=criaturas`. Folha de 2026-12-19: `production/qa/evidence/v1-h5-retratos-rosto2-depois.webp`.

### Problemas que aparecem nas imagens

1. **Silhuetas repetidas.** Isso fere a regra "silhueta por esqueleto" do `game-concept.md`, segundo a qual dá para
   dizer qual é a criatura em silhueta preta:
   - **Aerisca** e **Sirocal** são quase o mesmo boneco amarelo;
   - **Braseonte**, **Dunamonte**, **Talhuno** e **Abissarca** têm o mesmo bloco;
   - **Nacarim**, **Pirocanto** e **Prismolito** são a mesma esfera sobre cone.
2. **O corpo não conta a espécie.** Algumas descrições não batem com o boneco:
   - Cinzalar é uma "serpe", mas é bípede;
   - Aerisca é uma "ave de rapina", mas é bípede com asas nas costas;
   - Abissarca é um "guardião com casco", mas o casco é um disco nas costas;
   - Craguil é um "predador de placas", mas é um boneco liso com três placas.
3. **De lado, os braços atravessam o tronco.** As cápsulas dos braços ficam inclinadas para a frente e aparecem
   cruzando o corpo, como se vê nas vistas de lado.
4. **Os robustos não têm volume de lado.** O tronco em caixa vira um retângulo fino, e de lado eles parecem placas.
5. **Os místicos não têm costas.** As costas são só a esfera lisa, sem nada que indique para onde a criatura olha.

## Base de animação que toda criatura precisa

Esta lista é a mesma para todas as criaturas. Os clipes de cada habilidade estão nas fichas abaixo.

| Grupo | Clipes |
|---|---|
| Locomoção | parado (idle), andar, correr, virar, pular/subir, cair, pousar |
| Luta | golpe básico (2–3 em sequência), esquiva, levar dano (leve/forte), atordoada, empurrada, derrota, vitória |
| Habilidades (por tipo) | **projétil**: preparar + disparar; **área**: carregar + liberar; **investida**: agachar + arrancada + freio; **salto**: impulso + no ar + impacto |
| Rede | Cântico (loop de canto, interrompido por dano), entrada na arena, anúncio do equipamento |
| Mundo | rotina (farejar/olhar em volta), alerta (? / !), anúncio de habilidade (0,6 s, bem legível), fugir, dormir |

> O **anúncio** (no mundo) e o **preparar** (na luta) são o que o jogador lê. Pelo pilar *Leitura no Grande*, essas
> poses têm de ser claras na silhueta antes de qualquer detalhe.

---

## Fichas

Atributos: **AGI** Agilidade, **FOR** Força, **MEN** Mente, **COR** Coragem. A Vida está em pontos. Nas linhas
"Corpo proposto", "Ideias para o modelo" e "Animações das habilidades", tudo é **sugestão para discutir**, não
decisão.

### Abissarca · Marés · Maré + Pedra

![Abissarca: frente, lado e costas](criaturas/abissarca-vistas.webp)

| | |
|---|---|
| Descrição | Guardião oceânico coberto por placas densas e estruturas semelhantes a conchas. |
| Escala · voo · temperamento | 1,20 · não · territorial (noite; chuva, névoa) |
| AGI / FOR / MEN / COR / Vida | 35 / 86 / 58 / 82 / 318 |
| Habilidades inatas | **Âncora Viva** (salto, 19) · **Maré Baixa** (área, 15) |
| Passiva | **Lastro Abissal**: empurrões sofridos têm a distância reduzida pela metade. |
| Modelo hoje | **GLB com esqueleto, refeito em 2026-12-19 (H2a).** Tartaruga-aligátor guardiã: o casco é feito de escudos hexagonais em relevo com as juntas acesas em turquesa, três quilhas de espinhos ao longo do alto, saia de escudos marginais em volta e a borda de trás serrilhada; corais e algas presos no casco. Cabeça grande com bico em gancho, sobrancelhas de casco, olhos acesos e barbilhões; escamas em placa nas patas da frente, unhas grossas e espinhos na cauda. Pele azul-acinzentada com pintas escuras em rede e ventre (plastrão) claro com sulcos. Arquivo da espécie: `prototipo/ferramentas/criaturas/abissarca.py`. |
| Animações | As 12 do esqueleto de quadrúpede, com estilo de tanque: tronco firme, cauda baixa e, no Cântico, só ergue a frente (o casco não deixa sentar). Folhas de poses em `production/qa/evidence/abissarca-glb-2026-11-23/`. |

- **Ainda falta no modelo:** o casco ser um osso próprio, para a criatura se recolher dentro dele. (A borda
  turquesa e os olhos já brilham.)
- **Ainda falta nas animações:** clipes próprios por habilidade. Hoje a *Âncora Viva* usa o salto genérico e a *Maré
  Baixa* usa o rugido (conjurar); o ideal é recolher no casco, saltar pesado e afundar no chão com onda, e cravar as
  patas e puxar a água em volta. A passiva pede uma pose de "fincar os pés" ao ser empurrada.

### Aerisca · Areia · Tempestade + Pedra

![Aerisca: frente, lado e costas](criaturas/aerisca-vistas.webp)

| | |
|---|---|
| Descrição | Ave de rapina das dunas que caça planando nas correntes quentes. |
| Escala · voo · temperamento | 0,95 · **voa** · arisca (amanhecer; vento, limpo) |
| AGI / FOR / MEN / COR / Vida | 86 / 44 / 62 / 64 / 250 |
| Habilidades inatas | **Rasante** (investida, 9) · **Chuva de Seixos** (área, 11) |
| Passiva | **Vantagem de Altura**: voa; no alto, os projéteis causam +20% de dano. |
| Modelo hoje | **GLB com esqueleto, refeito em 2026-12-19 (H2a).** Ave de rapina planando (voa sempre: a pose de repouso já é a de planar): asas abertas nos ossos dos braços, cada uma uma folha contínua em três faixas (rêmiges douradas, faixa escura e coberteiras creme) com cinco rêmiges primárias abertas como dedos e pontas azul-tempestade acesas. Rosto de falcão (bochecha clara, "bigode" escuro sob o olho, sobrancelha, bico amarelo com gancho de pedra), crista de penas com pontas de tempestade, peito creme com pintas em gota, dorso escamado de penas, calças de penas nas coxas, tarsos com escamas e garras de pedra e cauda em leque com faixa escura e ponta clara. Arquivo: `prototipo/ferramentas/criaturas/aerisca.py`. |
| Animações | Esqueleto de ave, refeito em 2026-11-23. Ela voa sempre, então a pose base já é a de planar (corpo inclinado, asas abertas, pernas recolhidas sob a cauda). As asas são uma superfície contínua em duas camadas, que dobra com os ossos. Clipes: paira com o corpo em pé e as pernas soltas, voo lento e rápido, garras para a frente com o corpo empinado, fecha as asas para a frente (conjurar), rasante com as asas varridas, subida, tonel na esquiva, asas abertas no Cântico e tombo na derrota. Folhas em `production/qa/evidence/esqueletos-ave-serpente-gorila-2026-11-23/`. |

- **Ainda falta no modelo:** penas que se mexam com o vento (ossos próprios).
- **Animações das habilidades:** *Rasante*: fecha as asas, mergulha em linha e sobe. *Chuva de Seixos*: plana parada
  e bate as asas para soltar pedras. Planar e bater asas precisam ser clipes próprios, e não só a rotação de hoje.

### Braseonte · Cinzas · Brasa + Pedra

![Braseonte: frente, lado e costas](criaturas/braseonte-vistas.webp)

| | |
|---|---|
| Descrição | Colosso de minério queimado que avança lentamente enquanto absorve impactos. |
| Escala · voo · temperamento | 1,18 · não · territorial (dia, entardecer; calor) |
| AGI / FOR / MEN / COR / Vida | 38 / 88 / 42 / 78 / 320 |
| Habilidades inatas | **Punho de Magma** (investida, 18) · **Erupção Contida** (área, 18) |
| Passiva | **Crosta Térmica**: depois de 4 s sem levar golpe, o primeiro dano é reduzido em 35%. |
| Modelo hoje | **GLB com esqueleto, refeito em 2026-12-19 (H2a).** Colosso de minério queimado, gorila de pedra apoiado nos punhos (curvado, para não se confundir com o Talhuno ereto). Rosto que se lê de frente: cabeça maior, sobrancelha de rocha, olhos de magma fundos, boca de fornalha com presas e dois chifres curtos de obsidiana. Lajes facetadas de basalto com o magma aceso nas juntas, ombreiras de pedregulho com espinhos de obsidiana, manoplas nos antebraços, chaminés nas costas com borda acesa e lava escorrendo, veios de magma em rede e cinza clara assentada no alto do corpo. Arquivo: `prototipo/ferramentas/criaturas/braseonte.py`. |
| Animações | Esqueleto de gorila (2026-11-23): a pose base é de quatro apoios, com o tronco inclinado e os punhos no chão. Clipes: anda cruzado sobre os punhos, galopa, levanta o tronco e desce o punho direito (atacar), fica de pé e desce os dois punhos no chão (conjurar, para os golpes de área), carga baixa, salto com os punhos no alto, pulo de lado, bate no peito e ruge no Cântico e desaba de bruços na derrota. Folhas em `production/qa/evidence/esqueletos-ave-serpente-gorila-2026-11-23/`. |

- **Ainda falta no modelo:** a crosta "fechar" quando a passiva está pronta (o brilho diminui), para a passiva ter
  leitura no corpo.
- **Animações das habilidades:** *Punho de Magma*: recua o braço, arrasta os pés e soca. *Erupção Contida*: bate os
  dois punhos no chão e as fissuras acendem antes da explosão.

### Cindravil · Cinzas · Brasa + Tempestade

![Cindravil: frente, lado e costas](criaturas/cindravil-vistas.webp)

| | |
|---|---|
| Descrição | Predador vulcânico leve que converte movimento contínuo em rajadas ofensivas. |
| Escala · voo · temperamento | 0,92 · não · arisca (dia; calor, vento) |
| AGI / FOR / MEN / COR / Vida | 92 / 48 / 40 / 72 / 265 |
| Habilidades inatas | **Rajada de Fagulhas** (projétil, 7) · **Risco Incandescente** (investida, 9) |
| Passiva | **Rastro Quente**: depois de esquivar, a próxima carta de projétil recarrega 20% mais rápido. |
| Modelo hoje | **GLB com esqueleto, refeito em 2026-12-19 (H2a).** Lagarto vulcânico baixo e comprido, de patas abertas para os lados (para não se confundir com o Fumarel). Vela de chama contínua ao longo do dorso (carvão embaixo, brasa nas pontas) que ondula junto com o tronco, leque de barbatanas atrás da cabeça, mandíbula com dentes, narinas e sobrancelha de carvão, placas de carvão nos antebraços e nas canelas, raios em zigue-zague acesos nos flancos (a Tempestade) e cauda longa e fina com uma chama em três pontas no fim. Arquivo da espécie: `prototipo/ferramentas/criaturas/cindravil.py`. |
| Animações | As mesmas 12 do Fumarel, com estilo de lagarto: o tronco ondula para os lados ao andar e correr, a cauda fica mais baixa e, no Cântico, ele ergue o peito em vez de sentar. Folhas de poses em `production/qa/evidence/cindravil-glb-2026-11-23/`. |

- **Ainda falta no modelo:** um rastro de faíscas na cauda ao correr (partículas). (As fissuras, as faíscas e os
  olhos já brilham.)
- **Ainda falta nas animações:** clipes próprios por habilidade. Hoje a *Rajada de Fagulhas* usa o rugido genérico
  (conjurar) e o *Risco Incandescente* usa a investida; o ideal é abrir a boca e cuspir em leque, e correr em
  zigue-zague deixando rastro. A esquiva da passiva pode soltar faísca.

### Cinzalar · Cinzas · Brasa + Tempestade

![Cinzalar: frente, lado e costas](criaturas/cinzalar-vistas.webp)

| | |
|---|---|
| Descrição | Serpe vulcânica que mergulha do céu envolta em brasas. |
| Escala · voo · temperamento | 1,05 · **voa** · arisca (amanhecer; vento, calor) |
| AGI / FOR / MEN / COR / Vida | 76 / 60 / 50 / 70 / 225 |
| Habilidades inatas | **Mergulho em Brasa** (salto, 7) · **Pena Cadente** (projétil, 4) |
| Passiva | **Mergulho Ígneo**: voa; ao descer do alto, a próxima investida ou salto causa +6 de dano. |
| Modelo hoje | **GLB com esqueleto, refeito em 2026-12-19 (H2a).** Serpe alada sem pernas que voa sempre, em S na vertical como um dragão oriental. A membrana das asas virou três painéis (do corpo ao último dedo e entre os dedos), sem a face torta que aparecia preta. Dorso de cinza escura com rachaduras de brasa e ventre em placas acesas; cabeça de dragão com sobrancelha, quatro chifres, dentes e dois bigodes de chama; crista de labaredas (por fora brasa, por dentro clara) da nuca à cauda; chama da cauda maior, com miolo claro. Arquivo: `prototipo/ferramentas/criaturas/cinzalar.py`. |
| Animações | Esqueleto de serpente alada, refeito em 2026-11-23. A pose base é um S na vertical, como um dragão oriental: cabeça no alto e à frente, o corpo desce para trás e a cauda longa (9 ossos) sobe na ponta. Uma onda corre do corpo para a cauda e a cabeça fica firme olhando o alvo. Clipes: paira, avança inclinada, voo rápido com o corpo deitado, bote com o pescoço, empina e sopra (conjurar), mergulho em lança, esquiva de lado com a cauda chicoteando, Cântico de asas abertas e tombo na derrota. Folhas em `production/qa/evidence/esqueletos-ave-serpente-gorila-2026-11-23/`. |

- **Ainda falta no modelo:** deixar a membrana translúcida e suavizar as dobras quando a asa fecha muito.
- **Animações das habilidades:** *Mergulho em Brasa*: sobe, enrola o corpo e cai em espiral. *Pena Cadente*: sacode
  as asas e solta penas incandescentes. Pede um loop de voo ondulado.

### Craguil · Rocha · Pedra + Brasa

![Craguil: frente, lado e costas](criaturas/craguil-vistas.webp)

| | |
|---|---|
| Descrição | Predador de placas minerais que usa aceleração curta para quebrar formações inimigas. |
| Escala · voo · temperamento | 1,03 · não · curiosa (dia; limpo) |
| AGI / FOR / MEN / COR / Vida | 78 / 68 / 52 / 64 / 275 |
| Habilidades inatas | **Lasca Veloz** (projétil, 8) · **Abalo de Placas** (área, 9) |
| Passiva | **Impulso de Lasca**: depois de acertar uma investida, ganha velocidade por 2 s. |
| Modelo hoje | **GLB com esqueleto (feito).** Quadrúpede atarracado (cão de briga/rinoceronte) cor de arenito, peito mais alto que a bacia e patas grossas e retas. Sete placas escuras sobrepostas como telhas no dorso e placas alongadas nos ombros e nas ancas, todas com brilho âmbar por baixo; rachaduras âmbar nas laterais. Dois chifres de pedra para a frente e um no focinho, olhos âmbar fundos, garras curtas e cauda curta com clava de pedra e dois espinhos. **Desde 2026-12-19 (G4):** crista de cinco placas em pé ao longo da espinha, alternadas e com a ponta âmbar acesa (a silhueta de lado e de frente passa a ser a de um "predador de placas"), arco de placa sobre os olhos, chifres da testa maiores e espinhos de bochecha para os lados. Cerca de 5.300 vértices. Arquivo da espécie: `prototipo/ferramentas/criaturas/craguil.py`. |
| Animações | As 12 do esqueleto de quadrúpede, com estilo de cão de briga: tronco quase sem ondular, cauda curta e baixa, senta no Cântico. Folhas de poses em `production/qa/evidence/craguil-glb-2026-11-23/`. |

- **Ainda falta no modelo:** as placas serem ossos próprios, para se mexerem. (O brilho âmbar entre as placas, as
  rachaduras e os olhos já acendem.)
- **Animações:** os clipes próprios existem desde 2026-11-23 (`clipe_013` e `clipe_014`); as placas que se mexem
  ficam para quando tiverem ossos.

### Dunamonte · Areia · Pedra + Tempestade

![Dunamonte: frente, lado e costas](criaturas/dunamonte-vistas.webp)

| | |
|---|---|
| Descrição | Massa ambulante de placas arenosas que redistribui impacto pelo próprio corpo. |
| Escala · voo · temperamento | 1,16 · não · territorial (entardecer; calor, vento) |
| AGI / FOR / MEN / COR / Vida | 40 / 82 / 60 / 76 / 310 |
| Habilidades inatas | **Duna Rolante** (investida, 16) · **Areia Movediça** (área, 12) |
| Passiva | **Corpo de Duna**: ao resistir a um empurrão, reduz parte da recarga de uma carta de investida. |
| Modelo hoje | **GLB com esqueleto (feito).** Monte de areia de pé: base larga, ombros caídos, corpo arredondado sem arestas e pernas curtas quase escondidas. Areia com ondulações de duna, placas curvas de arenito sobrepostas como escamas nas costas e no peito, ombreiras arredondadas, aba de arenito sobre os olhos pálidos (brilham um pouco) e dedos grossos. **Desde 2026-12-19 (G4):** rosto legível (máscara clara na frente da cabeça, órbitas fundas com olhos de vento acesos, sobrancelhas de arenito caídas para dentro e boca larga; a cabeça cresceu um pouco), crista de duna arredondada atrás da cabeça com a ponta varrida pelo vento, cristas menores atrás dos ombros, pedra de vento acesa num engaste no peito, braceletes de arenito nos pulsos, barriga mais clara e filetes de areia escorrendo nos braços. Antes era o modelo mais simples do elenco: de frente, um bloco com dois pontinhos no lugar do rosto. Cerca de 4.100 vértices. Arquivo: `prototipo/ferramentas/criaturas/dunamonte.py`. |
| Animações | As 12 do esqueleto de bípede, com passo arrastado. Folhas em `production/qa/evidence/dunamonte-glb-2026-11-23/`. |

- **Ainda falta no modelo:** areia escorrendo como partículas. A silhueta "duna" (crista varrida pelo vento) e o rosto
  entraram em 2026-12-19. Tentei pingos de areia nos braços e um véu de vento na cintura, mas viravam
  peças soltas; ficam para partículas.
- **Animações das habilidades:** *Duna Rolante*: se enrola numa bola de areia e rola. *Areia Movediça*: afunda até a
  cintura e o chão gira. A passiva pede uma deformação (o corpo "absorve" o empurrão).

### Fumarel · Cinzas · Brasa + Pedra

![Fumarel: frente, lado e costas](criaturas/fumarel-vistas.webp)

| | |
|---|---|
| Descrição | Caçador das encostas de cinza. Some na fumaça e volta com as garras em brasa. |
| Escala · voo · temperamento | 1,00 · não · territorial (noite; limpo, névoa) |
| AGI / FOR / MEN / COR / Vida | 76 / 70 / 44 / 78 / 235 |
| Habilidades inatas | **Garra Cinzenta** (investida, 12) · **Bote na Fumaça** (salto, 13) |
| Passiva | **Instinto de Caça**: depois de esquivar, o próximo golpe básico ou investida causa +8 de dano. |
| Modelo hoje | **GLB com esqueleto, refeito em 2026-12-19 (H2a, com segunda passada no corpo).** Gato grande de peito largo e cintura fina, ombros e ancas marcados e patas grossas com dedos. Gola de nuvens de fumaça no pescoço e tufos nas bochechas, orelhas pontudas com o miolo em brasa, chifres curtos de obsidiana varridos para trás, espinhos baixos de obsidiana no dorso, tufos de fumaça nos pulsos e na cauda e chama na ponta da cauda. Corpo cinza com listras de carvão (algumas com uma fresta de brasa acesa), barriga clara, máscara clara no focinho, marcas de lágrima escuras sob os olhos e "meias" de carvão; garras e presas em brasa. Arquivo: `prototipo/ferramentas/criaturas/fumarel.py`. |
| Animações | As 12 do jogo: parado, andar (trote), correr (galope), atacar (garra direita), conjurar (rugido), investida (arrancada baixa), salto (bote), esquiva, cantar (senta e uiva), dano, atordoado e derrota (tomba de lado). Folhas de poses em `production/qa/evidence/fumarel-glb-2026-11-23/`. Em 2026-12-20: atacar virou uma patada (senta o peso atrás, ergue a pata direita bem alta e risca na diagonal), a derrota desaba com as patas dobrando antes e deita de lado enrolada, sem nada afundando; Garra Cinzenta e Bote na Fumaça foram refeitas com as patas apoiadas no chão (antes afundavam no agachamento), e entraram Sopro de Fuligem (`clipe_045`) e Patada de Cinzas (`clipe_046`), as cartas exclusivas. O `correr` continua o corrigido à mão da v3. Folha: `production/qa/evidence/fumarel-anim-novas.webp`. |
| Equipamento | Preso nos ombros (direito e esquerdo) e no peito, em vez das mãos. |

- **Ainda falta no modelo:** a fumaça em partículas (hoje a gola e os tufos são malha) e o brilho dos olhos e das garras ficar mais forte à noite, o período favorito dela. (Olhos, garras, cristas e a chama da cauda já brilham.)
- **Ainda falta nas animações:** o Bote sumir numa nuvem, aparecer no alto e cair (efeito, não clipe). Faltam também os clipes do mundo (farejar, alerta, dormir). Ela é a criatura da Região cinza, a primeira a ser escaneada: vale ser a primeira a ganhar o
  conjunto completo.

### Miralume · Areia · Tempestade + Brasa

![Miralume: frente, lado e costas](criaturas/miralume-vistas.webp)

| | |
|---|---|
| Descrição | Entidade do horizonte quente que distorce distância e direção ao redor do corpo. |
| Escala · voo · temperamento | 0,98 · não (flutua) · curiosa (dia; calor, limpo) |
| AGI / FOR / MEN / COR / Vida | 72 / 38 / 90 / 70 / 250 |
| Habilidades inatas | **Miragem Cortante** (salto, 12) · **Reflexo Solar** (projétil, 10) |
| Passiva | **Duplo Horizonte**: depois de um salto, deixa uma imagem residual que confunde a direção. |
| Modelo hoje | **GLB com esqueleto (feito).** Gênio dourado e esguio: armadura em faixas douradas, rosto claro, o corpo afinando para baixo numa ponta que flutua e esquenta até o laranja. Três barbatanas de calor em leque de cada lado das costas, ombreiras em lâmina, coroa de lâminas na cabeça (o lugar da auréola) e nós turquesa acesos no peito, na testa e nos braços, além dos olhos. **Desde 2026-12-19 (G4):** rosto com expressão (órbitas amendoadas, íris turquesa com pupila, sobrancelhas finas erguidas de curiosa, boca pequena); as barbatanas de calor ficaram largas e viradas de frente, um leque translúcido de cada lado em vez de espinhos; lâminas de miragem nos antebraços (as dos clipes 017 e 018); faixas de seda de calor saindo da cintura; nós turquesa com brilho moderado e engastados (com brilho 1 estouravam em branco e pareciam bolinhas soltas). Cerca de 3.700 vértices. Arquivo: `prototipo/ferramentas/criaturas/miralume.py`. |
| Animações | As 12 do esqueleto de místico: flutua subindo e descendo, desliza inclinado com o corpo de baixo arrastando atrás, corta com o braço, junta energia e empurra com as duas mãos, ergue os braços no Cântico e, na derrota, perde a força e tomba. Folhas em `production/qa/evidence/miralume-glb-2026-11-23/`. |

- **Ainda falta no modelo:** corpo parcialmente translúcido, com ondulação de calor (shader). As barbatanas largas
  entraram em 2026-12-19; a translucidez fica para o shader. A imagem residual da passiva pode ser uma cópia do
  modelo com o shader de miragem. Não pus ornamentos soltos em órbita, para não parecerem peças descoladas.
- **Animações das habilidades:** *Miragem Cortante*: some e reaparece no alvo com corte das lâminas. *Reflexo Solar*:
  gira as lâminas para refletir um feixe.

### Nacarim · Marés · Maré + Tempestade

![Nacarim: frente, lado e costas](criaturas/nacarim-vistas.webp)

| | |
|---|---|
| Descrição | Oráculo marinho que manipula campos líquidos e padrões de energia acumulada. |
| Escala · voo · temperamento | 1,00 · não (flutua) · arisca (noite; névoa, limpo) |
| AGI / FOR / MEN / COR / Vida | 50 / 36 / 96 / 72 / 272 |
| Habilidades inatas | **Pérola Guia** (projétil, 6) · **Concha Ecoante** (área, 9) |
| Passiva | **Memória das Ondas**: sempre que recupera Vida, reduz um pouco a recarga da carta parada há mais tempo. |
| Modelo hoje | **GLB com esqueleto, versão 2, refeito em 2026-12-19 (H2b).** Oráculo-água-viva: sino de nácar sobre a cabeça com a borda recortada e pintas acesas, rosto claro de olhos grandes, concha em leque no peito com a pérola guia no meio, ombreiras de concha, barbatanas de membrana nos antebraços e nas têmporas, saia de pétalas de nácar na cintura e, por baixo, oito véus finos que acompanham os ossos do manto (ondulam com ele) e terminam numa pérola acesa. Arquivo: `prototipo/ferramentas/criaturas/nacarim.py`. |
| Animações | As 12 do esqueleto de místico (as mesmas do Miralume). Folhas em `production/qa/evidence/nacarim-glb-2026-11-23/`. Em 2026-12-20: atacar virou uma ferroada de tentáculos (empina e chicoteia os tentáculos à frente), a derrota tomba de costas deitada sobre a concha, Concha Ecoante e Pérola Guia foram refeitas com a pérola e os tentáculos, e entraram Jato de Medusa (`clipe_049`) e Medusa Cadente (`clipe_050`), as cartas exclusivas. Folha: `production/qa/evidence/nacarim-anim-novas.webp`. |

- **Ainda falta no modelo:** pérolas em órbita (as da *Pérola Guia*) feitas como efeito do jogo, e não como peças soltas no modelo. (Os véus já seguem os ossos do manto.)
- **Animações das habilidades:** *Pérola Guia*: uma pérola sai da órbita e vai ao alvo. *Concha Ecoante*: fecha os
  véus como concha e solta uma onda.

### Pirocanto · Cinzas · Brasa + Tempestade

![Pirocanto: frente, lado e costas](criaturas/pirocanto-vistas.webp)

| | |
|---|---|
| Descrição | Entidade cerimonial que transforma ressonância mental em combustão controlada. |
| Escala · voo · temperamento | 1,02 · não (flutua) · curiosa (entardecer; calor, limpo) |
| AGI / FOR / MEN / COR / Vida | 52 / 38 / 94 / 76 / 275 |
| Habilidades inatas | **Estrofe Ardente** (projétil, 11) · **Coro de Brasas** (área, 12) |
| Passiva | **Refrão Ígneo**: depois de um Cântico, o próximo ataque com bônus de Brasa recebe +20% de dano elemental. |
| Modelo hoje | **GLB com esqueleto, versão 2, refeito em 2026-12-19 (H2b).** Mago-maestro de fogo, a criatura dos Cânticos: rosto de carvão com olhos de brasa e a boca acesa aberta em canto, coroa de chamas em camadas, gola alta de lâminas com as pontas douradas (aparece de frente), núcleo de sol no peito (aros dourado e de carvão, raios acesos), ombreiras em camadas com chama, mangas em sino com punho dourado, batuta acesa na mão direita, manto em sino com emendas acesas, faixa dourada e barra de chamas, tubos de órgão nas costas com anéis dourados e duas brasas flutuando presas aos ombros por um fio de fogo. Arquivo: `prototipo/ferramentas/criaturas/pirocanto.py`. |
| Animações | As 12 do esqueleto de místico (as mesmas do Miralume). Folhas em `production/qa/evidence/pirocanto-glb-2026-11-23/`. |

- **Ainda falta no modelo:** as chamas pulsarem no ritmo do Cântico (efeito do jogo). (A gola de lâminas já aparece de frente.)
- **Animações das habilidades:** *Estrofe Ardente*: gesto de regente e nota de fogo. *Coro de Brasas*: braços
  abertos e coro de chamas em volta. O loop de Cântico dele deve ser o melhor do elenco.

### Prismolito · Rocha · Pedra + Tempestade

![Prismolito: frente, lado e costas](criaturas/prismolito-vistas.webp)

| | |
|---|---|
| Descrição | Construto cristalino capaz de reorganizar energia elemental pelas suas faces. |
| Escala · voo · temperamento | 1,05 · não (flutua) · curiosa (amanhecer, entardecer; limpo) |
| AGI / FOR / MEN / COR / Vida | 44 / 50 / 92 / 72 / 270 |
| Habilidades inatas | **Feixe Refratado** (projétil, 9) · **Prisma Fincado** (área, 13) |
| Passiva | **Refração Tática**: o primeiro ataque elemental depois de cada Cântico tem a condição facilitada. |
| Modelo hoje | **GLB com esqueleto, versão 2, refeito em 2026-12-19 (H2b).** O único "geométrico" do elenco: tronco em gema de seis faces (bipirâmide) com o núcleo em octaedro aceso na frente, cabeça em octaedro com coroa de cristais, viseira e olho em fresta, ombreiras em prismas sextavados com cristais crescendo, antebraços em manoplas facetadas com garras de cristal, uma auréola de seis fragmentos nas costas presos por raios acesos (a silhueta de frente) e o corpo de baixo descendo em anéis sextavados girados, cada vez menores, até uma ponta de cristal acesa. A pedra escura entre as peças tem veios de cristal acesos. Arquivo: `prototipo/ferramentas/criaturas/prismolito.py`. |
| Animações | As 12 do esqueleto de místico (as mesmas do Miralume). Folhas em `production/qa/evidence/prismolito-glb-2026-11-23/`. |

- **Ainda falta no modelo:** cristais translúcidos e o núcleo mudar de cor conforme o elemento.
- **Animações das habilidades:** *Feixe Refratado*: as faces se alinham e disparam. *Prisma Fincado*: um cristal desce
  e se crava no chão. Pede uma animação de "remontar as faces".

### Sirocal · Areia · Tempestade + Pedra

![Sirocal: frente, lado e costas](criaturas/sirocal-vistas.webp)

| | |
|---|---|
| Descrição | Corredor das dunas que usa correntes de ar para mudar de direção durante ataques. |
| Escala · voo · temperamento | 0,90 · não · arisca (dia; vento) |
| AGI / FOR / MEN / COR / Vida | 94 / 42 / 58 / 66 / 242 |
| Habilidades inatas | **Dardo de Siroco** (projétil, 7) · **Passo de Vendaval** (investida, 10) |
| Passiva | **Passo sem Rastro**: depois de 2 s em velocidade máxima, o próximo ataque sofre menos interrupção. |
| Modelo hoje | **GLB com esqueleto, versão 2 no estilo velociraptor, refeito em 2026-12-19 (H2b).** Corpo horizontal de raptor, cabeça comprida à frente, cauda rígida como contrapeso e pernas de corredor com a garra em foice. Crista de penas em camadas com as pontas cor de vento, babados de penas nas bochechas e gola de penas na nuca (dão largura de frente), narinas, maxilar com dentes dos dois lados, ombreiras e tiras de arenito chanfradas e inclinadas para trás, marcas de vento acesas nos flancos, asinhas de penas em duas camadas, peitoral, caneleira e esporão no joelho, anéis escuros na cauda e leque de penas duplo na ponta. Arquivo: `prototipo/ferramentas/criaturas/sirocal.py`. |
| Animações | Esqueleto de raptor (2026-11-23), no lugar da passada de avestruz, que estava com o pé subindo no apoio e descendo no avanço (parecia andar de costas). Clipes: anda e corre com a cabeça firme e a cauda de contrapeso, morde lançando o pescoço, empina e grita (conjurar), arrancada baixa, bote com as garras dos pés para a frente, pulo de lado, uivo no Cântico e tombo de lado. Folhas em `production/qa/evidence/sirocal-raptor-2026-11-23/`. |

- **Ainda falta no modelo:** penas que esvoacem com o vento (ossos próprios) e a boca abrir na mordida.
- **Ainda falta nas animações:** clipes por habilidade: no *Dardo de Siroco*, girar e lançar um redemoinho; no
  *Passo de Vendaval*, passos de vento com mudança de direção no meio.

### Talhuno · Rocha · Pedra

![Talhuno: frente, lado e costas](criaturas/talhuno-vistas.webp)

| | |
|---|---|
| Descrição | Gigante mineral construído em torno de um núcleo extremamente denso. |
| Escala · voo · temperamento | 1,22 (a maior) · não · territorial (dia; limpo) |
| AGI / FOR / MEN / COR / Vida | 32 / 94 / 46 / 80 / 320 |
| Habilidades inatas | **Avanço do Monólito** (investida, 16) · **Pilar Erguido** (área, 14) |
| Passiva | **Núcleo Pesado**: no chão e sem saltar, recebe 15% menos dano de investidas. |
| Modelo hoje | **GLB com esqueleto, versão 3, refeito em 2026-12-19 (H2b)** sobre a versão 2 escolhida pelo usuário em 2026-11-23. Pedra talhada em vez de caixas iguais: blocos de tamanhos e inclinações diferentes com chanfro largo e um tom por face, lascas quebradas nas quinas, rachaduras âmbar acesas atravessando os blocos e musgo nas faces de cima e nas frestas. Rosto com presença: testa pesada saliente, viseira acesa larga, queixo projetado com duas presas. Ombros assimétricos que se leem de longe (o esquerdo com um aglomerado de cristais âmbar, o direito coberto de musgo), antebraços que engrossam até punhos maciços com nós de pedra e polegar, peito em duas placas com o núcleo âmbar facetado na fenda do meio, cinto de pedras, carapaça nas costas e pés largos com dedos. Arquivo da espécie: `prototipo/ferramentas/criaturas/talhuno.py`. |
| Animações | As 12 do esqueleto de bípede, com o tronco quase sem balanço: passo pesado, soco de punho de bloco, braços à frente, salto, Cântico de braços abertos e tombo de lado na derrota. Folhas de poses em `production/qa/evidence/talhuno-glb-2026-11-23/`. Em 2026-12-20: atacar virou um direto pesado (gira o tronco, recolhe o punho direito na cintura com o esquerdo na guarda, dá o passo e solta o soco reto na altura do ombro), a derrota cai de joelhos com o tronco desabando à frente e os punhos no chão, como uma estátua que se desligou; Avanço do Monólito e Pilar Erguido foram refeitos sem os braços passarem acima das ombreiras, e entraram Fragmento do Núcleo (`clipe_057`) e Desabamento (`clipe_058`), as cartas exclusivas. Folha: `production/qa/evidence/talhuno-anim-novas.webp`. |

- **Ainda falta no modelo:** o núcleo brilhar só quando a passiva vale (no chão). O núcleo, as rachaduras e os olhos já brilham.
- **Primeira versão:** mais simples (cerca de 2.100 vértices, blocos de tom único). Fica no histórico do git.
- **Ainda falta nas animações:** clipes por habilidade. No *Avanço do Monólito*, inclinar o corpo inteiro e avançar
  como bloco; no *Pilar Erguido*, bater no chão e erguer uma coluna. Os passos pesados podem ter tremor de câmera.

### Velamar · Marés · Maré + Tempestade

![Velamar: frente, lado e costas](criaturas/velamar-vistas.webp)

| | |
|---|---|
| Descrição | Caçador anfíbio de movimentos largos que combina velocidade e ataques em fluxo. |
| Escala · voo · temperamento | 0,96 · não · curiosa (noite, amanhecer; chuva) |
| AGI / FOR / MEN / COR / Vida | 84 / 55 / 63 / 68 / 245 |
| Habilidades inatas | **Corte de Corrente** (investida, 6) · **Borrifo em Leque** (área, 6) |
| Passiva | **Corrente Lateral**: mover-se por 2 s seguidos melhora a esquiva por um tempo. |
| Modelo hoje | **GLB com esqueleto, versão 3, refeito em 2026-12-19 (H2b).** Anfíbio esguio e ereto, pernas de rã com pés de pato e cauda longa com nadadeira em V. Escamas em faixas (fileiras no dorso e na cauda, placas claras na barriga, faixas nos braços e nas coxas), dorso em losangos escuros e barriga clara bem contrastada; barbatanas dos antebraços, vela dorsal e nadadeira da cauda com nervuras escuras; mãos e pés com membrana entre os dedos e rosto expressivo (pálpebra e sobrancelha bravas, sorriso largo com dentinhos, guelras riscadas no pescoço). Arquivo: `prototipo/ferramentas/criaturas/velamar.py`. |
| Animações | As 12 do esqueleto de bípede, com o tronco ondulando bastante (movimento em fluxo). Folhas em `production/qa/evidence/velamar-glb-2026-11-23/`. |

- **Ainda falta no modelo:** nadadeiras translúcidas e com ossos próprios, para seguirem o movimento; pele com brilho
  molhado.
- **Animações das habilidades:** *Corte de Corrente*: desliza como numa onda e corta com a nadadeira. *Borrifo em
  Leque*: gira e espalha água. Pede um andar ondulante e a cauda balançando.

---

## Resumo das propostas de corpo

A proposta reorganiza os 3 corpos atuais em **6 esqueletos compartilhados**, para manter o custo de rig baixo,
como pede o `game-concept.md`:

| Esqueleto proposto | Criaturas |
|---|---|
| Bípede ágil / corredor | Sirocal, Velamar |
| Bípede robusto | Braseonte, Dunamonte, Talhuno |
| Quadrúpede (ágil e pesado) | Fumarel, Cindravil, Craguil, Abissarca |
| Voador (ave) | Aerisca |
| Serpente alada | Cinzalar |
| Místico / construto flutuante | Miralume, Nacarim, Pirocanto, Prismolito |

## Clipes de vida (2026-12-19, frente G4)

Além dos 12 clipes base e dos clipes de habilidade, toda criatura tem quatro clipes de "vida", e três clipes base foram
revistos. Saem do gerador compartilhado (`prototipo/ferramentas/criaturas/animacoes_vida.py`, chamado por
`gerar_criatura.py`), um jeito por tipo de corpo, somados às poses que já existiam: nomes de ossos, encaixes e escala
não mudam. Quem os liga no jogo é o `ModeloGlb` (`prototipo/scripts/modelos/modelo_glb.gd`).

| Clipe | Quando toca | O que faz (por tipo de corpo) |
|---|---|---|
| `recuo` (novo, 0,47 s) | Golpe recebido, alternando com `dano` | Impulso em 2 quadros e volta com repique. Quadrúpede: a frente é jogada para cima e para trás, as patas da frente saem do chão. Bípede e místico: tronco e cabeça para trás, braços lançados para a frente, joelhos cedem. Raptor e gorila: o mesmo com a cabeça virando. Ave e serpente: jogados para trás e para cima, asas abertas freando, sem sair do voo. |
| `vitoria` (novo, loop de 1,6 s) | O oponente caiu (fim do round) | Quadrúpede: empina nas patas de trás remando com as da frente, cauda abanando. Bípede: soca o ar com os dois braços alternados, joelho marcando o ritmo. Gorila: de pé, punhos no alto sacudindo, rugindo. Raptor: grito para o alto com os braços abertos e saltinhos. Místico: sobe e rodopia uma volta com os braços abertos. Ave: paira empinada, cabeça para o céu. Serpente: enrola a cauda, ergue a cabeça e bate as asas. |
| `espera_olhar` (novo, 4 s) | Parado por 6 a 12 s (sorteado), no mundo, na tela inicial e na luta | Olha para um lado, para o outro e fareja o chão. Bípede e místico põem a mão na testa para enxergar longe; quadrúpede abana a cauda. |
| `espera_sacudir` (novo, 4 s) | Idem, sorteado com o anterior | Quadrúpede: reverência de cachorro e sacode o corpo. Bípede: espreguiça e sacode a cabeça. Gorila: coça a cabeça. Raptor: arrepia e chicoteia a cauda. Místico: rodopia devagar. Ave: ajeita as penas e estica as asas. Serpente: enrola a cauda e sacode a cabeça. |
| `dano` (revisto) | Golpe recebido, alternando com `recuo` | O mesmo gesto, agora com impulso (pico rápido, volta lenta, repique). Nos voadores, somado ao pairar: antes o corpo voltava à pose deitada de montagem no fim do clipe. |
| `derrota` (revista, 1,8 s) | Energia zerada | Cambaleia, desaba acelerando (gravidade em vez de cair "flutuando"), quica no chão e assenta com um último fôlego. A pose final é a mesma de antes. |
| `andar` (revisto) | Andando | Peso: a bacia rola sobre a perna de apoio (as coxas compensam, os pés não escorregam), cabeça estável, cauda e manto atrasados, antebraços com balanço. |

Dormindo no mundo (`dormindo()` da criatura), não há variação de espera. Folhas de poses: `production/qa/evidence/
v1-g4-depois/<id>-animacoes-3.webp` (recuo, vitória e as duas esperas); antes e depois lado a lado em
`production/qa/evidence/v1-g4-comparar/`. O teste `tests/unit/modelos/clipes_vida_test.gd` confere que as 15 espécies
têm os quatro clipes no modelo e na árvore, que a vitória repete e as esperas não, e a duração da derrota.

Para regenerar: `python gerar_criatura.py <id> <saida.glb>` (Blender como módulo, venv `~/.venvs/bpy` no WSL), depois
`python ferramentas/criaturas/criar_cena_glb.py <id> --so-arvore` (refaz só a AnimationTree e marca o loop da vitória,
mantendo nós, escala e encaixes) e `godot --headless --path prototipo --import`.

## Clipes de habilidade

Cada habilidade pode ter um clipe de animação próprio. O clipe tem um **id neutro** (`clipe_001`, `clipe_002`...),
que é só um número de registro: não leva o nome da habilidade, então trocar o nome não quebra nada. O vínculo fica na
própria habilidade, no campo `clipe` do arquivo `prototipo/dados/poderes/<habilidade>.tres`, ao lado do nome. Quem
usa a habilidade sem ter o clipe no modelo (outra criatura com a carta no deck) cai no clipe genérico do tipo de golpe.
Se duas criaturas tiverem no futuro a mesma habilidade, cada modelo pode trazer a sua versão do mesmo id.

O movimento é escrito no arquivo da espécie (`CLIPES`, em `prototipo/ferramentas/criaturas/<especie>.py`). A primeira
metade do clipe é o preparo, que o jogo estica ou encolhe para caber no tempo do aviso; no meio, a investida ou o salto
arranca e o golpe de área acerta; a segunda metade é o golpe e a volta.

**Piloto (2026-11-23):** Fumarel, Braseonte e Aerisca (001 a 006). **Depois, as outras 12** (007 a 030), no mesmo
dia: todas as 30 habilidades inatas têm clipe próprio. Próximo id livre: `clipe_061`.

| Id | Habilidade | Criatura | O que o clipe faz |
|---|---|---|---|
| `clipe_001` | Garra Cinzenta | Fumarel | Espreita rente ao chão com as patas apoiadas e a pata direita erguida junto ao peito, a ponta da cauda estalando; dispara rente ao chão e, no meio da corrida, ergue a pata direita e risca na diagonal sem frear. |
| `clipe_002` | Bote na Fumaça | Fumarel | Rebola encolhido como um gato (patas no chão), salta com as quatro garras abertas, nivela no alto, mergulha de focinho com as patas da frente esticadas para prender a presa e amortece. |
| `clipe_003` | Punho de Magma | Braseonte | Finca o punho esquerdo, torce o tronco e guarda o punho direito na cintura, tremendo; arranca num galope baixo em três apoios e solta o soco reto com o corpo todo. |
| `clipe_004` | Erupção Contida | Braseonte | Fica de pé com os dois punhos tremendo à frente da cabeça (cotovelos abertos, longe das ombreiras) e os crava no chão; o chão treme e ele se levanta. |
| `clipe_005` | Rasante | Aerisca | Sobe com as asas no alto, fecha as asas, mergulha em flecha quase até o chão e arremete com as garras à frente. |
| `clipe_006` | Chuva de Seixos | Aerisca | Paira em pé e dá três batidas de asa para a frente, cada uma mais forte; a terceira derruba os seixos. |
| `clipe_007` | Âncora Viva | Abissarca | Afunda nas quatro patas com a cabeça recolhida, salta de nariz para cima com as patas da frente à frente e cai de barriga como uma âncora, patas abertas (refeito em 2026-12-20). |
| `clipe_008` | Maré Baixa | Abissarca | Empina a frente sobre as patas de trás, desaba cravando as patas abertas e afunda o casco, tremendo enquanto a onda sai (refeito em 2026-12-20). |
| `clipe_009` | Rajada de Fagulhas | Cindravil | Puxa o ar com o pescoço para trás e cospe três vezes seguidas, recuando a cada uma. |
| `clipe_010` | Risco Incandescente | Cindravil | Enrola o corpo em S rente ao chão, dispara serpenteando como um lagarto e termina girando a cauda. |
| `clipe_011` | Mergulho em Brasa | Cinzalar | Se encolhe com as quatro asas no alto, sobe numa batida forte, vira de bico para baixo e cai girando como broca com as asas varridas e niveladas, e as abre no impacto. |
| `clipe_012` | Pena Cadente | Cinzalar | Empina armando as asas para cima e para trás, sacudindo as penas, e chicoteia as duas para a frente, na horizontal, lançando a pena com o corpo junto. |
| `clipe_013` | Abalo de Placas | Craguil | Empina nas patas de trás com as da frente dobradas e a clava erguida; desaba a frente e bate a clava no chão juntos, as placas tremendo (refeito em 2026-12-20). |
| `clipe_014` | Lasca Veloz | Craguil | Torce o pescoço para o lado com os chifres baixos e o peso atrás; varre a cabeça de lado para a frente num tranco, soltando a lasca dos chifres (refeito em 2026-12-20). |
| `clipe_015` | Areia Movediça | Dunamonte | Agacha erguendo os dois punhos acima da cabeça e afunda os punhos no chão à frente com o corpo todo; treme enquanto a areia afunda. |
| `clipe_016` | Duna Rolante | Dunamonte | Ginga para trás, se enrola no casco, rola duas voltas e meia quicando e se desenrola com um tranco. |
| `clipe_017` | Miragem Cortante | Miralume | Afunda no ar tremulando como miragem, braços baixos e a cauda enrolando à frente, dispara para cima dando uma volta inteira com os braços abertos no alto e, na descida, cruza as mãos num corte em X à frente do corpo. |
| `clipe_018` | Reflexo Solar | Miralume | Ergue as mãos abertas em V à frente da testa, juntando a luz com o tronco para trás e as mãos tremendo de calor, e empurra as duas palmas para o alvo com o coice levando o corpo para trás. |
| `clipe_019` | Concha Ecoante | Nacarim | Sobe se contraindo como uma água-viva, as mãos em concha em volta da pérola e os tentáculos puxados à frente, tremendo; dá um pulso para baixo abrindo os braços para os lados e chicoteando os tentáculos para trás (refeito em 2026-12-20). |
| `clipe_020` | Pérola Guia | Nacarim | Gira o peito para a direita com as mãos em concha em volta da pérola e desgira inclinando o peito para a frente, empurrando a pérola, com o braço direito apontando o alvo e os tentáculos no coice (refeito em 2026-12-20). |
| `clipe_021` | Coro de Brasas | Pirocanto | Abre e ergue os braços num crescendo trêmulo e corta o coro baixando os dois braços à frente. |
| `clipe_022` | Estrofe Ardente | Pirocanto | Ergue a batuta e marca dois tempos no alto; o terceiro desce apontando o alvo e solta a nota. |
| `clipe_023` | Feixe Refratado | Prismolito | Sobe abrindo os braços para os lados e para o alto, captando a luz, fecha os dois braços à frente na altura dos ombros como as faces de um prisma e dispara, o corpo recuando com o tranco. |
| `clipe_024` | Prisma Fincado | Prismolito | Sobe com as mãos acima da cabeça, como a ponta do cristal, e despenca abrindo os braços em leque para os lados e para baixo, como estilhaços cravando no chão em volta, longe do anel. |
| `clipe_025` | Dardo de Siroco | Sirocal | Empina torcendo o peito com as asinhas abertas para trás e a cauda erguida, e dá o bote de cabeça para a frente abanando as asinhas à frente, com um tranco para trás. |
| `clipe_026` | Passo de Vendaval | Sirocal | Agacha como um velocista e raspa o chão duas vezes com o pé, dispara em passadas enormes e termina num chute voador com a garra em foice erguida. |
| `clipe_027` | Avanço do Monólito | Talhuno | Gira o ombro esquerdo à frente e fecha a guarda de paredão com os antebraços cruzados diante do rosto, raspa o pé duas vezes como um touro, avança em passadas pesadas e dá um tranco de ombro que treme o corpo (refeito em 2026-12-20). |
| `clipe_028` | Pilar Erguido | Talhuno | Agacha fundo cravando os dois punhos no chão, tremendo de esforço, e se levanta num tranco puxando os punhos até a altura do peito como quem arranca o pilar, sem erguer os braços acima dos ombros (refeito em 2026-12-20). |
| `clipe_029` | Borrifo em Leque | Velamar | Agacha torcendo o corpo para a direita com os braços varridos baixos e a cauda enrolada, tremendo, e solta a mola numa volta inteira com os braços abertos na altura dos ombros, espalhando a água (refeito em 2026-12-20). |
| `clipe_030` | Corte de Corrente | Velamar | Baixa de lado como quem surfa, braço esquerdo apontando o alvo e a nadadeira direita armada atrás; desliza sem passos na onda e corta na horizontal, na altura do peito (refeito em 2026-12-20). |
| `clipe_031` | Pedra de Carapaça (proposta, sem carta) | Dunamonte | Leva a mão por cima do ombro até o casco, arranca uma placa e arremessa por cima da cabeça com um passo à frente. |
| `clipe_032` | Queda de Duna (proposta, sem carta) | Dunamonte | Agacha fundo, sobe enrolado no casco e cai sentado com os punhos abertos. |
| `clipe_033` | Jato Abissal (carta exclusiva) | Abissarca | Firma as patas da frente, ergue a cabeça puxando a água com o corpo para trás, abaixa o focinho de uma vez e solta o jato com o coice no corpo. |
| `clipe_034` | Casco Aríete (carta exclusiva) | Abissarca | Baixa o elmo da cabeça, joga o peso para trás e cava o chão com a pata da frente, arranca baixo galopando curto e freia com o tranco do choque. |
| `clipe_035` | Pena de Vendaval (carta exclusiva) | Aerisca | Empina e leva as asas para trás e para o alto, tremendo de tensão, e chicoteia as duas para a frente soltando a rajada de penas. |
| `clipe_036` | Queda de Rapina (carta exclusiva) | Aerisca | Baixa o corpo com as asas erguidas, sobe numa batida enorme, vira o bico para baixo com as asas em V e crava as garras abrindo as asas para frear. |
| `clipe_037` | Morteiro Vulcânico (carta exclusiva) | Braseonte | Finca os punhos abertos, abaixa a cabeça e corcova as costas até os três vulcões apontarem para a frente, tremendo; os vulcões disparam e o coice joga o tronco para cima e o corpo para trás. |
| `clipe_038` | Meteoro de Basalto (carta exclusiva) | Braseonte | Agacha fundo com os braços para trás, salta erguendo os punhos à frente da cabeça com as pernas encolhidas e cai de punhos no chão com o tranco do impacto. |
| `clipe_039` | Açoite de Tridente (carta exclusiva) | Cindravil | Agacha torcendo o corpo com a cauda enrolada do mesmo lado, solta a mola e dá uma volta inteira no lugar com um pulinho, o tridente da cauda varrendo um círculo rente ao chão. |
| `clipe_040` | Salto de Labareda (carta exclusiva) | Cindravil | Abaixa a frente como um gato com a ponta da cauda tremendo, salta esticado com as garras da frente abertas e cai cravando as patas, a cauda batendo atrás no impacto. |
| `clipe_041` | Rajada de Cinzas (carta exclusiva) | Cinzalar | Sobe batendo as asas cada vez mais forte, ergue as quatro asas no alto empinada e desce todas numa batida só, enorme, a cabeça olhando o chão, espalhando cinza em brasa em volta. |
| `clipe_042` | Cometa de Brasa (carta exclusiva) | Cinzalar | Recua enrolando o S com as asas armadas para trás, dispara deitada como um cometa com as asas varridas e niveladas e a cauda atrás, e empina abrindo as asas para frear. |
| `clipe_043` | Arremetida de Chifres (carta exclusiva) | Craguil | Baixa a cabeça com os chifres apontados e raspa a pata no chão duas vezes, arranca num galope baixo com a clava esticada atrás e freia. |
| `clipe_044` | Clava Sísmica (carta exclusiva) | Craguil | Agacha fundo enrolando a clava da cauda para o alto, sobe dando uma volta inteira no ar com a clava esticada como um mangual e cai batendo a clava no chão, as placas tremendo. |
| `clipe_045` | Sopro de Fuligem (carta exclusiva) | Fumarel | Recua o peso, ergue a cabeça e puxa o ar com o peito tremendo; estica o pescoço e cospe a bola de brasa com um tranco do corpo inteiro, as patas da frente firmes no chão. |
| `clipe_046` | Patada de Cinzas (carta exclusiva) | Fumarel | Empina nas patas de trás com as da frente erguidas e as garras curvadas, a cauda erguida; desaba cravando as duas patas da frente no chão e ruge de cabeça erguida enquanto o corpo treme. |
| `clipe_051` | Glissando Ígneo (carta exclusiva) | Pirocanto | Recolhe o corpo para trás levando a batuta para trás como uma lança, dispara deitado com a batuta apontada e o manto esticado como a cauda de um cometa, vibrando a nota, e freia erguendo o tronco. |
| `clipe_052` | Fortíssimo Solar (carta exclusiva) | Pirocanto | Encolhe juntando as mãos diante do núcleo do peito, sobe abrindo os braços em V com a cabeça para trás e, no fim da queda, bate os braços para baixo num leque aberto com o tranco no corpo. |
| `clipe_053` | Rodopio Prismático (carta exclusiva) | Prismolito | Torce o tronco para trás abrindo os braços como uma mola de cristal, fecha os braços para trás rentes ao corpo, deita para a frente e avança girando duas voltas no próprio eixo como uma broca de prisma; freia se endireitando. |
| `clipe_054` | Estilhaço Cadente (carta exclusiva) | Prismolito | Afunda e ergue as mãos acima da cabeça como as pontas de um cristal, sobe girando uma volta e cai abrindo os braços em leque para os lados, o corpo dando um tranco como cristal que estilhaça. |
| `clipe_055` | Ciclone de Cauda (carta exclusiva) | Sirocal | Agacha torcendo o corpo para trás com a cauda enrolada do outro lado como uma mola e as asinhas fechadas, solta o giro numa volta inteira com um saltinho, a cauda esticada varrendo o chão em volta com o leque e as asinhas abertas, e pousa. |
| `clipe_056` | Bote de Foice (carta exclusiva) | Sirocal | Abaixa rente ao chão com a cauda erguida de contrapeso e as asinhas abertas, rebolando a bacia como um gato; salta, traz os dois pés à frente com as garras em foice erguidas e cai cravando as garras com uma bicada. |
| `clipe_059` | Arpão de Maré (carta exclusiva) | Velamar | Vira de lado apontando o alvo com o braço esquerdo e puxa o direito para trás na altura do ombro, como quem arma um arpão, tremendo; dá o passo à frente e arremessa o braço reto para o alvo, torcendo o tronco, com a cauda chicoteando. |
| `clipe_060` | Tromba-d'Água (carta exclusiva) | Velamar | Agacha fundo como uma rã com os braços para trás, tremendo; salta girando uma volta inteira no ar, pernas encolhidas e braços cruzados diante do peito, e cai agachado batendo as duas mãos no chão à frente. |
| `clipe_057` | Fragmento do Núcleo (carta exclusiva) | Talhuno | Finca os pés, arqueia o peito para trás e puxa os dois braços para trás de cotovelos dobrados, o núcleo tremendo enquanto carrega; empurra o peito para a frente com os punhos abrindo para baixo, como num rugido, e o coice joga o corpo para trás. |
| `clipe_058` | Desabamento (carta exclusiva) | Talhuno | Agacha fundo com os braços jogados para trás, salta encolhendo os joelhos com os punhos juntos à frente do peito e cai como uma rocha, pernas abertas dobradas e os dois punhos afundando no chão à frente, com o tranco passando pelo corpo. |
| `clipe_047` | Coroa Ardente (carta exclusiva) | Miralume | Sobe se fechando com os braços recolhidos diante do peito, a cabeça baixa e a auréola inclinada sobre a testa, tremendo, e se abre de uma vez com os braços escancarados no alto, peito e rosto para o céu e a cauda jogada para trás, a onda de calor saindo da auréola. |
| `clipe_048` | Lampejo de Miragem (carta exclusiva) | Miralume | Recua tremulando como miragem com as mãos recolhidas à frente e a cauda enrolada, dispara deitada para a frente com os dois braços esticados como uma lança e a cauda esticada atrás, e freia se endireitando de braços abertos. |
| `clipe_049` | Jato de Medusa (carta exclusiva) | Nacarim | Se contrai como o sino de uma água-viva, inclinado para trás, com os tentáculos puxados à frente e as mãos guardando a pérola; solta o jato e dispara deitado, de sino à frente, braços esticados dos dois lados da pérola e tentáculos pulsando atrás, e freia empinando com os tentáculos chicoteando à frente. |
| `clipe_050` | Medusa Cadente (carta exclusiva) | Nacarim | Afunda encolhida com as mãos na pérola, sobe num pulso erguendo os braços à frente com os tentáculos esticados embaixo e cai sobre o alvo batendo os braços para baixo, os tentáculos chicoteando à frente como uma rede. |

Folhas de poses: `production/qa/evidence/clipes-habilidade-2026-11-23/`. Um teste automático
(`tests/unit/dados/clipes_habilidade_test.gd`) confere que todo id gravado numa habilidade existe no modelo da
criatura de origem.

## Plano

1. **Modelos primeiro:** terminar as 15 criaturas em GLB com esqueleto (as 15 prontas em 2026-11-23).
2. **Depois, clipes por habilidade** (decisão do usuário em 2026-11-23): feito para as 15 (seção "Clipes de
   habilidade"): cada habilidade inata tem o seu clipe. Quem usa a carta de outra espécie continua no clipe
   genérico do tipo de golpe.
3. **Conferência automática:** o gerador corrige sozinho faces viradas para dentro (que deixavam o corpo "vazado" nos
   místicos) e encosta no corpo as peças soltas, e escreve um relatório ("auditoria") a cada geração.

## Perguntas em aberto

1. ~~Primitivas melhoradas ou `.glb` com rig?~~ **Resolvido (2026-11-23):** `.glb` com esqueleto via `ModeloGlb`, com
   a malha gerada por script de Blender.
2. ~~Aceitar os esqueletos propostos?~~ **Resolvido (2026-11-23):** aceitos.
3. ~~Por qual criatura começar?~~ **Resolvido (2026-11-23):** Fumarel, depois Cindravil, Craguil e Abissarca:
   os quatro quadrúpedes estão feitos.
4. ~~O gerador do Fumarel deve virar um gerador genérico de quadrúpedes?~~ **Resolvido (2026-11-23):** virou
   `ferramentas/criaturas/gerar_criatura.py`, com um arquivo por espécie, e passou a fazer bípedes também (Talhuno e
   Sirocal). O esqueleto de místico flutuante (sem pernas, com um manto que desce da bacia) entrou em 2026-11-23 para Miralume,
   Nacarim e Pirocanto; o Prismolito usa o mesmo. Depois entraram os esqueletos de ave (Aerisca) e serpente alada (Cinzalar), com as asas
   nos ossos dos braços.
