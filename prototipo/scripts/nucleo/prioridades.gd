## Prioridades: constantes de process_priority da ordem no quadro (ADR-0005, R11).
## Valores menores rodam antes. Ninguém escreve número solto em process_priority.
class_name Prioridades
extends RefCounted

## Relógio do mundo: avança o tempo e emite periodo_mudou/clima_mudou.
const RELOGIO: int = -100
## IA: ticks escalonados e recálculo síncrono nos handlers do relógio.
const IA: int = 0
## Scan: lê o estado do mesmo instante e conclui a carta.
const SCAN: int = 100


## Controles de entrada do mundo: escrevem o comando antes do ator mover no quadro de fisica.
const CONTROLE: int = -50
