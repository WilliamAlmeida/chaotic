# Balanço do equipamento multiuso — 2026-12-12

GDD: `design/gdd/equipamento-multiuso.md` (AC 14). Simulador: `prototipo/ferramentas/simular_balanco.tscn`, 840 lutas
IA x IA por rodada (15 espécies, todos contra todos nos dois lados, `--sementes=4 --processos=11`, semente-base 1),
Central da Rede, deck sugerido, sem Cântico, IA padrão (sem NPC).

## O que foi medido

| Rodada | Arquivo | Condição |
|---|---|---|
| Antes | `equipamento-antes.md` | código atual sem equipamento (a referência de sempre do simulador) |
| Só passivo | `equipamento-passivo.md` | `--equipamento=rodizio --sem-ativo`: cada lado de cada luta leva 1 dos 8 equipamentos (escolhido pela semente), só o bônus de atributo e o elemento. É o comportamento do equipamento **antes** do ativo existir |
| Depois | `equipamento-ativo.md` | `--equipamento=rodizio`: o mesmo rodízio, passivo e ativo de ambiente |

As rodadas "só passivo" e "depois" usam as mesmas sementes e os mesmos equipamentos em cada luta: a diferença entre
elas é só o ativo.

## Taxa de vitória por espécie

| Espécie | Antes (sem equip.) | Só passivo | Depois (passivo + ativo) | Ativo − passivo |
|---|---|---|---|---|
| fumarel | 65% | 57% | 64% | +7 |
| aerisca | 50% | 63% | 61% | −2 |
| craguil | 46% | 56% | 58% | +2 |
| cindravil | 63% | 47% | 56% | +9 |
| velamar | 48% | 54% | 53% | −1 |
| nacarim | 54% | 55% | 53% | −2 |
| talhuno | 44% | 48% | 52% | +4 |
| cinzalar | 55% | 55% | 49% | −6 |
| dunamonte | 47% | 48% | 48% | 0 |
| abissarca | 43% | 46% | 46% | 0 |
| braseonte | 45% | 41% | 45% | +4 |
| miralume | 43% | 49% | 45% | −4 |
| sirocal | 55% | 46% | 44% | −2 |
| prismolito | 47% | 39% | 43% | +4 |
| pirocanto | 43% | 45% | **35%** | −10 |

Duração média: 89,0 s (antes), 87,3 s (só passivo), 87,3 s (depois). Lutas sem vencedor: 0 nas três.

Cada espécie joga 112 lutas por rodada: o erro-padrão de uma taxa é ~4,7 pontos (±9 pontos a 95%). Diferenças de até
~9 pontos entre rodadas são ruído do tamanho da amostra (ver o próprio "antes" contra o "só passivo", que não muda
nada no ativo).

## Pirocanto abaixo de 40%: conferido, é ruído

O Pirocanto caiu para 35% na rodada "depois". Para separar ruído de efeito, rodei só as lutas do Pirocanto com outra
semente-base e o dobro de sementes (`--foco=pirocanto --sementes=8 --semente=2`, 224 lutas por condição):

| Condição | Vitórias | Lutas | Taxa |
|---|---|---|---|
| Só passivo | 111 | 224 | 49,6% |
| Passivo + ativo | 119 | 224 | 53,1% |

Somando as duas amostras (336 lutas): 47,9% só passivo e 47,0% com o ativo. O ativo não derruba o Pirocanto; os 35% da
rodada de 112 lutas são ruído. Arquivos: `equipamento-foco-pirocanto-passivo.md` e `equipamento-foco-pirocanto-ativo.md`
(com os CSVs crus).

Ponto de atenção (amostra pequena, 29 lutas): contra o **Sabre do Siroco** o Pirocanto (Força 38, o empurrão pega cheio)
cai de 41% para 21% quando a Rajada está ligada. Não mexi no número (fora do critério e com amostra pequena); fica na
lista de playtest.

## Vitórias por equipamento (quem leva o equipamento)

