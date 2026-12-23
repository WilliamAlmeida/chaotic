# Bestiário e habilidades de Teralume

> Documento de conteúdo (não é GDD de sistema). As tabelas saem dos dados em `prototipo/dados/monstros/` e
> `prototipo/dados/poderes/`, conferidos em 2026-11-22. Os dados mandam: se uma tabela daqui divergir do
> `.tres`, corrija o documento. As regras do sistema estão em `design/gdd/poderes-assinatura.md`,
> `dados-de-cartas.md`, `ia-de-criatura.md` e `tempo-e-clima.md`.

## Situação

- **15 espécies**, todas com atributos, passiva, modelo de primitivas, **2 habilidades inatas**, períodos e climas
  favoritos e temperamento. Até 2026-11-22 só o Fumarel e o Craguil tinham habilidades inatas; as outras 13 ganharam
  neste dia (26 habilidades novas).
- **54 habilidades** no catálogo: 30 habilidades inatas (2 por espécie) e 24 cartas comuns da Rede (os 24 ataques do
  protótipo, sem dono). Isso fecha a pergunta em aberto do `poderes-assinatura.md`: as habilidades inatas são habilidades
  **novas**, e as 24 antigas ficam como cartas comuns.
- **No mundo**, as 15 espécies aparecem em Teralume, cada uma na região da sua facção (28 criaturas; ver
  `mundo-de-teralume.md`). Todas também podem ser testadas na Sala de Treino (luta) e, soltas no mundo, na ferramenta de teste `sala_criatura.tscn`.

## Como ler uma habilidade inata

- **1ª habilidade inata** fica no E / LT; a **2ª** no F / L3, com recarga ×1,5 (`poderes-assinatura.md`, regra 9).
- **Recarga** na tabela = recarga base (×1,5 na 2ª), **antes** do desconto da Mente (`recarga_poder`).
- **Dano** = base + bônus do elemento (só se a criatura tem o elemento) + bônus do Cenário.
- **Custo** vale quando a habilidade entra no deck de **outra** espécie (orçamento 20).
- A coluna **Chave no mundo** (2026-12-20) é a chave do **elemento principal da espécie** (o primeiro de `elementos`):
  é o que a habilidade aplica no mundo quando a criatura a usa, e o que o scan da espécie ensina ao explorador
  (`travessia-e-bloqueios.md`). Antes cada habilidade tinha um efeito de terreno e um de movimento próprios; saíram.

## Clã das Cinzas

| Espécie | Papel | Elementos | AGI | FOR | MEN | COR | Vida | Temperamento | Período | Clima |
|---|---|---|---|---|---|---|---|---|---|---|
| **Braseonte** | Tanque ofensivo | Brasa, Pedra | 38 | 88 | 42 | 78 | 320 | Territorial | dia, entardecer | calor |
| **Cindravil** | Rápido | Brasa, Tempestade | 92 | 48 | 40 | 72 | 265 | Arisca | dia | calor, vento |
| **Cinzalar** (voa) | Voador de mergulho | Brasa, Tempestade | 76 | 60 | 50 | 70 | 225 | Arisca | amanhecer | vento, calor |
| **Fumarel** | Caçador | Brasa, Pedra | 82 | 70 | 44 | 78 | 275 | Territorial | noite | limpo, névoa |
| **Pirocanto** | Mago ofensivo | Brasa, Tempestade | 52 | 38 | 94 | 76 | 275 | Curiosa | entardecer | calor, limpo |

### Braseonte

Anda devagar, aguenta e arremessa quem chega perto. **Passiva, Crosta Térmica:** O primeiro dano recebido após quatro segundos sem sofrer ataques é reduzido em 35%.

| Tecla | Habilidade inata | Tipo | Dano | Recarga | Custo | Forma | Condição | Chave no mundo (2026-12-20) |
|---|---|---|---|---|---|---|---|---|
| E | **Punho de Magma** | Investida | 18 (+5 Brasa) | 7 s | 4 | 11 m a 18 m/s; persegue 60°/s até 10 m; aviso de 0,6 s; empurrão 4; atordoa 0,3 s | — | Queimar |
| F | **Erupção Contida** | Área | 18 (+5 Brasa) | 13,5 s | 4 | raio 5,3 m; em volta de si; aviso de 0,7 s; empurrão 3 | se sua Força for 80 ou mais: atordoa 0,8 s | Queimar |

