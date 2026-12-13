# Acervo e Sala de Treino: conceitos em etapas (2026-12-12)

## Problema (playtest de 2026-12-12)
- **Acervo:** informação demais numa tela só (criatura, atributos, inatas, equipamento, Cenário, deck, disponíveis,
  ficha e dica). Mudar uma escolha empurra o conteúdo para baixo. A troca de criatura travava com cartas iguais
  (corrigido: ordem estável e índice escolhido em `EstadoTelaPasta`).
- **Treino:** as quatro colunas (você, oponente, deck, opções) disputam a tela. William: "colocar em etapas, o que for
  selecionando; sobra espaço de tela para ser mais criativo e não fica poluído".

## Referências
- **Seleção de lutador** (Street Fighter 6, Tekken 8): retrato grande + grade de rostos; VS entre os dois lados.
- **Montagem de deck** (Marvel Snap, Hearthstone): grade de cartas grandes à esquerda, lista do deck e curva de custo
  à direita.
- **Tela de equipamento** (Monster Hunter, Hades): personagem no centro e espaços de resumo em volta; cada espaço
  abre a própria tela.
- **Menu de treino** (jogos de luta): lista de grupos à esquerda, só o grupo escolhido à direita.

## Conceitos (FLUX 3 Klein, US$ 0,04 os 16; referência só de paleta)
Imagens em `docs/gui-conceito/acervo-treino/` (folhas `00-*-folha.jpg`).

| Acervo | Ideia |
|---|---|
| A — Etapas | Barra de 4 passos (Criatura, Equipamento, Cenário, Deck); cada passo ocupa a tela inteira; Próximo/Voltar. |
| B — Hub | Criatura no centro; 4 cartões de resumo em volta; cada cartão abre a sua tela. |
| C — Deck | O passo Deck como construtor de deck de jogo de cartas: grade grande + lista e curva de custo. |
| D — Seleção de luta | Criatura em arte de destaque, grade de rostos, migalhas de passo no topo. |

| Treino | Ideia |
|---|---|
| A — Versus | Passo 1 como tela de VS de jogo de luta: você × oponente e uma fila única de rostos com dois cursores. |
| B — Cenário | Passo de Cenário como carrossel de fotos das arenas, com faixa de resumo da luta em cima. |
| C — Menu de treino | Lista de grupos à esquerda, só o grupo escolhido à direita, sobre a arena desfocada. |
| D — Resumo | Faixa da luta (você, arena, oponente) e 4 cartões (Deck, Cenário, Oponente, Regras) que abrem cada escolha. |

As direções combinam (ex.: Acervo B como entrada + A/C/D como as telas de cada cartão). **Escolha do William (2026-12-13): Acervo B + A** (hub com a criatura no centro e 4 cartões; cada cartão abre a tela da sua etapa, o Deck no estilo construtor) **e Treino D** (faixa da luta e 4 cartões que abrem cada escolha).

## Implementado (2026-12-13)
- **Acervo/Preparação** (`tela_pasta.tscn`, `tela_pasta.gd`): hub "Formação" (criatura no pedestal, `HubCriatura`;
  quatro `CartaoArte`; aviso, Voltar e Lutar) e as etapas Criatura (painel + grade das cartas de criatura),
  Equipamento e Cenário (grades de cartões com ícone/foto) e Deck (o construtor de antes). `BarraEtapas` no topo;
  LB/RB trocam; B volta ao hub e, no hub, fecha. Os slots compactos saíram.
- **Treino** (`treino_config.tscn`, `treino_config.gd`): resumo com a faixa (Você, Cenário, Oponente) e os cartões
  Deck, Habilidades inatas, Oponente faz e Regras; etapas Lutadores, Deck, Cenário (fotos grandes) e Regras.
- Arte: ícones dos 8 equipamentos (`ui/equipamentos/`, FLUX 3 Klein + BiRefNet, ~US$ 0,004); fotos das arenas e
  imagens das criaturas geradas do jogo (`ferramentas/gerar_miniaturas.gd`).
- Evidência: `production/qa/evidence/acervo-v4-*.webp` e `treino-v3-*.webp`.
