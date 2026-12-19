# Plano de finalização: Ecos de Aetheris v1.0

*Criado em 2026-12-19, a pedido do William ("melhorar e finalizar o jogo: otimizado, prático, divertido, validado").
Coordenação: sessão principal do Claude. Execução: subagentes por frente, cada um com a sua lista de arquivos.*

## O que "jogo finalizado" quer dizer aqui (escopo da v1.0)

O jogo já tem o laço inteiro (explorar 5 regiões, escanear 15 espécies, montar o deck, lutar na Rede), som, save,
lições e 3 rivais. Falta fechar o arco e o acabamento. A v1.0 é:

1. **Arco com começo, meio e fim.** Escada da Rede com 6 rivais (hoje 3), um final ("Campeão da Rede") com
   estatísticas e créditos, e jogo livre depois.
2. **Objetivo de coleção.** Um Bestiário que mostra as 15 espécies (escaneadas ou não) e o progresso.
3. **Opções de verdade.** Som (com volume geral), câmera (sensibilidade, inverter eixo Y), tela cheia, efeitos; na
   tela inicial e na Pausa.
4. **Acabamento.** Pendências da auditoria de interface, código morto removido, câmera da tela inicial sem obstáculo
   na frente.
5. **Equilíbrio.** Curva de dificuldade dos 6 rivais conferida por simulação.
6. **Desempenho medido.** Tempo de quadro por cena contra o orçamento do ADR-0008; gargalos claros corrigidos.
7. **Validação.** Suíte completa passando, um teste que joga do começo ao fim, capturas das telas novas, e um
   executável do Windows exportado e aberto.

**Fora da v1.0** (ficam registrados, não entram): migrar Rocha e Bosque para cenas próprias (E4/E5 do plano de
regiões; é refatoração, o jogo já alcança as 5 regiões), Ressonância, circuitos com chefes além da escada, PvP,
remapear botões, tradução, mobile, música/efeitos definitivos (os atuais são sintetizados), Git LFS.

## Regras comuns (valem para toda frente)

- **Projeto:** Godot 4.7.2, GDScript, em `prototipo/`. Executável:
  `"/c/Users/willi/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"` (Git Bash).
- **Idioma:** tudo em português do Brasil: código, nós, arquivos, comentários, textos do jogo. API pública com
  comentário `##`.
- **Como construir:** peças pequenas, um script ou cena por responsabilidade (dados, regra pura testável, UI,
  "ouvinte" que liga sinais). **Não engordar scripts grandes** (`salao.gd`, `regiao.gd`, `hud_exploracao.gd`,
  `cenario_teralume.gd`, `batalha.gd`, `hud.gd`): criar a peça nova e ligá-la com o mínimo de linhas. Valores de jogo
  em dados (`prototipo/dados/`), não no código. Cenas `.tscn` com nós, Resources tipados, sinais.
- **Interface:** seguir `design/ux/guia-de-interface.md` (regras 1 a 10): tema global, variações com nome, tag de
  botão por `GlifoBotao.no_botao` / `GlifoBotao.no_foco`, frase com tecla por `TextoComGlifos`, mínimo 18 px, layout
  estável, só recebe foco o que faz algo com o A, toda tela funciona só no controle (`Fluxo.GRUPO_FOCO` +
  `foco_inicial()`; A confirma, B/Esc volta), sem barra de dicas repetindo as tags. **Sem vibração do controle.**
- **Testes:** gdUnit4 em `prototipo/tests/` (`test_[cenário]_[esperado]`, arrange/act/assert, sem depender de
  ordem). Rodar só as pastas da sua frente:
  `timeout 500 "$G" --headless -s --path prototipo res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests/<pasta> --ignoreHeadlessMode`
  Depois de criar script com `class_name`, rode `"$G" --headless --path prototipo --import` uma vez. Teste de bug:
  ver falhar antes da correção. A suíte inteira quem roda é a coordenação.
- **Capturas:** o que o jogador vê tem de ser rodado e fotografado (ferramentas em `prototipo/ferramentas/`,
  **sem** `--headless`). Gravar em `production/qa/evidence/` com o prefixo `v1-<frente>-`. Olhar a captura antes de
  dar por pronto (texto cortado, sobreposição, foco invisível, buraco no layout).
- **Arquivos:** mexa só nos arquivos da sua frente (lista abaixo) e nos que você criar. Precisa de mudança num
  arquivo de outra frente ou não listado? **Não edite**: descreva no relatório em "Pedidos de integração".
- **Paralelismo:** outras frentes estão editando outros arquivos ao mesmo tempo. Erro de compilação ou teste
  quebrado vindo de arquivo que não é seu: espere 1 a 2 minutos e rode de novo (até 3 vezes); não conserte arquivo
  alheio. Se persistir, relate.
