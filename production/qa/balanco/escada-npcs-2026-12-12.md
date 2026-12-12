# Escada de NPCs da Rede: taxa de vitória (2026-12-12)

Medição da escada Novato → Duelista → Mestre (`design/gdd/ia-de-duelista.md`, regras 12–13) com o simulador
(`prototipo/ferramentas/simular_balanco.tscn`, modo `--npc`). Os relatórios completos, com placares e a quebra por
Local, estão em `escada-npcs-2026-12-12_rede.md` e `escada-npcs-2026-12-12_sugerido.md` (linhas cruas nos `_cru_lutas.csv`).

## Como foi medido

- **Jogador-IA padrão**: Fumarel no estado normal (atributos da espécie), IA sem NPC (sem erro de propósito,
  pensar 0,6–1,3 s, esquiva × 1, as duas assinaturas, **não** lê avisos). É a mesma IA do `--simular-novato` do Fluxo.
- **Pasta do jogador**, duas versões:
  - `rede`: o kit inicial da Rede (3 poderes de custo 0 e o Broquel de Cinza), como o jogador chega ao Novato.
  - `sugerido`: o deck sugerido do Fumarel (custo 20) com o mesmo equipamento, como um jogador que já juntou cartas.
- **Local**: sorteado entre o Santuário (Local do jogador) e o do NPC, como na luta de verdade (`Pasta.montar_config`).
- 40 lutas (melhor de 3) por NPC e por pasta, sementes 1..40 da semente-base 1. Determinístico.

```
godot --headless --fixed-fps 60 --path prototipo res://ferramentas/simular_balanco.tscn -- \
  --npc=novato,duelista,mestre --sementes=40 --processos=10 --kit=rede --rotulo=escada-npcs-2026-12-12_rede
(o mesmo com --kit=sugerido --rotulo=escada-npcs-2026-12-12_sugerido)
```

## Resultado (taxa de vitória do jogador)

| NPC | Alvo sugerido | Kit da Rede | Deck sugerido | No Local do NPC (Rede / sugerido) | No Santuário (Rede / sugerido) |
|---|---|---|---|---|---|
| Novato da Rede | fácil | **100%** (40/40) | **100%** (40/40) | 100% / 100% (Caldeira Rubra) | 100% / 100% |
| Duelista da Pedreira | médio | **63%** (25/40) | **55%** (22/40) | 47% / 26% (Pedreira Viva) | 76% / 81% |
| Mestre das Marés | difícil | **5%** (2/40) | **23%** (9/40) | 0% / 0% (Terraço das Marés) | 12% / 53% |

Leitura:

- **Novato**: igual a antes. A luta do Novato foi conferida linha a linha contra a IA antiga (`--simular-novato=6
  --semente=11`, IA de `HEAD` e IA nova): mesmas 6 lutas, mesmos tempos e mesma energia restante.
- **Duelista**: médio nos dois kits. Em casa (Pedreira Viva, cheia de colunas para a cobertura e o kiting dele) é bem
  mais difícil do que no Santuário.
- **Mestre**: difícil para quem tem um deck montado (23%) e quase impossível com o kit inicial (5%). No Terraço das
  Marés ele **não perdeu nenhuma** das 46 lutas: lá ele empurra o jogador para a água (terreno, 90%) e o jogador
  fica lento. Isso é um aviso para o balanço: o Local do Mestre talvez pese demais; ver as perguntas abaixo.
- A IA do jogador não lê avisos; um humano lê (e os avisos do Duelista e do Mestre são 1,0× contra 2,0× do
  Novato). Os números são um piso de dificuldade para a IA, não a experiência de um humano: falta playtest.

## Alvos do GDD

`ia-de-duelista.md` não dá alvos numéricos de taxa de vitória (o Open Question "os pesos de estilo e nível produzem
a curva de dificuldade certa?" segue aberto). O AC 6 pede que, com a mesma criatura, o Mestre vença mais que o
Novato; aqui as criaturas são diferentes, então a medição não fecha o AC 6. Na afinação, o mesmo Velamar do Mestre
com a IA padrão (sem perfil, pensar 0,6–1,3, esquiva × 1) venceu 90% contra o Fumarel com deck sugerido; com o
perfil do Mestre, 100% (20 lutas cada, atributos de então): o perfil pesa a favor do Mestre, como o AC 6 espera.

## Afinação feita (dados, nenhum número de código)

Rodadas de 20–40 lutas com `--npc=` só do NPC em teste:

| Rodada | Mudança | Resultado do jogador |
|---|---|---|
| Mestre v1 | Velamar auge Agi 90, For 62, Men 70, Cor 74, Vida 270, deck custo 18 com a Lança de Vidro | 0% (Rede e sugerido) |
| Mestre v2 | Atributos da espécie (84/56/64/70, Vida 250) | 5% (sugerido) |
| Mestre v3 | Lança de Vidro trocada pelo Jato Laminar (deck custo 15) | 15% (sugerido) |
| **Mestre final** | Vida 235 (igual ao Fumarel) | **23%** (sugerido), 5% (Rede) |
| Duelista v1 | Craguil Agi 72, Vida 255, erro 10%, avisos × 1,25 | 80% (Rede), 97% (sugerido) |
| Duelista v2 | Atributos da espécie (78/68/52/64, Vida 275), erro 0, avisos × 1,0 | 73% (Rede) |
| Duelista com 2 assinaturas | (só teste) | 50% (Rede): descartado, o bestiário fixa 1 |
| **Duelista final** | Agi 88 (fica "rápido" contra o Fumarel e faz kiting), For 62, Vida 250 | **63%** (Rede), 55% (sugerido) |