### Cindravil

Corre em volta do alvo e castiga de longe; frágil se for pego. **Passiva, Rastro Quente:** Após realizar uma esquiva, sua próxima carta de projétil recarrega 20% mais rápido.

| Tecla | Habilidade inata | Tipo | Dano | Recarga | Custo | Forma | Condição | Chave no mundo (2026-12-20) |
|---|---|---|---|---|---|---|---|---|
| E | **Rajada de Fagulhas** | Projétil | 7 (+4 Brasa) | 7 s | 2 | 30 m/s; persegue 90°/s até 14 m | — | Queimar |
| F | **Risco Incandescente** | Investida | 9 (+4 Tempestade) | 12 s | 2 | 12 m a 28 m/s | se sua Agilidade superar a do alvo: +3 de dano | Queimar |

### Cinzalar

Paira, desce em cima do alvo e volta para o alto. **Passiva, Mergulho Ígneo:** Voa. Ao descer do alto, sua próxima investida ou salto causa +6 de dano.

| Tecla | Habilidade inata | Tipo | Dano | Recarga | Custo | Forma | Condição | Chave no mundo (2026-12-20) |
|---|---|---|---|---|---|---|---|---|
| E | **Mergulho em Brasa** | Salto | 7 (+5 Brasa) | 11 s | 3 | raio 3,3 m na queda; atordoa 0,3 s | — | Queimar |
| F | **Pena Cadente** | Projétil | 4 (+4 Tempestade) | 12 s | 2 | 26 m/s; persegue 100°/s até 12 m | se a Agilidade do alvo for menor que 60: +2 de dano | Queimar |

### Fumarel

Some na fumaça e volta com investida e bote. **Passiva, Instinto de Caça:** Após esquivar, o próximo golpe básico ou investida causa +8 de dano.

| Tecla | Habilidade inata | Tipo | Dano | Recarga | Custo | Forma | Condição | Chave no mundo (2026-12-20) |
|---|---|---|---|---|---|---|---|---|
| E | **Garra Cinzenta** | Investida | 12 (+4 Brasa) | 6 s | 2 | 14 m a 24 m/s; persegue 120°/s até 12 m | — | Queimar |
| F | **Bote na Fumaça** | Salto | 13 (+5 Pedra) | 13,5 s | 3 | raio 3,5 m na queda; atordoa 0,8 s | — | Queimar |

### Pirocanto

Golpes lentos que perseguem; recarrega rápido pela Mente alta. **Passiva, Refrão Ígneo:** Após usar um Cântico, o próximo ataque com bônus de Brasa recebe 20% de dano elemental adicional.

| Tecla | Habilidade inata | Tipo | Dano | Recarga | Custo | Forma | Condição | Chave no mundo (2026-12-20) |
|---|---|---|---|---|---|---|---|---|
| E | **Estrofe Ardente** | Projétil | 11 (+5 Brasa) | 6 s | 3 | 14 m/s; persegue 200°/s até 18 m | — | Queimar |
| F | **Coro de Brasas** | Área | 12 (+4 Tempestade) | 15 s | 3 | raio 4,8 m; lançada a 12 m; aviso de 1 s; atordoa 0,6 s | se sua Mente for 85 ou mais: +6 de dano | Queimar |

## Marés

| Espécie | Papel | Elementos | AGI | FOR | MEN | COR | Vida | Temperamento | Período | Queimar |
|---|---|---|---|---|---|---|---|---|---|---|
| **Abissarca** | Tanque de controle | Maré, Pedra | 35 | 86 | 58 | 82 | 318 | Territorial | noite | Queimar |
| **Nacarim** | Mago de sustentação | Maré, Tempestade | 50 | 36 | 96 | 72 | 272 | Arisca | noite | Queimar |
| **Velamar** | Híbrido móvel | Maré, Tempestade | 84 | 55 | 63 | 68 | 245 | Curiosa | noite, amanhecer | Queimar |

### Abissarca