| Equipamento | Ativo | Só passivo | Passivo + ativo | Ativo − passivo | Usos do ativo por luta |
|---|---|---|---|---|---|
| Lâmina de Fluxo | Correnteza (impulso) | 57,1% | 62,1% | +4,9 | 9,9 |
| Sabre do Siroco | Rajada do Siroco | 62,4% | 60,5% | −2,0 | 7,7 |
| Concha da Memória | Maré Rasa (poça d'água) | 50,9% | 50,0% | −0,9 | 6,0 |
| Selo Prismático | Selo de Calma (apagar) | 53,2% | 49,5% | −3,7 | 0,0 |
| Cutelo Brasal | Brasa no Chão (poça de lava) | 49,3% | 48,8% | −0,5 | 5,2 |
| Talismã da Duna | Véu de Areia (nuvem) | 40,5% | 46,8% | +6,3 | 3,4 |
| Broquel de Cinza | Muralha de Cinza (parede) | 46,9% | 43,0% | −3,9 | 3,7 |
| Lâmina de Basalto | Fenda de Basalto | 40,2% | 40,2% | 0,0 | 6,7 |

O ativo mexe no máximo ±6 pontos na taxa de quem o leva; a diferença entre equipamentos vem do passivo (Agilidade +9/+10
é o bônus mais forte para a IA). O Selo não é usado na Central da Rede porque ela não tem perigos (só serve contra as
poças e nuvens do oponente, e a IA só usa o Selo para sair de lava/água ou tirar o alvo do esconderijo).

## Decisão

- **Nenhum número do ativo foi ajustado.** Com o ativo, todas as espécies ficam entre 40% e 60%, exceto: Fumarel 64%
  (65% antes, aceito pelo usuário), Aerisca 61% (63% só com o passivo: o excesso vem do passivo, não do ativo) e
  Pirocanto 35% (ruído, conferido acima: 53% na amostra de 224 lutas).
- Para playtest: Correnteza (+4,9 e o ativo mais usado), Rajada contra espécies de Força baixa, e o Selo em arenas com
  perigos (Caldeira Rubra, Terraço das Marés, Bosque Sussurrante), que o simulador não cobre.

## A luta contra o Novato (Marco A)

`--simular-novato=10` com as sementes 11 a 14 (40 lutas, Fumarel com o kit da Rede, que leva o Broquel de Cinza, contra
o Novato, que leva o Cutelo Brasal). O Novato **não usa o ativo** (mesma escada das assinaturas: `assinaturas_max = 0`);
o lado do jogador (IA no simulador) usa.

| Condição | Vitórias do jogador | Duração média por semente (s) | Média (s) |
|---|---|---|---|
| Sem ativo (`--sem-ativo`, igual a antes) | 40 de 40 | 40,5 · 34,6 · 35,8 · 36,7 | 36,9 |
| Com ativo | 40 de 40 | 43,0 · 35,5 · 37,1 · 37,6 | 38,3 |

A luta do Marco A não muda de forma relevante (+1,4 s em média, mesmo resultado).

## Bug encontrado na medição

A primeira rodada do Novato com o ativo mostrou `SCRIPT ERROR` em `UsoEquipamento.processar`: um bloco da parede quebrado
por golpe já tinha sido liberado, e atribuí-lo a uma variável tipada parava o laço (o resto do que o ativo deixou na
arena não expirava até o fim do round). Corrigido, com teste de regressão (unidade: bloco quebrado; integração: luta
contra o Novato sem erro de script). A rodada "depois" acima é a de depois da correção.

## Como repetir

```
godot --headless --path prototipo res://ferramentas/simular_balanco.tscn -- --sementes=4 --processos=11 --rotulo=equipamento-antes
godot --headless --path prototipo res://ferramentas/simular_balanco.tscn -- --sementes=4 --processos=11 --rotulo=equipamento-passivo --equipamento=rodizio --sem-ativo
godot --headless --path prototipo res://ferramentas/simular_balanco.tscn -- --sementes=4 --processos=11 --rotulo=equipamento-ativo --equipamento=rodizio
godot --headless --path prototipo res://ferramentas/simular_balanco.tscn -- --sementes=8 --semente=2 --processos=11 --foco=pirocanto --equipamento=rodizio [--sem-ativo]
godot --headless --fixed-fps 60 --path prototipo -- --simular-novato=10 --semente=11 [--sem-ativo]
```
