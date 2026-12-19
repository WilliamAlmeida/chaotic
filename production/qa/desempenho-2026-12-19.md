# Desempenho medido: Ecos de Aetheris v1.0 (2026-12-19)

Frente F5 do plano de finalização. Orçamento: `docs/architecture/adr-0008-orcamentos-de-desempenho.md`.
Ferramenta: `prototipo/ferramentas/medir_desempenho.tscn` (um comando, ver cabeçalho do `.gd`). Dados brutos:
`production/qa/desempenho-2026-12-19.csv` (por cena) e `desempenho-2026-12-19-ablacao.csv` (custo por grupo de nós).

## Como foi medido

- Máquina: AMD Ryzen 5 5600X, NVIDIA RTX 4060 Ti, Windows 10, Godot 4.7.2, GL Compatibility. Janela 1920x1080 sem
  borda, VSync desligado, **build do editor/projeto (não exportado)**, com outras frentes usando a máquina ao mesmo tempo.
- Por cena: processo Godot novo, 5 s de aquecimento descartados (shader), 20 s medidos, **2 repetições**. Tempo de
  quadro pelo delta real entre quadros (média, p95, p99, máximo).
- Mundos e Salão: o Explorador corre por uma poligonal fixa de pontos (semente 11); lutas: IA x IA, semente 7, uma
  por arena. O trajeto repete; se o Explorador trava, é levado ao ponto seguinte.
- "lóg." = tempo de CPU entre `process_frame` e `frame_pre_draw` (todos os `_process`, sinais e HUD). Substitui
  `Performance.TIME_PROCESS`, que aqui dá valores **maiores que o próprio quadro** (ex.: 12 ms num quadro de 3 ms) e
  portanto não é confiável neste projeto; ele continua no CSV como `ms_processo`, só para constar.
- Causas: "ablação" (A/B/A de 30 quadros): oculta ou desliga um grupo de nós em memória, mede a diferença e desfaz.
  Draw calls, primitivas e objetos da ablação são determinísticos; os ms têm ruído (±0,3 ms ou mais).

## Ruído e confiança

- Contagens (draw calls, primitivas, nós, memória) repetiram dentro de ~2% entre as duas repetições e entre as duas
  execuções completas do dia: **são confiáveis**.
- Tempos: a 1ª execução completa (máquina mais quieta) deu médias de 2,0 a 4,1 ms; a 2ª (frentes rodando testes e
  capturas) deu 2,3 a 6,0 ms. A variação entre as 2 repetições da mesma execução chega a 0,1 a 0,8 ms (2,95 ms no
  Pátio, por uma rajada de carga externa). **Use os ms só como ordem de grandeza**; a coordenação deve rodar de novo
  com a máquina livre.

## Tabela por cena (2ª execução completa; média das 2 repetições)

