# Guia de interface (padrões visuais)

*Criado: 2026-12-12. Status: padrão em vigor; as telas são migradas uma por vez. Referência visual:
[06-guia-de-interface.jpg](../../docs/gui-conceito/06-guia-de-interface.jpg), gerada com o Gemini a partir do
prompt desta sessão. A imagem é **inspiração**: os elementos são recriados no Godot, não recortados dela.*

> **Para que serve.** Define a aparência de todo componente de interface (cores, fontes, contorno, cantos, estados)
> para que nenhuma tela fique com o visual padrão do Godot. Os valores vivem em código, num lugar só:
> `prototipo/scripts/ui/tema.gd` (constantes) e `prototipo/scripts/ui/construtor_tema.gd`, que gera o tema global
> `prototipo/ui/tema.tres`. Cada componente aparece em todos os estados na galeria:
>
> ```
> godot --path prototipo res://ferramentas/galeria_interface.tscn
> ```
>
> O resultado fica em `production/qa/evidence/galeria-interface.webp`.

## Regras

1. **O tema global resolve o básico.** Um `Button`, `PanelContainer`, `HSlider`, `CheckButton`, `OptionButton`,
   `TabBar`, `ProgressBar` ou `LineEdit` sem nenhum ajuste já sai no estilo do jogo. Não se cria `StyleBox` solto
   numa tela para o caso comum.
2. **Variações têm nome.** Um botão ou painel diferente usa `theme_type_variation` com um dos nomes da tabela
   "Variações". Uma variação nova entra no `construtor_tema.gd` e neste guia, nunca só numa tela.
3. **Foco de controle sempre visível.** Todo item que recebe foco mostra a borda ciano com brilho. O jogo é jogado
   no controle do Xbox; foco invisível é defeito.
4. **Botão do controle por glifo.** Tecla ou botão aparece no componente `GlifoBotao` (lê o Input Map pelo
   `NomesBotoes`), nunca como texto solto "[E]" nem como nome escrito numa frase ("Agache com C"). Frase com tecla
   usa o `TextoComGlifos` com o molde "Agache com {expl_agachar}": a tag do botão entra no meio da frase.
   - Tag de botão: dentro dele, colada à esquerda do texto centralizado (`GlifoBotao.no_botao`); tag que some não
     deixa buraco. O A aparece só no botão de ação com foco (`GlifoBotao.no_foco`); grades de itens usam uma dica
     única "Selecionar". Só recebe foco o que faz algo com o A. Sem barra de dicas repetindo as tags.
   - Ícone de botão: permanente, numa coluna fixa na borda esquerda (`Icone.no_botao(botao, &"id")`, 12 px da
     borda, lado = 66% da altura do botão, 24 a 40 px); o texto fica centralizado e a tag do controle fica colada
     ao texto, nunca por cima do ícone. Mesmo ícone = mesma função em toda tela; id novo entra na biblioteca
     (`scripts/ui/icones/`), nunca só numa tela.
5. **Contorno escuro em tudo.** Todo painel, botão e barra tem contorno `Contorno` de 2 a 3 px. É o que liga a
   interface ao 3D toon do jogo.
6. **Cantos chanfrados.** Cantos cortados em diagonal (`corner_detail = 1`), não arredondados. Botão: 7 px; painel:
   12 px; chip e barra: 4 px.
7. **Layout estável** (playtest de 2026-12-13: telas que "ficavam mexendo" conforme a informação). Trocar a seleção,
   a etapa ou o resultado não move o resto da tela:
   - Texto que muda tem 1 linha com "…" (`text_overrun_behavior`, ou `Tema.texto` com largura, que já corta com
     "…"), ou N linhas com `max_lines_visible` **e** altura reservada para as N (`custom_minimum_size.y`). Nada de
     `fit_content` sem altura fixa.
   - `visible = false` só para trocar de modo ou de tela. O que depende da seleção guarda o lugar: alfa 0, sem foco e
     sem clique (`_reservar`/`_aparecer` nas telas).
   - Painel com conteúdo variável não cresce para os dois lados nem se recentraliza: fica preso numa borda ou tem as
     áreas reservadas (ex.: o Resultado reserva a área das recompensas na derrota).
   - Etapas e abas de uma tela têm as mesmas colunas e o mesmo rodapé (no Acervo, Criatura, Equipamento e Cenário).
   - Numa fileira de cartões, o nome fica na mesma altura em todos (`CartaoArte.linhas_reservadas`).
   - No `_draw`, posições vêm de constantes, não do tamanho do texto da vez (ex.: as barrinhas de ruído da postura).
   - Testes de posição seguram a regra (`controle_telas_test.gd`, `luta_novato_resultado_test.gd`).
8. **Toda tela funciona no controle.** Foco inicial ao abrir; A confirma o item com foco, B volta ou fecha; LB/RB
   trocam etapas e abas; nada só no mouse. A tela entra no grupo `Fluxo.GRUPO_FOCO` com um `foco_inicial()`: se o
   foco se perder (uma camada fechou), a primeira entrada do controle o devolve. O glifo do B fica dentro do botão
   que ele aciona (`GlifoBotao.no_botao`); dicas de vários botões usam `BarraGlifos`.
9. **Texto legível de longe.** Nada abaixo de 18 px (em 1920×1080) no que o jogador lê; números dentro de selos
   pequenos são a exceção. Texto solto sobre o cenário (objetivo da região) leva contorno forte, sombra e uma faixa
   escura suave atrás (auditoria de interface de 2026-12-19, skill "Game UI UX").