- **Git:** não commitar, não usar stash, checkout, reset nem clean. Não apagar pastas.
- **Relatório final (até 40 linhas):** o que foi feito; arquivos criados e alterados; testes rodados com os números;
  capturas (caminhos); pedidos de integração; o que não foi feito ou não foi verificado. Sem enfeite.

## Frentes

### F1. Escada ampliada e final do jogo
- Escada de 3 para **6 rivais**, com dificuldade crescente e estilos de IA diferentes (`PerfilIA` em
  `dados/npcs/perfis/`). Cada rival novo usa uma espécie de outra região/facção e um Cenário (`dados/locais/`) que
  nenhum outro usa; a 1ª vitória dá a carta de Cenário dele (regra que já existe), de modo que todos os Cenários
  fiquem alcançáveis. O último é o campeão. Falas de apresentação, vitória e derrota para cada um; `DicaRevanche`
  cobre os estilos novos.
- **Final:** na 1ª vitória contra o último rival, depois do Resultado, uma tela "Campeão da Rede" com estatísticas
  (rivais vencidos, espécies escaneadas de 15, cartas, tempo de jogo) e créditos; fecha e volta ao Salão em jogo
  livre. Acontece uma vez (campo gravado no save, com migração e teste); o guia de objetivos ganha o texto do
  jogo livre. Tempo de jogo passa a ser contado e gravado.
- Regra pura testável para "quando mostrar o final" e para as estatísticas.
- Teste de integração "do começo ao fim": jogo novo → carta → vencer os 6 em ordem → final aparece uma vez → save e
  load preservam.
- **Arquivos:** `dados/npcs/**`, `scripts/recursos/npc_dados.gd`, `scripts/nucleo/escada_npcs.gd`,
  `scripts/salao/escada_rede.gd`, `cenas/ui/escada_rede.tscn`, `scripts/jogo.gd`, `scripts/nucleo/estado_jogo.gd`,
  os scripts de salvamento, `scripts/salao.gd` (só a ligação mínima), `scripts/ui/regras_guia.gd`,
  `scripts/ui/guia_objetivos.gd`, `scripts/ui/resultado.gd` e a dica de revanche (só o necessário), novos em
  `scripts/ui/final/`, `cenas/ui/final/`, `scripts/nucleo/regras_final.gd`; testes em `tests/**/escada`,
  `tests/**/final`, `tests/integration/salvar`, `tests/**/guia`, `tests/integration/laco`.

### F2. Opções
- Painel "Opções" reutilizável: **Som** (Geral, Música, Efeitos, Interface), **Câmera** (sensibilidade do
  analógico, sensibilidade do mouse, inverter eixo Y, lado da mira), **Tela** (tela cheia ou janela), **Efeitos**
  (tremor e flash). Gravado em `Preferencias` e aplicado ao abrir o jogo.
- Aberto pela **tela inicial** (botão "Opções") e pela **Pausa** (no lugar da coluna "Ajustes" de hoje, sem perder
  nada do que ela tem). Deslizantes com esquerda/direita, chaves com A, B fecha.
- Consertar `ferramentas/capturar_pausa` (hoje não grava arquivo).
- **Arquivos:** `scripts/nucleo/preferencias.gd`, `scripts/ui/menu_pausa.gd`, `cenas/ui/menu_pausa.tscn`,
  `scripts/ui/tela_inicial.gd`, `cenas/ui/tela_inicial.tscn`, `scripts/camera_orbita.gd` e a câmera da luta (só
  sensibilidade e inversão), `scripts/som.gd` (só a API de volume geral), `scripts/main.gd` (só aplicar as
  preferências ao abrir), novos em `scripts/ui/opcoes/`, `cenas/ui/opcoes/`; `ferramentas/capturar_pausa.*`,
  `ferramentas/capturar_salvar.*`; testes em `tests/**/opcoes`, `tests/integration/fluxo`,
  `tests/integration/salvar/salvar_menus_test.gd`, e só os testes de tela inicial e Pausa em
  `tests/integration/ui/controle_telas_test.gd`.

### F3. Bestiário
- Tela "Bestiário": as 15 espécies. Escaneada: modelo ou arte, nome, elementos, facção, onde e quando aparece
  (região, período, clima do auge), a melhor carta (atributos) e as habilidades registradas. Não escaneada: silhueta
  e "???" com uma pista de região. Contador "x de 15" e as anciãs.
- Só leitura: `Jogo.estado.colecao`, `Dados`, tabelas de aparição em `dados/regioes/`. Regra pura
  `RegrasBestiario` com teste.
