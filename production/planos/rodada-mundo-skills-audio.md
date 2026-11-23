# Plano da rodada: mundo, skills, cartas e som

**Data**: 2026-11-22. **Pedido do William**, depois de ver a rodada visual (Sala de Treino, Salão, arenas, Pasta):

1. balancear as skills novas (agente em Opus 5.5, esforço médio);
2. dar visual próprio a cada skill;
3. trocar a Região cinza por um mundo que une várias regiões e climas, cada uma com os seus monstros;
4. arenas: mais contraste no limite das Dunas e mais fundo aparecendo na câmera da luta;
5. carta de Local com a arte certa e carta da luta com desenho melhor;
6. som: menu, música, ações, batalha e skills;
7. desempenho no celular fica para depois (não medir agora).

## Decisões que tomei

| Decisão | Por quê |
|---|---|
| **Som gerado por código**, provisório. Um script Python (numpy/scipy, já instalados) sintetiza efeitos e músicas e grava em `prototipo/audio/`. | Não há nenhum arquivo de som no projeto e baixar pacotes de terceiros traz licença para conferir. Vale o mesmo critério dos modelos 3D: provisório agora, definitivo depois. Trocar é substituir o arquivo. |
| **Mundo contínuo**, um mapa só com 5 regiões, e não regiões separadas por carregamento. | Foi o que você descreveu ("um mundo que unifica várias regiões"). Desenho em `design/conteudo/mundo-de-teralume.md`. |
| **Clima em duas etapas.** Etapa 1: clima fixo por região. Etapa 2: relógio do mundo, sorteio de clima e criatura no auge. | A etapa 1 já entrega regiões com clima e monstros próprios. A etapa 2 mexe em scan, HUD e criatura; fazê-la depois do mapa pronto evita dois trabalhos grandes no mesmo arquivo. |
| **Visual de skill por dados**: um recurso `VisualPoder` por poder, fora do `.tres` do poder. | O balanceamento mexe nos números dos poderes ao mesmo tempo; com o visual em arquivo separado as duas frentes não colidem. |
| **Região cinza continua existindo** como sala do bestiário e base de testes. | Vários testes e o bestiário dependem dela. |

## Frentes

Seis frentes em paralelo, cada uma com arquivos próprios, e uma sétima em seguida.

| # | Frente | Modelo | Entrega | Evidência |
|---|---|---|---|---|
| 1 | Balanceamento | Opus 5.5, esforço médio | Simulador IA × IA com assinaturas; números dos 30 poderes-assinatura ajustados; relatório com taxa de vitória por espécie antes e depois | `production/qa/balanceamento-2026-11-22.md` |
| 2 | Visual das skills | Opus 5.5 | Cada uma das 30 assinaturas com projétil, rastro, aviso e impacto próprios; as 24 cartas comuns distintas por família | capturas `poder-v2-*` |
| 3 | Mundo de Teralume, etapa 1 | Opus 5.5 | Mapa único com 5 regiões, marcos, 5 Nós, 26 criaturas das 15 espécies, clima fixo por região, nome da região e bússola no HUD | capturas `mundo-v3-*` |
| 4 | Arenas e câmera da luta | Sonnet | Limite das Dunas legível; câmera da luta mostrando mais horizonte sem perder os lutadores | capturas `arena-v3-*` |
| 5 | Cartas | Opus 5.5 | Carta da mão redesenhada (leitura em 1 s: tipo, dano, recarga, efeito); carta de Local desenhando os 12 estilos de obstáculo | capturas `carta-v2-*` |
| 6 | Som | Sonnet | Gerador de sons; autoload `Som`; música por lugar (Salão, mundo, luta, vitória, derrota); sons de menu, passos, scan, pedra, golpes, impacto, esquiva e skills; volumes na Pausa | lista dos arquivos, análise de pico e duração, testes |
| 7 | Mundo, etapa 2 (depois da 3) | Opus 5.5 | Relógio do mundo, sorteio de clima por região, descanso no Nó, criatura no auge, HUD de período e clima | capturas `mundo-v3-clima-*` |