Lento; cada golpe atordoa ou joga o alvo para longe. **Passiva, Lastro Abissal:** Efeitos de empurrão sofridos têm sua distância reduzida pela metade.

| Tecla | Habilidade inata | Tipo | Dano | Recarga | Custo | Forma | Condição | Chave no mundo (2026-12-20) |
|---|---|---|---|---|---|---|---|---|
| E | **Âncora Viva** | Salto | 19 (+5 Maré) | 9 s | 4 | raio 5,3 m na queda; aviso de 0,4 s; atordoa 1 s | — | Molhar |
| F | **Maré Baixa** | Área | 15 (+4 Pedra) | 10,5 s | 3 | raio 5,7 m; em volta de si; empurrão 5 | — | Molhar |

### Nacarim

Projétil que persegue e cura; fraco no corpo a corpo. **Passiva, Memória das Ondas:** Sempre que recupera Vida, reduz ligeiramente a recarga da carta há mais tempo indisponível.

| Tecla | Habilidade inata | Tipo | Dano | Recarga | Custo | Forma | Condição | Chave no mundo (2026-12-20) |
|---|---|---|---|---|---|---|---|---|
| E | **Pérola Guia** | Projétil | 6 (+5 Maré) | 9 s | 2 | 16 m/s; persegue 220°/s até 20 m | se sua Mente for 80 ou mais: cura 5 | Molhar |
| F | **Concha Ecoante** | Área | 9 (+4 Tempestade) | 15 s | 3 | raio 4,4 m; lançada a 10 m | se sua Mente superar a do alvo: atordoa 0,7 s | Molhar |

### Velamar

Entra, corta e empurra para sair; não domina nenhum atributo. **Passiva, Corrente Lateral:** Mover-se continuamente por dois segundos aumenta temporariamente sua eficiência de esquiva.

| Tecla | Habilidade inata | Tipo | Dano | Recarga | Custo | Forma | Condição | Chave no mundo (2026-12-20) |
|---|---|---|---|---|---|---|---|---|
| E | **Corte de Corrente** | Investida | 6 (+4 Maré) | 9 s | 2 | 13 m a 26 m/s; persegue 90°/s até 10 m | — | Molhar |
| F | **Borrifo em Leque** | Área | 6 (+4 Tempestade) | 13,5 s | 2 | raio 4 m; lançada a 6 m; empurrão 4 | — | Molhar |

## Rocha

| Espécie | Papel | Elementos | AGI | FOR | MEN | COR | Vida | Temperamento | Período | Molhar |
|---|---|---|---|---|---|---|---|---|---|---|
| **Craguil** | Híbrido agressivo | Pedra, Brasa | 78 | 68 | 52 | 64 | 275 | Curiosa | dia | Molhar |
| **Prismolito** | Mago híbrido | Pedra, Tempestade | 44 | 50 | 92 | 72 | 270 | Curiosa | amanhecer, entardecer | Molhar |
| **Talhuno** | Tanque pesado | Pedra | 32 | 94 | 46 | 80 | 320 | Territorial | dia | Molhar |

### Craguil

Lasca que persegue e abalo no chão à distância. **Passiva, Impulso de Lasca:** Após acertar uma investida, ganha velocidade de movimento por dois segundos.

| Tecla | Habilidade inata | Tipo | Dano | Recarga | Custo | Forma | Condição | Chave no mundo (2026-12-20) |
|---|---|---|---|---|---|---|---|---|
| E | **Lasca Veloz** | Projétil | 8 (+4 Pedra) | 9 s | 2 | 24 m/s; persegue 120°/s até 12 m | — | Quebrar |
| F | **Abalo de Placas** | Área | 9 (+5 Pedra) | 13,5 s | 3 | raio 4,4 m; lançada a 8 m | — | Quebrar |

### Prismolito

Tiro reto muito veloz e armadilha que atordoa alvo de Mente baixa. **Passiva, Refração Tática:** O primeiro ataque elemental após cada Cântico tem sua condição facilitada.

