# Equilíbrio da escada v1: DEPOIS (2026-12-19)

Frente F6 do plano `production/planos/finalizacao-v1.md`. Mesma medição do `v1-antes.md` (jogador-IA que não lê
avisos, kit de cada degrau, Fumarel/Sirocal/Talhuno), com os ajustes abaixo em `prototipo/dados/npcs/`.
Nenhum poder, espécie, equipamento, Cântico, nome, fala, ordem da escada, Cenário ou perfil de IA mudou.

## Amostra e margem

- **80 lutas (melhor de 3) por confronto** espécie × rival = 2 lotes independentes de 40 (sementes 1..40 da
  semente-base 1 e da semente-base 2); **240 por rival**. Intervalo de 95% (Wilson) entre parênteses: ±11 pontos
  por confronto perto de 50%, cerca de ±6 por rival.
- Os dois lotes concordam (média por rival, lote 1 / lote 2): Duelista 81/80, Andarilha 75/73, Vigia 57/50,
  Mestre 45/42, Campeã 38/39.
- Lote 1: Novato, Duelista, Vigia e Campeã da rodada `r4` e Andarilha e Mestre da `r5` (os únicos que mudaram
  entre as duas; a simulação é determinística, então as linhas dos outros quatro são as mesmas). Lote 2: rodada
  inteira com os valores finais (`v1-depois_<espécie>.md`, com os decks de cada degrau).

## Taxa de vitória do jogador-IA (depois)

| Rival | Fumarel | Sirocal | Talhuno | Média | Meta | Na meta? |
|---|---|---|---|---|---|---|
| novato | 100% (80/80; 95–100) | 100% (80/80; 95–100) | 100% (80/80; 95–100) | **100%** (98–100) | 90–100% | sim |
| duelista | 58% (46/80; 47–68) | 86% (69/80; 77–92) | 98% (78/80; 91–99) | **80%** (75–85) | 70–85% | sim |
| andarilha | 44% (35/80; 33–55) | 92% (74/80; 85–97) | 86% (69/80; 77–92) | **74%** (68–79) | 60–75% | sim |
| vigia | 45% (36/80; 35–56) | 86% (69/80; 77–92) | 29% (23/80; 20–39) | **53%** (47–60) | 50–65% | sim |
| mestre | 32% (26/80; 23–43) | 42% (34/80; 32–53) | 55% (44/80; 44–65) | **43%** (37–50) | 40–55% | sim |
| campeao | 38% (30/80; 28–48) | 36% (29/80; 27–47) | 41% (33/80; 31–52) | **38%** (32–45) | 30–45% | sim |

Ordem média monótona (cada rival mais difícil que o anterior): sim. Menor confronto: (28.75, 'vigia', 'talhuno')

| Rival | Antes (40/confronto) | Depois (80/confronto) | Meta |
|---|---|---|---|
| Novato | 100% | 100% | 90%+ |
| Duelista | 86% | **80%** | 70–85% |
| Andarilha | 71% | **74%** | 60–75% |
| Vigia | 54% | **53%** | 50–65% |
| Mestre | 32% | **43%** | 40–55% |
| Campeã | 24% | **38%** | 30–45% |

Todas as médias dentro da meta, em ordem estritamente decrescente. Menor confronto: Vigia × Talhuno 29%
(antes, Campeã × Sirocal 12%). Curva do Fumarel (a espécie do Marco A): 100 → 58 → 44 → 45 → 32 → 38%
(antes 100 → 75 → 35 → 40 → 20 → 32%): sem degrau abaixo de 30%.

## Mudanças (todas em `prototipo/dados/npcs/`)

