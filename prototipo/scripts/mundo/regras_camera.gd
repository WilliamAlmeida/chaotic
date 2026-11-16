class_name RegrasCamera
extends RefCounted
## Regras puras da câmera em 3ª pessoa (camera-terceira-pessoa.md, Formulas; entrada-e-controle.md AC 3 e 5).


## Suavização exponencial independente da taxa de quadros: lerp(v, alvo, 1 − e^(−k·delta)).
static func suavizar(valor: float, alvo: float, k: float, delta: float) -> float:
	return lerpf(valor, alvo, 1.0 - exp(-k * delta))


## distancia_efetiva = clamp(distancia_livre − margem, distancia_min, distancia_do_modo).
static func distancia_efetiva(livre: float, margem: float, minima: float, do_modo: float) -> float:
	return clampf(livre - margem, minima, maxf(minima, do_modo))


## Visor do scanner: centro horizontal, visor_y da altura medida de cima (1920×1080, 0,40 → (960; 432)).
static func ponto_visor(tamanho: Vector2, visor_y: float) -> Vector2:
	return Vector2(tamanho.x * 0.5, tamanho.y * visor_y)


## Inclinação limitada (nunca passa de minimo nem de maximo).
static func limitar_inclinacao(pitch: float, minimo: float, maximo: float) -> float:
	return clampf(pitch, minimo, maximo)


## Velocidade de giro do analógico direito (rad/s): curva quadrática, zero abaixo da zona morta.
static func giro_analogico(eixo: float, giro_max: float, zona_morta: float) -> float:
	if absf(eixo) < zona_morta:
		return 0.0
	return signf(eixo) * eixo * eixo * giro_max
