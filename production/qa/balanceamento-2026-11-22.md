# Balanceamento dos poderes-assinatura (2026-11-22)

> Frente 1 da rodada `production/planos/rodada-mundo-skills-audio.md`. Simulador IA × IA com o código real da
> luta; 26 das 30 assinaturas mudaram, e a Energia de 2 espécies. Dados crus em `production/qa/balanco/`.

## Resumo

- **Antes:** só 5 das 15 espécies ficavam entre 40% e 60% de vitória. Braseonte ganhava 2%, Cinzalar 87%.
- **Depois:** 13 das 15 dentro da faixa. Fora dela: **Fumarel 88%**, que é forte pelos atributos, pelo deck e pela
  passiva e não pelas assinaturas, e **Abissarca 39%**, a uma vitória dos 40%.
- **Mudanças:** 26 assinaturas (Fumarel e Lasca Veloz/Rasante ficaram como estavam) e a Energia do Cinzalar
  (265 → 225) e do Velamar (260 → 245).
- **A luta contra o Novato não mudou:** o Novato, o deck dele e as assinaturas do Fumarel (o lado do jogador) estão
  iguais. Conferido com `--simular-novato`: 40 de 40 vitórias do jogador.

## Método

**Simulador:** `prototipo/ferramentas/simular_balanco.tscn` (+ `.gd`). Ele monta a mesma `cenas/batalha.tscn` do jogo
com `ConfigPartida.simulacao = true`, as duas IAs padrão (`ControleIA` sem NPC: sem erro de propósito e com as duas
assinaturas) e mede pelos sinais do `Lutador` (`poder_usado`, `golpe_calculado`). Não muda nada no código da luta.

| Condição | Valor |
|---|---|
| Confrontos | as 15 espécies, cada uma contra cada outra, **nos dois lados** (210 pares ordenados) |
| Sementes | 4 por par ordenado = 8 lutas por confronto, **840 lutas** por rodada |
| Luta | melhor de 3, rounds de 90 s (Ajustes de combate sem mudança) |
| Local | Central da Rede (neutro) |
| Lutador | atributos da espécie (`ConfigLutador.scan_da_especie`), deck `Dados.deck_sugerido`, **sem equipamento**, **sem Cântico** |
| Determinismo | semente de cada luta = hash de (semente-base, espécie A, espécie B, nº da luta); só `Sorteio` |
| Tempo | 11 processos em paralelo, ~13 min por rodada de 840 lutas neste PC (`--fixed-fps 60`) |

Comando (na raiz do repositório):

```
godot --headless --path prototipo res://ferramentas/simular_balanco.tscn -- --sementes=4 --processos=11 --rotulo=depois
```

Opções: `--especies=a,b,c`, `--sementes=N`, `--semente=S`, `--processos=N`, `--rotulo=`, `--saida=`, `--sem-arquivo`.
Saída: `<rotulo>.md` (taxa por espécie, dano por fonte, matriz, tabela de poderes), `<rotulo>_confrontos.csv`,
`<rotulo>_poderes.csv` e `<rotulo>_cru_*.csv` (uma linha por luta).

**Medidas por poder:** usos por luta; acerto (golpes que tiraram Energia ÷ usos); dano por uso (dano total ÷ usos,
contando os erros); dano por segundo de recarga (dano total ÷ soma das recargas, com o desconto da Mente e o ×1,5
da 2ª); condição (acertos em que a condição valeu). Por espécie: dano por minuto vindo de cada fonte e dano recebido.

**Rodadas:** 1 de base (4 sementes), 4 de ajuste com 2 sementes e 4 de conferência com 4 sementes. Cada rodada mudou
poucos números; o registro está na tabela de mudanças abaixo.

## Limites

- **IA × IA não é humano × IA.** A IA esquiva por sorteio (Agilidade ÷ 180), não lê o aviso no chão e é igual dos dois
  lados. Um humano esquiva melhor os golpes de aviso longo (tanques), então os tanques podem render menos na mão de
  quem enfrenta um jogador do que aqui.
- **Ruído.** Com 112 lutas por espécie, a margem de erro da taxa é de cerca de ±9 pontos (95%). Por confronto (8
  lutas) a margem é enorme: 88% num confronto pode ser 65% de verdade. Use a matriz para achar padrões, não números.
- **Só a Central da Rede**, sem equipamento e sem Cântico. Locais com lava, vento e capim mudam o quadro.
- **As assinaturas pesam 20% a 46% do dano** de cada espécie; o resto vem das cartas do deck (54% a 72%) e do golpe
  básico. Há um limite do que dá para corrigir só mexendo nelas.
