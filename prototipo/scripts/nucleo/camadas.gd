## Camadas: máscaras de colisão 3D nomeadas (ADR-0007 §5). Valores são bits de máscara.
## Os nomes das camadas também ficam em project.godot (Layer Names).
class_name Camadas
extends RefCounted

## Camada 1: chão, paredes, penhascos, rochas.
const TERRENO: int = 1 << 0
## Camada 2: lutador e explorador.
const ATORES: int = 1 << 1
## Camada 3: criaturas selvagens.
const CRIATURAS: int = 1 << 2
## Camada 4: obstáculos destrutíveis, pilares, bloqueios.
const OBSTACULOS: int = 1 << 3
## Camada 5: zona de queda, esconderijo, água, perigos (Area3D).
const ZONAS: int = 1 << 4
## Camada 6: obstáculos finos que a câmera torna transparentes.
const FINO: int = 1 << 5