| Arquivo | Campo | De → para | Motivo (evidência no antes) |
|---|---|---|---|
| `duelista.tres` | carta `energia` | 250 → 268 | Duelista 86%, acima de 70–85 (Talhuno 95%, Sirocal 88%) |
| `duelista.tres` | carta `forca` | 62 → 64 | idem; ainda abaixo da espécie (68) |
| `andarilha.tres` | carta `agilidade` | 90 → 86 | Fumarel 35% (5% nas Dunas, onde a iniciativa é da Agilidade); ela esquiva um pouco menos (o multiplicador de esquiva × 1,3 do estilo dela não mudou) |
| `andarilha.tres` | carta `energia` | 238 → 244 | compensa a Agilidade para a média não passar de 75% (Sirocal/Talhuno já 88–90%) |
| `vigia.tres` | carta `energia` | 282 → 274 | 54% no limite de baixo; Talhuno 35% |
| `mestre.tres` | carta `energia` | 235 → 230 | Mestre 32%, abaixo de 40–55 |
| `mestre.tres` | deck: Círculo de Nácar → Frente Arenosa | `circulo_nacar` → `frente_arenosa` | no Terraço das Marés o jogador ganhava 6–16%: o Círculo (maré +6) ganha mais +5 do Terraço; a Frente é do mesmo custo (3) e arquétipo (área), elemento tempestade (que o Velamar tem), sem o bônus do Terraço. O Mestre segue com 5 cartas de maré |
| `campeao.tres` | carta `forca` | 91 → 85 | Campeã 24% (Sirocal 12%); continua acima de 80, então a condição da Erupção Contida (Força 80+) segue valendo |
| `campeao.tres` | carta `energia` | 338 → 315 | idem; ainda abaixo do auge da espécie (352) |

Testes de afinação (20 lutas por confronto, em `scratchpad`, não versionados): tirar a Lança de Vidro do Vigia
(trocada por Colapso Raso) levou o Vigia de 54% para 75–83%: voltou. Mestre com Energia 218/222 ficou em 58–60%
(fácil demais); 230 ficou em 43–45%.

## Por Cenário sorteado (depois)

| Rival | Espécie | Cenário | Lutas | Taxa |
|---|---|---|---|---|
| novato | fumarel | caldeira_rubra | 36 | 100% |
| novato | fumarel | central_da_rede | 44 | 100% |
| novato | sirocal | caldeira_rubra | 39 | 100% |
| novato | sirocal | central_da_rede | 41 | 100% |
| novato | talhuno | caldeira_rubra | 44 | 100% |
| novato | talhuno | central_da_rede | 36 | 100% |
| duelista | fumarel | central_da_rede | 39 | 69% |
| duelista | fumarel | pedreira_viva | 41 | 46% |
| duelista | sirocal | central_da_rede | 32 | 100% |
| duelista | sirocal | pedreira_viva | 48 | 77% |
| duelista | talhuno | central_da_rede | 46 | 100% |
| duelista | talhuno | pedreira_viva | 34 | 94% |
| andarilha | fumarel | central_da_rede | 38 | 74% |
| andarilha | fumarel | dunas_vidro | 42 | 17% |
| andarilha | sirocal | central_da_rede | 37 | 92% |
| andarilha | sirocal | dunas_vidro | 43 | 93% |
| andarilha | talhuno | central_da_rede | 48 | 94% |
| andarilha | talhuno | dunas_vidro | 32 | 75% |
| vigia | fumarel | central_da_rede | 80 | 45% |
| vigia | sirocal | central_da_rede | 80 | 86% |
| vigia | talhuno | central_da_rede | 80 | 29% |
| mestre | fumarel | central_da_rede | 36 | 56% |
| mestre | fumarel | terraco_mares | 44 | 14% |
| mestre | sirocal | central_da_rede | 35 | 74% |
| mestre | sirocal | terraco_mares | 45 | 18% |
| mestre | talhuno | central_da_rede | 37 | 76% |
| mestre | talhuno | terraco_mares | 43 | 37% |
| campeao | fumarel | central_da_rede | 80 | 38% |
| campeao | sirocal | central_da_rede | 80 | 36% |
| campeao | talhuno | central_da_rede | 80 | 41% |

O Cenário do rival continua pesando (Pedreira, Dunas e Terraço são mais difíceis que o Santuário), mas nenhum
fica em 0–6% como o Terraço antes.

## Poderes: há carta ou poder dominante?

Rodada IA × IA das 15 espécies (todas contra todas, nos dois lados, 4 sementes = 8 lutas por confronto, 840 lutas,
deck sugerido, equipamento em rodízio, Santuário): `v1-poderes.md` e `v1-poderes_*.csv`. Os poderes e as espécies
não mudaram na F6, então ela vale para o antes e o depois. Taxa por espécie entre 35% (Pirocanto) e 64% (Fumarel),
±9 pontos de margem (112 lutas cada).