- **As assinaturas também entram no deck de outras espécies** (`deck_sugerido` usa o catálogo inteiro, menos as da
  própria espécie). Ex.: Avanço do Monólito e Erupção Contida aparecem em ~5 mil e ~4 mil usos como carta. Aumentar o
  dano delas fortalece também quem as leva no deck.
- Outros agentes editavam o projeto ao mesmo tempo (Locais, monstros: climas, efeitos visuais). As rodadas foram
  feitas com o que estava no disco em cada momento.

## Taxa de vitória por espécie

Antes: dados como vieram (rodada `antes`, 840 lutas). Depois: rodada final (`depois`, 840 lutas, mesmas sementes).

| Espécie | Papel | Antes | Depois | Na faixa? |
|---|---|---|---|---|
| Fumarel | Caçador | 80% | **88%** | não (ver abaixo) |
| Cindravil | Rápido | 72% | 59% | sim |
| Nacarim | Mago de sustentação | 77% | 54% | sim |
| Sirocal | Rápido de alcance | 50% | 54% | sim |
| Cinzalar | Voador de mergulho | 87% | 54% | sim (Energia mudou) |
| Aerisca | Voador de alcance | 57% | 50% | sim |
| Velamar | Híbrido móvel | 77% | 47% | sim (Energia mudou) |
| Prismolito | Mago híbrido | 46% | 46% | sim |
| Dunamonte | Tanque híbrido | 25% | 46% | sim |
| Craguil | Híbrido agressivo | 49% | 44% | sim |
| Pirocanto | Mago ofensivo | 44% | 43% | sim |
| Braseonte | Tanque ofensivo | 2% | 42% | sim |
| Talhuno | Tanque pesado | 26% | 41% | sim |
| Miralume | Mago móvel | 35% | 40% | sim (no limite) |
| Abissarca | Tanque de controle | 23% | **39%** | não, por 1 vitória |

Duração média da luta: 86,7 s antes, 88,6 s depois. Lutas que acabaram no tempo: 2 de 840 (Aerisca e Cinzalar, voadores).

### Por que o Fumarel continua acima

- Mesmo **zerando** as duas assinaturas ele seguiria acima de 60%: elas são 32% do dano dele (170 de 532 por
  minuto); o deck sozinho dá 347 por minuto, o maior do elenco. Ele junta Agilidade 82 (esquiva e velocidade), Força
  70, Ânimo 78 e a passiva (+8 na investida depois de esquivar).
- Na rodada 4 cortei a Garra Cinzenta (12 → 7 de dano) e o Bote: ele caiu só para 72–78%, e o teste
  `tests/unit/combate/assinaturas_luta_test.gd > test_dados_dos_poderes_refeitos` falhou, porque ele fixa os números
  do Fumarel que vieram do playtest do Marco A. Esse teste está fora do meu escopo e o Fumarel é o monstro do jogador
  na luta contra o Novato, então **voltei as duas assinaturas do Fumarel ao original**.
- Mexer nos atributos dele mudaria a luta do Marco A (o jogador escaneia um Fumarel). Fica para você decidir: a
  sugestão é tirar 4 a 6 de Agilidade ou 20 de Energia e medir a luta contra o Novato de novo.

### Abissarca a 39%

44 vitórias em 112; sem contar as 8 lutas contra o Fumarel são 43 em 104 (41%). Está dentro do ruído. Se o
playtest confirmar que ele é fraco, o próximo passo é encurtar o aviso da Âncora Viva (salto, 44% de acerto).

## Poderes alterados (antes → depois)

Valores do `.tres`. A recarga é a base, antes do ×1,5 da 2ª e do desconto da Mente.

