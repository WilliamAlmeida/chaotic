# Playtest do Marco A: resultado (2026-11-21)

**Jogador**: William (autor do projeto). Teclado e mouse, PC. Build: commit `3008ad6`, rodando pelo executável do Godot.

## Veredito do jogador
O laço funciona de ponta a ponta, mas **não está divertido**: "nenhum [momento] foi o melhor, tem muito que melhorar".

## Respostas
| Pergunta | Resposta |
|---|---|
| A assistência de mira | Ajudou. |
| Scan dos poderes | **Virou espera**: 2 a 3 minutos. Marcar o monstro foi tranquilo; esperar os poderes foi chato, porque não dá para saber quando ele vai usar. No jogo final, com cenário e outras interações, talvez não incomode. |
| Clareza dos passos | Pode melhorar. Só entendeu como marcar e registrar porque é o autor. |
| A carta escaneada é a da luta | Sim. |
| "A carta era sua?" | Não: só a carta de monstro veio do scan. As skills da luta eram "bolinhas", sem graça. |
| Luta contra o Novato | **Impossível.** É preciso melhorar o gameplay e o funcionamento das skills. |
| Controles | Shift para correr deveria ser de alternar (liga/desliga). Não gostou do Shift como esquiva. |

## Leitura (Claude)
1. **A espera do scan era previsível.** O Marco A deixou a Provocação (pedra) para o Marco B. Sem ela, o jogador só pode esperar o poder espontâneo. O primeiro protótipo do scan já tinha mostrado isso; foi um erro de recorte do Marco A.
2. **As skills não vêm do scan.** Os 2 poderes escaneados viram assinaturas (E/F), e o deck usa os 3 poderes do kit da Rede: custo 0, dano 4, todos projéteis iguais. A recompensa do scan não aparece na mão.
3. **Novato impossível para um humano.** A simulação IA contra IA vence o Novato 10 de 10 com atributos altos, então o problema é a jogabilidade do lado do jogador (cartas fracas, esquiva ruim de usar, leitura dos golpes), não só os números.
4. **Onboarding.** As dicas no canto não bastam; falta um objetivo guiado passo a passo.

## Hipóteses do MVP
- "Escanear sem lutar é divertido": **não confirmada** nesta build (sem provocação).
- "Lutar com a carta escaneada dá sensação de posse": **não confirmada** (as skills não vêm do scan).