"Vitória de quem usa" = média da taxa de vitória das espécies que levam o poder (assinatura: a dona).

| Tipo | Custo | Poder | Usos | Acerto | Dano/uso | Espécies que usam | Vitória média de quem usa | Dono |
|---|---|---|---|---|---|---|---|---|
| carta | 0 | gota_ressonante | 2016 | 60% | 7.1 | 3 | 50% |  |
| carta | 0 | cinza_agulha | 4421 | 78% | 7.1 | 7 | 50% |  |
| carta | 0 | seixo_retorno | 5280 | 59% | 5.8 | 9 | 51% |  |
| carta | 1 | estilhaco_basaltico | 563 | 73% | 7.9 | 1 | 46% |  |
| carta | 1 | centelha_lance | 563 | 69% | 6.7 | 1 | 45% |  |
| carta | 1 | passo_duna | 2411 | 45% | 5.6 | 4 | 49% |  |
| carta | 2 | anel_prismatico | 2308 | 55% | 8.2 | 4 | 49% |  |
| carta | 2 | arco_cinereo | 1973 | 60% | 7.7 | 4 | 46% |  |
| carta | 2 | muralha_marcha | 2355 | 45% | 6.2 | 4 | 49% |  |
| carta | 3 | duna_rolante | 563 | 63% | 14.5 | 1 | 52% |  |
| carta | 3 | feixe_refratado | 1558 | 71% | 12.4 | 2 | 53% |  |
| carta | 3 | abalo_de_placas | 598 | 74% | 11.3 | 1 | 52% |  |
| carta | 3 | circulo_nacar | 2044 | 73% | 10.9 | 3 | 50% |  |
| carta | 3 | frente_arenosa | 3919 | 67% | 10.2 | 6 | 48% |  |
| carta | 3 | colapso_raso | 3377 | 61% | 9.9 | 6 | 49% |  |
| carta | 3 | investida_fornalha | 2586 | 44% | 7.6 | 4 | 46% |  |
| carta | 3 | bote_na_fumaca | 600 | 34% | 6.5 | 1 | 52% |  |
| carta | 3 | salto_miragem | 1522 | 26% | 4.9 | 2 | 53% |  |
| carta | 4 | erupcao_contida | 3756 | 63% | 15.4 | 6 | 51% |  |
| carta | 4 | lanca_vidro | 5696 | 72% | 14.9 | 9 | 51% |  |
| carta | 4 | ancora_viva | 1529 | 53% | 13.7 | 2 | 53% |  |
| carta | 4 | avanco_do_monolito | 4949 | 46% | 11.0 | 8 | 51% |  |
| carta | 4 | punho_de_magma | 2667 | 43% | 10.8 | 4 | 46% |  |
| carta | 4 | martelo_orbital | 5679 | 39% | 9.2 | 9 | 51% |  |
| carta | 4 | queda_meteora | 4596 | 37% | 8.3 | 7 | 50% |  |
| carta | 4 | mergulho_abissal | 2099 | 34% | 7.3 | 3 | 50% |  |
| carta | ? | basico | 2344 | 100% | 8.5 | 15 | 50% |  |
| assinatura | 2 | garra_cinzenta | 1142 | 68% | 14.5 | 1 | 64% | fumarel |
| assinatura | 2 | risco_incandescente | 1032 | 57% | 9.5 | 1 | 56% | cindravil |
| assinatura | 2 | lasca_veloz | 1151 | 74% | 9.5 | 1 | 58% | craguil |
| assinatura | 2 | dardo_de_siroco | 1560 | 75% | 8.8 | 1 | 44% | sirocal |
| assinatura | 2 | perola_guia | 1411 | 75% | 8.7 | 1 | 53% | nacarim |
| assinatura | 2 | rajada_de_fagulhas | 1494 | 74% | 8.7 | 1 | 56% | cindravil |
| assinatura | 2 | borrifo_em_leque | 844 | 74% | 7.8 | 1 | 53% | velamar |
| assinatura | 2 | passo_de_vendaval | 1133 | 52% | 7.1 | 1 | 44% | sirocal |
| assinatura | 2 | pena_cadente | 1311 | 71% | 6.8 | 1 | 49% | cinzalar |
| assinatura | 2 | corte_de_corrente | 1123 | 63% | 6.7 | 1 | 53% | velamar |
| assinatura | 2 | rasante | 2030 | 39% | 5.3 | 1 | 61% | aerisca |
| assinatura | 3 | pilar_erguido | 801 | 76% | 15.5 | 1 | 52% | talhuno |
| assinatura | 3 | mare_baixa | 762 | 75% | 15.2 | 1 | 46% | abissarca |
| assinatura | 3 | feixe_refratado | 1556 | 69% | 14.0 | 1 | 43% | prismolito |
| assinatura | 3 | duna_rolante | 1122 | 62% | 13.9 | 1 | 48% | dunamonte |
| assinatura | 3 | coro_de_brasas | 928 | 55% | 13.0 | 1 | 35% | pirocanto |
| assinatura | 3 | estrofe_ardente | 1620 | 75% | 12.8 | 1 | 35% | pirocanto |
| assinatura | 3 | reflexo_solar | 1059 | 78% | 12.5 | 1 | 45% | miralume |
| assinatura | 3 | prisma_fincado | 891 | 64% | 12.2 | 1 | 43% | prismolito |
| assinatura | 3 | miragem_cortante | 1458 | 50% | 11.6 | 1 | 45% | miralume |
| assinatura | 3 | areia_movedica | 877 | 60% | 10.3 | 1 | 48% | dunamonte |
| assinatura | 3 | abalo_de_placas | 863 | 69% | 10.2 | 1 | 58% | craguil |
| assinatura | 3 | mergulho_em_brasa | 1356 | 56% | 9.9 | 1 | 49% | cinzalar |
| assinatura | 3 | concha_ecoante | 1070 | 70% | 9.7 | 1 | 53% | nacarim |
| assinatura | 3 | bote_na_fumaca | 710 | 44% | 8.6 | 1 | 64% | fumarel |
| assinatura | 3 | chuva_de_seixos | 1257 | 47% | 7.3 | 1 | 61% | aerisca |
| assinatura | 4 | erupcao_contida | 800 | 60% | 14.9 | 1 | 45% | braseonte |
| assinatura | 4 | avanco_do_monolito | 1105 | 46% | 11.0 | 1 | 52% | talhuno |
| assinatura | 4 | ancora_viva | 1168 | 42% | 10.9 | 1 | 46% | abissarca |
| assinatura | 4 | punho_de_magma | 1389 | 45% | 10.8 | 1 | 45% | braseonte |