| Espécie | Poder | Mudança | Motivo |
|---|---|---|---|
| Braseonte | Punho de Magma (E) | dano 13 → 18; alcance 8 → 11; velocidade 16 → 18; persegue 0 → 60°/s até 10 m; aviso 0,7 → 0,6 s; empurrão 6 → 4; atordoa 0 → 0,3 s; recarga 8 → 7; **custo 3 → 4** | Ganhava 2%: acertava 40% e o empurrão jogava o alvo para longe de um tanque lento. Custo sobe porque o dano por uso passou dos de custo 3 |
| Braseonte | Erupção Contida (F) | dano 11 → 18; aviso 0,9 → 0,7 s; empurrão 4 → 3; recarga 11 → 9 | Idem; a condição (Força 80+, atordoa) já valia 100% |
| Abissarca | Âncora Viva (E) | dano 14 → 19; aviso 0,6 → 0,4 s; raio 4,4 → 5,3 m (tamanho 2 → 2,4); recarga 11 → 9 | 23%; o salto acertava 35% |
| Abissarca | Maré Baixa (F) | dano 8 → 15; empurrão 7 → 5; recarga 9 → 7 | Pouco dano para o custo; o empurrão afastava o alvo do tanque |
| Talhuno | Avanço do Monólito (E) | dano 14 → 16; alcance 9 → 12; velocidade 14 → 16; persegue 0 → 70°/s até 10 m; aviso 0,8 → 0,6 s | 26%; acertava 39% |
| Talhuno | Pilar Erguido (F) | dano 10 → 14; raio 3,5 → 4,6 m (tamanho 1,6 → 2,1); recarga 11 → 9 | Idem |
| Dunamonte | Duna Rolante (E) | dano 11 → 16; persegue 50 → 70°/s; recarga 8 → 7 | 25% |
| Dunamonte | Areia Movediça (F) | dano 7 → 12; recarga 11 → 8 | Menor dano por uso entre as de custo 3 |
| Cinzalar | Mergulho em Brasa (E) | dano 12 → 7; recarga 8 → 11; atordoa 0,5 → 0,3 s | 87%; com a passiva (+6) dava 23 por acerto |
| Cinzalar | Pena Cadente (F) | dano 6 → 4; recarga 6 → 8; condição +4 → +2 | Idem |
| Velamar | Corte de Corrente (E) | dano 10 → 6; recarga 6 → 9 | 77% |
| Velamar | Borrifo em Leque (F) | dano 8 → 6; recarga 8 → 9; empurrão 5 → 4 | Idem |
| Nacarim | Pérola Guia (E) | dano 7 → 6; recarga 6 → 9; cura da condição 8 → 5 | 77%; curava 8 a cada acerto (100% de condição) |
| Nacarim | Concha Ecoante (F) | atordoa (condição) 1 → 0,7 s | Idem |
| Cindravil | Rajada de Fagulhas (E) | recarga 6 → 7 | 72% |
| Cindravil | Risco Incandescente (F) | condição +5 → +3 | Idem; a condição valia 94% |
| Prismolito | Feixe Refratado (E) | condição +6 → +5 | A mais forte por uso entre as de custo 3 |
| Prismolito | Prisma Fincado (F) | dano 9 → 13; recarga 10 → 9 | Mago frágil; ficou abaixo de 40% depois dos outros ajustes |
| Pirocanto | Estrofe Ardente (E) | dano 9 → 11; recarga 7 → 6 | 27% numa rodada intermediária |
| Pirocanto | Coro de Brasas (F) | dano 10 → 12; atordoa 0 → 0,6 s | Idem; controle para um mago frágil |
| Miralume | Miragem Cortante (E) | dano 10 → 12; raio 3,1 → 4,4 m (tamanho 1,4 → 2) | 35%; o salto acertava 40% |
| Miralume | Reflexo Solar (F) | dano 8 → 10 | Idem |
| Sirocal | Dardo de Siroco (E) | dano 6 → 7 | Caiu para 38% quando os tanques subiram |
| Sirocal | Passo de Vendaval (F) | dano 8 → 10 | Dano por uso era metade do de outras de custo 2 |
| Aerisca | Chuva de Seixos (F) | dano 9 → 11; raio 4,4 → 5,3 m (tamanho 2 → 2,4) | Dano por uso (6) menos da metade das outras de custo 3 |
| Craguil | Abalo de Placas (F) | dano 10 → 9 | 64% numa rodada intermediária |

**Sem mudança:** Garra Cinzenta e Bote na Fumaça (Fumarel; mudadas e revertidas, ver acima), Lasca Veloz (Craguil),
Rasante (Aerisca).

**Atributos (dados/monstros):**

| Espécie | Mudança | Motivo |
|---|---|---|
| Cinzalar | Energia 265 → 225 | Mesmo com as duas assinaturas cortadas ficava em 71–77%: voa, sobe quando o alvo encosta e aí só leva projétil (recebia 230 de dano por minuto contra 400–560 dos outros). É estrutural, não das assinaturas |
| Velamar | Energia 260 → 245 | As assinaturas são só 20% do dano dele; com elas já cortadas ficava em 70% |

Nenhum dos dois está na luta do Novato. Custo só mudou no Punho de Magma.

## Valor por uso (depois)

| Custo | Faixa de dano por uso (contando erros) | Observação |
|---|---|---|
| 2 | 5,3 (Rasante) a 14,6 (Garra Cinzenta) | Rasante é usada 19 vezes por luta (recarga curta); por segundo de recarga dá 1,2, perto das outras. A Garra é o Fumarel original |
| 3 | 7,7 (Chuva de Seixos) a 15,4 (Pilar Erguido) | Chuva é a 2ª assinatura (recarga ×1,5) de um voador; por segundo de recarga as de custo 3 ficam entre 0,7 e 3,5 |
| 4 | 10,2 (Avanço do Monólito) a 14,7 (Erupção Contida) | — |

