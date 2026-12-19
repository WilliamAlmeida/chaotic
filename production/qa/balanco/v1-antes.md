# Equilíbrio da escada v1: ANTES (2026-12-19)

Frente F6 do plano `production/planos/finalizacao-v1.md`. Medição da escada de 6 rivais como a F1 entregou
(`dados/npcs/` sem nenhum ajuste da F6). O DEPOIS está em `v1-depois.md`.

## Como foi medido

- **Simulador:** `prototipo/ferramentas/simular_balanco.tscn`, modo `--npc` (a luta real, `cenas/batalha.tscn`, com
  `Pasta.montar_config`: Cenário sorteado entre o Santuário do jogador e o do rival; IA do rival com o perfil dele).
- **Jogador-IA:** IA padrão sem NPC (sem erro de propósito, pensar 0,6–1,3 s, esquiva × 1, **não lê avisos**),
  carta "normal" da espécie (atributos da espécie), Broquel de Cinza (1º equipamento do kit), sem Cântico.
  Um humano que aprendeu o jogo lê os avisos e ganha mais: a meta é para esta IA.
- **Espécies do jogador:** Fumarel (a do Marco A), Sirocal e Talhuno (as mesmas da conferência da F1).
- **Kit por degrau (`--kit=escada`, novo):** o jogador chega a cada rival com o que é razoável ter naquele ponto.
  Degrau 1 = kit da Rede puro (Talho de Seixo, Cinza Agulha, Gota Ressonante). Do 2 ao 6 = kit da Rede +
  as assinaturas das espécies já escaneadas (3, 6, 9, 12 e 15 espécies: primeiro a região da própria espécie,
  depois as outras na ordem do mapa), com o deck montado pelo botão **Sugerir** (`Pasta.sugerir`, orçamento 20).
  O degrau 6 é o Acervo cheio. Os decks de cada degrau estão nos `v1-antes_<espécie>.md`.
- **Amostra:** 40 lutas (melhor de 3) por confronto espécie × rival, sementes 1..40 da semente-base 1;
  120 por rival. Determinístico (ADR-0005).
- **Margem:** entre parênteses, o intervalo de 95% (Wilson). Por confronto, ±15 pontos perto de 50%; por rival
  (média das 3 espécies), cerca de ±9.

```
godot --headless --fixed-fps 60 --path prototipo res://ferramentas/simular_balanco.tscn -- \
  --npc=novato,duelista,andarilha,vigia,mestre,campeao --sementes=40 --kit=escada --jogador=<espécie> \
  --processos=3 --rotulo=v1-antes_<espécie>
```

## Taxa de vitória do jogador-IA (antes)

| Rival | Fumarel | Sirocal | Talhuno | Média | Meta | Na meta? |
|---|---|---|---|---|---|---|
| novato | 100% (40/40; 91–100) | 100% (40/40; 91–100) | 100% (40/40; 91–100) | **100%** (97–100) | 90–100% | sim |
| duelista | 75% (30/40; 60–86) | 88% (35/40; 74–95) | 95% (38/40; 83–99) | **86%** (78–91) | 70–85% | não |
| andarilha | 35% (14/40; 22–50) | 90% (36/40; 77–96) | 88% (35/40; 74–95) | **71%** (62–78) | 60–75% | sim |
| vigia | 40% (16/40; 26–55) | 88% (35/40; 74–95) | 35% (14/40; 22–50) | **54%** (45–63) | 50–65% | sim |
| mestre | 20% (8/40; 10–35) | 28% (11/40; 16–43) | 48% (19/40; 33–63) | **32%** (24–40) | 40–55% | não |
| campeao | 32% (13/40; 20–48) | 12% (5/40; 5–26) | 28% (11/40; 16–43) | **24%** (17–33) | 30–45% | não |

Ordem média monótona (cada rival mais difícil que o anterior): sim. Menor confronto: (12.5, 'campeao', 'sirocal')

Fora da meta: **Duelista** fácil demais (86%), **Mestre** (32%) e **Campeã** (24%) difíceis demais; três
confrontos no limite do muro: Campeã × Sirocal 12%, Mestre × Fumarel 20%, Andarilha × Fumarel 35% (5% nas Dunas).
O Mestre no Terraço das Marés quase não perde (6% a 16% para o jogador).

## Por Cenário sorteado

