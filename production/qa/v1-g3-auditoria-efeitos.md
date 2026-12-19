# Frente G3: auditoria e polimento dos efeitos dos poderes (2026-12-19)

Plano: `production/planos/finalizacao-v1.md`, G3. Folhas de captura (aviso | golpe | impacto, câmera lateral fixa da
`ferramentas/capturar_g3.tscn`) em `production/qa/evidence/`:
- antes, por elemento: `v1-g3-auditoria-antes-<elemento>-<n>.webp`; depois: `v1-g3-auditoria-depois-<elemento>-<n>.webp`;
- antes x depois de 16 poderes: `v1-g3-par-<id>.webp`; resumo por elemento: `v1-g3-resumo-<elemento>.webp`;
- luta real, dois golpes ao mesmo tempo (câmera do jogo): `v1-g3-luta-dupla-*.webp`.

## O que faltava em todos (peças comuns)

- **Disparo sem clarão**: nenhum golpe tinha nada no instante em que sai (boca do projétil, pés de quem avança/salta).
- **Sem identidade do elemento**: a Tempestade (13 poderes) não tinha nada elétrico (só vento, areia e água); fogo,
  água e pedra dependiam só da cor.
- **Impacto de projétil genérico**: quase todos terminavam na mesma bolha translúcida em volta do alvo.
- **Sem marca no chão** em 39 dos 54; as que existiam podiam ficar por cima do aviso do golpe seguinte.
- **Algumas peças tapavam o lutador** (cúpula do Pulso de Carvão e do Queda Meteora).

## Ordem do mais fraco ao mais forte (estado de antes) e nota

| # | Poder (elemento/arquétipo) | Antes | Depois |
|---|---|---|---|
| 1 | Muralha em Marcha (pedra/investida) | impacto quase invisível, placas voavam para longe | placas dos lados tombam em volta do alvo, onda de poeira, pedras |
| 2 | Passo de Duna (pedra/investida) | poeira mínima | onda baixa de areia, jato de areia, poeira que assenta |
| 3 | Cinza Agulha (brasa/projétil) | bolha genérica | agulha cravada em brasa, estalo laranja, cinza |
| 4 | Centelha Lance (brasa/projétil) | bolha minúscula | estrela de faísca, aro de fogo, fagulhas em leque, rastro mais largo |
| 5 | Lança de Vidro (pedra/projétil) | "puf" branco | brilho, cacos de vidro voando, pó de cristal |
| 6 | Jato Laminar (maré/projétil) | respingo pequeno | coroa d'água para trás e lençol que atravessa o alvo |
| 7 | Estilhaço Basáltico (pedra/projétil) | igual à Lasca Veloz | blocos de basalto, faíscas de lava, poeira |
| 8 | Lasca Veloz (pedra/projétil) | mesma peça do Estilhaço | peça própria: a lasca se crava no chão aos pés do alvo |
| 9 | Garra Cinzenta (brasa/investida) | rasgos deitados atrás do alvo | três rasgos em pé, de frente, borda em brasa |
| 10 | Agulha de Siroco (tempestade/projétil) | lâmina deitada some de lado | lâmina gira no voo, corte em X |
| 11 | Dardo de Siroco (tempestade/projétil) | corte fino | corte em X e mini redemoinho de areia |
| 12 | Aríete de Espuma (maré/investida) | bolha branca | coroa de espuma, onda baixa, bolhas |
| 13 | Pulso de Carvão (brasa/área) | cúpula opaca tapava os dois | cúpula vazada, carvões rolando, fogo na borda |
| 14 | Salto Miragem (tempestade/salto) | dois anéis fracos | anéis que sobem tremendo, brilhos |
| 15 | Poço Seco (pedra/área) | disco marrom | pedras da borda escorregam para dentro |
| 16 | Investida da Fornalha (brasa/investida) | esfera laranja | labareda que atravessa o alvo, cones nos pés |
| 17 | Rasante (tempestade/investida) | espiral branca | anel de vento que passa pelo alvo, areia varrida, raios |
| 18 | Pena Cadente (tempestade/projétil) | anéis finos | + camada da Tempestade |
| 19 | Duna Rolante (pedra/investida) | esfera de areia | + camada da Pedra |
| 20 | Queda Meteora (brasa/salto) | cúpula laranja cobria o alvo | cratera de borda acesa, rochas em brasa, clarão curto |
| 21 | Borrifo em Leque (tempestade/área) | leque chapado | + raios, estalo, parede de vento até a borda |
| 22 | Concha Ecoante (tempestade/área) | disco rosa | + raios, estalo, parede de vento |
| 23 | Feixe Refratado (tempestade/projétil) | traços finos | + raios e estalo |
| 24-30 | Rajada de Fagulhas, Estrofe Ardente, Corte de Corrente, Pérola Guia, Seixo Retorno, Passo de Vendaval, Miragem Cortante | peça própria boa, impacto pequeno | + camada do elemento e marca |
| 31-43 | Risco Incandescente, Frente Arenosa, Arco Cinéreo, Onda Reversa, Maré Baixa, Gota Ressonante, Círculo de Nácar, Coro de Brasas, Areia Movediça, Chuva de Seixos, Colapso Raso, Abalo de Placas, Anel Prismático | bons; Tempestade sem eletricidade | + camada do elemento (fogo/água/poeira na borda da área grande, o meio fica livre) |
| 44-54 | Bote na Fumaça, Martelo Orbital, Avanço do Monólito, Mergulho em Brasa, Âncora Viva, Mergulho Abissal, Pilar Erguido, Prisma Fincado, Punho de Magma, Reflexo Solar, Erupção Contida | fortes | só a camada comum (disparo, elemento, resto) |

