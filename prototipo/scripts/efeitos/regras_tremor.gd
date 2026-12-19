class_name RegrasTremor
extends RefCounted
## Tremor de câmera direcional (juice da luta, etapa 2; AjustesJuice.tremor_direcional). Funções puras: a Batalha
## guarda o estado (intensidade, relógio, direção) e aplica o deslocamento nos offsets da Camera3D. Usa senos em vez
## de sorteio para não tocar em gerador nenhum (ADR-0005).


## Direção de um golpe no mundo vista na tela (x à direita, y para cima), normalizada. Zero se não há direção ou se
## ela aponta para dentro da tela (de frente para a lente).
static func direcao_na_tela(direcao: Vector3, base_camera: Basis) -> Vector2:
	if direcao.length_squared() < 0.0001:
		return Vector2.ZERO
	var d := Vector2(direcao.dot(base_camera.x), direcao.dot(base_camera.y))
	if d.length_squared() < 0.0001:
		return Vector2.ZERO
	return d.normalized()


## Deslocamento da lente (m) no instante `t` com `intensidade` (m). Parte "direcional" vai e volta na direção do
## golpe; o resto é o tremor sem direção de sempre (dois senos em frequências diferentes). Sem direção, é só o resto.
static func deslocamento(t: float, intensidade: float, direcao: Vector2, direcional: float) -> Vector2:
	var omni := Vector2(sin(t * 83.0), sin(t * 61.0 + 1.3))
	if direcao == Vector2.ZERO:
		return omni * intensidade
	var golpe := direcao * sin(t * 47.0)
	return omni.lerp(golpe, clampf(direcional, 0.0, 1.0)) * intensidade