| Cena | ms médio | p95 | p99 | máx | fps médio | lóg. (p95) | física | draw calls | primitivas | objetos | nós | mem MB | vídeo MB |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Salão | 2,31 | 3,36 | 3,82 | 4,70 | 433 | 0,51 (0,85) | 0,74 | 308 | 77 mil | 566 | 373 | 132 | 136 |
| Teralume (Bosque/Rocha) | 3,76 | 5,84 | 6,98 | 59,8 | 267 | 1,29 (1,87) | 1,64 | 377 | 287 mil | 1815 | 1754 | 166 | 154 |
| Cinzas | 3,59 | 4,93 | 5,62 | 9,6 | 279 | 1,25 (1,71) | 1,02 | 372 | 93 mil | 1796 | 1054 | 163 | 169 |
| Marés | 2,88 | 4,13 | 4,71 | 12,0 | 347 | 0,98 (1,37) | 1,25 | 223 | 98 mil | 1555 | 621 | 143 | 148 |
| Dunas | 3,04 | 4,02 | 4,52 | 39,8 | 335 | 1,12 (1,49) | 1,02 | 304 | 98 mil | 1699 | 745 | 157 | 166 |
| Luta: Caldeira Rubra | 3,25 | 4,98 | 6,04 | 12,2 | 308 | 1,21 (2,79) | 1,77 | 269 | 121 mil | 1284 | 222 | 145 | 180 |
| Luta: Bosque Sussurrante | 3,63 | 5,66 | 6,95 | 15,7 | 276 | 1,49 (3,11) | 1,91 | 299 | 177 mil | 1311 | 246 | 145 | 179 |
| Luta: Dunas de Vidro | 3,20 | 4,93 | 6,49 | 26,1 | 313 | 1,05 (2,32) | 1,71 | 285 | 117 mil | 1315 | 234 | 144 | 181 |
| Luta: Jardim dos Condutores | 3,63 | 5,52 | 6,85 | 14,0 | 276 | 1,49 (2,96) | 1,89 | 277 | 128 mil | 1295 | 238 | 145 | 179 |
| Luta: Pátio do Primeiro Eco | 5,04* | 7,38* | 9,11* | 17,7 | 217* | 1,83 (3,79) | 3,18* | 296 | 122 mil | 1315 | 234 | 148 | 186 |
| Luta: Pedreira Viva | 5,88* | 8,91* | 10,34* | 15,9 | 170* | 1,92 (4,36) | 2,93* | 261 | 108 mil | 1267 | 217 | 148 | 185 |
| Luta: Terraço das Marés | 5,79* | 8,10* | 9,13* | 13,6 | 173* | 1,83 (3,72) | 2,70* | 268 | 139 mil | 1277 | 233 | 144 | 182 |
| Luta: Central da Rede | 6,04* | 8,61* | 10,23* | 20,8 | 166* | 2,06 (4,06) | 3,64* | 277 | 97 mil | 1296 | 231 | 148 | 187 |

`*` = rodou com a máquina carregada por outras frentes (na 1ª execução as mesmas cenas deram 3,3 a 4,1 ms de média,
p95 de 5,4 a 6,4 ms e física de 1,75 a 2,66 ms). "Física" = `TIME_PHYSICS_PROCESS` (ms por passo de física).

## Contra o orçamento do ADR-0008 (PC)

| Item | Orçamento | Medido | Situação |
|---|---|---|---|
| Quadro p95 | <= 16,67 ms | 2,7 a 8,9 ms (pior: Pedreira Viva, com máquina carregada; 6,4 ms na máquina quieta) | **Dentro**, com folga de ~2x ou mais |
| Lógica GDScript | <= 4 ms | média 0,5 a 2,1 ms; p95 0,85 a 4,4 ms | **Dentro** na média; o p95 da luta encosta em 4 ms nas 4 arenas mais lentas (ruído externo) |
| Física | <= 2,5 ms | 0,7 a 2,7 ms (3,6 em Central da Rede carregada; 2,66 na quieta) | **Limite**: Central da Rede e Pátio acima ou no teto. A ablação mostra ~1 ms real da física 3D ali |
| Draw calls | NOT ASSESSED | 221 a 377 | Candidato à regra do ADR (pico + 30%): **~500**; ver abaixo |
| Memória | NOT ASSESSED | estática 130 a 166 MB; vídeo 134 a 187 MB | Candidato (pico + 30%): **~220 MB estática, ~250 MB de vídeo** |
| Troca de cena (carga) | <= 2 s | não medida nesta etapa | Fica para o `troca_cena` do ADR |

Ressalvas: (1) o ADR pede **build exportado em release**; esta medição foi no projeto aberto pelo executável do
editor, que pesa um pouco mais (a coordenação repete no `.exe` exportado). (2) A máquina é forte (Ryzen 5 5600X +
RTX 4060 Ti): o ADR avisa que isso esconde estouros. Para um celular (33 ms), 1/3 da folga basta, mas o que vale é a
**contagem**: 300 a 400 draw calls e 100 a 290 mil primitivas já são caros em GPU móvel. (3) A luta rodou IA x IA,
sem o jogador mexendo a câmera.

