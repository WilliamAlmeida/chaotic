# Mundo de Teralume: regiões, climas e criaturas

> Documento de conteúdo (não é GDD de sistema). Define o mapa único que substitui a Região cinza como o lugar
> onde o jogador explora. As regras dos sistemas continuam nos GDDs: `fluxo-de-cenas.md` (Portais e Salão),
> `tempo-e-clima.md` (períodos, climas, índice de momento), `ia-de-criatura.md`, `scan-por-observacao.md` e
> `percepcao-e-furtividade.md`. Onde este documento escolhe um número, a origem é "decisão de conteúdo de
> 2026-11-22".

## Ideia

Um mapa contínuo, sem tela de carregamento entre as partes. No centro fica a **Clareira da Rede**, onde o
jogador chega vindo do Salão. Em volta dela, o **Bosque Sussurrante**; nos quatro lados, uma região para cada
facção. Cada região tem cara, clima, marco visível de longe, um Portal próprio e as suas espécies. O jogador
escolhe para onde ir pelo que quer escanear.

Tamanho: cerca de **360 m de lado** (raio útil de ~170 m). Correndo, o jogador cruza da Clareira até o Portal de
uma região em 20 a 25 s. A borda do mundo é sempre cenário (paredão, mar, penhasco), nunca parede invisível à
vista.

## Mapa

```
                         NORTE
                  Encostas de Cinza
                 (vulcão ao fundo)

   OESTE          Bosque Sussurrante          LESTE
 Colmeia de       ( Clareira da Rede )      Mar de Dunas
   Rocha             no centro             (arco de ossos)
 (espigão de
   cristal)

                          SUL
                   Costa das Marés
                       (farol)
```

- O Bosque ocupa do centro até ~55 m. Cada região de facção ocupa um setor de 90° a partir daí.
- Entre duas regiões há uma **faixa de transição de ~15 m**: o chão mistura as cores e os enfeites das duas.
- Cada região tem um **marco alto**, visível da Clareira, para o jogador se orientar sem mapa.

## Regiões

| Região | Lado | Facção | Marco | Chão e relevo | Elementos de cenário | Clima de sempre (etapa 1) |
|---|---|---|---|---|---|---|
| **Bosque Sussurrante** | centro | nenhuma (visitantes) | Árvore-mãe gigante ao lado da Clareira | grama, colinas baixas, um lago | árvores grandes, cogumelos turquesa, raízes, capim alto (esconde) | névoa baixa, folhas caindo |
| **Encostas de Cinza** | norte | Clã das Cinzas | Vulcão com lava escorrendo | basalto escuro com rachaduras acesas, sobe em degraus | colunas de basalto, rios de lava (não se atravessa), fumarolas | calor, brasas subindo, céu avermelhado |
| **Costa das Marés** | sul | Marés | Farol numa ilhota | areia clara, poças de maré, desce até o mar | corais, rochedos, colunas com coral, mar animado na borda | chuva fina, céu fechado |
| **Colmeia de Rocha** | oeste | Rocha | Espigão de cristal violeta | pedra clara em bancadas, cânions rasos | blocos cortados, andaimes, cristais, pilares finos | céu limpo, poeira parada |
| **Mar de Dunas** | leste | Areia | Arco de ossada gigante | areia dourada em dunas onduladas | cacos e espigões de vidro, ruínas meio enterradas | vento forte, areia soprando |

Reaproveite os componentes de cenário das arenas (`prototipo/scripts/cenario/`: relevo, espalhador de props,
líquido, partículas de ambiente, formas) e o visual que cada Cenário já tem: a região deve parecer o lugar de
onde aquela arena foi tirada.

## Portais

| Portal | Onde | Uso |
|---|---|---|
| `central` | Clareira da Rede | chegada do jogo novo (já é o `NO_INICIAL`) |
| `cinzas` | entrada das Encostas | volta ao Salão; sair do Salão devolve o jogador aqui se foi o último usado |
| `mares` | praia da Costa | idem |
| `rocha` | boca do cânion | idem |
| `dunas` | pé da primeira duna | idem |

