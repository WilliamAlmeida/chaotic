# Narrativa da exploração: motivo, companheiro e caderno de campo

> Documento de conteúdo (rascunho para protótipo, 2026-12-19). Não é GDD de sistema: registra a hipótese que o
> protótipo vai testar. As regras só viram GDD depois do playtest confirmar o formato. A lore de fundo continua em
> `docs/design-teralume.md` (Teralume, Ecos, Rede, facções e o Coro do Horizonte Partido).

## O problema

A lore existe no papel, mas quase nada chega ao jogador enquanto ele explora. Ele não sabe quem é nem por que
escaneia, e ninguém fala com ele no mundo: as únicas falas são as dos três NPCs da escada, na Rede, e as lições
de controle são texto seco ("Aperte X para...").

## A ideia em três partes

1. **Motivo (a base).** A Rede está perdendo registros: Ecos antigos se apagaram, e alguns parecem corrompidos
   (é o primeiro rastro do Coro). O jogador é um **Leitor**: alguém que re-registra os Ecos direto da fonte. Cada
   scan deixa de ser coleção e vira restauração ("a Rede lembra dela de novo"). Nenhuma regra muda.
2. **Lume, o companheiro.** Um pequeno eco que flutua ao lado do Leitor e fala em uma ou duas linhas, sem pausar o
   jogo, quando algo acontece: espécie nova à vista, criatura no auge, carta registrada, criatura em alerta, a
   noite chegando, uma região nova. É ele quem conta o motivo, aos poucos.
3. **Caderno de campo (depois).** O Bestiário ganha anotações que se completam observando ("dorme de dia", "foge
   da chuva"). Fica para depois que o Lume for validado: o Lume é quem "anota".

Fora deste rascunho (ver a conversa de 2026-12-19): personagens por região com pedidos de registro, narrativa no
ambiente (ruínas, pedras de eco, fendas do Coro) e o arco em três atos.

## Regras do Lume no protótipo

| Regra | Valor no protótipo | Por quê |
|---|---|---|
| Tamanho da fala | 1 ou 2 linhas, até ~110 letras | ler correndo, sem parar |
| Intervalo mínimo entre falas | 8 s | não virar tagarela |
| Fala urgente (alerta, golpe) | passa por cima do intervalo | é aviso de perigo, não conversa |
| Mesma fala de novo | só depois do intervalo dela (30 a 120 s) | não repetir |
| Falas de "primeira vez" | uma vez por sessão | o jogo ainda não grava quais já foram ditas |
| Variações | cada gatilho tem 2 ou 3 textos, em rodízio | soar menos robótico |
| Controle | nunca tira o controle do jogador; o balão some sozinho | a exploração é fluida |

Os números são do protótipo e ficam em dados (`dados/falas/lume.tres` e o `RitmoFalas`), para ajustar no playtest.

### Gatilhos

| Gatilho | Quando | Exemplo |
|---|---|---|
| `chegada` | primeira entrada no mundo na sessão | "Teralume. A Rede quase não lembra daqui. Vamos ler o que der." |
| `regiao` | entrar numa região pela primeira vez na sessão | "{regiao}. Nenhum registro inteiro daqui na Rede." |
| `especie_nova` | enquadrar uma espécie que o Acervo não tem | "Essa a Rede esqueceu de vez. Observe antes de marcar." |
| `auge` | enquadrar uma criatura no auge | "Olha o brilho: ela está no auge. A carta sai forte... e ela também." |
| `ferida` | enquadrar uma criatura ferida | "Está ferida. A carta sairia fraca; vale esperar ela se recuperar." |
| `carta` | carta concluída | "Registro restaurado: {especie}. A Rede lembra dela de novo." |
| `carta_auge` | carta concluída no auge | "No auge! Esse Eco vai brilhar na Rede." |
| `alerta` | uma criatura entra em alerta | "Ela te viu! Abaixe e se afaste." |
| `golpeado` | o Leitor leva um golpe | "Ai! Sai daí, o Fôlego não aguenta muito." |
| `noite` | o período vira noite | "Anoiteceu. Tem espécie que só acorda agora." |
| `amanhecer` | o período vira amanhecer | "Amanheceu. Quem caçou de noite vai dormir." |
| `clima` | o clima da região muda (menos para céu limpo) | "{clima}. Tem criatura que gosta disso." |

## Peças (cada uma pequena e separada)

Pedido do William em 2026-12-19: pedaços pequenos que se juntam depois, em vez de um script grande, para cada
ajuste mexer num lugar só e ser fácil de conferir.

| Peça | Arquivo | Faz só isto |
|---|---|---|
| Fala (dado) | `scripts/recursos/fala_dados.gd` | um gatilho, os textos, a prioridade, o intervalo |
| Catálogo de falas | `scripts/recursos/catalogo_falas.gd` + `dados/falas/lume.tres` | a lista de falas, editável no editor |
| Ritmo | `scripts/nucleo/ritmo_falas.gd` | decide se fala e qual texto (intervalos, rodízio, "uma vez"); sem nó, testável |
| Balão | `cenas/ui/balao_companheiro.tscn` + script | mostra o texto letra a letra e some sozinho |
| Lume no mundo | `cenas/mundo/companheiro.tscn` + script | flutua ao lado do Leitor e pulsa quando fala |
| Ouvinte | `scripts/mundo/ouvinte_companheiro.gd` | escuta os sinais que o mundo já emite e traduz em gatilhos |

A única linha fora dessas peças é a que liga o Ouvinte no mundo de Teralume. Nenhum script grande muda.

## O que o playtest precisa responder

| Pergunta | Como saber |
|---|---|
| O Lume ajuda ou incomoda? | jogar 15 min; contar quantas falas foram úteis e quantas irritaram |
| O intervalo de 8 s está bom? | se parecer tagarela, subir; se esquecer que ele existe, descer |
| O motivo (Leitor restaurando a Rede) dá vontade de escanear mais? | perguntar depois da sessão |
| O balão está num bom lugar da tela? | se cobrir algo importante, mover |
| Lume precisa de voz (bipes) ou só texto? | testar depois com o som |

## Depois do protótipo

- Gravar no save as falas de "primeira vez" já ditas (hoje é por sessão).
- Opção na pausa para desligar o Lume.
- As lições de controle saírem da boca do Lume.
- Caderno de campo no Bestiário.