## Os 5 maiores gargalos

Ordem pelo custo medido (draw calls primeiro, ms como apoio).

### 1. HUD da luta: ~170 draw calls e ~1.150 itens de canvas, ~1 ms
- **Custo/onde:** `cenas/hud.tscn` (32 Controls: 3 `Carta`, 2 `Assinatura`, 2 `PainelLutador`, relógio, cântico,
  placar...) com `scripts/hud.gd`, `scripts/ui/cartas/carta_mao.gd`, `scripts/ui/cartas/chip_assinatura.gd`,
  `scripts/ui/painel_lutador.gd`.
- **Medido:** ocultar o HUD tira **164 a 182 draw calls** de ~270 a 300 em todas as 8 arenas (60 a 65% de toda a
  cena), 1.140 a 1.220 objetos de canvas e **0,6 a 2,9 ms** de quadro (1,0 típico). O "ocultar CanvasLayer" dá o
  mesmo, então é o próprio HUD e não outra camada.
- **Causa:** cada Control desenha suas peças por `_draw` (polilinhas, polígonos, texto) e cada peça vira item de
  canvas; os estilos diferentes, `modulate` por Control e fontes quebram o agrupamento. O `queue_redraw()` já está
  condicionado (`hud.gd:_redesenhar`, `carta_mao.gd:70`), então não é redesenho a cada quadro; é a **quantidade de
  itens**. Há também custo de script por quadro: `carta_mao.atualizar` monta um `Array` chave com `dano_total` e
  `condicao_ativa` para cada uma das 3 cartas todo quadro (`hud.gd:198` -> `carta_mao.gd:70`); desligar `carta_mao.gd`
  deu +0,46 a 0,53 ms, `hud.gd` +0,4 a 1,3 ms, `painel_lutador.gd` +0,35 a 1,2 ms.
- **Correção proposta:** (a) só chamar `carta.atualizar` quando a mão ou o estado mudam (sinal), não por quadro;
  (b) juntar ornamentos estáticos de cada painel (fundos, molduras) numa textura/`StyleBox` única ou num
  `NinePatchRect`, em vez de polilinhas no `_draw`; (c) pôr `clip_contents`/`modulate` fora dos filhos que mudam
  pouco para o canvas agrupar.
- **Risco:** médio. Mexe na aparência validada do HUD (precisa recapturar `capturar_hud_luta`). (a) é seguro e
  barato; (b)/(c) são os que podem alterar o visual.

### 2. Explorador montado com 50 `MeshInstance3D` (~100 a 120 draw calls, 13 a 17 mil primitivas)
- **Custo/onde:** `cenas/mundo/explorador.tscn` (51 `MeshInstance3D`: Pelve, Cinto, Fivela, Bolsa, Coxa, Perna...
  sob `Malha/Quadril`), com os shaders `toon` + `contorno` (2 passes por peça). Aparece no Salão e em todos os
  mundos.
- **Medido:** ocultar `Explorador` tira **96 a 121 draw calls** e 12,5 a 17 mil primitivas: 31 a 45% das draw calls
  do Salão (98 de 308), de Marés (116 de 223), de Dunas (99 de 304) e de Cinzas (117 de 372); +0,1 a 0,8 ms.
- **Causa:** um modelo procedural de ~50 partes, cada uma com seu `MeshInstance3D` e duas passadas (corpo + contorno),
  mais a passada de sombra: nada é agrupado.
- **Correção proposta:** assar as partes estáticas do corpo numa única malha com superfícies por material (uma
  `ArrayMesh` por parte móvel principal: tronco, braço E/D, perna E/D, cabeça = 6 a 8 nós em vez de 50), ou usar um
  `.glb` do Explorador como os monstros. Alternativa barata: desligar a sombra projetada (`cast_shadow = OFF`) nas
  peças pequenas (fivela, cinto, bolsa), que corta uma passada delas.