| Tecla | Habilidade inata | Tipo | Dano | Recarga | Custo | Forma | Condição | Chave no mundo (2026-12-20) |
|---|---|---|---|---|---|---|---|---|
| E | **Feixe Refratado** | Projétil | 9 (+5 Tempestade) | 7 s | 3 | 34 m/s | se sua Mente for 80 ou mais: +5 de dano | Quebrar |
| F | **Prisma Fincado** | Área | 13 (+5 Pedra) | 13,5 s | 3 | raio 4 m; lançada a 11 m | se a Mente do alvo for menor que 60: atordoa 1 s | Quebrar |

### Talhuno

O mais forte e o mais lento; empurrão máximo. **Passiva, Núcleo Pesado:** Enquanto estiver no chão e sem saltar, recebe 15% menos dano de investidas.

| Tecla | Habilidade inata | Tipo | Dano | Recarga | Custo | Forma | Condição | Chave no mundo (2026-12-20) |
|---|---|---|---|---|---|---|---|---|
| E | **Avanço do Monólito** | Investida | 16 (+6 Pedra) | 9 s | 4 | 12 m a 16 m/s; persegue 70°/s até 10 m; aviso de 0,6 s; empurrão 8 | — | Quebrar |
| F | **Pilar Erguido** | Área | 14 (+5 Pedra) | 13,5 s | 3 | raio 4,6 m; lançada a 9 m; atordoa 0,9 s | — | Quebrar |

## Areia

| Espécie | Papel | Elementos | AGI | FOR | MEN | COR | Vida | Temperamento | Período | Quebrar |
|---|---|---|---|---|---|---|---|---|---|---|
| **Aerisca** (voa) | Voador de alcance | Tempestade, Pedra | 86 | 44 | 62 | 64 | 250 | Arisca | amanhecer | Quebrar |
| **Dunamonte** | Tanque híbrido | Pedra, Tempestade | 40 | 82 | 60 | 76 | 310 | Territorial | entardecer | Quebrar |
| **Miralume** | Mago móvel | Tempestade, Brasa | 72 | 38 | 90 | 70 | 250 | Curiosa | dia | Quebrar |
| **Sirocal** | Rápido de alcance | Tempestade, Pedra | 94 | 42 | 58 | 66 | 242 | Arisca | dia | Quebrar |

### Aerisca

Rasante longo e chuva de pedras de longe. **Passiva, Vantagem de Altura:** Voa. No alto (Espaço), seus projéteis causam +20% de dano.

| Tecla | Habilidade inata | Tipo | Dano | Recarga | Custo | Forma | Condição | Chave no mundo (2026-12-20) |
|---|---|---|---|---|---|---|---|---|
| E | **Rasante** | Investida | 9 (+4 Tempestade) | 6 s | 2 | 15 m a 28 m/s; persegue 80°/s até 12 m | — | Soprar |
| F | **Chuva de Seixos** | Área | 11 (+4 Pedra) | 15 s | 3 | raio 5,3 m; lançada a 13 m; aviso de 0,9 s | — | Soprar |

### Dunamonte

Rola por cima do alvo e prende na areia. **Passiva, Corpo de Duna:** Ao resistir a um empurrão, reduz parcialmente a recarga de uma carta de investida.

| Tecla | Habilidade inata | Tipo | Dano | Recarga | Custo | Forma | Condição | Chave no mundo (2026-12-20) |
|---|---|---|---|---|---|---|---|---|
| E | **Duna Rolante** | Investida | 16 (+5 Pedra) | 7 s | 3 | 11 m a 15 m/s; persegue 70°/s até 9 m; empurrão 6 | — | Quebrar |
| F | **Areia Movediça** | Área | 12 (+4 Tempestade) | 12 s | 3 | raio 5,3 m; lançada a 9 m; aviso de 1 s; atordoa 1,2 s | — | Quebrar |

### Miralume

Salta por cima e atira um reflexo que persegue. **Passiva, Duplo Horizonte:** Após executar um salto, deixa brevemente uma imagem residual que dificulta a leitura de sua direção real.

| Tecla | Habilidade inata | Tipo | Dano | Recarga | Custo | Forma | Condição | Chave no mundo (2026-12-20) |
|---|---|---|---|---|---|---|---|---|
| E | **Miragem Cortante** | Salto | 12 (+5 Tempestade) | 8 s | 3 | raio 4,4 m na queda | se sua Mente superar a do alvo: +6 de dano | Soprar |
| F | **Reflexo Solar** | Projétil | 10 (+5 Brasa) | 10,5 s | 3 | 22 m/s; persegue 140°/s até 14 m | — | Soprar |