Leitura:

- **Nenhum caso claro para mexer em `dados/poderes/`.** Dentro de cada custo, quem usa vence entre 35% e 64%; nenhum
  poder dá o dobro de dano por uso dos outros do mesmo custo, com uma exceção já conhecida:
- **Garra Cinzenta** (Fumarel, custo 2): 14,5 por uso contra 5,3–9,5 das outras assinaturas de custo 2, e o Fumarel
  é a espécie que mais vence (64%). É o mesmo caso do `balanceamento-2026-11-22.md`: os números vêm do playtest do
  Marco A e estão fixados em `tests/unit/combate/assinaturas_luta_test.gd` (fora da F6). Na escada ela não vira
  muro nem passeio: o Fumarel é a espécie com a curva mais difícil das três medidas. Fica para decisão do William.
- **Lança de Vidro** (carta da Rede, custo 4): 72% de acerto e 14,9 por uso, a carta comum mais forte, como em
  novembro. O jogador não consegue juntá-la (só entra no kit e nas assinaturas escaneadas); ela pesa só nos decks
  do Duelista e do Vigia, e o Vigia depende dela (sem ela vai a 75–83%). Mantida.
- **Saltos da Rede** (Martelo Orbital, Queda Meteora, Mergulho Abissal, Salto Miragem): 26–39% de acerto, os mais
  fracos por uso. Só os rivais e a simulação os usam; não afetam o que o jogador monta.
- **Pirocanto** (35%) é a espécie mais fraca; as assinaturas dele rendem bem por uso (12,8–13,0); é o papel de mago
  frágil, não uma carta. Margem de ±9: não mexi.

Dano por poder dentro da escada (rival e jogador, lote 2): ver `v1-depois_<espécie>_cru_poderes.csv`; a fatia de
cada carta dos rivais ficou parecida com a do antes (maior fatia: Feixe Refratado do Vigia, 35%).