Fora o Fumarel, nenhuma assinatura vale o dobro de outra do mesmo custo e do mesmo slot. Os magos têm o maior dano
por segundo de recarga (Estrofe 3,5; Feixe 3,2) porque a Mente 92–96 corta a recarga em ~38%: é a identidade deles,
e eles continuam perto de 45% por serem frágeis (recebem 510–545 de dano por minuto).

Toda assinatura foi usada (6 a 19 vezes por luta) e acertou (40% a 77%). As mais difíceis de acertar são os saltos e
as investidas sem perseguição: o salto pousa onde o alvo estava quando saiu, e a IA sempre se mexe.

## Confrontos que continuam desiguais

33 confrontos passam de 80% para um lado, com 8 lutas cada (margem enorme). 10 são do Fumarel. Os padrões que se
repetem e parecem de papel:

- **Voador contra tanque lento** (Cinzalar vence Braseonte, Abissarca e Dunamonte; Aerisca vence Dunamonte): o
  voador sobe quando o tanque encosta, e investida, área e salto não alcançam quem está no alto. Contra-ataque natural.
- **Rápido contra voador** (Sirocal e Cindravil vencem Cinzalar 100%): projéteis velozes e esquiva alta derrubam o
  voador, que tem pouca Energia. Também é papel.
- **Mago contra tanque** (Nacarim vence Braseonte, Abissarca e Talhuno): projétil que persegue e cura contra quem
  anda devagar. Esperado.
- **Sem explicação de papel:** Cindravil vence Craguil 100% e Velamar vence Miralume 88%. Podem ser ruído de 8 lutas;
  vale olhar à mão.

## A luta contra o Novato

`--simular-novato=10` com as sementes 11 a 14 (40 lutas, Fumarel com o kit da Rede contra o Novato): **40 de 40
vitórias do jogador**, com o Fumarel original (36,8 s de luta em média). Na versão da rodada 7, com a Garra
cortada, também foram 40 de 40, mas as lutas ficaram ~5 s mais longas (41,6 s); por isso a reversão deixou a luta
do Marco A exatamente como era. O Novato (`dados/npcs/novato.tres`), `combate.tres`,
`mao.tres` e as 24 cartas comuns não foram tocados.

## Cartas comuns fora da curva (só relato)

- **Saltos da Rede acertam pouco:** Salto Miragem 28%, Queda Meteora 38%, Mergulho Abissal 36%, Martelo Orbital 40%.
  O pouso é fixo no ponto em que o alvo estava. Por uso rendem 5,5 a 9,4, contra 14,6 da Lança de Vidro (mesmo custo 4).
- **Lança de Vidro** (custo 4) é a carta comum mais forte: 73% de acerto, 14,5 por uso, ~6 mil usos.
- **Talho de Seixo** (custo 0, kit) aparece em quase todo deck (~5,4 mil usos).

## O que testar à mão (Sala de Treino)

1. **Braseonte e Abissarca contra um jogador:** os avisos ficaram mais curtos (0,6 e 0,4 s) e o dano subiu muito.
   Contra um humano que esquiva pelo aviso, eles podem continuar fracos; contra quem não esquiva, podem doer demais.
2. **Punho de Magma, que agora persegue (60°/s):** conferir se fica justo esquivar.
3. **Cinzalar com 225 de Energia:** ver se ainda é divertido jogar com ele e se ele cai rápido demais.
4. **Fumarel contra os outros:** decidir se o atributo dele muda (ver acima) e medir a luta do Novato depois.
5. **Cindravil × Craguil e Velamar × Miralume:** os dois confrontos desiguais sem explicação de papel.
6. **Pérola Guia (cura 5):** o Nacarim ainda se sustenta?

## Arquivos

- `prototipo/ferramentas/simular_balanco.gd`, `.tscn`: o simulador.
- `prototipo/tests/integration/balanco/simulador_balanco_test.gd`: amostra fixa (Fumarel × Craguil, 1 semente) que
  termina com vencedor e é determinística; e a lista de lutas cobre os dois lados.
- `prototipo/dados/poderes/*.tres`: 26 assinaturas. `prototipo/dados/monstros/cinzalar.tres`, `velamar.tres`: Energia.
- `prototipo/ferramentas/gerar_bestiario.py` e `design/conteudo/bestiario.md`: regenerado, critérios atualizados.
- `production/qa/balanco/`: `antes.*` e `depois.*` (relatório, confrontos, poderes, lutas cruas).