### Sirocal

O mais ágil e o mais frágil; vive de acertar e fugir. **Passiva, Passo sem Rastro:** Depois de permanecer em velocidade máxima por dois segundos, seu próximo ataque sofre menos interrupção.

| Tecla | Habilidade inata | Tipo | Dano | Recarga | Custo | Forma | Condição | Chave no mundo (2026-12-20) |
|---|---|---|---|---|---|---|---|---|
| E | **Dardo de Siroco** | Projétil | 7 (+4 Tempestade) | 6 s | 2 | 38 m/s; persegue 60°/s até 10 m | — | Soprar |
| F | **Passo de Vendaval** | Investida | 10 (+3 Pedra) | 10,5 s | 2 | 16 m a 30 m/s | se sua Agilidade superar a do alvo: arremessa o alvo | Soprar |

## Cartas comuns da Rede

Sem espécie dona. As três de custo 0 são o kit inicial; as outras ainda não têm forma de entrar na coleção
(ver Perguntas em aberto).

| Habilidade | Tipo | Dano | Custo | Forma | Condição |
|---|---|---|---|---|---|
| Cinza Agulha | Projétil | 5 (+2 Brasa) | 0 | 34 m/s; persegue 170°/s até 14 m | se a Agilidade do alvo for menor que 55: +3 de dano |
| Gota Ressonante | Área | 8 (+3 Maré) | 0 | raio 3,1 m; lançada a 12 m; aviso de 0,7 s | se sua Mente for 50 ou mais: alvo perde 1 carga de Cântico |
| Talho de Seixo | Investida | 7 (+2 Pedra) | 0 | investida padrão; persegue 90°/s até 10 m; empurrão 4 | se sua Mente for 50 ou mais: alvo perde 1 carga de Cântico |
| Agulha de Siroco | Projétil | 5 (+4 Tempestade) | 1 | 30 m/s; persegue 60°/s até 10 m | se sua Agilidade for 65 ou mais: +3 de dano |
| Centelha Lance | Projétil | 5 (+4 Brasa) | 1 | 24 m/s; persegue 60°/s até 10 m | se sua Agilidade for 65 ou mais: +3 de dano |
| Estilhaço Basáltico | Projétil | 6 (+4 Pedra) | 1 | 21 m/s; persegue 60°/s até 10 m | — |
| Jato Laminar | Projétil | 6 (+4 Maré) | 1 | 25 m/s; persegue 60°/s até 10 m | — |
| Passo de Duna | Investida | 6 (+3 Pedra) (+3 Tempestade) | 1 | investida padrão | se sua Agilidade superar a do alvo: alvo perde 1 carga de Cântico |
| Anel Prismático | Área | 7 (+4 Pedra) (+3 Tempestade) | 2 | raio 4,2 m; em volta de si | se sua Mente for 55 ou mais: cura 10 |
| Arco Cinéreo | Área | 7 (+5 Brasa) | 2 | raio 4 m; em volta de si | — |
| Aríete de Espuma | Investida | 8 (+5 Maré) | 2 | investida padrão | se sua Força superar a do alvo: cura 8 |
| Muralha em Marcha | Investida | 8 (+5 Pedra) | 2 | investida padrão | se sua Força superar a do alvo: arremessa o alvo |
| Onda Reversa | Área | 6 (+5 Maré) | 2 | raio 4,8 m; em volta de si | se sua Mente for 55 ou mais: arremessa o alvo |
| Poço Seco | Área | 7 (+4 Pedra) | 2 | raio 4,4 m; em volta de si | se a Mente do alvo for menor que 55: alvo perde 1 carga de Cântico |
| Pulso de Carvão | Área | 6 (+5 Brasa) | 2 | raio 4,4 m; em volta de si | se sua Mente for 55 ou mais: alvo perde 1 carga de Cântico |
| Colapso Raso | Área | 9 (+6 Pedra) | 3 | raio 4,6 m; em volta de si | se a Agilidade do alvo for menor que 55: atordoa 1 s |
| Círculo de Nácar | Área | 8 (+6 Maré) | 3 | raio 5,3 m; em volta de si | se sua Coragem for 60 ou mais: cura 14 |
| Frente Arenosa | Área | 8 (+6 Tempestade) | 3 | raio 5,5 m; em volta de si | se a Agilidade do alvo for menor que 60: atordoa 1 s |
| Investida da Fornalha | Investida | 10 (+6 Brasa) | 3 | investida padrão | se sua Força superar a do alvo: arremessa o alvo |
| Salto Miragem | Salto | 9 (+6 Tempestade) | 3 | raio 2 m na queda | se sua Agilidade for 70 ou mais: +5 de dano |
| Lança de Vidro | Projétil | 11 (+7 Pedra) | 4 | 26 m/s; persegue 60°/s até 10 m | se sua Mente for 65 ou mais: +6 de dano |
| Martelo Orbital | Salto | 13 (+7 Pedra) | 4 | raio 3,1 m na queda | se sua Força superar a do alvo: +5 de dano |
| Mergulho Abissal | Salto | 12 (+8 Maré) | 4 | raio 2,9 m na queda | se a Coragem do alvo for menor que 60: atordoa 1 s |
| Queda Meteora | Salto | 12 (+8 Brasa) | 4 | raio 2,6 m na queda | se sua Coragem for 60 ou mais: atordoa 1 s |