| Rival | Espécie | Cenário | Lutas | Taxa |
|---|---|---|---|---|
| novato | fumarel | caldeira_rubra | 18 | 100% |
| novato | fumarel | central_da_rede | 22 | 100% |
| novato | sirocal | caldeira_rubra | 18 | 100% |
| novato | sirocal | central_da_rede | 22 | 100% |
| novato | talhuno | caldeira_rubra | 19 | 100% |
| novato | talhuno | central_da_rede | 21 | 100% |
| duelista | fumarel | central_da_rede | 21 | 90% |
| duelista | fumarel | pedreira_viva | 19 | 58% |
| duelista | sirocal | central_da_rede | 19 | 100% |
| duelista | sirocal | pedreira_viva | 21 | 76% |
| duelista | talhuno | central_da_rede | 26 | 100% |
| duelista | talhuno | pedreira_viva | 14 | 86% |
| andarilha | fumarel | central_da_rede | 19 | 68% |
| andarilha | fumarel | dunas_vidro | 21 | 5% |
| andarilha | sirocal | central_da_rede | 21 | 100% |
| andarilha | sirocal | dunas_vidro | 19 | 79% |
| andarilha | talhuno | central_da_rede | 27 | 100% |
| andarilha | talhuno | dunas_vidro | 13 | 62% |
| vigia | fumarel | central_da_rede | 40 | 40% |
| vigia | sirocal | central_da_rede | 40 | 88% |
| vigia | talhuno | central_da_rede | 40 | 35% |
| mestre | fumarel | central_da_rede | 17 | 35% |
| mestre | fumarel | terraco_mares | 23 | 9% |
| mestre | sirocal | central_da_rede | 23 | 43% |
| mestre | sirocal | terraco_mares | 17 | 6% |
| mestre | talhuno | central_da_rede | 21 | 76% |
| mestre | talhuno | terraco_mares | 19 | 16% |
| campeao | fumarel | central_da_rede | 40 | 32% |
| campeao | sirocal | central_da_rede | 40 | 12% |
| campeao | talhuno | central_da_rede | 40 | 28% |

## Dano por poder (rival e jogador, lutas acima somadas)

Linhas com 3% ou mais do dano de quem usa. "Parte do dano" = fatia do dano total daquele lutador.