10. **Aviso no calor da ação é curto.** Reação de criatura ou alerta durante o jogo: duas ou três palavras, em cima de
   quem reage ("vai atacar!"), nunca uma frase no topo da tela. Explicação longa vai para as lições.

## Cores

| Nome | Hex | Uso |
|---|---|---|
| Carvão | `#0F1620` | fundo de tela, fundo de barra |
| Azul-noite | `#181A26` | painel |
| Painel elevado | `#212A3A` | botão normal, item de lista |
| Contorno | `#10121D` | contorno de tudo |
| Ouro | `#E8B75A` | borda de destaque, títulos, item ativo |
| Ouro claro | `#FFE3A0` | texto em destaque, brilho |
| Ouro escuro | `#7A5A22` | borda de painel secundária |
| Ciano do scanner | `#00D2FF` | foco do controle, exploração, scanner |
| Texto | `#F4EFE6` | texto principal |
| Texto suave | `#A9B4C4` | texto de apoio, desativado |
| Vida | `#1EE891` | vida, confirmação, "no deck" |
| Alerta | `#FF455E` | perigo, alerta, dano |
| Brasa / Maré / Pedra / Tempestade | `#FF8030` / `#4DB3FF` / `#C7A873` / `#BFE6FF` | elementos |
| Auge / Anciã | ouro / `#C7E5FF` | estados especiais de criatura |

## Fontes

| Papel | Fonte | Tamanho base (1920×1080) |
|---|---|---|
| Título de tela | Cinzel Bold, caixa alta | 44 |
| Título de painel | Cinzel Bold | 26 |
| Texto | Exo 2 Medium | 18 a 22 (mínimo 18; texto de apoio `TextoSuave` 18) |
| Botão e rótulo | Exo 2 Bold | 18 |
| Número | Rajdhani Bold | 24 |

## Componentes e estados

| Componente | Normal | Foco (controle) | Hover | Pressionado | Desativado |
|---|---|---|---|---|---|
| Botão | painel elevado, contorno, borda azul-acinzentada | borda ciano 3 px e brilho ciano | borda ouro | fundo mais escuro, borda ouro, texto desce 2 px | 45% de opacidade, sem borda clara |
| Botão primário (`BotaoLutar`) | vermelho escuro, borda ouro | idem + brilho ciano | brilho laranja | mais escuro | cinza |
| Aba | fundo carvão | borda ciano | texto ouro claro | — | — |
| Aba ativa | fundo ouro escuro, borda ouro, texto ouro claro | | | | |
| Chave liga/desliga | trilho escuro; ligada: verde com botão claro | borda ciano | | | |
| Deslizante | trilho carvão com contorno; parte cheia em ouro; puxador losango ouro | puxador ciano | | | |
| Lista suspensa | como botão, com seta ouro | | | | |
| Barra de progresso | fundo carvão, contorno; preenchimento na cor do uso (vida verde, energia ciano, custo ouro) | | | | |
| Painel | azul-noite 96%, contorno, borda ouro escuro | | | | |
| Painel de destaque (`PainelOuro`) | azul-noite, borda ouro, brilho ouro suave | | | | |
| Dica (tooltip) | carvão, borda ciano fina | | | | |

## Variações

| Nome | Base | Uso |
|---|---|---|
| `BotaoLutar` | Button | ação principal da tela (Lutar, Entrar) |
| `BotaoOuro` | Button | botão principal da tela (dourado, texto escuro) |
| `BotaoSecundario` | Button | Voltar, Cancelar |
| `BotaoPerigo` | Button | Sair do jogo, Novo jogo sobre um salvo (hover dourado como os outros) |
| `Aba` | Button | abas feitas com botões (filtros do deck) |
| `PainelOuro` | PanelContainer | painel principal de uma tela |
| `PainelHUD` | PanelContainer | caixas do HUD sobre o jogo (mais transparente) |
| `PainelResultado` | PanelContainer | tela de resultado (já existia) |
| `TituloTela`, `TituloPainel`, `TextoSuave`, `Numero` | Label | textos |
| `Banner`, `Seta` | Label, Button | já existiam |

## Menus do jogo (v1.0)

- **Tela inicial** (2026-12-23, `docs/gui-conceito/telas-novas/inicio.webp`): arena à vista no meio, título centrado em
  cima e o menu numa linha embaixo (`LinhaMenu`, `ItemInicio`): Continuar, Novo jogo, Opções, Sair. Sem molduras, ícones
  nem barra de dicas; o item em foco vira título dourado com a tag do Enter/A.
- **Pausa:** Continuar (`BotaoOuro`, com a tag do B: o B retoma o jogo), Opções, Bestiário (só no Salão e na
  Região), Guia de controles e os botões de fluxo da cena. Sem coluna de ajustes e sem barra de rodapé.
- **Opções** (`PainelOpcoes`, o mesmo nos dois lugares): Som (Geral, Música, Efeitos, Interface), Câmera
  (sensibilidade do analógico e do mouse, eixo Y, lado da mira), Tela (janela ou tela cheia), Tremor e flash.
- Todo botão de menu tem ícone; seções e linhas das Opções e o cabeçalho do Bestiário também.
- **Bestiário** (`TelaBestiario`): grade das 15 espécies navegada pelo foco, detalhe ao lado, progresso por região.

## Ordem de migração das telas

Uma por vez, com captura antes e depois e ajuste com o William:
1. Tela inicial.
2. Pausa (e o guia de controles).
3. HUD da Região.
4. HUD da luta.
5. Depois: Acervo, Preparação, Sala de Treino e Resultado, que já estão perto do padrão, só para alinhar cantos,
   foco e glifos.