## Escada de NPCs e habilidades inatas

`NpcDados.assinaturas_max` diz quantas habilidades inatas da criatura o NPC usa: **Novato 0, Duelista 1, Mestre 2**.
O Novato luta com um Cindravil e continua só com as cartas do deck, como no playtest do Marco A: as habilidades inatas
novas do Cindravil não deixaram a luta mais difícil. Na Sala de Treino a IA usa as duas, para dar para testar.

## Critérios usados nos números

- **Os números passaram pelo simulador** `prototipo/ferramentas/simular_balanco.tscn` (2026-11-22): lutas IA x IA
  com o código real da luta, cada espécie contra cada outra nos dois lados, 4 sementes por lado (840 lutas), deck
  sugerido, sem equipamento nem Cântico, no Santuário. Meta: toda espécie entre 40% e 60% de vitória. O
  método, as taxas antes e depois e cada mudança estão em `production/qa/balanceamento-2026-11-22.md`.
- Faixas finais das 30 habilidades inatas: dano base 4 a 19, bônus de elemento 3 a 6, recarga base 6 a 11 s, custo 2 a 4.
- Rápidos (Agilidade 84+): dano menor, recarga curta, golpe veloz ou que persegue pouco.
- Tanques (Força 82+): dano alto, aviso mais longo (dá para esquivar), empurrão ou atordoamento. No simulador os
  tanques perdiam quase tudo para os rápidos; as habilidades inatas deles ganharam dano, alcance e um pouco de perseguição.
- Magos (Mente 90+): condição ligada à Mente e projéteis lentos que perseguem muito.
- Cada espécie tem dois arquétipos diferentes, e os bônus de elemento batem com os elementos dela.
- IA contra IA não é jogador contra IA: o ajuste fino ainda pede playtest na Sala de Treino.

## Perguntas em aberto

| Pergunta | Dono | Resolver até |
|---|---|---|
| Como as 21 cartas comuns (fora o kit) entram na coleção? Proposta: prêmio da escada de NPCs (o NPC vencido entrega 2 cartas do deck dele). | William | Antes do Marco B |
| ~~Em que região cada espécie aparece?~~ **Resolvida em 2026-11-22**: cada espécie mora na região da sua facção em Teralume (`mundo-de-teralume.md`). | William + level design | Feito |
| Fumarel e Craguil usam os climas `seco` e `nublado`, que não existem no `tempo-e-clima.md` (limpo, chuva, névoa, vento, calor). Trocar quando o relógio do mundo entrar. | Claude | Marco B |
| ~~Os efeitos de terreno e movimento da tabela valem como plano?~~ **Substituído em 2026-12-20**: a chave vem do elemento da espécie (coluna "Chave no mundo") | — | — |
| O visual de cada habilidade inata ainda é o do arquétipo com a cor do elemento. Cada uma merece efeito próprio? | William | Vertical Slice |