| Usuário | Poder | Assin. | Usos | Acerto | Dano/uso | Parte do dano |
|---|---|---|---|---|---|---|
| jogador:fumarel | garra_cinzenta | sim | 2701 | 62% | 13.2 | 25% |
| jogador:fumarel | seixo_retorno |  | 1516 | 66% | 8.8 | 10% |
| jogador:fumarel | bote_na_fumaca | sim | 1520 | 44% | 8.8 | 10% |
| jogador:fumarel | abalo_de_placas |  | 1225 | 59% | 9.5 | 8% |
| jogador:fumarel | cinza_agulha |  | 1556 | 78% | 7.0 | 8% |
| jogador:fumarel | lasca_veloz |  | 1003 | 70% | 10.1 | 7% |
| jogador:fumarel | erupcao_contida |  | 512 | 71% | 17.4 | 6% |
| jogador:fumarel | punho_de_magma |  | 521 | 54% | 15.7 | 6% |
| jogador:fumarel | estrofe_ardente |  | 579 | 66% | 11.6 | 5% |
| jogador:fumarel | avanco_do_monolito |  | 355 | 50% | 14.3 | 4% |
| jogador:sirocal | dardo_de_siroco | sim | 2575 | 78% | 9.4 | 17% |
| jogador:sirocal | passo_de_vendaval | sim | 1989 | 62% | 9.0 | 13% |
| jogador:sirocal | duna_rolante |  | 1153 | 66% | 15.4 | 13% |
| jogador:sirocal | miragem_cortante |  | 1195 | 57% | 12.6 | 11% |
| jogador:sirocal | seixo_retorno |  | 1769 | 72% | 7.3 | 9% |
| jogador:sirocal | areia_movedica |  | 925 | 55% | 9.6 | 6% |
| jogador:sirocal | abalo_de_placas |  | 828 | 67% | 10.0 | 6% |
| jogador:sirocal | bote_na_fumaca |  | 848 | 50% | 9.6 | 6% |
| jogador:sirocal | chuva_de_seixos |  | 610 | 62% | 10.3 | 5% |
| jogador:talhuno | avanco_do_monolito | sim | 2118 | 48% | 11.6 | 17% |
| jogador:talhuno | pilar_erguido | sim | 1526 | 71% | 14.9 | 16% |
| jogador:talhuno | prisma_fincado |  | 1446 | 57% | 11.4 | 12% |
| jogador:talhuno | abalo_de_placas |  | 1390 | 65% | 10.4 | 10% |
| jogador:talhuno | lasca_veloz |  | 1343 | 74% | 10.0 | 10% |
| jogador:talhuno | seixo_retorno |  | 1759 | 66% | 6.8 | 8% |
| jogador:talhuno | basico |  | 961 | 100% | 9.4 | 6% |
| jogador:talhuno | bote_na_fumaca |  | 1044 | 39% | 7.7 | 6% |
| jogador:talhuno | mare_baixa |  | 400 | 76% | 15.7 | 4% |
| npc:andarilha | dardo_de_siroco | sim | 1744 | 75% | 10.1 | 28% |
| npc:andarilha | frente_arenosa |  | 826 | 69% | 11.4 | 15% |
| npc:andarilha | agulha_siroco |  | 860 | 72% | 10.4 | 14% |
| npc:andarilha | rasante |  | 854 | 68% | 10.0 | 13% |
| npc:andarilha | passo_duna |  | 862 | 56% | 8.1 | 11% |
| npc:andarilha | poco_seco |  | 742 | 67% | 8.6 | 10% |
| npc:andarilha | salto_miragem |  | 902 | 22% | 5.2 | 7% |
| npc:campeao | punho_de_magma | sim | 1403 | 51% | 12.0 | 23% |
| npc:campeao | erupcao_contida | sim | 769 | 66% | 16.6 | 18% |
| npc:campeao | basico |  | 874 | 100% | 9.3 | 11% |
| npc:campeao | investida_fornalha |  | 571 | 62% | 10.2 | 8% |
| npc:campeao | lasca_veloz |  | 568 | 76% | 9.9 | 8% |
| npc:campeao | muralha_marcha |  | 561 | 61% | 8.2 | 6% |
| npc:campeao | estilhaco_basaltico |  | 553 | 76% | 8.2 | 6% |
| npc:campeao | martelo_orbital |  | 577 | 31% | 7.6 | 6% |
| npc:campeao | seixo_retorno |  | 564 | 63% | 5.8 | 5% |
| npc:campeao | queda_meteora |  | 577 | 24% | 5.0 | 4% |
| npc:campeao | ariete_espuma |  | 564 | 61% | 5.0 | 4% |
| npc:duelista | lasca_veloz | sim | 1095 | 75% | 11.2 | 21% |
| npc:duelista | lanca_vidro |  | 739 | 74% | 15.9 | 20% |
| npc:duelista | colapso_raso |  | 680 | 75% | 13.4 | 16% |
| npc:duelista | estilhaco_basaltico |  | 707 | 72% | 9.1 | 11% |
| npc:duelista | anel_prismatico |  | 623 | 71% | 9.9 | 11% |
| npc:duelista | muralha_marcha |  | 708 | 53% | 8.1 | 10% |
| npc:duelista | seixo_retorno |  | 730 | 63% | 7.0 | 9% |
| npc:mestre | corte_de_corrente | sim | 1285 | 60% | 7.3 | 13% |
| npc:mestre | circulo_nacar |  | 705 | 76% | 12.8 | 13% |
| npc:mestre | feixe_refratado |  | 716 | 71% | 10.8 | 11% |
| npc:mestre | onda_reversa |  | 687 | 71% | 9.9 | 10% |
| npc:mestre | borrifo_em_leque | sim | 920 | 69% | 7.4 | 10% |
| npc:mestre | mergulho_abissal |  | 737 | 39% | 9.2 | 9% |
| npc:mestre | jato_laminar |  | 699 | 72% | 9.4 | 9% |
| npc:mestre | ariete_espuma |  | 705 | 57% | 8.9 | 9% |
| npc:mestre | gota_ressonante |  | 721 | 62% | 8.5 | 9% |
| npc:mestre | seixo_retorno |  | 697 | 67% | 4.7 | 5% |
| npc:mestre | basico |  | 393 | 100% | 7.3 | 4% |
| npc:novato | centelha_lance |  | 682 | 68% | 8.1 | 35% |
| npc:novato | agulha_siroco |  | 676 | 65% | 6.3 | 27% |
| npc:novato | arco_cinereo |  | 532 | 39% | 5.9 | 20% |
| npc:novato | pulso_carvao |  | 571 | 38% | 5.3 | 19% |
| npc:vigia | feixe_refratado | sim | 1722 | 72% | 14.6 | 34% |
| npc:vigia | lanca_vidro |  | 731 | 74% | 18.8 | 19% |
| npc:vigia | prisma_fincado | sim | 1065 | 61% | 11.7 | 17% |
| npc:vigia | anel_prismatico |  | 582 | 63% | 9.4 | 8% |
| npc:vigia | gota_ressonante |  | 689 | 62% | 5.3 | 5% |
| npc:vigia | seixo_retorno |  | 680 | 58% | 5.1 | 5% |
| npc:vigia | perola_guia |  | 679 | 69% | 4.5 | 4% |
| npc:vigia | onda_reversa |  | 631 | 69% | 4.5 | 4% |
| npc:vigia | pulso_carvao |  | 591 | 63% | 4.1 | 3% |

## Comparação com a conferência da F1

A F1 mediu com 8 lutas por confronto e o deck sugerido do catálogo inteiro (inclui cartas da Rede que o jogador não
consegue juntar, como Lança de Vidro e Martelo Orbital). Aqui são 40 lutas e o kit de cada degrau; a ordem dos
rivais se mantém (Novato fácil, Mestre e Campeã os mais difíceis), mas o Duelista sai bem mais fácil (86% contra
13–100% da F1, que era ruído de 8 lutas).

Arquivos crus: `v1-antes_<espécie>_cru_lutas.csv` (uma linha por luta) e `v1-antes_<espécie>_cru_poderes.csv`
(uso, acerto e dano por poder e por lado, `jogador:<espécie>` e `npc:<id>`).