- **Risco:** médio/alto na malha única (animação por partes e `modelo_explorador.gd` dependem dos nós; teste
  `capturar_exploracao`); baixo na alternativa do `cast_shadow`.

### 3. Travessia/Grota de Teralume e das Cinzas: 244 e 179 nós, 270 a 290 draw calls quando visível
- **Custo/onde:** `scripts/mundo/travessia_teralume.gd` (e a `Travessia` das Cinzas) monta no `_ready` os paredões,
  arcos, mesa e bloqueios com `MeshInstance3D.new()` por peça (linhas 183 a 303); `Travessia/EspinheiroGrota/Visual`
  tem 109 nós.
- **Medido:** ocultar `Travessia` tira **289 draw calls de 377** em Teralume e **270 de 372** em Cinzas (72 a 77%),
  +0,7 a 1,3 ms. É contado com a Grota no campo de visão naquele ponto do trajeto; fora da vista cai a quase zero
  pelo culling, mas o Bosque/Cinzas têm a Grota perto do caminho principal.
- **Causa:** peças de pedra individuais, cada uma com material próprio; sem MultiMesh e sem agrupamento de malha.
- **Correção proposta:** juntar os paredões numa só malha por material (`MeshInstance3D` com `ArrayMesh` mesclada, ou
  `MultiMeshInstance3D` quando a mesma peça se repete), mantendo os `StaticBody3D`/colisões como estão; mesma ideia
  para `bloqueio.gd` (`Visual`). Pode cair para ~30 draw calls.
- **Risco:** médio. A navegação assada usa o grupo `navegacao_fonte` e `bloqueio.gd` troca visual ao abrir
  (as peças móveis têm de ficar fora da malha mesclada). Rodar `capturar_cinzas` e `capturar_mundo_v3`.

### 4. Teralume é o mundo mais pesado em geometria: 287 mil primitivas (3x os outros mundos), 221 `MultiMeshInstance3D`
- **Custo/onde:** `scripts/mundo/cenario/enfeites_teralume.gd` (pedaços de 64 m, `PEDACO`, linha 18; criação nas linhas
  55 a 72), mais `cenario_teralume.gd`/`paisagem_teralume.gd`.
- **Medido:** Teralume 287 mil primitivas contra 93 a 98 mil nas Cinzas/Marés/Dunas; ocultar `Cenario` tira 223 a
  230 draw calls e **339 mil primitivas** (+1,2 ms). O mundo tem 1.754 nós (vs 621 a 1.054) e 1.815 objetos.
- **Causa:** os enfeites já são MultiMesh por pedaço (bom) e já têm `visibility_range_end`, **mas** o Bosque tem
  muitas camadas e cada camada x pedaço vira um `MultiMeshInstance3D` (1 draw call cada) e a malha de cada
  instância tem triângulos demais (339 mil / ~500 instâncias visíveis).
- **Correção proposta:** (a) reduzir o `alcance` de camadas pequenas (capim, pedrinhas) e usar
  `visibility_range_fade_mode` para o desaparecimento suave; (b) 2 níveis de detalhe nas árvores/rochas (malha
  simplificada além de ~40 m, pelo `visibility_range` duplo que `aura_auge.gd` já usa); (c) fundir camadas que usam
  a mesma malha e material num só `MultiMesh` por pedaço.
- **Risco:** baixo a médio. É ajuste de dados (`CamadaEnfeite.alcance`); (c) mexe na ordem do sorteio, que é
  determinístico por semente (ADR-0005): conferir `cenario_teralume` com o teste de determinismo.

