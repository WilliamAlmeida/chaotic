class_name RelogioReal
extends RefCounted
## Segundos reais entre dois quadros, pelo relógio do sistema (só apresentação: tremor, socos de FOV, coração).
## Dividir o delta por Engine.time_scale erra quando a pausa de impacto liga no meio do quadro: o delta seguinte ainda
## foi medido com a escala antiga e a divisão vira um salto de ~0,3 s, que apaga o tremor de uma vez.

## Maior passo devolvido (s): uma janela parada ou um carregamento não viram um salto enorme.
const PASSO_MAXIMO := 0.1

var _ultimo_us := -1


## Segundos reais desde a chamada anterior (0 na primeira), até PASSO_MAXIMO.
func passo() -> float:
	return passo_em(Time.get_ticks_usec())


## Igual a passo(), com o instante dado (µs): para testes.
func passo_em(agora_us: int) -> float:
	var dt := 0.0 if _ultimo_us < 0 else float(agora_us - _ultimo_us) / 1_000_000.0
	_ultimo_us = agora_us
	return clampf(dt, 0.0, PASSO_MAXIMO)
