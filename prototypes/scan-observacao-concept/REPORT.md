<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: escanear por observação (aproximar, provocar, ver os poderes) é divertido ou vira espera? -->
<!-- Date: 2026-11-15 -->

# Concept Prototype Report: Scan por observação

*Data: 2026-11-15 · Caminho: Engine (Godot 4.7, exportado para Web e jogado no celular) · Testadores: William e o filho (6 anos)*

## Hypothesis

Se o jogador se aproxima agachado e provoca a criatura (pedra, eco) para fazê-la usar seus poderes, escanear
será tenso e ativo, não espera. Saberemos se ele completa o scan de uma criatura de 2 poderes em até 90 s de
tentativa ativa e, em 10 minutos, escolhe por conta própria buscar uma versão melhor da carta (auge) pelo menos
uma vez.

## Riskiest Assumption Tested

O tempo entre "cheguei perto" e "a criatura mostrou o poder" ser vivido como jogo, não como espera passiva.

## Approach

Clareira com capim alto, rochas e árvores; uma criatura (Brasaurio: Brasa, Territorial, noite + chuva,
2 poderes com anúncio de 0,6 s); percepção com medidor ?/!; provocação (pedra, eco de água) com habituação;
fúria → auge; ferida ao nascer; sono de dia; momento trocado por botão. Controles de toque para jogar no celular.

Três iterações no mesmo dia, guiadas pelo playtest:

1. **Iteração 1:** scan = segurar Escanear com a criatura no centro **durante** o anúncio do poder.
2. **Iteração 2:** scan em 2 passos — **marcar** (segurar ~1,2 s na mira) e **acompanhar** (poder usado com a
   criatura visível na tela é registrado sozinho); barra de progresso; feedback de pedra/eco/reação; obstáculos
   transparentes; mira mais alta; analógico fixo; legendas e ajuda.
3. **Iteração 2b–2d:** arrastar o dedo do Escanear gira a câmera; assistência de mira na marcação; mira em forma
   de visor [ ] com barra embaixo; CORRER alternável (vira ANDAR); clareira cercada.

## Result

**Iteração 1 — falhou na usabilidade:** o jogador não conseguiu escanear. Mirar no instante exato do anúncio é
impraticável no toque; faltou barra de progresso e feedback de pedra/eco; a câmera puxando para perto dos
obstáculos incomodou; o lado esquerdo inteiro como analógico atrapalhou girar a câmera.

**Iteração 2 em diante — funcionou:** o jogador escaneou e achou "tranquilo". O filho de 6 anos, que não sabe ler,
aprendeu rápido só com a explicação dos comandos. **Melhor momento:** marcar a criatura e ver "REGISTRADO".
Problema restante visto: a criatura caiu pela borda do mapa (corrigido cercando a clareira).
**Pior momento (versão final):** nada relevante depois dos ajustes. **Surpresas:** nenhuma — tudo se
comportou como esperado.

**O desejo de buscar o auge não pôde ser sentido**: a carta ainda não tem uso (sem luta, sem história, sem
progressão no protótipo), então não há motivo para querer uma versão melhor. Fica para validar quando a carta for
usada na Rede.

## Metrics

| Métrica | Alvo | Observado |
|---|---|---|
| Scan completo (iteração 1) | ≤ 90 s ativos | **Não completou** |
| Scan completo (iteração 2+) | ≤ 90 s ativos | Completou; tempo exato não anotado ("foi tranquilo") |
| Busca voluntária pelo auge em 10 min | ≥ 1 vez | **NOT ASSESSED** — sem uso para a carta |
| Aprendizado | — | Criança de 6 anos (não alfabetizada) aprendeu só com os comandos |

## Recommendation: PROCEED

O mecanismo central — **observar, provocar e registrar os poderes** — funciona e é fácil de aprender quando o scan
é **marcar + acompanhar**, não "ler no instante do poder". Hipótese **parcialmente confirmada**: a parte "jogo, não
espera" se confirmou; a motivação pelo auge fica para o vertical slice (precisa da luta usando a carta).

## If Proceeding

O que levar para o GDD de **Scan por observação** (e GDDs ligados):

- **Scan em 2 passos**: marcar segurando Escanear ~1,2 s com a criatura no visor (até 30 m, linha de visão);
  depois acompanhar sozinho: todo poder anunciado com a criatura **visível na tela** (até 35 m) conta. Marca se
  perde só ao passar de 35 m por 5 s (poderes vistos continuam).
- **Escanear em Alerta é permitido** e é uma oportunidade (ela ataca usando poderes); o jogo precisa dizer isso.
- **Feedback obrigatório**: barra no visor e no topo, "REGISTRADO: [poder]", "fora da tela: não contou",
  reação da criatura sobre ela (notou / investigando / vai reagir / acostumou / dormindo), alvo da pedra no chão.
- **Mira em visor [ ]**, a ~40% da altura da tela; **assistência de mira** suave na marcação (até 20°);
  segurar e arrastar acompanha a criatura.
- **Câmera**: obstáculos ficam **transparentes**; só o terreno empurra a câmera (rever `camera-terceira-pessoa.md`,
  que hoje pede "aproximar + transparência").
- **Ritmo**: poder espontâneo a cada **20–35 s** (o GDD de IA de criatura diz 45–90 s; atualizar), primeiro em
  12–20 s; pedra que acerta quase sempre provoca poder.
- **Controles de toque** (se houver versão móvel): analógico fixo, câmera em qualquer área livre, legendas nos
  botões, CORRER alternável.

Ajustes a propagar nos GDDs já escritos: `ia-de-criatura.md` (intervalo espontâneo), `camera-terceira-pessoa.md`
(transparência em vez de aproximar), `percepcao-e-furtividade.md` (nenhuma mudança), `entrada-e-controle.md`
(correr alternável como opção).

## If Pivoting

Não se aplica.

## If Killing

Não se aplica.

## Lessons Learned

- O conceito estava certo; o **desenho da ação de escanear** é que estava errado. Testar a usabilidade cedo evitou
  escrever um GDD com uma mecânica impraticável.
- Feedback é metade da mecânica: sem barra e sem "REGISTRADO", o jogador não sabe se está fazendo certo.
- Motivações de longo prazo (auge, coleção) não se testam isoladas; precisam do uso da carta.
- Infra: o servidor HTTP/1.0 do Python cortava downloads grandes no Windows; HTTP/1.1 resolveu. Este PC tem
  inspeção TLS (antivírus) que afeta `git`, `curl` e túnel em TCP; o túnel rápido em QUIC funciona.