### 5. Retratos 3D sempre atualizando na luta e o guia de objetivos nos mundos
- **5a. SubViewports de retrato (luta):** `cenas/ui/retrato_monstro.tscn` (`render_target_update_mode = 4`, ou seja,
  sempre; 320x320, `own_world_3d`, luz e ambiente próprios), usado por `scripts/ui/painel_lutador.gd`. A luta tem 2.
  **Medido:** desligar a atualização dos 2 SubViewports poupa **0,35 a 1,24 ms** por quadro e 5 a 20 mil primitivas
  (varia por arena; ruído de ms). **Correção:** `UPDATE_ONCE` na criação e em cada mudança de pose/dano (ou
  `UPDATE_WHEN_VISIBLE` com o balanço do `_pivo` a 15 Hz); se `RetratoMonstro.usa_imagem()` já é verdade, `DISABLED`.
  **Risco:** baixo (só o retrato); conferir o retrato que balança (`balancar`, `retrato_monstro.gd:79`).
- **5b. Guia de objetivos (mundos):** `scripts/ui/guia_objetivos.gd`. **Medido:** ocultar `HUD/GuiaObjetivos` tira
  **54 a 79 draw calls** e ~450 objetos (+0,3 a 1,2 ms) em Cinzas e Dunas (o HUD de exploração inteiro custa 53 a 132
  draw calls e 1.300 a 1.800 objetos). **Causa:** `_process` roda `atualizar()` e `queue_redraw()` todo quadro
  (`guia_objetivos.gd:59-70`); `estado()` chama `Dados.npcs_em_ordem()` (duplica e ordena a lista de NPCs, `dados.gd:70`)
  todo quadro, e o `TextoComGlifos` produz uma peça por palavra. **Correção:** recalcular só quando o estado muda
  (cache da lista ordenada de NPCs; comparar o dicionário de estado antes de reescrever o molde; `queue_redraw` só
  durante o fade/pulso). **Risco:** baixo; há `guia_cenas_test` e `regras_guia_test` cobrindo as regras.

### Fora do top 5 (registrado)
- **Física 3D** da luta custa ~1 ms (ablação 0,99 a 1,02 ms em Pátio e Central da Rede) e passa de 2,5 ms/passo na
  Central da Rede: conferir quantos corpos e colisões a arena tem (7 `CollisionObject3D` por luta) e o Jolt com
  efeitos de terreno.
- **Sombras:** a única `DirectionalLight3D` com sombra dobra a geometria desenhada: +16 a 69 draw calls e 9 a 62 mil
  primitivas, +0,03 a 1,4 ms por cena. Aceitável pelo ADR (1 luz com sombra); `cast_shadow = OFF` nas peças pequenas
  alivia.
- **Picos de quadro:** máximos de 40 a 60 ms em Teralume e Dunas (e 26 ms em Dunas de Vidro) uma vez na janela:
  provável carga de recurso/instanciação no meio do trajeto (não estão no p99). Vale caçar com o profiler do editor.
- **Memória:** 130 a 166 MB estáticos e 134 a 187 MB de vídeo: modestos; o vídeo das lutas (180+ MB) inclui os 2
  SubViewports de retrato de 320x320 e os atlas da UI.
- **Partículas:** só `CPUParticles3D` (2 a 29 por cena, nenhuma GPU); custo 0,2 a 0,55 ms nas arenas com mais
  (Pedreira Viva 24, Jardim 18). Baixo.
- **`Performance.TIME_PROCESS`** não serve neste projeto (ver "Como foi medido").

## Conclusão

O jogo está folgado no PC de desenvolvimento: **nenhuma cena passa de 9 ms de p95** (orçamento 16,67 ms), com a
máquina carregada. O que merece correção não é o tempo de quadro, é a **contagem de draw calls** (221 a 377), para o
porte futuro e para máquinas mais fracas: as correções 1, 2 e 3 sozinhas tirariam cerca de 150 a 300 draw calls por
cena. Sugestão de ordem, do melhor custo/risco: 5b e 5a (baixo risco), 4(a) (dados), 1(a) (script), 3, 2.