O Portal tem a mesma cara do portal da Saída do Salão (anel com redemoinho), menor. Vale a regra que já existe:
`Jogo.estado.ultimo_no` guarda o último usado.

## Criaturas por região

Cada espécie mora na região da sua facção. O Bosque recebe visitantes, para o primeiro scan continuar perto
da chegada.

| Região | Espécies (quantidade) |
|---|---|
| Bosque Sussurrante | Fumarel (1), Craguil (1), Velamar (1, no lago) |
| Encostas de Cinza | Fumarel (2), Cindravil (2), Braseonte (1), Pirocanto (1), Cinzalar (2, voa) |
| Costa das Marés | Velamar (2), Abissarca (1), Nacarim (2) |
| Colmeia de Rocha | Craguil (2), Talhuno (1), Prismolito (2) |
| Mar de Dunas | Sirocal (2), Dunamonte (1), Miralume (2), Aerisca (2, voa) |

São 28 criaturas. Só as que estão a até ~60 m do jogador pensam e se movem; as outras ficam paradas e sem
custo (o `AgendadorIA` já limita quantas decidem por quadro). As regras do Marco A continuam: nenhuma ação do
explorador fere criatura, a pedra provoca, o scan registra as habilidades vistas.

Cada espécie tem um **ponto de rotina** que combina com ela (o Abissarca na poça funda, o Talhuno no fundo
do cânion, o Cinzalar em cima das colunas). Tanques e territoriais ficam mais fundo na região; ariscas ficam
nas bordas e fogem cedo.

## Clima e hora do dia

### Etapa 1 (esta rodada): clima fixo por região
Cada região tem o clima da tabela acima o tempo todo, com luz, névoa, céu e partículas próprios. Ao cruzar a
faixa de transição, o ambiente muda em ~2 s e o HUD mostra o nome da região.

### Etapa 2 (logo depois): relógio do mundo e sorteio de clima
Implementa o `tempo-e-clima.md`:
- 4 períodos (amanhecer 3 min, dia 9 min, entardecer 3 min, noite 9 min); um relógio só para o mundo todo.
- A cada virada de período, cada região sorteia o clima pela tabela abaixo, com a regra de não repetir 3
  vezes.
- Descansar num Portal pula para o próximo período.
- Criatura no período e no clima favoritos está **no auge**, e a carta escaneada sai "no auge".
- O HUD mostra período, clima da região e se a criatura marcada está no momento favorito.

Pesos do sorteio (0 a 100; a soma por linha é 100):

| Região | Período | limpo | chuva | névoa | vento | calor |
|---|---|---|---|---|---|---|
| Bosque | qualquer | 35 | 30 | 35 | 0 | 0 |
| Cinzas | amanhecer, dia, entardecer | 30 | 0 | 0 | 20 | 50 |
| Cinzas | noite | 50 | 0 | 20 | 30 | 0 |
| Marés | qualquer | 25 | 45 | 30 | 0 | 0 |
| Rocha | qualquer | 55 | 0 | 20 | 25 | 0 |
| Dunas | amanhecer, dia, entardecer | 15 | 0 | 0 | 45 | 40 |
| Dunas | noite | 60 | 0 | 0 | 40 | 0 |

Toda espécie alcança o auge na própria região: conferido contra `periodos_favoritos` e `climas_favoritos` de
`bestiario.md`. Duas correções de dados entram junto: o Fumarel troca `seco, nublado` por `limpo, névoa`, e o
Craguil troca `seco` por `limpo` (os ids antigos não existem no `tempo-e-clima.md`).

## Segredos (decisão de 2026-12-12)

Um segredo por região, cada um aberto de um jeito diferente, para a exploração não virar repetição. Prêmio dividido
entre **cartas de cenário** (as que ainda não se ganhavam) e **criaturas anciãs**. Regras que valem para todos:

- **Ver o prêmio antes de alcançar**: a carta flutua e brilha sobre o pedestal; a anciã aparece do outro lado.
- **As 4 chaves aparecem nos segredos** (Soprar duas vezes, Quebrar duas) e cada um dura menos de 2 min com a chave certa (revisão de 2026-12-20: 4 chaves por
  elemento, sem efeitos de movimento; `travessia-e-bloqueios.md`).
- **Cada segredo é uma peça de puzzle**, não um efeito no explorador: a chave muda o cenário (rampa, ponte,
  plataforma, névoa aberta) e o explorador chega andando e pulando. Implementado em 2026-12-20 com as geometrias que já
  existiam: a pilastra e o tronco tombam (`Bloqueio.rampa_ate`).
- **Fora do caminho e espalhados**, longe dos Portais; sem marcador no objetivo (o verbo sobre a peça já diz a chave).
- Valem as regras de `travessia-e-bloqueios.md`: sem beco sem saída; a chave vem de criatura escaneável na região ou
  antes; opcional pode pedir revisita.

| Região | Lugar | Abre com | O que o torna diferente | Prêmio |
|---|---|---|---|---|
| Bosque | Mirante da Grota (já existia) | **Quebrar** a pilastra rachada ao pé do rochedo de 3 m: ela tomba e vira rampa | o primeiro; ensina que segredos existem e que a chave mexe no cenário | carta Bosque Sussurrante |
| Encostas | Fenda da Fumaça | **Soprar** a névoa densa que fecha o corredor (abre por 30 s) | corrida: a névoa volta em 30 s | Braseonte ancião |
| Costa | Ilhota da anciã | **Queimar** a corda do tronco em pé na beira do píer: ele tomba sobre a água e vira ponte | o prêmio aparece do outro lado da água | Abissarca anciã |
| Dunas | Ruína meio enterrada | **Soprar** a corrente de vento da porta (para de vez) | explorar dois cômodos depois de abrir | carta Pátio do Primeiro Eco |
| Colmeia | Fissura do andaime | **Quebrar** a pilastra rachada da beira do patamar (tomba sobre o vão e vira ponte) e **Molhar** o poço seco da plataforma (a plataforma sobe até o mirante; vazia por 6 s, desce, e Molhar a ergue de novo) | o único de dois passos; o Molhar vem do Velamar do Bosque (revisita) | carta Jardim dos Condutores |

- **Marco de cenário**: pedestal com a carta flutuando; escanear o marco (mirar e segurar, como numa criatura)
  põe a carta no Acervo. Já escaneado, o pedestal fica apagado. Os marcos do Jardim e do Bosque
  só se escaneiam do alto (mirante ou laje erguida): de baixo a carta se vê, mas o rótulo pede para subir.
- **Anciã**: espécie que já existe, maior, com aura prateada (diferente do dourado do auge); conta sempre como no
  auge (a carta sai forte a qualquer hora), enxerga mais longe. Depois de escaneada, continua no lugar, mansa, sem
  dar outra carta (2026-12-23; antes ela sumia).
- A Dunas de Vidro fica para depois.

## O que fica como está

- A **Região cinza** (`cenas/regiao_cinza.tscn`) continua existindo: é a base da sala do bestiário e de vários
  testes. Só deixa de ser o destino da Saída do Salão.
- Travessia com as 4 chaves (abrir caminho com o elemento das criaturas escaneadas) e bloqueios continuam no Marco B.
- Sem mapa de tela cheia nesta rodada: a orientação é pelos marcos, pelo nome da região no HUD e por uma
  bússola simples apontando os Portais.

## Perguntas em aberto

| Pergunta | Dono | Resolver até |
|---|---|---|
| O tamanho de 360 m serve, ou o mundo fica vazio/apertado jogando? | William, no playtest | depois desta rodada |
| As espécies devem visitar regiões vizinhas conforme o clima (ex.: Velamar sobe ao Bosque na chuva)? | William | Marco B |
| Cada região vira carta de Cenário escaneável (o `tempo-e-clima.md` prevê escanear cenários)? | William | Marco B |