### Quem mexe em quê

| Frente | Pode editar | Não toca |
|---|---|---|
| 1 Balanceamento | números em `dados/poderes/*.tres` e `dados/monstros/*.tres`; `ferramentas/simular_balanco.*`; `ferramentas/gerar_bestiario.py`; `design/conteudo/bestiario.md`; `tests/unit/dados/`, `tests/integration/balanco/` | código da luta, Novato, ajustes de combate |
| 2 Visual das skills | `scripts/efeitos.gd`, `scripts/efeitos/`, `cenas/efeitos/`, `scripts/projetil.gd`, `cenas/projetil.tscn`, `scripts/lutador.gd` (só onde nasce efeito), `scripts/estados/estado_acao.gd`, `scripts/nucleo/poderes/executor_poder.gd` (só efeito), `scripts/recursos/visual_poder.gd`, `dados/visuais/`, `shaders/efeito_*` | `dados/poderes/`, `scripts/batalha.gd`, `scripts/mundo/` |
| 3 e 7 Mundo | `cenas/mundo/`, `scripts/mundo/`, `scripts/fluxo.gd` e Ajustes de fluxo (rota da região), `scripts/salao.gd` (só a região padrão), HUD de exploração, guia de objetivos, `scripts/jogo.gd` e estado (etapa 2), `dados/regioes/`, catálogo, `tests/integration/exploracao/`, `tests/integration/mundo/` | `scripts/cenario/` (só usa), câmera, luta |
| 4 Arenas e câmera | `cenas/arenas/`, `scripts/cenario/`, `shaders/cenario_*`, `scripts/camera_orbita.gd` (só o modo Luta) | HUD, modo Explorar da câmera |
| 5 Cartas | `scripts/ui/carta_visual.gd`, `cenas/ui/carta.tscn`, `scripts/hud.gd`, `cenas/hud.tscn`, `scripts/ui/icones.gd`, `scripts/ui/painel_lutador.*` | regras da mão, Pasta, Sala de Treino |
| 6 Som | `project.godot` (autoload e barramentos), `scripts/som.gd`, `scripts/som/`, `prototipo/audio/`, `ferramentas/gerar_sons.py`, `scripts/ui/menu_pausa.*`, `scripts/batalha.gd` (só ligar sinais) | `scripts/lutador.gd`, telas, mundo (ouve por sinais e grupos) |

## Critérios de pronto

- **Suíte inteira passa** (374 testes hoje) com saída 0, rodada depois da última mudança.
- **Cada frente visual tem captura** em `production/qa/evidence/`, aberta e conferida por quem fez e por mim.
- **Balanceamento**: nenhuma espécie com taxa de vitória fora de 40% a 60% no simulador contra o elenco, e a
  luta contra o Novato não muda (ele não usa assinatura).
- **Som**: nenhum arquivo com estouro (pico acima de −1 dBFS), música em laço sem estalo na emenda, e o jogo
  roda sem erro com o volume zerado.
- **Mundo**: do ponto de chegada dá para andar até os 5 Nós e voltar ao Salão por qualquer um; todas as 15
  espécies aparecem e podem ser escaneadas.

## O que eu não consigo verificar

- **Som**: eu não ouço. Confiro forma de onda, duração e volume, mas se é agradável só você dizendo.
- **Sensação da luta e do mundo**: tamanho do mapa, ritmo, se as skills ficaram justas. Isso é o seu playtest.
- **Desempenho**: só neste PC. Celular fica para depois, como você pediu.

## Fora desta rodada

- Modelos 3D definitivos dos monstros (Blender, Hunyuan3D, Tripo).
- Travessia com ecos e bloqueios (Marco B).
- Mapa de tela cheia.
- Novos NPCs da escada (Duelista, Mestre).
- Salvar e carregar.