## Depois das correções (F7)

Frente F7 do plano de finalização: correções de baixo risco, uma de cada vez, **sem mudar o que o jogador vê**.
Medição com a mesma ferramenta da F5 (`medir_desempenho.tscn --rep=1 --duracao=10 --aquecer=3 --sem-ablacao`:
1 repetição de 10 s em vez de 2 de 20 s). **Os ms dessa rodada não servem para comparar**: outras frentes rodavam
testes e capturas ao mesmo tempo e o tempo de quadro dobrou de uma execução para outra com o código igual (Teralume:
2,75 ms numa, 7,57 ms noutra, mesmos dados). A comparação é por draw calls e primitivas (determinísticas, ±1%).

| Correção | Resultado | Situação |
|---|---|---|
| 1. Guia de objetivos (`guia_objetivos.gd`) e lista de NPCs (`Dados.npcs_em_ordem`) | `npcs_em_ordem` 7,6 us -> 2,1 us por chamada; `_process` do guia parado 63 us -> 33 us por quadro (microteste, headless). Draw calls iguais (Salão 328 -> 326, Cinzas 377 -> 374, Dunas 323 -> 323): o ganho é só de CPU. | **Aplicada** |
| 2. Retrato 3D da luta (`retrato_monstro.gd`) | Retrato com imagem pronta passa a renderizar uma vez (`UPDATE_ONCE`). Pedreira Viva 258 -> 255 draws, 109 997 -> 109 915 primitivas; Central da Rede 276 -> 273 draws, 100 586 -> 100 013 primitivas; vídeo -10 MB nas duas. As 15 espécies x 2 enquadramentos dão a **mesma imagem, byte a byte**, que o modo antigo. | **Aplicada** |
| 3. Explorador (`explorador.tscn`) | Nada a fazer: 42 das 51 peças já estão com `cast_shadow = 0`; as 9 que projetam sombra (coxas, canelas, jaqueta, rosto, corpo da mochila, mangas) são o contorno da silhueta. | **Já estava feita** |
| 4. Carta da mão (`carta_mao.gd`) | `atualizar()` 9,4 us -> 7,0 us por carta com dono real (microteste): comparação campo a campo no lugar do Array-chave e dano em cache. ~10 us por quadro nas 3 cartas. O custo de 0,46 ms medido na F5 era do conjunto (`_process`, `_draw`), não do Array. | **Aplicada** (ganho pequeno) |
| 5. Enfeites (`dados/enfeites/*.tres`) | As camadas pequenas já tinham `alcance`. Reduzi o `alcance` de 16 camadas pequenas (tufo 70 -> 55, arbusto 110 -> 90, rocha 90-110 -> 75-90, coral 110 -> 90 etc.). Teralume 311 -> 305 draws, 258 974 -> 252 641 primitivas; Dunas 323 -> 319; Marés 260 -> 257 e 120 435 -> 118 056; Cinzas sem mudança (374 -> 378, dentro do ruído do trajeto). Capturas antes/depois iguais. | **Aplicada** (ganho pequeno, ~2%) |

Notas:
- **Fade de visibilidade não existe no renderer Compatibility** (testado: `VISIBILITY_RANGE_FADE_SELF` com margem de
  20 m, a 90 m do alvo de um alcance de 100 m, desenha a peça inteira, sem esmaecer). Por isso não usei fade nas
  camadas: o corte continua duro, escondido pela distância (o pedaço de 64 m já tem folga de meio pedaço).
- O que a F5 estimou como maior ganho (HUD da luta ~170 draws, Explorador ~100 draws, Grota/travessia ~290 draws) segue
  **de fora**, como combinado: exige juntar malhas ou ornamentos e mexe na aparência validada.
- Resultado final: o que resta de folga para máquina fraca está nas correções fora de escopo desta frente; as de
  baixo risco tiram pouco (1 a 3% das draw calls; algum ganho de CPU no guia).