## Peças comuns novas

- `scripts/efeitos/assinatura_elemento.gd` (`AssinaturaElemento`): disparo (clarão, anel e sopro do elemento na boca
  ou nos pés), impacto do elemento (Brasa: línguas de fogo, faíscas, fumaça, brasas soltas; Maré: coroa, anel d'água
  e ondinha, gotas, pingos; Pedra: lascas, seixos, poeira que assenta, onda de poeira; Tempestade: arco elétrico que
  pisca, estalo, anel e parede de vento, estática), marca do elemento no chão (queimado, molhado, rachaduras,
  elétrico) leve e curta. Na área grande o fogo, a água e as pedras saem na borda: desenham o alcance e não tapam o
  meio. Teto de 40 partículas por acerto, dentro do orçamento de 150.
- Marca no chão desenhada **antes** do aviso (`render_priority` -1): nunca esconde o aviso do golpe seguinte.
- O estalo branco da Tempestade segue o ajuste "Tremor e flash" (some em 0).
- Carga do golpe com a partícula do elemento (brasas, gotas, seixos, faíscas convergindo).

## Antes x depois (16 + 2) e leitura crítica

Pares em `v1-g3-par-<id>.webp` (o "antes" foi capturado numa cópia do projeto com os arquivos da G3 do HEAD, mesmos
modelos e mesma distância; só os efeitos mudam):
- Brasa: Centelha Lance (projétil), Garra Cinzenta (investida), Pulso de Carvão (área), Queda Meteora (salto), Cinza Agulha.
- Maré: Jato Laminar (projétil), Aríete de Espuma (investida), Gota Ressonante (área), Mergulho Abissal (salto).
- Pedra: Lasca Veloz (projétil), Muralha em Marcha (investida), Poço Seco (área), Bote na Fumaça (salto).
- Tempestade: Agulha de Siroco (projétil), Rasante (investida), Areia Movediça (área), Miragem Cortante (salto), Dardo de Siroco.

Claramente melhores: Pulso de Carvão, Queda Meteora (o alvo volta a aparecer), Centelha Lance, Cinza Agulha, Areia
Movediça e Miragem Cortante (raios), Poço Seco, Dardo e Agulha de Siroco, Garra Cinzenta. Melhora pequena na câmera
lateral: Jato Laminar, Mergulho Abissal, Bote na Fumaça, Muralha em Marcha, Rasante (peças próprias já fortes ou
golpe escondido atrás do corpo do alvo). Luta real com dois golpes (`v1-g3-luta-dupla-*`): avisos continuam legíveis;
a marca no chão fica atrás do aviso seguinte.

## Desempenho

`ferramentas/medir_desempenho.tscn -- --so=luta_central_da_rede --rep=2` (IA x IA, semente 7), mesma máquina, mesma hora:
antes (cópia com os efeitos do HEAD) **275** draw calls médios, 3,02 ms; depois **284** draw calls (+3,3%), 3,07 ms
(ruído). Partículas por acerto continuam abaixo de 150 (teste `test_impacto_fica_no_orcamento_de_particulas`).