- Entrega uma cena com `abrir()`/sinal `fechado`, no padrão das camadas do `Fluxo` (ADR-0004); a coordenação liga
  a entrada (Pausa) depois.
- **Arquivos:** só novos: `scripts/ui/bestiario/`, `cenas/ui/bestiario/`, `scripts/nucleo/regras_bestiario.gd`,
  `ferramentas/capturar_bestiario.*`, `tests/unit/bestiario/`, `tests/integration/bestiario/`.

### F4. Acabamento e limpeza
- Carta da mão na luta: nome com no mínimo 18 px sem estourar (duas linhas ou placa maior), conferido por captura.
- Tela inicial: a câmera do fundo não pode ficar com obstáculo entre ela e as criaturas (hoje coral, cristal e
  rocha tampam em alguns ângulos). Usar `Arena.resumo()`; com teste.
- Código morto: `scripts/ui/dicas_controle.gd` e os nós `DicasControle`, `DicaControles`, `Ajuda` e o `Resultado`
  antigo de `cenas/hud.tscn`, se nada os usa; tela antiga `cenas/loadout.tscn` e `cenas/ui/coluna_loadout.tscn` com
  os scripts e a ferramenta que só existem por causa dela. Só remover o que não tem referência no jogo nem nos
  testes; o resto, listar.
- **Arquivos:** `scripts/ui/cartas/**`, `cenas/hud.tscn`, `scripts/hud.gd`, `scripts/ui/fundo_titulo.gd`,
  `scripts/ui/dicas_controle.gd`, `cenas/loadout.tscn`, `cenas/ui/coluna_loadout.tscn` e os scripts só deles,
  `ferramentas/capturar_telas.*`, `ferramentas/capturar_cartas.*`, `ferramentas/capturar_hud_luta.*`; testes em
  `tests/integration/ui/fundo_titulo_test.gd`, `tests/**/cartas`, `tests/**/hud`.

### F5. Desempenho (medição)
- Ferramenta `ferramentas/medir_desempenho.tscn`: abre cada cena jogável (Salão, Teralume, Cinzas, Marés, Dunas,
  uma luta em cada arena) com a câmera andando por um trajeto fixo, e grava tempo de quadro médio, p95 e p99, draw
  calls, primitivas, nós e memória (`Performance`), em CSV e num relatório `production/qa/desempenho-2026-12-19.md`
  comparado ao orçamento do `docs/architecture/adr-0008-orcamentos-de-desempenho.md`.
- Apontar os 5 maiores gargalos com evidência (o que custa, onde, quanto) e a correção proposta. **Sem editar código
  do jogo nesta etapa**; a coordenação decide as correções.
- Os tempos medidos agora têm ruído (outras frentes usam a máquina): dar mais peso a draw calls, primitivas, nós e
  ao custo relativo entre cenas.
- **Arquivos:** só novos: `ferramentas/medir_desempenho.*` e o relatório.

### F6. Equilíbrio (depois da F1)
- Simular os confrontos (ferramenta em `production/qa/balanco/` e `tests/integration/balanco`) com os 6 rivais:
  curva de dificuldade crescente, nenhum poder ou carta dominante, nenhum rival impossível ou trivial. Ajustar
  números em `dados/` e relatar antes e depois.
- **Arquivos:** `dados/poderes/**`, `dados/monstros/**`, `dados/npcs/**` (depois da F1), `dados/equipamentos/**`,
  `dados/canticos/**`, `production/qa/balanco/**`, `tests/integration/balanco/**`.

### Coordenação (sessão principal)
- Ligar as entradas (Bestiário na Pausa), revisar as capturas de cada frente, rodar a suíte inteira, decidir e
  aplicar as correções de desempenho, exportar o executável do Windows e abri-lo, atualizar `melhorias.md` e
  `systems-index.md`, relatório final.

---

## Segunda leva: conteúdo do jogo (2026-12-19, depois do retorno do William)

Retorno do William sobre a primeira leva: fechou o arco e os menus, mas mexeu pouco no que se vê jogando. **Nada do
que existe é intocável**: modelo pode ganhar detalhe e animação, habilidade pode ser polida e detalhada, cenário pode
ser detalhado e otimizado, e os rivais têm de ter cara e lugar próprios, não só texto. O que vale é o resultado na
tela: toda frente entrega **folha de capturas antes e depois** e critica as próprias imagens antes de relatar.

Valem as "Regras comuns" lá de cima. Além delas:
- **Barra de qualidade:** comparar o antes e o depois lado a lado. Se o depois não é claramente melhor, não está
  pronto. Nada de mudança que só existe no código.