## Conferência com as 15 espécies (supletiva)

Para ver se alguma carta do jogador bate num muro, cada uma das 15 espécies lutou a escada inteira com o kit de cada
degrau: **12 lutas por confronto** (semente-base 3), 1.080 lutas. Margem enorme por célula (±25 pontos): serve para
achar padrões, não números. Linhas cruas em `v1-depois-15especies_cru_lutas.csv`.

| Espécie | Novato | Duelista | Andarilha | Vigia | Mestre | Campeã |
|---|---|---|---|---|---|---|
| abissarca | 12/12 | 8/12 | 9/12 | 7/12 | 12/12 | 6/12 |
| aerisca | 12/12 | 10/12 | 12/12 | 11/12 | 12/12 | 9/12 |
| braseonte | 12/12 | 7/12 | 6/12 | 7/12 | 9/12 | 4/12 |
| cindravil | 12/12 | 6/12 | 7/12 | 9/12 | 7/12 | 9/12 |
| cinzalar | 12/12 | 4/12 | 2/12 | 0/12 | 1/12 | 11/12 |
| craguil | 12/12 | 12/12 | 6/12 | 5/12 | 3/12 | 2/12 |
| dunamonte | 12/12 | 8/12 | 11/12 | 10/12 | 6/12 | 5/12 |
| fumarel | 12/12 | 8/12 | 5/12 | 4/12 | 2/12 | 7/12 |
| miralume | 12/12 | 9/12 | 12/12 | 12/12 | 5/12 | 8/12 |
| nacarim | 12/12 | 9/12 | 6/12 | 7/12 | 6/12 | 3/12 |
| pirocanto | 12/12 | 7/12 | 8/12 | 9/12 | 3/12 | 1/12 |
| prismolito | 12/12 | 11/12 | 11/12 | 11/12 | 10/12 | 7/12 |
| sirocal | 12/12 | 12/12 | 11/12 | 11/12 | 4/12 | 4/12 |
| talhuno | 12/12 | 11/12 | 11/12 | 3/12 | 6/12 | 8/12 |
| velamar | 12/12 | 3/12 | 1/12 | 11/12 | 5/12 | 11/12 |
| **média** | **100%** | **69%** | **66%** | **65%** | **51%** | **53%** |

- Médias das 15: Novato 100%, Duelista 69%, Andarilha 66%, Vigia 65%, Mestre 51%, Campeã 53%. A ordem
  geral se mantém até o Mestre; a Campeã fica empatada com o Mestre porque os **voadores e os rápidos de alcance**
  (Cinzalar 11/12, Velamar 11/12, Aerisca 9/12) vencem a tanque lenta, o contra-ataque de papel que já aparecia na
  rodada de novembro.
- **Abaixo de 20% (todas com 12 lutas):** Cinzalar contra Andarilha (2/12), Vigia (0/12) e Mestre (1/12); Velamar
  contra Andarilha (1/12); Craguil (2/12) e Pirocanto (1/12) contra a Campeã; Fumarel contra o Mestre (2/12, mas
  32% com 80 lutas na tabela principal). O Cinzalar (voador de 225 de Energia) é o caso consistente: perde para o
  artilheiro e para os rápidos, como na matriz IA × IA. É papel da espécie, não do rival; o jogador troca a carta na
  Pasta. Corrigir exigiria mexer na espécie (mudança geral), sem evidência forte com 12 lutas.

## Limites

- O jogador-IA não lê avisos; o Duelista em diante lê os do jogador. Um humano que aprendeu o jogo deve ficar acima
  destes números. Falta playtest com humano, sobretudo na Campeã (aviso × 0,9) e no Mestre no Terraço.
- Carta do jogador sempre "normal" (atributos da espécie). Uma carta no auge (× 1,1) no fim do jogo deixa os
  últimos degraus mais fáceis.
- O kit por degrau é uma hipótese (quantas espécies o jogador escaneou até ali) e usa o botão Sugerir; quem monta
  o deck à mão pode fazer melhor ou pior.
- Outras frentes usavam a máquina ao mesmo tempo; isso muda só o tempo real, não o resultado (simulação com
  `--fixed-fps 60`, determinística).