- **Estilo:** low-poly toon com contorno escuro, o mesmo do Explorador, das criaturas e do Salão. Tudo feito por
  código ou gerador (sem arte de terceiros, sem serviço pago).
- **Desempenho:** não piorar. Orçamento e medidor: `production/qa/desempenho-2026-12-19.md`,
  `ferramentas/medir_desempenho.tscn`.
- **Jogabilidade:** aviso de golpe (telégrafo) continua legível; nada de efeito que esconda o que o jogador precisa ler.

### G1. Rivais com figura, retrato e base própria
- Os 6 rivais ganham **figura 3D** no estilo do Explorador (humanoide de blocos, com roupa, cores e acessórios
  próprios, a partir do campo `aparencia` de cada um), com animação de espera.
- **Retrato** de cada rival (busto renderizado da figura) na escada (miniatura em cada linha e painel grande do
  rival em foco, com a criatura dele, os elementos e o estilo), na Preparação (faixa do oponente), no Resultado
  (quem fala é o rival) e onde mais ele aparece hoje só como texto.
- **Base no Salão:** cada rival tem o seu lugar (pedestal com placa) junto da estação Desafiar; vencido, disponível e
  bloqueado se distinguem de longe. Se couber sem risco: interagir na base de um rival destravado abre a Preparação
  contra ele.
- **Arquivos:** novos em `scripts/personagens/`, `cenas/personagens/`, `dados/npcs/visuais/`, `ui/duelistas/`,
  `cenas/salao/` (peças novas); `scripts/salao/**`, `cenas/ui/escada_rede.tscn`, `scripts/ui/resultado.gd` e
  `cenas/ui/resultado.tscn`, o painel do oponente da Preparação, `scripts/salao.gd` (ligação mínima),
  `scripts/ui/final/` (retrato, se couber). **Não** editar `dados/npcs/*.tres` (frente F6).

### G2. Ícones nos botões e menus
- Biblioteca de ícones desenhados por código (nítidos em qualquer resolução, nas cores do tema) e um jeito único de
  pôr ícone num botão, compatível com o padrão das tags (tag colada à esquerda do texto centralizado).
- Aplicar em: tela inicial, Pausa, Opções (seções e linhas), Bestiário (cabeçalho, regiões), Guia de controles.
- **Arquivos:** novos em `scripts/ui/icones/`; `scripts/ui/tela_inicial.gd` e `.tscn`, `scripts/ui/menu_pausa.gd` e
  `.tscn`, `scripts/ui/opcoes/**`, `cenas/ui/opcoes/**`, `scripts/ui/bestiario/**`, `cenas/ui/bestiario/**`,
  `scripts/ui/guia_controles.gd`, `scripts/ui/glifo_botao.gd` (só se o padrão precisar).

### G3. Habilidades: polir e detalhar os efeitos
- Auditar os 54 poderes por captura (aviso, golpe, impacto), ordenar do mais fraco ao mais forte e polir: camadas
  (clarão do disparo, rastro, impacto com forma do elemento, marca no chão, resto que some), identidade por elemento
  e por arquétipo, sem perder a leitura do aviso.
- **Arquivos:** `scripts/efeitos/**`, `cenas/efeitos/**`, `scripts/recursos/visual_poder.gd`, `dados/visuais/**`,
  `ferramentas/gerar_visuais.py`, `shaders/efeito_*`, `scripts/projetil.gd` e `cenas/projetil.tscn` (só visual).
  Não mexer em números de `dados/poderes`.

### G4. Criaturas: animações e detalhe dos modelos
- No gerador (`ferramentas/criaturas/`): animações novas (reação ao golpe, vitória, derrota, espera com variação,
  clipes próprios das habilidades que ainda usam o genérico) e mais detalhe nas espécies mais simples.
- **Arquivos:** `ferramentas/criaturas/**`, `modelos/**`, `cenas/monstros/**`, `scripts/modelos/**`,
  `ui/criaturas/**` (retratos regerados), testes de modelos.

### G5. Cenários: detalhar e otimizar
- Regiões (Bosque e Rocha em Teralume, Cinzas, Marés, Dunas): chão com variação, marcos, vegetação e pedras com
  mais variedade, partículas de ambiente, luz e névoa por região; fundir as malhas da travessia/Grota por material
  (o maior custo de draw calls medido). Peças novas, sem engordar `cenario_teralume.gd`.
- **Arquivos:** `scripts/mundo/cenario/**`, `scripts/mundo/travessia_teralume.gd` (só a fusão de malhas),
  `dados/enfeites/**`, `dados/regioes/**` (só visual), `shaders/` do mundo, novos em `scripts/mundo/ambiente/`.
